--!strict
--- Definitions used by the tests on both sides
const Network = require(game:GetService("ReplicatedStorage").Packages.Network)

return {
	Any = Network.ref(Network.tuple),
	Static = Network.ref(Network.u8, Network.string, Network.vec3),
	Empty = Network.ref(),
	Position = Network.unreliable(Network.u16, Network.vec3),
	Blob = Network.unreliable(Network.string),
	Profile = Network.ref(Network.struct {
		coins = Network.u32,
		tags = Network.array(Network.string),
		title = Network.optional(Network.string),
		stats = Network.map(Network.string, Network.f32),
	}),
	Instances = Network.ref(Network.instance, Network.instance, Network.instance),
	Refined = Network.ref(Network.u8),
	Report = Network.ref(Network.string, Network.bool, Network.string),
	Done = Network.ref(),
	Filtered = Network.ref(Network.u8, Network.string),
	Mark = Network.ref(Network.u8),
	ReadMark = Network.request(Network.ref(), Network.ref(Network.u8)),
	Broken = Network.ref(Network.u8),
	Double = Network.request(Network.ref(Network.i32), Network.ref(Network.i32, Network.string)),
	Fail = Network.request(Network.ref(), Network.ref(Network.bool)),
	Echo = Network.request(Network.ref(Network.tuple), Network.ref(Network.tuple)),
}
