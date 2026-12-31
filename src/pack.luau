--!strict
--!optimize 2
--- Encodes a list of arguments with a list of data types.
--- Lists of 1 to 3 arguments have their own functions because they need no tables

--- Requires
const t = require("./types")
const any_type = require("./data_types/any")
const varint = require("./data_types/varint")
const constants = require("./constants")

--- Types
type DataType<T = unknown> = t.DataType<T>
type Refs = { [any]: any }

type Size = (...any) -> number
type Write = (buff: buffer, offset: number, refs: Refs, ...any) -> number
type Read = (buff: buffer, offset: number, stop: number, refs: Refs) -> ...any

export type Pack = {
	--- "u8,string", compared between client and server
	read signature: string,
	read unreliable: boolean,
	--- Present when the size never changes, `size` is not needed then
	read fixed_size: number?,
	read size: Size,
	read write: Write,
	read read: Read,
}

--- Constants
const SCOPE_NAME = constants.SCOPE_NAME

const varint_size = varint.size :: (value: number) -> number
const any_size = any_type.size :: (value: any) -> number

--- Functions
const function check_end(offset: number, cursor: number, stop: number)
	if cursor ~= stop then
		error(`[{SCOPE_NAME}]: Expected {stop - offset} bytes, read {cursor - offset}`)
	end
end

const function sizer(data_type: DataType<any>): (value: any) -> number
	const size = data_type.size
	if type(size) == "number" then
		return function()
			return size
		end
	end
	return size
end

const function pack_one(first: DataType<any>): (Size, Write, Read)
	const write, read = first.write, first.read
	return sizer(first) :: any, function(buff, offset, refs, value)
		return write(buff, offset, value, refs)
	end, function(buff, offset, stop, refs)
		const size, value = read(buff, offset, refs)
		check_end(offset, offset + size, stop)
		return value
	end
end

const function pack_two(first: DataType<any>, second: DataType<any>): (Size, Write, Read)
	const size_1, size_2 = sizer(first), sizer(second)
	const write_1, write_2 = first.write, second.write
	const read_1, read_2 = first.read, second.read
	return function(value_1: any, value_2: any)
		return size_1(value_1) + size_2(value_2)
	end :: any,
		function(buff, offset, refs, value_1, value_2)
			local cursor = offset + write_1(buff, offset, value_1, refs)
			cursor += write_2(buff, cursor, value_2, refs)
			return cursor - offset
		end,
		function(buff, offset, stop, refs)
			const used_1, value_1 = read_1(buff, offset, refs)
			local cursor = offset + used_1
			const used_2, value_2 = read_2(buff, cursor, refs)
			cursor += used_2
			check_end(offset, cursor, stop)
			return value_1, value_2
		end
end

const function pack_three(first: DataType<any>, second: DataType<any>, third: DataType<any>): (Size, Write, Read)
	const size_1, size_2, size_3 = sizer(first), sizer(second), sizer(third)
	const write_1, write_2, write_3 = first.write, second.write, third.write
	const read_1, read_2, read_3 = first.read, second.read, third.read
	return function(value_1: any, value_2: any, value_3: any)
		return size_1(value_1) + size_2(value_2) + size_3(value_3)
	end :: any,
		function(buff, offset, refs, value_1, value_2, value_3)
			local cursor = offset + write_1(buff, offset, value_1, refs)
			cursor += write_2(buff, cursor, value_2, refs)
			cursor += write_3(buff, cursor, value_3, refs)
			return cursor - offset
		end,
		function(buff, offset, stop, refs)
			const used_1, value_1 = read_1(buff, offset, refs)
			local cursor = offset + used_1
			const used_2, value_2 = read_2(buff, cursor, refs)
			cursor += used_2
			const used_3, value_3 = read_3(buff, cursor, refs)
			cursor += used_3
			check_end(offset, cursor, stop)
			return value_1, value_2, value_3
		end
end

--- Any amount of data types, `has_tuple` allows more values after them
const function pack_many(data_types: { DataType<any> }, has_tuple: boolean): (Size, Write, Read)
	const fixed_count = #data_types
	const sizes, writers, readers = {}, {}, {}
	for index, data_type in data_types do
		sizes[index] = sizer(data_type)
		writers[index] = data_type.write
		readers[index] = data_type.read
	end

	const function size(...: any): number
		const values = { ... }
		local total = 0
		for index, value_size in sizes do
			total += value_size(values[index])
		end
		if has_tuple then
			const count = select("#", ...)
			total += varint_size(math.max(count - fixed_count, 0))
			for index = fixed_count + 1, count do
				total += any_size(values[index])
			end
		end
		return total
	end

	const function write(buff: buffer, offset: number, refs: Refs, ...: any): number
		const values = { ... }
		local cursor = offset
		for index, write_value in writers do
			cursor += write_value(buff, cursor, values[index], refs)
		end
		if has_tuple then
			const count = select("#", ...)
			cursor += varint.write(buff, cursor, math.max(count - fixed_count, 0), refs)
			for index = fixed_count + 1, count do
				cursor += any_type.write(buff, cursor, values[index], refs)
			end
		end
		return cursor - offset
	end

	const function read(buff: buffer, offset: number, stop: number, refs: Refs): ...any
		const values: { any } = {}
		local count = fixed_count
		local cursor = offset
		for index, read_value in readers do
			const used, value = read_value(buff, cursor, refs)
			values[index] = value
			cursor += used
		end
		if has_tuple then
			const header, extra = varint.read(buff, cursor, refs)
			cursor += header
			if extra > stop - cursor then
				error(`[{SCOPE_NAME}]: Malformed tuple`)
			end
			for index = fixed_count + 1, fixed_count + extra do
				const used, value = any_type.read(buff, cursor, refs)
				values[index] = value
				cursor += used
			end
			count += extra
		end
		check_end(offset, cursor, stop)
		return unpack(values, 1, count)
	end

	return size, write, read
end

--- Constructor
return function(data_types: { DataType<any> | t.TupleType }, unreliable: boolean?): Pack
	const fixed: { DataType<any> } = {}
	const names: { string } = {}
	local has_tuple = false
	local fixed_size: number? = 0

	for index, data_type in data_types :: { any } do
		if type(data_type) ~= "table" or type(data_type.name) ~= "string" then
			error(`[{SCOPE_NAME}]: Argument #{index} is not a data type`, 3)
		elseif has_tuple then
			error(`[{SCOPE_NAME}]: Network.tuple must be the last argument`, 3)
		end
		names[index] = data_type.name
		if data_type.tuple then
			has_tuple = true
			fixed_size = nil
		else
			fixed[index] = data_type
			fixed_size = if fixed_size and type(data_type.size) == "number" then fixed_size + data_type.size else nil
		end
	end

	local size: Size, write: Write, read: Read
	if has_tuple or #fixed == 0 or #fixed > 3 then
		size, write, read = pack_many(fixed, has_tuple)
	elseif #fixed == 1 then
		size, write, read = pack_one(fixed[1])
	elseif #fixed == 2 then
		size, write, read = pack_two(fixed[1], fixed[2])
	else
		size, write, read = pack_three(fixed[1], fixed[2], fixed[3])
	end

	return table.freeze({
		signature = `{if unreliable then "unreliable " else ""}{table.concat(names, ",")}`,
		unreliable = unreliable == true,
		fixed_size = fixed_size,
		size = size,
		write = write,
		read = read,
	})
end
