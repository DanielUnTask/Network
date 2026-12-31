--!strict
--!optimize 2
--- Requires
const inbox = require("./inbox")
const create_pack = require("../pack")
const definition = require("../definition")
const transport = require("../transport/client")

--- Class
const ClientRemote = {}
ClientRemote.__index = ClientRemote

type ClientRemote = setmetatable<{
	Id: number,
	Pack: create_pack.Pack,
	Inbox: inbox.Inbox,
}, typeof(ClientRemote)>

function ClientRemote.FireServer(self: ClientRemote, ...: any)
	transport.send(self.Id, self.Pack, ...)
end

function ClientRemote.Connect(self: ClientRemote, callback: (...any) -> ())
	return inbox.connect(self.Inbox, callback)
end

function ClientRemote.Once(self: ClientRemote, callback: (...any) -> ())
	return inbox.once(self.Inbox, callback)
end

function ClientRemote.Wait(self: ClientRemote): ...any
	return inbox.wait(self.Inbox)
end

function ClientRemote.DisconnectAll(self: ClientRemote)
	inbox.disconnect_all(self.Inbox)
end

--- Several scripts can ask for the same remote
const cache: { [number]: ClientRemote } = {}

--- Constructor
return function(name: string, source: definition.Internal): any
	const pack = create_pack(source.arguments, source.unreliable)
	const id = transport.resolve(name, pack.signature)
	const existing = cache[id]
	if existing then
		return existing
	end

	const messages = inbox.new(name)
	const self = setmetatable({ Id = id, Pack = pack, Inbox = messages }, ClientRemote)
	cache[id] = self
	transport.listen(id, function(data, start, stop, refs)
		inbox.receive(messages, pack.read(data, start, stop, refs))
	end)
	return self
end
