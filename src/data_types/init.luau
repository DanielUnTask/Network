--!strict
--- Requires
const t = require("./types")
const create = require("@self/create")
const refine = require("@self/refine")
const varint = require("@self/varint")
const numbers = require("@self/numbers")
const ranges = require("@self/ranges")
const primitives = require("@self/primitives")
const containers = require("@self/containers")
const vectors = require("@self/vectors")
const cframes = require("@self/cframes")
const colors = require("@self/colors")
const sequences = require("@self/sequences")
const instances = require("@self/instances")
const structures = require("@self/structures")
const enums = require("@self/enums")
const any_type = require("@self/any")

--- Marker for "any amount of any value", `pack` expands it
const tuple: t.TupleType = table.freeze({ tuple = true :: true, name = "..." })

return table.freeze({
	--- Custom data types
	create = create,
	refine = refine,

	--- Numbers
	u8 = numbers.u8,
	u16 = numbers.u16,
	u24 = numbers.u24,
	u32 = numbers.u32,
	i8 = numbers.i8,
	i16 = numbers.i16,
	i24 = numbers.i24,
	i32 = numbers.i32,
	f16 = numbers.f16,
	f32 = numbers.f32,
	f64 = numbers.f64,

	--- Numbers with limits
	zigzag = ranges.zigzag,
	integer = ranges.integer,
	quantized = ranges.quantized,
	varint = varint,

	--- Primitives
	nothing = primitives.nothing,
	bool = primitives.bool,
	string = primitives.string,
	buffer = primitives.buffer,

	--- Containers
	optional = containers.optional,
	array = containers.array,
	map = containers.map,
	set = containers.set,
	struct = containers.struct,
	literal = containers.literal,
	variant = containers.variant,

	--- Vectors
	vec2 = vectors.vec2,
	vec3 = vectors.vec3,
	vec2f16 = vectors.vec2f16,
	vec3f16 = vectors.vec3f16,
	vec2int16 = vectors.vec2int16,
	vec3int16 = vectors.vec3int16,

	--- CFrames
	cframe = cframes.cframe,
	cframecompact = cframes.cframecompact,

	--- Colors
	color3 = colors.color3,
	color3f16 = colors.color3f16,
	brickcolor = colors.brickcolor,

	--- Sequences
	numbersequence = sequences.numbersequence,
	colorsequence = sequences.colorsequence,

	--- Instances
	instance = instances.instance,
	instanceof = instances.instanceof,

	--- Other Roblox types
	udim = structures.udim,
	udim2 = structures.udim2,
	rect = structures.rect,
	font = structures.font,
	ray = structures.ray,
	region3 = structures.region3,
	region3int16 = structures.region3int16,
	pathwaypoint = structures.pathwaypoint,
	physicalproperties = structures.physicalproperties,
	numberrange = structures.numberrange,
	datetime = structures.datetime,
	tweeninfo = structures.tweeninfo,
	faces = structures.faces,
	axes = structures.axes,
	enum = enums,

	--- Dynamic
	any = any_type,
	tuple = tuple,
})
