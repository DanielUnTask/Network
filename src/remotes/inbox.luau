--!strict
--!optimize 2
--- Receiving half of a remote. Like RemoteEvent, it keeps messages until the first connection.
--- Callbacks run while the packet is being read, so they always run in the order in which
--- the messages were sent

--- Requires
const Signal = require(script.Parent.Parent.Parent.Signal)
const constants = require("../constants")

--- Types
type Arguments = { n: number, [number]: any }

export type Inbox = {
	Name: string,
	Signal: Signal.Identity<...any>,
	--- nil once someone has connected
	Pending: { Arguments }?,
	Opening: boolean,
}

const function new(name: string): Inbox
	return {
		Name = name,
		Signal = Signal.new() :: Signal.Identity<...any>,
		Pending = {},
		Opening = false,
	}
end

const function receive(self: Inbox, ...: any)
	const pending = self.Pending
	if not pending then
		self.Signal:FireImmediate(...)
	elseif #pending < constants.MAX_PENDING then
		table.insert(pending, table.pack(...) :: any)
	else
		error(`'{self.Name}' has {constants.MAX_PENDING} messages and no connections`, 0)
	end
end

--- Delivers the kept messages after the current thread has finished connecting
const function open(self: Inbox)
	if self.Opening then
		return
	end
	self.Opening = true
	task.defer(function()
		const pending = self.Pending :: { Arguments }
		self.Pending = nil
		for _, arguments in pending do
			self.Signal:FireImmediate(unpack(arguments, 1, arguments.n))
		end
	end)
end

const function connect(self: Inbox, callback: (...any) -> ())
	open(self)
	return self.Signal:Connect(callback)
end

const function once(self: Inbox, callback: (...any) -> ())
	open(self)
	return self.Signal:Once(callback)
end

const function wait(self: Inbox): ...any
	open(self)
	return self.Signal:Wait()
end

const function disconnect_all(self: Inbox)
	self.Signal:DisconnectAll()
end

return table.freeze({
	new = new,
	receive = receive,
	connect = connect,
	once = once,
	wait = wait,
	disconnect_all = disconnect_all,
})
