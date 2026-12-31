--!strict
--- Data types, queue and reader without using the network
const ReplicatedStorage = game:GetService("ReplicatedStorage")
const Network = require(ReplicatedStorage.Packages.Network) :: any
const create_pack = require(ReplicatedStorage.Packages.Network.pack)
const outbox = require(ReplicatedStorage.Packages.Network.transport.outbox)
const queue = require(ReplicatedStorage.Packages.Network.transport.queue)
const reader = require(ReplicatedStorage.Packages.Network.transport.reader)
const expect = require(ReplicatedStorage.Shared.expect)

const function round_trip(data_type: any, value: any, epsilon: number?)
	const data_size: any = data_type.size
	const size: number = if type(data_size) == "number" then data_size else (data_size :: any)(value)
	const data, refs = buffer.create(size + 3), {}
	const written = data_type.write(data, 3, value, refs)
	assert(written == size, `{data_type.name} wrote {written} of {size} bytes`)
	const read, result = data_type.read(data, 3, refs)
	assert(read == size, `{data_type.name} read {read} of {size} bytes`)
	assert(expect.same(result, value, epsilon), `{data_type.name} changed {tostring(value)} into {tostring(result)}`)
end

const function ignore() end

return {
	numbers = function()
		for name, values in
			{
				u8 = { 0, 255 },
				u16 = { 0, 65535 },
				u32 = { 0, 2 ^ 32 - 1 },
				i8 = { -128, 127 },
				i16 = { -32768, 32767 },
				u24 = { 0, 65536, 2 ^ 24 - 1 },
				i24 = { -2 ^ 23, -65537, -1, 0, 2 ^ 23 - 1 },
				zigzag = { 0, -1, 1, -64, 63, 64, -2 ^ 31, 2 ^ 31 - 1 },
				i32 = { -2 ^ 31, 2 ^ 31 - 1 },
				varint = { 0, 127, 128, 16383, 16384, 2097151, 2097152, 268435455, 268435456, 2 ^ 32 - 1 },
				f16 = { 0, 1, -1.5, 65504, 2 ^ -24, 2 ^ -14, math.huge, -math.huge },
				f32 = { 0.5, -math.huge },
				f64 = { math.pi, 2 ^ 53 },
			} :: { [string]: { number } }
		do
			for _, value in values do
				round_trip(Network[name], value)
			end
		end
		round_trip(Network.f16, 3.14159, 0.001)
		const nan_buffer = buffer.create(2)
		Network.f16.write(nan_buffer, 0, 0 / 0, {})
		const _, nan = Network.f16.read(nan_buffer, 0, {})
		assert(nan ~= nan, "f16 lost NaN")
	end,

	number_ranges = function()
		for name, value in { u8 = 256, u16 = -1, i8 = 128, u32 = 0.5 } :: { [string]: number } do
			expect.fails(function()
				round_trip(Network[name], value)
			end, "expects an integer")
		end
		expect.fails(function()
			round_trip(Network.varint, 2 ^ 32)
		end, "expects an integer")
	end,

	primitives = function()
		round_trip(Network.nothing, nil)
		round_trip(Network.string, string.rep("a", 127))
		round_trip(Network.string, string.rep("a", 128))
		round_trip(Network.bool, true)
		round_trip(Network.bool, false)
		round_trip(Network.string, "")
		round_trip(Network.string, string.rep("ñ", 500))
		round_trip(Network.buffer, buffer.fromstring("hello"))
	end,

	roblox = function()
		round_trip(Network.vec2, Vector2.new(1, -2))
		round_trip(Network.vec3, Vector3.new(1, -2, 3.5))
		round_trip(Network.color3, Color3.fromRGB(1, 128, 255))
		round_trip(Network.cframe, CFrame.new(1, 2, 3))
		round_trip(Network.cframe, CFrame.new(1, 2, 3) * CFrame.Angles(1, 2, 3), 0.0001)
		round_trip(Network.cframe, CFrame.Angles(0, math.pi, 0), 0.0001)
		round_trip(Network.instance, workspace)
		round_trip(Network.instance, nil)
	end,

	limited_numbers = function()
		for _, value in { -10, 0, 245 } do
			round_trip(Network.integer(-10, 245), value)
		end
		assert(Network.integer(-10, 245).size == 1 and Network.integer(0, 256).size == 2, "wrong size")
		round_trip(Network.integer(1000000, 1000000 + 2 ^ 20), 1000001)
		expect.fails(function()
			round_trip(Network.integer(1, 5), 6)
		end, "Expected an integer")
		round_trip(Network.quantized(-1, 1), 0.333, 0.0001)
		round_trip(Network.quantized(-1, 1, 1), 1)
		round_trip(Network.quantized(0, 100, 3), 12.34567, 0.00001)
	end,

	compact_vectors = function()
		round_trip(Network.vec2f16, Vector2.new(1.5, -1000))
		round_trip(Network.vec3f16, Vector3.new(1.5, -1000, 0.25))
		round_trip(Network.color3f16, Color3.new(0.25, 0.5, 0.75))
		round_trip(Network.brickcolor, BrickColor.new("Bright red"))
	end,

	compact_cframe = function()
		const random = Random.new(3)
		const data = buffer.create(18)
		for index = 1, 500 do
			--- The first ones are 0, 90, 180 and 270 degrees
			const axis = if index <= 4 then Vector3.yAxis else random:NextUnitVector()
			const angle = if index <= 4 then math.pi * (index - 1) / 2 else random:NextNumber(-math.pi, math.pi)
			const value = CFrame.fromAxisAngle(axis, angle) + axis * 1000
			Network.cframecompact.write(data, 0, value, {})
			const _, result = Network.cframecompact.read(data, 0, {})
			assert(result.Position == value.Position, "wrong position")
			const _, difference = value.Rotation:ToObjectSpace(result.Rotation):ToAxisAngle()
			assert(math.deg(math.abs(difference)) < 0.05, `rotation error of {math.deg(difference)} degrees`)
		end
	end,

	structures = function()
		round_trip(Network.enum(Enum.KeyCode), Enum.KeyCode.E)
		round_trip(Network.enum(Enum.Material), Enum.Material.Neon)
		expect.fails(function()
			round_trip(Network.enum(Enum.KeyCode), Enum.Material.Neon)
		end, "expected")
		round_trip(Network.udim, UDim.new(0.5, -20))
		round_trip(Network.udim2, UDim2.new(0.5, -20, 1, 7))
		round_trip(Network.rect, Rect.new(1, 2, 3, 4))
		round_trip(
			Network.font,
			Font.new("rbxasset://fonts/families/Arial.json", Enum.FontWeight.Bold, Enum.FontStyle.Italic)
		)
		round_trip(Network.ray, Ray.new(Vector3.one, Vector3.yAxis))
		round_trip(Network.region3, Region3.new(Vector3.zero, Vector3.new(4, 8, 12)))
		round_trip(Network.region3int16, Region3int16.new(Vector3int16.new(-1, 0, 1), Vector3int16.new(5, 6, 7)))
		-- selene: allow(incorrect_standard_library_use)
		round_trip(Network.physicalproperties, PhysicalProperties.new(1, 0.5, 0.25, 2, 3, 0.75))
		round_trip(Network.numberrange, NumberRange.new(-1, 5))
		round_trip(Network.datetime, DateTime.fromUnixTimestampMillis(1700000000123))
		round_trip(
			Network.tweeninfo,
			TweenInfo.new(2, Enum.EasingStyle.Bounce, Enum.EasingDirection.InOut, -1, true, 0.5)
		)
		round_trip(Network.faces, Faces.new(Enum.NormalId.Top, Enum.NormalId.Front))
		round_trip(Network.axes, Axes.new(Enum.Axis.X, Enum.Axis.Z))
	end,

	pathwaypoint = function()
		const data_type = Network.pathwaypoint
		const waypoint = PathWaypoint.new(Vector3.one, Enum.PathWaypointAction.Jump, "door")
		const data = buffer.create(data_type.size(waypoint))
		data_type.write(data, 0, waypoint, {})
		const _, result = data_type.read(data, 0, {})
		assert(result.Position == waypoint.Position, "wrong position")
		assert(result.Action == waypoint.Action and result.Label == "door", "wrong action or label")
	end,

	instanceof = function()
		round_trip(Network.instanceof("Workspace"), workspace)
		round_trip(Network.instanceof("BasePart"), nil)
		expect.fails(function()
			round_trip(Network.instanceof("Player"), workspace)
		end, "Player expected")
		const data = buffer.create(2)
		buffer.writeu16(data, 0, 1)
		const _, value = Network.instanceof("Player").read(data, 0, { workspace })
		assert(value == nil, "another class was accepted")
	end,

	packed_booleans = function()
		for _, count in { 0, 1, 7, 8, 9, 100 } do
			const list = {}
			for index = 1, count do
				list[index] = index % 3 == 0
			end
			round_trip(Network.array(Network.bool), list)
		end
		const fields: any, value: any = {}, {}
		for index = 1, 11 do
			fields[`flag{index}`] = Network.bool
			value[`flag{index}`] = index % 2 == 0
		end
		fields.name, value.name = Network.string, "a"
		round_trip(Network.struct(fields), value)
		assert(Network.struct(fields).size(value) == 4, "booleans are not packed")
		round_trip(Network.struct { only = Network.bool, id = Network.u8 }, { only = true, id = 1 })
	end,

	set_literal_variant = function()
		round_trip(Network.set(Network.string), { a = true, b = true })
		const colors = Network.literal("red", "green", 5)
		round_trip(colors, "green")
		round_trip(colors, 5)
		expect.fails(function()
			round_trip(colors, "blue")
		end, "Expected one of")
		const action = Network.variant {
			Damage = Network.u8,
			Heal = Network.struct { amount = Network.u8, crit = Network.bool },
			Leave = Network.nothing,
		}
		round_trip(action, { kind = "Damage", value = 5 })
		round_trip(action, { kind = "Heal", value = { amount = 1, crit = true } })
		round_trip(action, { kind = "Leave" })
		expect.fails(function()
			round_trip(action, { kind = "Nope" })
		end, "Expected one of")
	end,

	int16_vectors = function()
		for _, name in { "vec2int16", "any" } do
			round_trip(Network[name], Vector2int16.new(-32768, 32767))
		end
		for _, name in { "vec3int16", "any" } do
			round_trip(Network[name], Vector3int16.new(-32768, 0, 32767))
		end
	end,

	sequences = function()
		const numbers = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1.5, 0.25),
			NumberSequenceKeypoint.new(0.3, -2),
			NumberSequenceKeypoint.new(1, 0),
		})
		round_trip(Network.numbersequence, numbers)
		round_trip(Network.any, numbers)
		const colors = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 0, 10)),
			ColorSequenceKeypoint.new(0.7, Color3.fromRGB(1, 2, 3)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(0, 255, 0)),
		})
		round_trip(Network.colorsequence, colors)
		--- Inside `any` it is not rounded to 8 bits
		round_trip(Network.any, ColorSequence.new(Color3.new(0.123, 0.5, 0.9)))
	end,

	containers = function()
		round_trip(Network.optional(Network.string), nil)
		round_trip(Network.optional(Network.string), "a")
		round_trip(Network.array(Network.u8), {})
		round_trip(Network.array(Network.string), { "a", "", "ccc" })
		round_trip(Network.map(Network.string, Network.u16), { a = 1, b = 2 })
		round_trip(Network.struct { a = Network.u8, b = Network.vec3 }, { a = 1, b = Vector3.one })
		round_trip(
			Network.struct { list = Network.array(Network.struct { id = Network.string }), title = Network.optional(Network.u8) },
			{ list = { { id = "x" }, { id = "y" } } }
		)
		assert(Network.struct({ a = Network.u8, b = Network.vec3 }).size == 13, "fixed structs have a fixed size")
	end,

	any = function()
		for _, value in { 0, 127, 128, 255, 256, 65535, 65536, 2 ^ 32, -1, -32768, -32769, -2 ^ 31, 0.5, math.huge, -math.huge } do
			round_trip(Network.any, value)
		end
		round_trip(Network.any, nil)
		round_trip(Network.any, false)
		round_trip(Network.any, Enum.KeyCode.E)
		for _, value in
			{
				string.rep("a", 63),
				string.rep("a", 64),
				string.rep("a", 300),
				Vector2.one,
				UDim2.fromOffset(1, 2),
				UDim.new(1, 2),
				NumberRange.new(1, 2),
				CFrame.new(1, 2, 3),
				buffer.fromstring("abc"),
				Color3.new(0.1, 0.2, 0.3),
			} :: { any }
		do
			round_trip(Network.any, value)
		end
		round_trip(Network.any, { 1, "a", { true, Vector3.one } })
		round_trip(Network.any, { a = 1, [5] = "b", nested = { list = { 1, 2, 3 } } })
		round_trip(Network.any, { 1, nil, 3 } :: any)
		-- selene: allow(mixed_table)
		round_trip(Network.any, { 1, nil, 3, x = 1 } :: any)
		const cyclic: any = {}
		cyclic.self = cyclic
		expect.fails(function()
			round_trip(Network.any, cyclic)
		end, "contains itself")
		expect.fails(function()
			round_trip(Network.any, print)
		end, "Cannot send")
	end,

	refine = function()
		const even = Network.refine(Network.u8)(function(value: number)
			return value % 2 == 0, "not even"
		end)
		round_trip(even, 4)
		assert(even.name == Network.u8.name, "only one side needs to refine")
		const yes = Network.refine(Network.bool)(function(value: boolean)
			return value
		end)
		round_trip(Network.array(yes), { true, true })
		assert(yes.name ~= Network.bool.name, "it is not packed like bool, both sides must notice")
		expect.fails(function()
			round_trip(even, 5)
		end, "not even")
	end,

	pack_keeps_trailing_nil = function()
		const pack = create_pack({ Network.u8, Network.tuple })
		const data = buffer.create(pack.size(7, "a", nil, nil))
		const size = pack.write(data, 0, {}, 7, "a", nil, nil)
		assert(size == buffer.len(data), "wrong size")
		const values = table.pack(pack.read(data, 0, size, {}))
		assert(values.n == 4 and values[1] == 7 and values[2] == "a", "wrong values")
		expect.fails(function()
			create_pack({ Network.tuple, Network.u8 })
		end, "must be the last")
	end,

	queue_recovers_from_errors = function()
		const list = queue.new()
		const pack = create_pack({ Network.instance, Network.u8 })
		assert(queue.push(list, 1, pack, nil, 1) == true, "a message without refs can be copied")
		const offset = list.Offset
		expect.fails(function()
			queue.push(list, 1, pack, workspace, 999)
		end, "expects an integer")
		assert(list.Offset == offset and list.RefCount == 0, "a failed message left something behind")
		assert(queue.push(list, 2, pack, workspace, 2) == false, "a message with refs cannot be copied")

		const copy = queue.new()
		queue.append(copy, list.Data, 0, offset)
		const received = {}
		const data, refs = queue.take(list)
		reader(data, refs, "test", function(id, bytes, start, stop, message_refs)
			received[id] = table.pack(pack.read(bytes, start, stop, message_refs))
		end)
		assert(received[1][2] == 1 and received[2][1] == workspace and received[2][2] == 2, "wrong values")
		const copied = queue.take(copy)
		assert(copied and buffer.len(copied) == offset, "wrong copy")
	end,

	queue_grows = function()
		const list = queue.new()
		const pack = create_pack({ Network.string })
		for index = 1, 50 do
			queue.push(list, index, pack, string.rep("x", index * 20))
		end
		local count = 0
		const data = queue.take(list)
		reader(data, nil, "test", function(id, bytes, start, stop)
			count += 1
			assert(#pack.read(bytes, start, stop, {}) == id * 20, "wrong length")
		end)
		assert(count == 50, "lost messages")
	end,

	unreliable_packets = function()
		const box = outbox.new()
		const pack = create_pack({ Network.string }, true)
		for _ = 1, 10 do
			outbox.push(box, 1, pack, string.rep("x", 300))
		end
		local packets = 0
		outbox.flush(box, function(unreliable, data)
			assert(unreliable and buffer.len(data) <= 900, "packet too big")
			packets += 1
		end)
		assert(packets == 5, `{packets} packets`)
		assert(#box.Unreliable == 1, "old packets were kept")
	end,

	--- Random and truncated buffers must never throw or hang
	malicious_buffers = function()
		const random = Random.new(1)
		const packs = {
			create_pack({ Network.tuple }),
			create_pack({ Network.array(Network.struct { a = Network.string }) }),
			create_pack({ Network.map(Network.u8, Network.any), Network.instance }),
			create_pack({ Network.buffer, Network.varint }),
			create_pack({ Network.numbersequence, Network.colorsequence }),
			create_pack({ Network.array(Network.bool), Network.set(Network.u8) }),
			create_pack({ Network.variant { A = Network.any, B = Network.font }, Network.literal("a", "b") }),
			create_pack({ Network.cframecompact, Network.tweeninfo, Network.numberrange, Network.enum(Enum.Font) }),
		}
		const start = os.clock()
		for _ = 1, 3000 do
			const size = random:NextInteger(0, 60)
			const data = buffer.create(size)
			for offset = 0, size - 1 do
				buffer.writeu8(data, offset, random:NextInteger(0, if random:NextNumber() < 0.5 then 12 else 255))
			end
			for _, pack in packs do
				pcall(pack.read, data, 0, size, {})
			end
		end
		assert(os.clock() - start < 5, "too slow")
		reader("text", nil, "test", ignore)
		reader(nil, 5, "test", ignore)
	end,
} :: { [string]: () -> () }
