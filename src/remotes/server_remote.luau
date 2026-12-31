--!strict
--!optimize 2
--- Requires
const inbox = require("./inbox")
const create_pack = require("../pack")
const definition = require("../definition")
const transport = require("../transport/server")

--- Class
const ServerRemote = {}
ServerRemote.__index = ServerRemote

type ServerRemote = setmetatable<{
	Id: number,
	Pack: create_pack.Pack,
	Inbox: inbox.Inbox,
}, typeof(ServerRemote)>

function ServerRemote.FireClient(self: ServerRemote, player: Player, ...: any)
	transport.send(player, self.Id, self.Pack, ...)
end

function ServerRemote.FireFor(self: ServerRemote, players: { Player }, ...: any)
	transport.broadcast(players, self.Id, self.Pack, ...)
end

function ServerRemote.FireAllClients(self: ServerRemote, ...: any)
	transport.broadcast(transport.get_players(), self.Id, self.Pack, ...)
end

function ServerRemote.FireExcept(self: ServerRemote, ignored: Player, ...: any)
	transport.broadcast(transport.get_players(ignored), self.Id, self.Pack, ...)
end

--- `predicate` gets the player and the same arguments, and decides if they are sent
function ServerRemote.FireFilter(self: ServerRemote, predicate: (player: Player, ...any) -> boolean, ...: any)
	const players = {}
	for _, player in transport.get_players() do
		if predicate(player, ...) then
			table.insert(players, player)
		end
	end
	transport.broadcast(players, self.Id, self.Pack, ...)
end

function ServerRemote.Connect(self: ServerRemote, callback: (...any) -> ())
	return inbox.connect(self.Inbox, callback)
end

function ServerRemote.Once(self: ServerRemote, callback: (...any) -> ())
	return inbox.once(self.Inbox, callback)
end

function ServerRemote.Wait(self: ServerRemote): ...any
	return inbox.wait(self.Inbox)
end

function ServerRemote.DisconnectAll(self: ServerRemote)
	inbox.disconnect_all(self.Inbox)
end

--- Constructor
return function(name: string, source: definition.Internal): any
	const pack = create_pack(source.arguments, source.unreliable)
	const messages = inbox.new(name)
	const id = transport.declare(name, pack.signature, function(player, data, start, stop, refs)
		inbox.receive(messages, player, pack.read(data, start, stop, refs))
	end)
	return setmetatable({ Id = id, Pack = pack, Inbox = messages }, ServerRemote)
end
