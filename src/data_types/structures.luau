--!strict
--- Roblox types made of other types. They are described by their parts instead of having
--- their own functions

--- Requires
const t = require("../types")
const create = require("./create")
const numbers = require("./numbers")
const primitives = require("./primitives")
const vectors = require("./vectors")
const enums = require("./enums")

--- Types
type DataType<T = unknown> = t.DataType<T>

--- Constants
const f32 = numbers.f32

--- `split` returns the parts of a value and `join` creates it again
const function compose<T>(
	name: string,
	parts: { DataType<any> },
	split: (value: T) -> ...any,
	join: (...any) -> T
): DataType<T>
	local fixed_size: number? = 0
	for _, part in parts do
		const size = part.size
		fixed_size = if fixed_size and type(size) == "number" then fixed_size + size else nil
	end

	return create<<T>>({
		name = name,
		write = function(buff, offset, value, refs)
			const values = { split(value) }
			local cursor = offset
			for index, part in parts do
				cursor += part.write(buff, cursor, values[index], refs)
			end
			return cursor - offset
		end,
		read = function(buff, offset, refs)
			const values = {}
			local cursor = offset
			for index, part in parts do
				const size, value = part.read(buff, cursor, refs)
				values[index] = value
				cursor += size
			end
			return cursor - offset, join(unpack(values, 1, #parts))
		end,
		size = fixed_size or function(value: T): number
			const values = { split(value) }
			local total = 0
			for index, part in parts do
				const size = part.size
				total += if type(size) == "number" then size else size(values[index])
			end
			return total
		end,
	})
end

--- Interface

const udim = compose<<UDim>>("udim", { f32, numbers.i32 }, function(value)
	return value.Scale, value.Offset
end, UDim.new)

const udim2 = compose<<UDim2>>("udim2", { f32, numbers.i32, f32, numbers.i32 }, function(value)
	return value.X.Scale, value.X.Offset, value.Y.Scale, value.Y.Offset
end, UDim2.new)

const rect = compose<<Rect>>("rect", { vectors.vec2, vectors.vec2 }, function(value)
	return value.Min, value.Max
end, Rect.new)

const font = compose<<Font>>(
	"font",
	{ primitives.string, enums(Enum.FontWeight), enums(Enum.FontStyle) },
	function(value)
		return value.Family, value.Weight, value.Style
	end,
	Font.new
)

--- World

const ray = compose<<Ray>>("ray", { vectors.vec3, vectors.vec3 }, function(value)
	return value.Origin, value.Direction
end, Ray.new)

const region3 = compose<<Region3>>("region3", { vectors.vec3, vectors.vec3 }, function(value)
	const center, half_size = value.CFrame.Position, value.Size / 2
	return center - half_size, center + half_size
end, Region3.new)

const region3int16 = compose<<Region3int16>>(
	"region3int16",
	{ vectors.vec3int16, vectors.vec3int16 },
	function(value)
		return value.Min, value.Max
	end,
	Region3int16.new
)

const pathwaypoint = compose<<PathWaypoint>>(
	"pathwaypoint",
	{ vectors.vec3, enums(Enum.PathWaypointAction), primitives.string },
	function(value)
		return value.Position, value.Action, value.Label
	end,
	PathWaypoint.new
)

const physicalproperties = compose<<PhysicalProperties>>(
	"physicalproperties",
	{ f32, f32, f32, f32, f32, f32 },
	function(value)
		return value.Density,
			value.Friction,
			value.Elasticity,
			value.FrictionWeight,
			value.ElasticityWeight,
			value.AcousticAbsorption
	end,
	PhysicalProperties.new
)

--- Other

const numberrange = compose<<NumberRange>>("numberrange", { f32, f32 }, function(value)
	return value.Min, value.Max
end, NumberRange.new)

const datetime = compose<<DateTime>>("datetime", { numbers.f64 }, function(value)
	return value.UnixTimestampMillis
end, DateTime.fromUnixTimestampMillis)

const tweeninfo = compose<<TweenInfo>>(
	"tweeninfo",
	{ f32, enums(Enum.EasingStyle), enums(Enum.EasingDirection), numbers.i32, primitives.bool, f32 },
	function(value)
		return value.Time,
			value.EasingStyle,
			value.EasingDirection,
			value.RepeatCount,
			value.Reverses,
			value.DelayTime
	end,
	TweenInfo.new
)

--- One bit per side
const SIDES = { "Right", "Top", "Back", "Left", "Bottom", "Front" }

const faces = compose<<Faces>>("faces", { numbers.u8 }, function(value)
	local bits = 0
	for index, side in SIDES do
		if (value :: any)[side] then
			bits += 2 ^ (index - 1)
		end
	end
	return bits
end, function(bits)
	const sides: { any } = {}
	for index, side in SIDES do
		if bit32.btest(bits, 2 ^ (index - 1)) then
			table.insert(sides, (Enum.NormalId :: any)[side])
		end
	end
	return Faces.new(unpack(sides))
end)

const axes = compose<<Axes>>("axes", { numbers.u8 }, function(value)
	return (if value.X then 1 else 0) + (if value.Y then 2 else 0) + (if value.Z then 4 else 0)
end, function(bits)
	const list: { any } = {}
	if bit32.btest(bits, 1) then
		table.insert(list, Enum.Axis.X)
	end
	if bit32.btest(bits, 2) then
		table.insert(list, Enum.Axis.Y)
	end
	if bit32.btest(bits, 4) then
		table.insert(list, Enum.Axis.Z)
	end
	return Axes.new(unpack(list))
end)

return table.freeze({
	udim = udim,
	udim2 = udim2,
	rect = rect,
	font = font,
	ray = ray,
	region3 = region3,
	region3int16 = region3int16,
	pathwaypoint = pathwaypoint,
	physicalproperties = physicalproperties,
	numberrange = numberrange,
	datetime = datetime,
	tweeninfo = tweeninfo,
	faces = faces,
	axes = axes,
})
