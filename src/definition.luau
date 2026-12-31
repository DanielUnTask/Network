--!strict
--- Requires
const t = require("./types")
const constants = require("./constants")

--- Types
type AnyDataType = t.DataType<any> | t.TupleType

--- What a definition really holds at runtime, users only see `infer`
export type Internal = {
	read arguments: { AnyDataType },
	read unreliable: boolean,
	--- Only present in requests
	read results: { AnyDataType }?,
}

--- Every field is always given, a missing one does not match `Internal`
const function new(arguments: { AnyDataType }, unreliable: boolean, results: { AnyDataType }?): Internal
	return table.freeze({
		arguments = arguments,
		unreliable = unreliable,
		results = results,
	})
end

--- `Network.ref` and `Network.use`
const function define(...: AnyDataType): Internal
	return new({ ... }, false)
end

--- `Network.unreliable`
const function define_unreliable(...: AnyDataType): Internal
	return new({ ... }, true)
end

--- `Network.request`
const function define_request(arguments: Internal, results: Internal): Internal
	if arguments.unreliable or results.unreliable then
		error(`[{constants.SCOPE_NAME}]: Requests cannot be unreliable`, 2)
	end
	return new(arguments.arguments, false, results.arguments)
end

return table.freeze({
	define = (define :: any) :: t.Define,
	define_unreliable = (define_unreliable :: any) :: t.Define,
	define_request = (define_request :: any) :: t.DefineRequest,
})
