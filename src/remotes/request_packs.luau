--!strict
--!optimize 2
--- A request is a pair of messages with the same id:
---   client -> server: call id | arguments
---   server -> client: call id * 2 + success | results when it succeeded

--- Requires
const t = require("../types")
const create_pack = require("../pack")
const varint = require("../data_types/varint")
const definition = require("../definition")

--- Types
type AnyDataType = t.DataType<any> | t.TupleType

export type RequestPacks = {
	read signature: string,
	read call: create_pack.Pack,
	read success: create_pack.Pack,
	read failure: create_pack.Pack,
}

const function with_header(data_types: { AnyDataType }): create_pack.Pack
	const list: { AnyDataType } = { varint :: AnyDataType }
	table.move(data_types, 1, #data_types, 2, list)
	return create_pack(list)
end

--- Constructor
return function(source: definition.Internal): RequestPacks
	const results = source.results :: { AnyDataType }
	return table.freeze({
		signature = `{create_pack(source.arguments).signature})->({create_pack(results).signature}`,
		call = with_header(source.arguments),
		success = with_header(results),
		failure = with_header({}),
	})
end
