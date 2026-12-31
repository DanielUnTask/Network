--!strict
--!optimize 2
--- Requires
const create = require("./create")
const half = require("./half")

const vec2 = create<<Vector2>>({
	name = "vec2",
	write = @native function(buff, offset, value)
		buffer.writef32(buff, offset, value.X)
		buffer.writef32(buff, offset + 4, value.Y)
		return 8
	end,
	read = @native function(buff, offset)
		return 8, Vector2.new(buffer.readf32(buff, offset), buffer.readf32(buff, offset + 4))
	end,
	size = 8,
})

const vec3 = create<<Vector3>>({
	name = "vec3",
	write = @native function(buff, offset, value)
		buffer.writef32(buff, offset, value.X)
		buffer.writef32(buff, offset + 4, value.Y)
		buffer.writef32(buff, offset + 8, value.Z)
		return 12
	end,
	read = @native function(buff, offset)
		return 12, Vector3.new(buffer.readf32(buff, offset), buffer.readf32(buff, offset + 4), buffer.readf32(buff, offset + 8))
	end,
	size = 12,
})

--- Half floats, around 3 significant digits
const vec2f16 = create<<Vector2>>({
	name = "vec2f16",
	write = @native function(buff, offset, value)
		half.write(buff, offset, value.X)
		half.write(buff, offset + 2, value.Y)
		return 4
	end,
	read = @native function(buff, offset)
		return 4, Vector2.new(half.read(buff, offset), half.read(buff, offset + 2))
	end,
	size = 4,
})

const vec3f16 = create<<Vector3>>({
	name = "vec3f16",
	write = @native function(buff, offset, value)
		half.write(buff, offset, value.X)
		half.write(buff, offset + 2, value.Y)
		half.write(buff, offset + 4, value.Z)
		return 6
	end,
	read = @native function(buff, offset)
		return 6, Vector3.new(half.read(buff, offset), half.read(buff, offset + 2), half.read(buff, offset + 4))
	end,
	size = 6,
})

--- The components are always in range, the engine wraps them when the value is created
const vec2int16 = create<<Vector2int16>>({
	name = "vec2int16",
	write = @native function(buff, offset, value)
		buffer.writei16(buff, offset, value.X)
		buffer.writei16(buff, offset + 2, value.Y)
		return 4
	end,
	read = @native function(buff, offset)
		return 4, Vector2int16.new(buffer.readi16(buff, offset), buffer.readi16(buff, offset + 2))
	end,
	size = 4,
})

const vec3int16 = create<<Vector3int16>>({
	name = "vec3int16",
	write = @native function(buff, offset, value)
		buffer.writei16(buff, offset, value.X)
		buffer.writei16(buff, offset + 2, value.Y)
		buffer.writei16(buff, offset + 4, value.Z)
		return 6
	end,
	read = @native function(buff, offset)
		return 6,
			Vector3int16.new(
				buffer.readi16(buff, offset),
				buffer.readi16(buff, offset + 2),
				buffer.readi16(buff, offset + 4)
			)
	end,
	size = 6,
})

return table.freeze({
	vec2 = vec2,
	vec3 = vec3,
	vec2f16 = vec2f16,
	vec3f16 = vec3f16,
	vec2int16 = vec2int16,
	vec3int16 = vec3int16,
})
