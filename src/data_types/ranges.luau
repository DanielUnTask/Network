--!strict
--!optimize 2
--- Numbers whose limits are chosen by the user

--- Requires
const t = require("../types")
const create = require("./create")
const varint = require("./varint")
const numbers = require("./numbers")
const constants = require("../constants")

--- Constants
const SCOPE_NAME = constants.SCOPE_NAME
const varint_size = varint.size :: (value: number) -> number

--- 0, -1, 1, -2, 2... become 0, 1, 2, 3, 4...
const function to_unsigned(value: number): number
	return if value < 0 then value * -2 - 1 else value * 2
end

--- Signed integer from -2^31 to 2^31 - 1 in 1 to 5 bytes, small values use less space
const zigzag = create<<number>>({
	name = "zigzag",
	write = function(buff, offset, value, refs)
		return varint.write(buff, offset, to_unsigned(value), refs)
	end,
	read = function(buff, offset, refs)
		const size, value = varint.read(buff, offset, refs)
		return size, if value % 2 == 0 then value // 2 else -(value // 2) - 1
	end,
	size = function(value)
		return varint_size(to_unsigned(value))
	end,
})

--- Smallest unsigned type that can store `amount`
const function pick_unsigned(amount: number): t.DataType<number>
	return if amount < 2 ^ 8
		then numbers.u8
		elseif amount < 2 ^ 16 then numbers.u16
		elseif amount < 2 ^ 24 then numbers.u24
		else numbers.u32
end

--- Integer between two limits, it uses as few bytes as they allow
const function integer(min: number, max: number): t.DataType<number>
	const amount = max - min
	if not (min % 1 == 0 and max % 1 == 0 and amount >= 0 and amount < 2 ^ 32) then
		error(`[{SCOPE_NAME}]: integer expects two integers, the first one must be the smallest`, 2)
	end
	const storage = pick_unsigned(amount)
	return create<<number>>({
		name = `integer({min},{max})`,
		write = function(buff, offset, value, refs)
			if not (value >= min and value <= max and value % 1 == 0) then
				error(`[{SCOPE_NAME}]: Expected an integer from {min} to {max}, got {value}`)
			end
			return storage.write(buff, offset, value - min, refs)
		end,
		read = function(buff, offset, refs)
			const size, value = storage.read(buff, offset, refs)
			if value > amount then
				error(`[{SCOPE_NAME}]: Received an integer outside of {min} to {max}`)
			end
			return size, value + min
		end,
		size = storage.size,
	})
end

--- Decimal number between two limits, rounded to the steps that fit in 1, 2 (default) or 3
--- bytes. Values outside of the limits are clamped
const function quantized(min: number, max: number, bytes: number?): t.DataType<number>
	const size = bytes or 2
	if not (min < max) or not (size == 1 or size == 2 or size == 3) then
		error(`[{SCOPE_NAME}]: quantized expects min < max and 1, 2 or 3 bytes`, 2)
	end
	const steps = 256 ^ size - 1
	const storage = pick_unsigned(steps)
	const range = max - min
	return create<<number>>({
		name = `quantized({min},{max},{size})`,
		write = function(buff, offset, value, refs)
			if value ~= value then
				error(`[{SCOPE_NAME}]: quantized cannot send NaN`)
			end
			return storage.write(buff, offset, math.round((math.clamp(value, min, max) - min) / range * steps), refs)
		end,
		read = function(buff, offset, refs)
			const used, value = storage.read(buff, offset, refs)
			return used, min + value / steps * range
		end,
		size = storage.size,
	})
end

return table.freeze({
	zigzag = zigzag,
	integer = integer,
	quantized = quantized,
})
