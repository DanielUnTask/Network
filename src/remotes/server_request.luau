--!strict
--!optimize 2
--- Requires
const constants = require("../constants")
const definition = require("../definition")
const request_packs = require("./request_packs")
const transport = require("../transport/server")

--- Types
type Callback = (player: Player, ...any) -> ...any
type Call = { n: number, [number]: any }

--- Class
const ServerRequest = {}
ServerRequest.__index = ServerRequest

type ServerRequest = setmetatable<{
	Id: number,
	Name: string,
	Packs: request_packs.RequestPacks,
	Callback: Callback?,
	--- Calls received before `SetCallback`
	Pending: { Call },
}, typeof(ServerRequest)>

const function answer(self: ServerRequest, callback: Callback, player: Player, call_id: number, ...: any)
	const results = table.pack(xpcall(callback, debug.traceback :: any, player, ...))
	local success, reason = results[1], results[2]
	if success then
		success, reason = pcall(
			transport.send :: any,
			player,
			self.Id,
			self.Packs.success,
			call_id * 2 + 1,
			unpack(results, 2, results.n)
		)
	end
	if not success then
		warn(`[{constants.SCOPE_NAME}]: '{self.Name}' failed: {reason}`)
		--- The client only learns that it failed, never why
		transport.send(player, self.Id, self.Packs.failure, call_id * 2)
	end
end

const function receive(self: ServerRequest, player: Player, call_id: number, ...: any)
	const callback = self.Callback
	if callback then
		task.spawn(answer, self, callback, player, call_id, ...)
	elseif #self.Pending < constants.MAX_PENDING then
		table.insert(self.Pending, table.pack(player, call_id, ...) :: any)
	else
		error(`'{self.Name}' has {constants.MAX_PENDING} calls and no callback`, 0)
	end
end

--- There is only one callback, a new one replaces the previous one
function ServerRequest.SetCallback(self: ServerRequest, callback: Callback)
	self.Callback = callback
	const pending = self.Pending
	self.Pending = {}
	for _, call in pending do
		task.spawn(answer :: any, self, callback, unpack(call, 1, call.n))
	end
end

--- Constructor
return function(name: string, source: definition.Internal): any
	const packs = request_packs(source)
	local self: ServerRequest
	const id = transport.declare(name, packs.signature, function(player, data, start, stop, refs)
		receive(self, player, packs.call.read(data, start, stop, refs))
	end)
	self = setmetatable({ Id = id, Name = name, Packs = packs, Callback = nil :: Callback?, Pending = {} }, ServerRequest)
	return self
end
