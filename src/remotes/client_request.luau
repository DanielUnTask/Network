--!strict
--!optimize 2
--- Requires
const constants = require("../constants")
const definition = require("../definition")
const varint = require("../data_types/varint")
const request_packs = require("./request_packs")
const transport = require("../transport/client")

--- Constants
--- `call id * 2 + 1` has to fit in a varint
const MAX_CALL_ID = 2 ^ 31 - 1

--- Class
const ClientRequest = {}
ClientRequest.__index = ClientRequest

type ClientRequest = setmetatable<{
	Id: number,
	Name: string,
	Packs: request_packs.RequestPacks,
	LastCall: number,
	--- Threads waiting for an answer
	Calls: { [number]: thread },
}, typeof(ClientRequest)>

--- Resumes the thread that made the call, late or repeated answers are ignored
const function finish(self: ClientRequest, call_id: number, ...: any)
	const thread = self.Calls[call_id]
	self.Calls[call_id] = nil
	if thread and coroutine.status(thread) == "suspended" then
		task.spawn(thread, ...)
	end
end

const function receive(self: ClientRequest, data: buffer, start: number, stop: number, refs: { [any]: any })
	const _, header = varint.read(data, start, refs)
	const call_id = header // 2
	if header % 2 == 0 then
		finish(self, call_id, false, "the server callback failed")
		return
	end
	const results = table.pack(
		pcall(self.Packs.success.read, data, start, stop, refs)
	)
	if results[1] then
		--- results[2] is the header
		finish(self, call_id, true, unpack(results, 3, results.n))
	else
		finish(self, call_id, false, results[2])
	end
end

--- Yields until the server answers. Errors when the callback fails or takes too long
function ClientRequest.CallSync(self: ClientRequest, ...: any): ...any
	const call_id = self.LastCall % MAX_CALL_ID + 1
	self.LastCall = call_id
	transport.send(self.Id, self.Packs.call, call_id, ...)

	self.Calls[call_id] = coroutine.running()
	const timeout = task.delay(constants.CALL_TIMEOUT, function()
		finish(self, call_id, false, `no answer after {constants.CALL_TIMEOUT} seconds`)
	end)
	const results = table.pack(coroutine.yield())
	--- It is not suspended when the timeout itself resumed this thread
	if coroutine.status(timeout) == "suspended" then
		task.cancel(timeout)
	end
	if not results[1] then
		error(`[{constants.SCOPE_NAME}]: '{self.Name}' failed: {results[2]}`, 2)
	end
	return unpack(results, 2, results.n)
end

--- Several scripts can ask for the same request
const cache: { [number]: ClientRequest } = {}

--- Constructor
return function(name: string, source: definition.Internal): any
	const packs = request_packs(source)
	const id = transport.resolve(name, packs.signature)
	const existing = cache[id]
	if existing then
		return existing
	end

	const self: ClientRequest = setmetatable(
		{ Id = id, Name = name, Packs = packs, LastCall = 0, Calls = {} :: { [number]: thread } },
		ClientRequest
	)
	cache[id] = self
	transport.listen(id, function(data, start, stop, refs)
		receive(self, data, start, stop, refs)
	end)
	return self
end
