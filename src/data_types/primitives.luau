--!strict
--!optimize 2
--- Requires
const create = require("./create")
const varint = require("./varint")
const constants = require("../constants")

--- Constants
const CODECS = constants.CODECS

const varint_size = varint.size :: (value: number) -> number

const bool = create<<boolean>>({
	name = "bool",
	write = @native function(buff, offset, value)
		buffer.writeu8(buff, offset, if value then 1 else 0)
		return CODECS.BYTE
	end,
	read = @native function(buff, offset)
		return CODECS.BYTE, buffer.readu8(buff, offset) ~= 0
	end,
	size = CODECS.BYTE,
})

const str = create<<string>>({
	name = "string",
	write = @native function(buff, offset, value)
		const length = #value
		if length < 128 then
			buffer.writeu8(buff, offset, length)
			buffer.writestring(buff, offset + 1, value)
			return length + 1
		end
		const header = varint.write(buff, offset, length, nil :: any)
		buffer.writestring(buff, offset + header, value)
		return header + length
	end,
	read = @native function(buff, offset)
		const short_length = buffer.readu8(buff, offset)
		if short_length < 128 then
			return short_length + 1, buffer.readstring(buff, offset + 1, short_length)
		end
		const header, length = varint.read(buff, offset, nil :: any)
		return header + length, buffer.readstring(buff, offset + header, length)
	end,
	size = @native function(value)
		if type(value) ~= "string" then
			error(`[{constants.SCOPE_NAME}]: string expected, got {typeof(value)}`)
		end
		const length = #value
		return if length < 128 then length + 1 else varint_size(length) + length
	end,
})

const buff_type = create<<buffer>>({
	name = "buffer",
	write = @native function(buff, offset, value)
		const length = buffer.len(value)
		const header = varint.write(buff, offset, length, nil :: any)
		buffer.copy(buff, offset + header, value)
		return header + length
	end,
	read = @native function(buff, offset)
		const header, length = varint.read(buff, offset, nil :: any)
		if length > buffer.len(buff) - offset - header then
			error(`[{constants.SCOPE_NAME}]: Malformed buffer length`)
		end
		const value = buffer.create(length)
		buffer.copy(value, 0, buff, offset + header, length)
		return header + length, value
	end,
	size = @native function(value)
		const length = buffer.len(value)
		return varint_size(length) + length
	end,
})

--- Always nil, it uses no bytes
const nothing = create<<nil>>({
	name = "nothing",
	write = function()
		return 0
	end,
	read = function()
		return 0, nil
	end,
	size = 0,
})

return table.freeze({
	nothing = nothing,
	bool = bool,
	string = str,
	buffer = buff_type,
})
