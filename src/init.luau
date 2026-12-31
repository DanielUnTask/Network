--!strict
--- Typed networking over one RemoteEvent and one UnreliableRemoteEvent. Everything is encoded into buffers
--- and sent once per frame

--- Services
const RunService = game:GetService("RunService")

--- Requires
const t = require("@self/types")
const constants = require("@self/constants")
const data_types = require("@self/data_types")
const definition = require("@self/definition")
const create_signals = require("@self/signals")
const client_transport = require("@self/transport/client")
const server_transport = require("@self/transport/server")
const client_remote = require("@self/remotes/client_remote")
const client_request = require("@self/remotes/client_request")
const server_remote = require("@self/remotes/server_remote")
const server_request = require("@self/remotes/server_request")

--- Types
export type Infer<T> = t.Infer<T>
export type DataType<T = unknown> = t.DataType<T>
export type Signal<A... = ()> = t.Signal<A...>
export type Connection<A... = ()> = t.Connection<A...>
export type ClientRemote<A... = ()> = t.ClientRemote<A...>
export type ServerRemote<A... = ()> = t.ServerRemote<A...>
export type ClientRequest<A..., R...> = t.ClientRequest<A..., R...>
export type ServerRequest<A..., R...> = t.ServerRequest<A..., R...>

type Build = (name: string, source: definition.Internal) -> any

--- Constants
const IS_SERVER = RunService:IsServer()

--- Functions
const function build(definitions: any, remote: Build, request: Build): any
	const remotes = {}
	for name, source: definition.Internal in definitions do
		remotes[name] = if source.results then request(name, source) else remote(name, source)
	end
	return table.freeze(remotes)
end

--- Opens the connection. On the client it yields until the server has started
const function start()
	if IS_SERVER then
		server_transport.start()
	else
		client_transport.start()
	end
end

--- Creates remotes, only on the server
const function create<D>(definitions: D): t.Resolve<D, "server">
	if not IS_SERVER then
		error(`[{constants.SCOPE_NAME}]: Network.create only works on the server, use Network.client`, 2)
	end
	start()
	return build(definitions, server_remote, server_request)
end

--- Gets the remotes created by the server, only on the client. Yields until they exist
const function client<D>(definitions: D): t.Resolve<D, "client">
	if IS_SERVER then
		error(`[{constants.SCOPE_NAME}]: Network.client only works on the client, use Network.create`, 2)
	end
	start()
	return build(definitions, client_remote, client_request)
end

return table.freeze({
	--- Setup
	start = start,
	create = create,
	client = client,
	createSignals = create_signals,

	--- Definitions, `ref` and `use` are the same function
	ref = definition.define,
	use = definition.define,
	unreliable = definition.define_unreliable,
	request = definition.define_request,

	--- Custom data types
	createType = data_types.create,
	refine = data_types.refine,

	--- Numbers
	u8 = data_types.u8,
	u16 = data_types.u16,
	u24 = data_types.u24,
	u32 = data_types.u32,
	i8 = data_types.i8,
	i16 = data_types.i16,
	i24 = data_types.i24,
	i32 = data_types.i32,
	f16 = data_types.f16,
	f32 = data_types.f32,
	f64 = data_types.f64,

	--- Numbers with limits
	zigzag = data_types.zigzag,
	integer = data_types.integer,
	quantized = data_types.quantized,
	varint = data_types.varint,

	--- Primitives
	nothing = data_types.nothing,
	bool = data_types.bool,
	string = data_types.string,
	buffer = data_types.buffer,

	--- Containers
	optional = data_types.optional,
	array = data_types.array,
	map = data_types.map,
	set = data_types.set,
	struct = data_types.struct,
	literal = data_types.literal,
	variant = data_types.variant,

	--- Vectors
	vec2 = data_types.vec2,
	vec3 = data_types.vec3,
	vec2f16 = data_types.vec2f16,
	vec3f16 = data_types.vec3f16,
	vec2int16 = data_types.vec2int16,
	vec3int16 = data_types.vec3int16,

	--- CFrames
	cframe = data_types.cframe,
	cframecompact = data_types.cframecompact,

	--- Colors
	color3 = data_types.color3,
	color3f16 = data_types.color3f16,
	brickcolor = data_types.brickcolor,

	--- Sequences
	numbersequence = data_types.numbersequence,
	colorsequence = data_types.colorsequence,

	--- Instances
	instance = data_types.instance,
	instanceof = data_types.instanceof,

	--- Other Roblox types
	udim = data_types.udim,
	udim2 = data_types.udim2,
	rect = data_types.rect,
	font = data_types.font,
	ray = data_types.ray,
	region3 = data_types.region3,
	region3int16 = data_types.region3int16,
	pathwaypoint = data_types.pathwaypoint,
	physicalproperties = data_types.physicalproperties,
	numberrange = data_types.numberrange,
	datetime = data_types.datetime,
	tweeninfo = data_types.tweeninfo,
	faces = data_types.faces,
	axes = data_types.axes,
	enum = data_types.enum,

	--- Dynamic
	any = data_types.any,
	tuple = data_types.tuple,
})
