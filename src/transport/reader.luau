--!strict
--!optimize 2
--- Splits a received buffer into messages. Nothing here can be trusted on the server

--- Requires
const varint = require("../data_types/varint")
const constants = require("../constants")

--- Types
type Refs = { [any]: any }

--- The message is between `start` and `stop`
export type Handler = (id: number, data: buffer, start: number, stop: number, refs: Refs) -> ()

--- Constants
const SCOPE_NAME = constants.SCOPE_NAME

--- `progress.Offset` is where to continue if this function errors
const function read_messages(progress: { Offset: number }, data: buffer, refs: Refs, handle: Handler)
	const length = buffer.len(data)
	local offset = progress.Offset
	while offset < length do
		--- Without a valid header the next message cannot be found
		progress.Offset = length

		local id = buffer.readu8(data, offset)
		if id < 128 then
			offset += 1
		else
			const id_size, long_id = varint.read(data, offset, refs)
			offset += id_size
			id = long_id
		end
		local size = buffer.readu8(data, offset)
		if size < 128 then
			offset += 1
		else
			const header, long_size = varint.read(data, offset, refs)
			offset += header
			size = long_size
		end

		const stop = offset + size
		if stop > length then
			error(`[{SCOPE_NAME}]: Message is longer than its buffer`)
		end
		progress.Offset = stop
		handle(id, data, offset, stop, refs)
		offset = stop
	end
end

--- Calls `handle` for every message. A message that errors does not affect the others
return function(data: any, refs: any, source: Player | string, handle: Handler)
	if type(data) ~= "buffer" then
		return
	end
	const length = buffer.len(data)
	const valid_refs = if type(refs) == "table" then refs else {}
	const progress = { Offset = 0 }
	--- One pcall covers the whole buffer, another one is only needed after an error
	while progress.Offset < length do
		const success, reason = pcall(read_messages, progress, data, valid_refs, handle)
		if not success then
			warn(`[{SCOPE_NAME}]: Ignored a message from {source}: {reason}`)
		end
	end
end
