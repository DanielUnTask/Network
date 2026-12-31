--!strict
--!optimize 2
--- Requires
const create = require("./create")

const write_vec3 = @native function(buff: buffer, offset: number, value: Vector3)
	buffer.writef32(buff, offset, value.X)
	buffer.writef32(buff, offset + 4, value.Y)
	buffer.writef32(buff, offset + 8, value.Z)
end

const read_vec3 = @native function(buff: buffer, offset: number): Vector3
	return Vector3.new(
		buffer.readf32(buff, offset),
		buffer.readf32(buff, offset + 4),
		buffer.readf32(buff, offset + 8)
	)
end

--- Position followed by the rotation axis scaled by its angle
const cframe = create<<CFrame>>({
	name = "cframe",
	write = @native function(buff, offset, value)
		const axis, angle = value:ToAxisAngle()
		write_vec3(buff, offset, value.Position)
		write_vec3(buff, offset + 12, axis * angle)
		return 24
	end,
	read = @native function(buff, offset)
		const position = read_vec3(buff, offset)
		const rotation = read_vec3(buff, offset + 12)
		const angle = rotation.Magnitude
		if angle == 0 then
			return 24, CFrame.new(position)
		end
		return 24, CFrame.fromAxisAngle(rotation / angle, angle) + position
	end,
	size = 24,
})

--- Largest value that the three smallest components of a quaternion can have
const LIMIT = math.sqrt(0.5)
const STEPS = 2 ^ 15 - 1

const quantize = @native function(value: number): number
	return math.round((math.clamp(value, -LIMIT, LIMIT) + LIMIT) / (LIMIT * 2) * STEPS)
end

const restore = @native function(bits: number): number
	return bits % 32768 / STEPS * LIMIT * 2 - LIMIT
end

--- Exact position, but the rotation uses 6 bytes with an error under 0.05 degrees.
--- The largest component of the quaternion is not sent, the other three use 15 bits and the
--- two bits left say which one is missing
const cframecompact = create<<CFrame>>({
	name = "cframecompact",
	write = @native function(buff, offset, value)
		const axis, angle = value:ToAxisAngle()
		const scale = math.sin(angle / 2)
		const x, y, z, w = axis.X * scale, axis.Y * scale, axis.Z * scale, math.cos(angle / 2)
		const ax, ay, az, aw = math.abs(x), math.abs(y), math.abs(z), math.abs(w)

		local missing, a, b, c, largest
		if aw >= ax and aw >= ay and aw >= az then
			missing, a, b, c, largest = 0, x, y, z, w
		elseif ax >= ay and ax >= az then
			missing, a, b, c, largest = 1, y, z, w, x
		elseif ay >= az then
			missing, a, b, c, largest = 2, x, z, w, y
		else
			missing, a, b, c, largest = 3, x, y, w, z
		end
		--- A quaternion and its opposite are the same rotation, so the missing one is positive
		const sign = if largest < 0 then -1 else 1

		write_vec3(buff, offset, value.Position)
		buffer.writeu16(buff, offset + 12, quantize(a * sign) + missing % 2 * 32768)
		buffer.writeu16(buff, offset + 14, quantize(b * sign) + missing // 2 * 32768)
		buffer.writeu16(buff, offset + 16, quantize(c * sign))
		return 18
	end,
	read = @native function(buff, offset)
		const position = read_vec3(buff, offset)
		const first, second = buffer.readu16(buff, offset + 12), buffer.readu16(buff, offset + 14)
		const missing = first // 32768 + second // 32768 * 2
		const a, b, c = restore(first), restore(second), restore(buffer.readu16(buff, offset + 16))
		const largest = math.sqrt(math.max(0, 1 - a * a - b * b - c * c))

		local x, y, z, w
		if missing == 0 then
			x, y, z, w = a, b, c, largest
		elseif missing == 1 then
			x, y, z, w = largest, a, b, c
		elseif missing == 2 then
			x, y, z, w = a, largest, b, c
		else
			x, y, z, w = a, b, largest, c
		end
		return 18, CFrame.new(position.X, position.Y, position.Z, x, y, z, w)
	end,
	size = 18,
})

return table.freeze({
	cframe = cframe,
	cframecompact = cframecompact,
})
