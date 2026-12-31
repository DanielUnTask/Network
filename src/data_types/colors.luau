--!strict
--!optimize 2
--- Requires
const create = require("./create")
const half = require("./half")

--- 8 bits per channel, values outside 0-1 are clamped
const color3 = create<<Color3>>({
	name = "color3",
	write = @native function(buff, offset, value)
		buffer.writeu8(buff, offset, math.round(math.clamp(value.R, 0, 1) * 255))
		buffer.writeu8(buff, offset + 1, math.round(math.clamp(value.G, 0, 1) * 255))
		buffer.writeu8(buff, offset + 2, math.round(math.clamp(value.B, 0, 1) * 255))
		return 3
	end,
	read = @native function(buff, offset)
		return 3,
			Color3.fromRGB(
				buffer.readu8(buff, offset),
				buffer.readu8(buff, offset + 1),
				buffer.readu8(buff, offset + 2)
			)
	end,
	size = 3,
})

--- Half floats, it keeps values over 1
const color3f16 = create<<Color3>>({
	name = "color3f16",
	write = @native function(buff, offset, value)
		half.write(buff, offset, value.R)
		half.write(buff, offset + 2, value.G)
		half.write(buff, offset + 4, value.B)
		return 6
	end,
	read = @native function(buff, offset)
		return 6, Color3.new(half.read(buff, offset), half.read(buff, offset + 2), half.read(buff, offset + 4))
	end,
	size = 6,
})

const brickcolor = create<<BrickColor>>({
	name = "brickcolor",
	write = function(buff, offset, value)
		buffer.writeu16(buff, offset, value.Number)
		return 2
	end,
	read = function(buff, offset)
		return 2, BrickColor.new(buffer.readu16(buff, offset))
	end,
	size = 2,
})

return table.freeze({
	color3 = color3,
	color3f16 = color3f16,
	brickcolor = brickcolor,
})
