--!strict
--!optimize 2
--- Services
const RunService = game:GetService("RunService")

--- Requires
const constants = require("../constants")
const pack = require("../pack")
const outbox = require("./outbox")
const reader = require("./reader")

--- Types
type Refs = { [any]: any }
type Handler = (data: buffer, start: number, stop: number, refs: Refs) -> ()
type Message = { Data: buffer, Start: number, Stop: number, Refs: Refs }

--- State
local reliable: RemoteEvent? = nil
local unreliable: UnreliableRemoteEvent? = nil
const outgoing = outbox.new()
const handlers: { [number]: Handler } = {}

--- Messages for remotes that this client has not declared yet
const undeclared: { [number]: { Message } } = {}

const function receive(id: number, data: buffer, start: number, stop: number, refs: Refs)
	const handler = handlers[id]
	if handler then
		handler(data, start, stop, refs)
		return
	end
	local messages = undeclared[id]
	if not messages then
		messages = {}
		undeclared[id] = messages
	end
	if #messages < constants.MAX_PENDING then
		table.insert(messages, { Data = data, Start = start, Stop = stop, Refs = refs })
	end
end

const function flush()
	outbox.flush(outgoing, function(is_unreliable, data, refs)
		if is_unreliable then
			(unreliable :: UnreliableRemoteEvent):FireServer(data, refs)
		else
			(reliable :: RemoteEvent):FireServer(data, refs)
		end
	end)
end

const function receive_packet(data: any, refs: any)
	reader(data, refs, "the server", receive)
end

--- Yields until the server starts
const function start()
	if reliable then
		return
	end
	const folder = script.Parent :: Instance
	const re_event = folder:WaitForChild(constants.RELIABLE_NAME) :: RemoteEvent
	const unre_event = folder:WaitForChild(constants.UNRELIABLE_NAME) :: UnreliableRemoteEvent
	--- Another thread may have finished while this one was waiting
	if reliable then
		return
	end
	reliable = re_event
	unreliable = unre_event

	re_event.OnClientEvent:Connect(receive_packet)
	unre_event.OnClientEvent:Connect(receive_packet)
	RunService.Heartbeat:Connect(flush)
end

--- Yields until the server creates `name`, then returns its id
const function resolve(name: string, signature: string): number
	const event = reliable :: RemoteEvent
	local declared = event:GetAttribute(name) :: string?
	if declared == nil then
		const warning = task.delay(constants.DECLARE_WARNING, function()
			warn(`[{constants.SCOPE_NAME}]: Still waiting for the server to create '{name}'`)
		end)
		while declared == nil do
			event:GetAttributeChangedSignal(name):Wait()
			declared = event:GetAttribute(name) :: string?
		end
		pcall(task.cancel, warning)
	end

	const id, server_signature = string.match(declared :: string, "^(%d+)|(.*)$")
	if server_signature ~= signature then
		error(
			`[{constants.SCOPE_NAME}]: '{name}' is ({signature}) on the client but ({server_signature}) on the server`,
			0
		)
	end
	return tonumber(id) :: number
end

--- Handles the messages of `id`, including those that arrived before
const function listen(id: number, handler: Handler)
	handlers[id] = handler
	const messages = undeclared[id]
	undeclared[id] = nil
	if messages then
		for _, message in messages do
			const success, reason = pcall(handler, message.Data, message.Start, message.Stop, message.Refs)
			if not success then
				warn(`[{constants.SCOPE_NAME}]: Ignored a message from the server: {reason}`)
			end
		end
	end
end

const function send(id: number, payload: pack.Pack, ...: any)
	outbox.push(outgoing, id, payload, ...)
end

return table.freeze({
	start = start,
	resolve = resolve,
	listen = listen,
	send = send,
})
