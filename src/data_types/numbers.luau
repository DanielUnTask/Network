--!strict
--!optimize 2
--- Every type has its own functions. Sharing them would hide the `buffer` calls from the
--- compiler, which makes them slower

--- Requires
const create = require("./create")
const half = require("./half")
const constants = require("../constants")

--- Constants
const CODECS = constants.CODECS

--- Integers are range checked, `buffer.write*` would silently wrap them
const function out_of_range(name: string, min: number, max: number, value: any)
	error(`[{constants.SCOPE_NAME}]: {name} expects an integer from {min} to {max}, got {value}`)
end

const u8 = create<<number>>({
	name = "u8",
	write = @native function(buff, offset, value)
		if not (value >= 0 and value <= 255 and value % 1 == 0) then
			out_of_range("u8", 0, 255, value)
		end
		buffer.writeu8(buff, offset, value)
		return 1
	end,
	read = @native function(buff, offset)
		return 1, buffer.readu8(buff, offset)
	end,
	size = CODECS.BYTE,
})

const u16 = create<<number>>({
	name = "u16",
	write = @native function(buff, offset, value)
		if not (value >= 0 and value <= 65535 and value % 1 == 0) then
			out_of_range("u16", 0, 65535, value)
		end
		buffer.writeu16(buff, offset, value)
		return 2
	end,
	read = @native function(buff, offset)
		return 2, buffer.readu16(buff, offset)
	end,
	size = CODECS.SHORT,
})

const u24 = create<<number>>({
	name = "u24",
	write = @native function(buff, offset, value)
		if not (value >= 0 and value <= 16777215 and value % 1 == 0) then
			out_of_range("u24", 0, 16777215, value)
		end
		buffer.writeu16(buff, offset, value % 65536)
		buffer.writeu8(buff, offset + 2, value // 65536)
		return 3
	end,
	read = @native function(buff, offset)
		return 3, buffer.readu16(buff, offset) + buffer.readu8(buff, offset + 2) * 65536
	end,
	size = 3,
})

const u32 = create<<number>>({
	name = "u32",
	write = @native function(buff, offset, value)
		if not (value >= 0 and value <= 4294967295 and value % 1 == 0) then
			out_of_range("u32", 0, 4294967295, value)
		end
		buffer.writeu32(buff, offset, value)
		return 4
	end,
	read = @native function(buff, offset)
		return 4, buffer.readu32(buff, offset)
	end,
	size = CODECS.INTEGER,
})

const i8 = create<<number>>({
	name = "i8",
	write = @native function(buff, offset, value)
		if not (value >= -128 and value <= 127 and value % 1 == 0) then
			out_of_range("i8", -128, 127, value)
		end
		buffer.writei8(buff, offset, value)
		return 1
	end,
	read = @native function(buff, offset)
		return 1, buffer.readi8(buff, offset)
	end,
	size = CODECS.BYTE,
})

const i16 = create<<number>>({
	name = "i16",
	write = @native function(buff, offset, value)
		if not (value >= -32768 and value <= 32767 and value % 1 == 0) then
			out_of_range("i16", -32768, 32767, value)
		end
		buffer.writei16(buff, offset, value)
		return 2
	end,
	read = @native function(buff, offset)
		return 2, buffer.readi16(buff, offset)
	end,
	size = CODECS.SHORT,
})

const i24 = create<<number>>({
	name = "i24",
	write = @native function(buff, offset, value)
		if not (value >= -8388608 and value <= 8388607 and value % 1 == 0) then
			out_of_range("i24", -8388608, 8388607, value)
		end
		buffer.writeu16(buff, offset, value % 65536)
		buffer.writei8(buff, offset + 2, value // 65536)
		return 3
	end,
	read = @native function(buff, offset)
		return 3, buffer.readu16(buff, offset) + buffer.readi8(buff, offset + 2) * 65536
	end,
	size = 3,
})

const i32 = create<<number>>({
	name = "i32",
	write = @native function(buff, offset, value)
		if not (value >= -2147483648 and value <= 2147483647 and value % 1 == 0) then
			out_of_range("i32", -2147483648, 2147483647, value)
		end
		buffer.writei32(buff, offset, value)
		return 4
	end,
	read = @native function(buff, offset)
		return 4, buffer.readi32(buff, offset)
	end,
	size = CODECS.INTEGER,
})

const f16 = create<<number>>({
	name = "f16",
	write = @native function(buff, offset, value)
		half.write(buff, offset, value)
		return 2
	end,
	read = @native function(buff, offset)
		return 2, half.read(buff, offset)
	end,
	size = CODECS.HALF_FLOAT,
})

const f32 = create<<number>>({
	name = "f32",
	write = @native function(buff, offset, value)
		buffer.writef32(buff, offset, value)
		return 4
	end,
	read = @native function(buff, offset)
		return 4, buffer.readf32(buff, offset)
	end,
	size = CODECS.FLOAT,
})

const f64 = create<<number>>({
	name = "f64",
	write = @native function(buff, offset, value)
		buffer.writef64(buff, offset, value)
		return 8
	end,
	read = @native function(buff, offset)
		return 8, buffer.readf64(buff, offset)
	end,
	size = CODECS.DOUBLE,
})

return table.freeze({
	u8 = u8,
	u16 = u16,
	u24 = u24,
	u32 = u32,
	i8 = i8,
	i16 = i16,
	i24 = i24,
	i32 = i32,
	f16 = f16,
	f32 = f32,
	f64 = f64,
})
