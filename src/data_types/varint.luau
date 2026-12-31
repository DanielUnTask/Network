--!strict
--!optimize 2
--- Unsigned integer from 0 to 2^32 - 1 in 1 to 5 bytes, small values use less space

--- Requires
const create = require("./create")
const constants = require("../constants")

--- Constants
const MAX_VALUE = 2 ^ 32 - 1
const MAX_BYTES = 5

--- Constructor
return create<<number>>({
	name = "varint",
	write = @native function(buff, offset, value)
		local cursor = offset
		while value >= 128 do
			buffer.writeu8(buff, cursor, value % 128 + 128)
			value //= 128
			cursor += 1
		end
		buffer.writeu8(buff, cursor, value)
		return cursor - offset + 1
	end,
	read = @native function(buff, offset)
		local value, scale = 0, 1
		for index = 0, MAX_BYTES - 1 do
			const byte = buffer.readu8(buff, offset + index)
			value += byte % 128 * scale
			if byte < 128 then
				return index + 1, value
			end
			scale *= 128
		end
		error(`[{constants.SCOPE_NAME}]: Malformed varint`)
	end,
	size = @native function(value)
		if not (value >= 0 and value <= MAX_VALUE and value % 1 == 0) then
			error(`[{constants.SCOPE_NAME}]: varint expects an integer from 0 to {MAX_VALUE}, got {value}`)
		end
		return if value < 128
			then 1
			elseif value < 16384 then 2
			elseif value < 2097152 then 3
			elseif value < 268435456 then 4
			else 5
	end,
})
