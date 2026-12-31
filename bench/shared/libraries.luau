--!strict
--- The same schemas in the three libraries

--- Services
const ReplicatedStorage = game:GetService("ReplicatedStorage")
const RunService = game:GetService("RunService")

--- Types
type Fire = { [string]: (player: Player, value: any) -> () }

export type Library = {
	name: string,
	--- Server only
	fire: Fire,
	--- Client only
	connect: (scenario: string, callback: (value: any) -> ()) -> (),
}

const IS_SERVER = RunService:IsServer()

const function create_network(): Library
	const Network = require(ReplicatedStorage.Packages.Network) :: any
	const definitions = {
		Small = Network.ref(Network.struct { id = Network.u8, name = Network.string, position = Network.vec3 }),
		Text = Network.ref(Network.string),
		Booleans = Network.ref(Network.array(Network.bool)),
		Entities = Network.ref(Network.array(Network.struct {
			id = Network.u16,
			health = Network.u8,
			position = Network.vec3,
		})),
		Untyped = Network.ref(Network.tuple),
	}
	const remotes = if IS_SERVER then Network.create(definitions) else Network.client(definitions)
	const fire: Fire = {}
	for name, remote in remotes do
		fire[name] = function(player, value)
			remote:FireClient(player, value)
		end
	end
	return {
		name = "Network",
		fire = fire,
		connect = function(scenario, callback)
			remotes[scenario]:Connect(callback)
		end,
	}
end

const function create_warp(): Library
	const Warp = require(ReplicatedStorage.BenchPackages.Warp) :: any
	const side = if IS_SERVER then Warp.Server() else Warp.Client()
	const Schema = Warp.Buffer.Schema
	const schemas = {
		Small = Schema.struct { id = Schema.u8, name = Schema.string, position = Schema.vector3f32 },
		Text = Schema.string,
		Booleans = Schema.array(Schema.boolean),
		Entities = Schema.array(Schema.struct {
			id = Schema.u16,
			health = Schema.u8,
			position = Schema.vector3f32,
		}),
	}
	if IS_SERVER then
		side.reg_namespaces({ "Small", "Text", "Booleans", "Entities", "Untyped" })
	else
		side.awaitReady()
	end
	const fire: Fire = {}
	for _, name in { "Small", "Text", "Booleans", "Entities", "Untyped" } do
		if schemas[name] then
			side.useSchema(name, schemas[name])
		end
		fire[name] = function(player, value)
			side.Fire(name, true, player, value)
		end
	end
	return {
		name = "Warp",
		fire = fire,
		connect = function(scenario, callback)
			side.Connect(scenario, callback)
		end,
	}
end

const function create_bytenet(): Library
	const ByteNet = require(ReplicatedStorage.BenchPackages.ByteNetMax) :: any
	const packets = ByteNet.defineNamespace("Bench", function()
		return {
			packets = {
				Small = ByteNet.definePacket({
					value = ByteNet.struct { id = ByteNet.uint8, name = ByteNet.string, position = ByteNet.vec3 },
				}),
				Text = ByteNet.definePacket({ value = ByteNet.string }),
				Booleans = ByteNet.definePacket({ value = ByteNet.array(ByteNet.bool) }),
				Entities = ByteNet.definePacket({
					value = ByteNet.array(ByteNet.struct {
						id = ByteNet.uint16,
						health = ByteNet.uint8,
						position = ByteNet.vec3,
					}),
				}),
			},
			queries = {},
		}
	end).packets
	const fire: Fire = {}
	for name, packet in packets do
		fire[name] = function(player, value)
			packet.sendTo(value, player)
		end
	end
	return {
		name = "ByteNet-Max",
		fire = fire,
		connect = function(scenario, callback)
			packets[scenario].listen(callback)
		end,
	}
end

return {
	Network = create_network,
	Warp = create_warp,
	["ByteNet-Max"] = create_bytenet,
} :: { [string]: () -> Library }
