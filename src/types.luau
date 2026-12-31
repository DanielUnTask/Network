--!strict
--- `types` only exists inside type functions, selene does not know it
--# selene: allow(undefined_variable)
--- Requires
const Signal = require(script.Parent.Parent.Signal)

--- Data types

export type Infer<T> = index<T, "infer">

--- `write` and `read` return the amount of bytes used.
--- `refs` carries what cannot live in a buffer, like instances
export type DataType<T = unknown> = {
	read infer: T,
	read name: string,
	read write: (buff: buffer, offset: number, value: T, refs: { [any]: any }) -> number,
	read read: (buff: buffer, offset: number, refs: { [any]: any }) -> (number, T),
	read size: number | (value: T) -> number,
}

--- Marker used when the arguments are not known
export type TupleType = {
	read tuple: true,
	read name: string,
}

--- Remotes

export type Signal<A... = ()> = Signal.Identity<A...>
export type Connection<A... = ()> = Signal.Connection<A...>

export type ClientRemote<A... = ()> = {
	FireServer: (self: ClientRemote<A...>, A...) -> (),
	Connect: (self: ClientRemote<A...>, callback: (A...) -> ()) -> Connection<A...>,
	Once: (self: ClientRemote<A...>, callback: (A...) -> ()) -> Connection<A...>,
	Wait: (self: ClientRemote<A...>) -> A...,
	DisconnectAll: (self: ClientRemote<A...>) -> (),
}

export type ServerRemote<A... = ()> = {
	FireClient: (self: ServerRemote<A...>, player: Player, A...) -> (),
	FireFor: (self: ServerRemote<A...>, players: { Player }, A...) -> (),
	FireAllClients: (self: ServerRemote<A...>, A...) -> (),
	FireExcept: (self: ServerRemote<A...>, ignored: Player, A...) -> (),
	FireFilter: (self: ServerRemote<A...>, predicate: (player: Player, A...) -> boolean, A...) -> (),
	Connect: (self: ServerRemote<A...>, callback: (player: Player, A...) -> ()) -> Connection<(Player, A...)>,
	Once: (self: ServerRemote<A...>, callback: (player: Player, A...) -> ()) -> Connection<(Player, A...)>,
	Wait: (self: ServerRemote<A...>) -> (Player, A...),
	DisconnectAll: (self: ServerRemote<A...>) -> (),
}

--- Requests, the replacement of RemoteFunction

export type ClientRequest<A..., R...> = {
	CallSync: (self: ClientRequest<A..., R...>, A...) -> R...,
}

export type ServerRequest<A..., R...> = {
	SetCallback: (self: ServerRequest<A..., R...>, callback: (player: Player, A...) -> R...) -> (),
}

--- Definitions, `infer` only exists for the type checker

export type Definition<A... = ()> = {
	read infer: {
		read signal: Signal<A...>,
		read client: ClientRemote<A...>,
		read server: ServerRemote<A...>,
	},
}

export type RequestDefinition<A..., R...> = {
	read infer: {
		read client: ClientRequest<A..., R...>,
		read server: ServerRequest<A..., R...>,
	},
}

--- One overload per amount of arguments, Luau cannot turn (DataType<A>...) into A...
export type Define =
	(() -> Definition<()>)
	& ((tuple: TupleType) -> Definition<...any>)
	& (<T1>(t1: DataType<T1>) -> Definition<(T1)>)
	& (<T1, T2>(t1: DataType<T1>, t2: DataType<T2>) -> Definition<(T1, T2)>)
	& (<T1, T2, T3>(t1: DataType<T1>, t2: DataType<T2>, t3: DataType<T3>) -> Definition<(T1, T2, T3)>)
	& (<T1, T2, T3, T4>(t1: DataType<T1>, t2: DataType<T2>, t3: DataType<T3>, t4: DataType<T4>) -> Definition<(T1, T2, T3, T4)>)
	& (<T1, T2, T3, T4, T5>(t1: DataType<T1>, t2: DataType<T2>, t3: DataType<T3>, t4: DataType<T4>, t5: DataType<T5>) -> Definition<(T1, T2, T3, T4, T5)>)
	& (<T1, T2, T3, T4, T5, T6>(t1: DataType<T1>, t2: DataType<T2>, t3: DataType<T3>, t4: DataType<T4>, t5: DataType<T5>, t6: DataType<T6>) -> Definition<(T1, T2, T3, T4, T5, T6)>)
	& (<T1, T2, T3, T4, T5, T6, T7>(t1: DataType<T1>, t2: DataType<T2>, t3: DataType<T3>, t4: DataType<T4>, t5: DataType<T5>, t6: DataType<T6>, t7: DataType<T7>) -> Definition<(T1, T2, T3, T4, T5, T6, T7)>)
	& (<T1, T2, T3, T4, T5, T6, T7, T8>(t1: DataType<T1>, t2: DataType<T2>, t3: DataType<T3>, t4: DataType<T4>, t5: DataType<T5>, t6: DataType<T6>, t7: DataType<T7>, t8: DataType<T8>) -> Definition<(T1, T2, T3, T4, T5, T6, T7, T8)>)

--- Joins the arguments and the results of a request, which are two definitions
export type DefineRequest = <A..., R...>(
	arguments: Definition<A...>,
	results: Definition<R...>
) -> RequestDefinition<A..., R...>

--- Type functions

--- { Name: Definition } -> { Name: remote or signal }, side is "signal" | "client" | "server"
export type function Resolve(definitions: type, side: type)
	const resolved = types.newtable()
	if not definitions:is("table") then
		return resolved
	end
	for key, property in definitions:properties() do
		const definition = property.read
		const infer = definition and definition:is("table") and definition:readproperty(types.singleton("infer"))
		const value = infer and infer:is("table") and infer:readproperty(side)
		if not value then
			error(`'{key:value()}' cannot be used as a {side:value()}`)
		end
		resolved:setreadproperty(key, value)
	end
	return resolved
end

--- Returns the T of a property that holds a DataType<T>
type function InferProperty(key: type, data_type: type)
	const infer = data_type:is("table") and data_type:readproperty(types.singleton("infer"))
	if not infer then
		error(`'{key:value()}' is not a data type`)
	end
	return infer
end

--- T -> DataType<T>. Struct and Variant build the whole DataType because generics cannot be
--- inferred through DataType<Struct<F>>
type function BuildDataType(value: type)
	const refs = types.newtable(nil, { index = types.any, readresult = types.any, writeresult = types.any } :: any)
	const write = types.newfunction({ head = { types.buffer, types.number, value, refs } }, { head = { types.number } })
	const read = types.newfunction({ head = { types.buffer, types.number, refs } }, { head = { types.number, value } })
	const size = types.newfunction({ head = { value } }, { head = { types.number } })

	const data_type = types.newtable()
	data_type:setreadproperty(types.singleton("infer"), value)
	data_type:setreadproperty(types.singleton("name"), types.string)
	data_type:setreadproperty(types.singleton("write"), write)
	data_type:setreadproperty(types.singleton("read"), read)
	data_type:setreadproperty(types.singleton("size"), types.unionof(types.number, size))
	return data_type
end

--- { field: DataType<T> } -> DataType<{ field: T }>
export type function Struct(fields: type)
	const value = types.newtable()
	if fields:is("table") then
		for key, property in fields:properties() do
			value:setproperty(key, InferProperty(key, property.read :: type))
		end
	end
	return BuildDataType(value)
end

--- typeof(Enum.KeyCode) -> DataType<Enum.KeyCode>
export type function EnumOf(enum: type)
	for key, property in (enum :: any):properties() do
		if key:value() == "GetEnumItems" then
			const items = property.read:returns().head[1]
			return BuildDataType(items:indexer().readresult)
		end
	end
	error("An enum was expected, like Enum.KeyCode")
end

--- { name: DataType<T> } -> DataType<{ kind: "name", value: T } | ...>
export type function Variant(variants: type)
	local value = types.never
	if variants:is("table") then
		for key, property in variants:properties() do
			const option = types.newtable()
			option:setproperty(types.singleton("kind"), key)
			option:setproperty(types.singleton("value"), InferProperty(key, property.read :: type))
			value = if value == types.never then option else types.unionof(value, option)
		end
	end
	return BuildDataType(value)
end

return nil
