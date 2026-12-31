--!strict
--!optimize 2
--- Requires
const t = require("../types")
const create = require("./create")
const varint = require("./varint")
const primitives = require("./primitives")
const constants = require("../constants")

--- Types
type DataType<T = unknown> = t.DataType<T>

--- Constants
const SCOPE_NAME = constants.SCOPE_NAME
const BYTE = constants.CODECS.BYTE

const varint_size = varint.size :: (value: number) -> number

const function sizer(data_type: DataType<any>): (value: any) -> number
	const size = data_type.size
	if type(size) == "number" then
		return function()
			return size
		end
	end
	return size
end

--- A count can never exceed the bytes left, so a forged one cannot cause huge loops
const read_count = @native function(buff: buffer, offset: number): (number, number)
	const header, count = varint.read(buff, offset, nil :: any)
	if count > buffer.len(buff) - offset - header then
		error(`[{SCOPE_NAME}]: Malformed length`)
	end
	return header, count
end

const function assert_not_empty(container: string, data_type: DataType<any>)
	if data_type.size == 0 then
		error(`[{SCOPE_NAME}]: {container} cannot contain '{data_type.name}' because it has no size`, 3)
	end
end

const function optional<T>(value_type: DataType<T>): DataType<T?>
	const write_value, read_value, value_size = value_type.write, value_type.read, sizer(value_type)

	return create<<T?>>({
		name = `{value_type.name}?`,
		write = @native function(buff, offset, value, refs)
			if value == nil then
				buffer.writeu8(buff, offset, 0)
				return 1
			end
			buffer.writeu8(buff, offset, 1)
			return 1 + write_value(buff, offset + 1, value :: T, refs)
		end,
		read = @native function(buff, offset, refs)
			if buffer.readu8(buff, offset) == 0 then
				return 1, nil
			end
			const size, value = read_value(buff, offset + 1, refs)
			return 1 + size, value
		end,
		size = function(value)
			return if value == nil then 1 else 1 + value_size(value)
		end,
	})
end

--- Eight booleans per byte
const bool_array = create<<{ boolean }>>({
	name = `\{{primitives.bool.name}}`,
	write = @native function(buff, offset, value, refs)
		const count = #value
		local cursor = offset + varint.write(buff, offset, count, refs)
		local byte, bit = 0, 1
		for index = 1, count do
			if value[index] then
				byte += bit
			end
			bit *= 2
			if bit == 256 then
				buffer.writeu8(buff, cursor, byte)
				cursor += 1
				byte, bit = 0, 1
			end
		end
		if bit > 1 then
			buffer.writeu8(buff, cursor, byte)
			cursor += 1
		end
		return cursor - offset
	end,
	read = @native function(buff, offset, refs)
		const header, count = varint.read(buff, offset, refs)
		const start = offset + header
		const bytes = (count + 7) // 8
		if bytes > buffer.len(buff) - start then
			error(`[{SCOPE_NAME}]: Malformed length`)
		end
		const value: { boolean } = table.create(count) :: any
		local byte = 0
		for index = 0, count - 1 do
			const bit = index % 8
			if bit == 0 then
				byte = buffer.readu8(buff, start + index // 8)
			end
			value[index + 1] = bit32.btest(byte, bit32.lshift(1, bit))
		end
		return header + bytes, value
	end,
	size = function(value)
		const count = #value
		return varint_size(count) + (count + 7) // 8
	end,
})

const function array<T>(value_type: DataType<T>): DataType<{ T }>
	assert_not_empty("array", value_type)
	if (value_type :: any) == primitives.bool then
		return bool_array :: any
	end
	const value_size = value_type.size
	const write_value, read_value = value_type.write, value_type.read

	return create<<{ T }>>({
		name = `\{{value_type.name}}`,
		write = @native function(buff, offset, value, refs)
			const count = #value
			local cursor = offset + varint.write(buff, offset, count, refs)
			for index = 1, count do
				cursor += write_value(buff, cursor, value[index], refs)
			end
			return cursor - offset
		end,
		read = @native function(buff, offset, refs)
			const header, count = read_count(buff, offset)
			const value: { T } = table.create(count)
			local cursor = offset + header
			for index = 1, count do
				const size, element = read_value(buff, cursor, refs)
				value[index] = element
				cursor += size
			end
			return cursor - offset, value
		end,
		size = if type(value_size) == "number"
			then function(value: { T }): number
				const count = #value
				return varint_size(count) + count * value_size
			end
			else @native function(value: { T }): number
				const count = #value
				local total = varint_size(count)
				for index = 1, count do
					total += value_size(value[index])
				end
				return total
			end,
	})
end

const function map<K, V>(key_type: DataType<K>, value_type: DataType<V>): DataType<{ [K]: V }>
	assert_not_empty("map", key_type)
	const write_key, read_key, key_size = key_type.write, key_type.read, sizer(key_type)
	const write_value, read_value, value_size = value_type.write, value_type.read, sizer(value_type)

	return create<<{ [K]: V }>>({
		name = `\{[{key_type.name}]:{value_type.name}}`,
		write = @native function(buff, offset, value, refs)
			local count = 0
			for _ in value :: any do
				count += 1
			end
			local cursor = offset + varint.write(buff, offset, count, refs)
			for key, element in value :: any do
				cursor += write_key(buff, cursor, key, refs)
				cursor += write_value(buff, cursor, element, refs)
			end
			return cursor - offset
		end,
		read = @native function(buff, offset, refs)
			const header, count = read_count(buff, offset)
			const value: any = {}
			local cursor = offset + header
			for _ = 1, count do
				const key_used, key = read_key(buff, cursor, refs)
				cursor += key_used
				const value_used, element = read_value(buff, cursor, refs)
				cursor += value_used
				value[key] = element
			end
			return cursor - offset, value
		end,
		size = @native function(value)
			local count, total = 0, 0
			for key, element in value :: any do
				count += 1
				total += key_size(key) + value_size(element)
			end
			return varint_size(count) + total
		end,
	})
end

--- { [value]: true }, only the values are sent
const function set<T>(value_type: DataType<T>): DataType<{ [T]: boolean }>
	assert_not_empty("set", value_type)
	const write_value, read_value, value_size = value_type.write, value_type.read, sizer(value_type)

	return create<<{ [T]: boolean }>>({
		name = `set({value_type.name})`,
		write = function(buff, offset, value, refs)
			local count = 0
			for _, included in value :: any do
				if included then
					count += 1
				end
			end
			local cursor = offset + varint.write(buff, offset, count, refs)
			for element, included in value :: any do
				if included then
					cursor += write_value(buff, cursor, element, refs)
				end
			end
			return cursor - offset
		end,
		read = function(buff, offset, refs)
			const header, count = read_count(buff, offset)
			const value: any = {}
			local cursor = offset + header
			for _ = 1, count do
				const size, element = read_value(buff, cursor, refs)
				cursor += size
				value[element] = true
			end
			return cursor - offset, value
		end,
		size = function(value)
			local count, total = 0, 0
			for element, included in value :: any do
				if included then
					count += 1
					total += value_size(element)
				end
			end
			return varint_size(count) + total
		end,
	})
end

--- Returns the keys in alphabetical order, so that both sides agree
const function sorted_keys(container: string, fields: any): { string }
	const keys: { string } = {}
	for key in fields do
		if type(key) ~= "string" then
			error(`[{SCOPE_NAME}]: {container} only accepts string keys, got '{tostring(key)}'`, 3)
		end
		table.insert(keys, key)
	end
	table.sort(keys)
	return keys
end

--- Fields are written in alphabetical order, their names are never sent.
--- Two or more `bool` fields share their bytes, they go first with one bit each
const function struct<F>(fields: F): t.Struct<F>
	const flags: { string } = {}
	const keys: { string } = {}
	const names: { string } = {}
	--- Copied by `read`, a table that already has its keys is faster to fill
	const template: { [string]: any } = {}

	for index, key in sorted_keys("struct", fields) do
		const data_type: DataType<any> = (fields :: any)[key]
		table.insert(if data_type == primitives.bool :: any then flags else keys, key)
		names[index] = `{key}:{data_type.name}`
		template[key] = false
	end
	if #flags == 1 then
		table.insert(keys, table.remove(flags) :: string)
	end

	const flag_count = #flags
	const flag_bytes = (flag_count + 7) // 8
	const writers, readers, dynamic_sizes = {}, {}, {}
	local fixed_size = flag_bytes
	for index, key in keys do
		const data_type: DataType<any> = (fields :: any)[key]
		const size = data_type.size
		writers[index] = data_type.write
		readers[index] = data_type.read
		if type(size) == "number" then
			fixed_size += size
		else
			dynamic_sizes[key] = size
		end
	end

	return create<<any>>({
		name = `\{{table.concat(names, ",")}}`,
		write = @native function(buff, offset, value, refs)
			for start = 0, flag_count - 1, 8 do
				local byte = 0
				for bit = 0, math.min(flag_count - start, 8) - 1 do
					if value[flags[start + bit + 1]] then
						byte += bit32.lshift(1, bit)
					end
				end
				buffer.writeu8(buff, offset + start // 8, byte)
			end
			local cursor = offset + flag_bytes
			for index, write_field in writers do
				cursor += write_field(buff, cursor, value[keys[index]], refs)
			end
			return cursor - offset
		end,
		read = @native function(buff, offset, refs)
			const value = table.clone(template)
			for index = 0, flag_count - 1 do
				const byte = buffer.readu8(buff, offset + index // 8)
				value[flags[index + 1]] = bit32.btest(byte, bit32.lshift(1, index % 8))
			end
			local cursor = offset + flag_bytes
			for index, read_field in readers do
				const size, field = read_field(buff, cursor, refs)
				value[keys[index]] = field
				cursor += size
			end
			return cursor - offset, value
		end,
		size = if next(dynamic_sizes) == nil
			then fixed_size
			else @native function(value: any): number
				local total = fixed_size
				for key, field_size in dynamic_sizes do
					total += field_size(value[key])
				end
				return total
			end,
	}) :: any
end

--- One of the given constants, sent as its position in one byte.
--- Luau turns "red" into string, use literal<<"red" | "blue">>("red", "blue") to keep it
const function literal<T>(...: T): DataType<T>
	const values: { any } = { ... }
	const count = select("#", ...)
	const positions: { [any]: number } = {}
	const names = {}
	for index = 1, count do
		const value = values[index]
		if value == nil or positions[value] then
			error(`[{SCOPE_NAME}]: literal expects different values that are not nil`, 2)
		end
		positions[value] = index
		names[index] = tostring(value)
	end
	if count == 0 or count > 256 then
		error(`[{SCOPE_NAME}]: literal expects 1 to 256 values`, 2)
	end

	return create<<any>>({
		name = `literal({table.concat(names, ",")})`,
		write = function(buff, offset, value)
			const position = positions[value]
			if not position then
				error(`[{SCOPE_NAME}]: Expected one of ({table.concat(names, ", ")}), got {tostring(value)}`)
			end
			buffer.writeu8(buff, offset, position - 1)
			return BYTE
		end,
		read = function(buff, offset)
			const value = values[buffer.readu8(buff, offset) + 1]
			if value == nil then
				error(`[{SCOPE_NAME}]: Received an unknown literal`)
			end
			return BYTE, value
		end,
		size = BYTE,
	}) :: any
end

--- One of several data types: { kind = "name", value = value of that data type }
const function variant<V>(variants: V): t.Variant<V>
	const kinds = sorted_keys("variant", variants)
	if #kinds == 0 or #kinds > 256 then
		error(`[{SCOPE_NAME}]: variant expects 1 to 256 kinds`, 2)
	end
	const positions: { [string]: number } = {}
	const names: { string } = {}
	const data_types: { DataType<any> } = {}
	const sizes: { (value: any) -> number } = {}
	for index, kind in kinds do
		const data_type: DataType<any> = (variants :: any)[kind]
		positions[kind] = index
		data_types[index] = data_type
		sizes[index] = sizer(data_type)
		names[index] = `{kind}:{data_type.name}`
	end

	const function get_position(kind: any): number
		const position = positions[kind]
		if not position then
			error(`[{SCOPE_NAME}]: Expected one of ({table.concat(kinds, ", ")}), got {tostring(kind)}`)
		end
		return position
	end

	return create<<any>>({
		name = `variant({table.concat(names, ",")})`,
		write = function(buff, offset, value, refs)
			const position = get_position(value.kind)
			buffer.writeu8(buff, offset, position - 1)
			return BYTE + data_types[position].write(buff, offset + BYTE, value.value, refs)
		end,
		read = function(buff, offset, refs)
			const position = buffer.readu8(buff, offset) + 1
			const data_type = data_types[position]
			if not data_type then
				error(`[{SCOPE_NAME}]: Received an unknown variant`)
			end
			const size, value = data_type.read(buff, offset + BYTE, refs)
			return BYTE + size, { kind = kinds[position], value = value }
		end,
		size = function(value)
			return BYTE + sizes[get_position(value.kind)](value.value)
		end,
	}) :: any
end

return table.freeze({
	optional = optional,
	array = array,
	map = map,
	set = set,
	struct = struct,
	literal = literal,
	variant = variant,
})
