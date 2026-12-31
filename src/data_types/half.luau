--!strict
--!optimize 2
--- Half floats (IEEE 754 binary16), around 3 significant digits up to 65504
const write_f16 = @native function(buff: buffer, offset: number, value: number)
	const sign = if value < 0 then 0x8000 else 0
	const absolute = math.abs(value)
	local bits
	if value ~= value then
		bits = 0x7E00
	elseif absolute >= 65520 then
		bits = 0x7C00
	elseif absolute < 2 ^ -14 then
		bits = math.round(absolute * 2 ^ 24)
	else
		const mantissa, exponent = math.frexp(absolute)
		bits = (exponent + 14) * 1024 + math.round((mantissa * 2 - 1) * 1024)
	end
	buffer.writeu16(buff, offset, sign + bits)
end

const read_f16 = @native function(buff: buffer, offset: number): number
	const bits = buffer.readu16(buff, offset)
	const sign = if bits >= 0x8000 then -1 else 1
	const exponent = bits // 1024 % 32
	const fraction = bits % 1024
	if exponent == 31 then
		return if fraction == 0 then sign * math.huge else 0 / 0
	elseif exponent == 0 then
		return sign * fraction * 2 ^ -24
	end
	return sign * (1 + fraction / 1024) * 2 ^ (exponent - 15)
end

return table.freeze({
	write = write_f16,
	read = read_f16,
})
