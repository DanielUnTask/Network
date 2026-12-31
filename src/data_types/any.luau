--!strict
--!optimize 2
--- Any value. The first byte says what comes next:
---   0-5      nil, false, true, array and map
---   6-31     a data type from TAGGED
---   64-127   a string of up to 63 characters
---   128-255  an integer from 0 to 127
--- Types without a buffer format travel in `refs`

--- Requires
const t = require("../types")
const create = require("./create")
const varint = require("./varint")
const numbers = require("./numbers")
const primitives = require("./primitives")
const vectors = require("./vectors")
const cframes = require("./cframes")
const instances = require("./instances")
const sequences = require("./sequences")
const structures = require("./structures")
const constants = require("../constants")

--- Types
type DataType<T = unknown> = t.DataType<T>
type Refs = { [any]: any }

--- Constants
const SCOPE_NAME = constants.SCOPE_NAME
const MAX_DEPTH = constants.MAX_DEPTH

const NIL = 0
const FALSE = 1
const TRUE = 2
const ARRAY = 3
const MAP = 4
const SHORT_STRING = 64
const SMALL_INTEGER = 128

--- The position in this list is part of the protocol
const FIRST_TAG = 6
const TAGGED: { DataType<any> } = {
	numbers.u8,
	numbers.u16,
	numbers.u32,
	numbers.i16,
	numbers.i32,
	numbers.f64,
	primitives.string,
	instances.ref,
	primitives.buffer,
	vectors.vec2,
	vectors.vec3,
	vectors.vec2int16,
	vectors.vec3int16,
	cframes.cframe,
	sequences.numbersequence,
	structures.udim,
	structures.udim2,
	structures.numberrange,
}

--- The first tags of the list
const U8, U16, U32, I16, I32, F64, STRING, REF = 6, 7, 8, 9, 10, 11, 12, 13

--- typeof(value) -> tag, everything else uses REF
const TYPE_TAGS: { [string]: number } = {
	buffer = 14,
	Vector2 = 15,
	Vector3 = 16,
	Vector2int16 = 17,
	Vector3int16 = 18,
	CFrame = 19,
	NumberSequence = 20,
	UDim = 21,
	UDim2 = 22,
	NumberRange = 23,
}

const varint_size = varint.size :: (value: number) -> number
const write_ref, read_ref = instances.ref.write, instances.ref.read

--- Tables that contain the one being measured, to find cycles
const parents: { [any]: boolean } = {}

const function get_tag(value: any): number
	const kind = typeof(value)
	if kind == "function" or kind == "thread" or kind == "userdata" then
		error(`[{SCOPE_NAME}]: Cannot send a value of type '{kind}'`)
	end
	return TYPE_TAGS[kind] or REF
end

--- Returns the amount of pairs and whether the keys are 1..n in that order
const measure = @native function(value: { [any]: any }): (number, boolean)
	local count = 0
	local is_array = true
	for key in next, value do
		count += 1
		if key ~= count then
			is_array = false
		end
	end
	return count, is_array
end

const function size_any(value: any, depth: number): number
	const kind = type(value)
	if kind == "number" then
		if value % 1 == 0 and value >= -2 ^ 31 and value < 2 ^ 32 then
			if value >= 0 then
				return if value < 128 then 1 elseif value < 256 then 2 elseif value < 65536 then 3 else 5
			end
			return if value >= -32768 then 3 else 5
		end
		return 9
	elseif kind == "string" then
		const length = #value
		return if length < 64 then 1 + length else 1 + varint_size(length) + length
	elseif kind == "boolean" or value == nil then
		return 1
	elseif kind ~= "table" then
		const size = TAGGED[get_tag(value) - FIRST_TAG + 1].size
		return 1 + if type(size) == "number" then size else size(value)
	end

	if parents[value] then
		error(`[{SCOPE_NAME}]: Cannot send a table that contains itself`)
	elseif depth >= MAX_DEPTH then
		error(`[{SCOPE_NAME}]: Cannot send more than {MAX_DEPTH} nested tables`)
	end
	parents[value] = true

	const count, is_array = measure(value)
	local total = 1 + varint_size(count)
	if is_array then
		for _, element in next, value do
			total += size_any(element, depth + 1)
		end
	else
		for key, element in next, value do
			total += size_any(key, depth + 1) + size_any(element, depth + 1)
		end
	end

	parents[value] = nil
	return total
end

const function write_any(buff: buffer, offset: number, value: any, refs: Refs): number
	const kind = type(value)
	if kind == "number" then
		if value % 1 == 0 and value >= -2 ^ 31 and value < 2 ^ 32 then
			if value >= 0 then
				if value < 128 then
					buffer.writeu8(buff, offset, SMALL_INTEGER + value)
					return 1
				elseif value < 256 then
					buffer.writeu8(buff, offset, U8)
					buffer.writeu8(buff, offset + 1, value)
					return 2
				elseif value < 65536 then
					buffer.writeu8(buff, offset, U16)
					buffer.writeu16(buff, offset + 1, value)
					return 3
				end
				buffer.writeu8(buff, offset, U32)
				buffer.writeu32(buff, offset + 1, value)
				return 5
			elseif value >= -32768 then
				buffer.writeu8(buff, offset, I16)
				buffer.writei16(buff, offset + 1, value)
				return 3
			end
			buffer.writeu8(buff, offset, I32)
			buffer.writei32(buff, offset + 1, value)
			return 5
		end
		buffer.writeu8(buff, offset, F64)
		buffer.writef64(buff, offset + 1, value)
		return 9
	elseif kind == "string" then
		const length = #value
		if length < 64 then
			buffer.writeu8(buff, offset, SHORT_STRING + length)
			buffer.writestring(buff, offset + 1, value)
			return 1 + length
		end
		buffer.writeu8(buff, offset, STRING)
		return 1 + primitives.string.write(buff, offset + 1, value, refs)
	elseif kind == "boolean" then
		buffer.writeu8(buff, offset, if value then TRUE else FALSE)
		return 1
	elseif value == nil then
		buffer.writeu8(buff, offset, NIL)
		return 1
	elseif kind ~= "table" then
		const tag = get_tag(value)
		buffer.writeu8(buff, offset, tag)
		if tag == REF then
			return 1 + write_ref(buff, offset + 1, value, refs)
		end
		return 1 + TAGGED[tag - FIRST_TAG + 1].write(buff, offset + 1, value, refs)
	end

	const count, is_array = measure(value)
	buffer.writeu8(buff, offset, if is_array then ARRAY else MAP)
	local cursor = offset + 1
	cursor += varint.write(buff, cursor, count, refs)
	if is_array then
		for _, element in next, value do
			cursor += write_any(buff, cursor, element, refs)
		end
	else
		for key, element in next, value do
			cursor += write_any(buff, cursor, key, refs)
			cursor += write_any(buff, cursor, element, refs)
		end
	end
	return cursor - offset
end

const function read_any(buff: buffer, offset: number, refs: Refs, depth: number): (number, any)
	const tag = buffer.readu8(buff, offset)
	if tag >= SMALL_INTEGER then
		return 1, tag - SMALL_INTEGER
	elseif tag >= SHORT_STRING then
		const length = tag - SHORT_STRING
		return 1 + length, buffer.readstring(buff, offset + 1, length)
	elseif tag == U8 then
		return 2, buffer.readu8(buff, offset + 1)
	elseif tag == U16 then
		return 3, buffer.readu16(buff, offset + 1)
	elseif tag == F64 then
		return 9, buffer.readf64(buff, offset + 1)
	elseif tag == FALSE or tag == TRUE then
		return 1, tag == TRUE
	elseif tag == NIL then
		return 1, nil
	elseif tag == REF then
		const size, value = read_ref(buff, offset + 1, refs)
		return 1 + size, value
	elseif tag ~= ARRAY and tag ~= MAP then
		const data_type = TAGGED[tag - FIRST_TAG + 1]
		if not data_type then
			error(`[{SCOPE_NAME}]: Unknown type tag {tag}`)
		end
		const size, value = data_type.read(buff, offset + 1, refs)
		return 1 + size, value
	end

	local cursor = offset + 1
	const header, count = varint.read(buff, cursor, refs)
	cursor += header
	if depth >= MAX_DEPTH or count > buffer.len(buff) - cursor then
		error(`[{SCOPE_NAME}]: Malformed table`)
	end

	if tag == ARRAY then
		const array: { any } = table.create(count)
		for index = 1, count do
			const size, element = read_any(buff, cursor, refs, depth + 1)
			cursor += size
			array[index] = element
		end
		return cursor - offset, array
	end

	const map: { [any]: any } = {}
	for _ = 1, count do
		const key_size, key = read_any(buff, cursor, refs, depth + 1)
		cursor += key_size
		const size, element = read_any(buff, cursor, refs, depth + 1)
		cursor += size
		--- An instance used as key is nil when it does not exist on this side
		if key ~= nil then
			map[key] = element
		end
	end
	return cursor - offset, map
end

--- Constructor
return create<<any>>({
	name = "any",
	write = write_any,
	read = function(buff, offset, refs)
		return read_any(buff, offset, refs, 0)
	end,
	size = function(value)
		--- An error in the previous call can leave tables here
		if next(parents) ~= nil then
			table.clear(parents)
		end
		return size_any(value, 0)
	end,
})
