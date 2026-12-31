--!strict
--- Receive time goes from the first connection of the event, made before the libraries
--- load, until everything they deferred has run. It needs SignalBehavior = Deferred

--- Services
const ReplicatedStorage = game:GetService("ReplicatedStorage")

const control = ReplicatedStorage:WaitForChild("BenchControl") :: RemoteFunction

--- State
local current = ""
local scenario: any = nil
local count, wrong, bytes, time = 0, 0, 0, 0
local pending, start = 0, 0

const function close()
	pending -= 1
	if pending == 0 then
		time += os.clock() - start
	end
end

const function mark(event: RemoteEvent, library: string, count_bytes: boolean)
	event.OnClientEvent:Connect(function(data: any)
		if library ~= current then
			return
		end
		if pending == 0 then
			start = os.clock()
		end
		pending += 1
		if count_bytes and type(data) == "buffer" then
			bytes += buffer.len(data)
		end
		task.defer(close)
	end)
end

const events: { [string]: RemoteEvent } = {
	Network = ReplicatedStorage.Packages.Network.transport:WaitForChild("re_event") :: RemoteEvent,
	Warp = (ReplicatedStorage.BenchPackages:FindFirstChild("UnreliableEvent", true) :: any).Parent.Event,
	["ByteNet-Max"] = ReplicatedStorage:WaitForChild("ByteNetReliable") :: RemoteEvent,
}

for name, event in events do
	mark(event, name, true)
end
const factories = require(ReplicatedStorage.Shared.libraries)
const scenarios = require(ReplicatedStorage.Shared.scenarios)

const function same(left: any, right: any): boolean
	if type(left) ~= "table" or type(right) ~= "table" then
		return left == right
	end
	for key, value in left do
		if not same(value, right[key]) then
			return false
		end
	end
	for key in right do
		if left[key] == nil then
			return false
		end
	end
	return true
end

for name, factory in factories do
	const library = factory()
	for _, entry in scenarios do
		if entry.untyped and name == "ByteNet-Max" then
			continue
		end
		library.connect(entry.name, function(value)
			count += 1
			--- Only the first message is compared, it would dominate the time otherwise
			if count == 1 and not same(value, scenario.payloads[1]) then
				wrong += 1
			end
		end)
	end
end
for name, event in events do
	mark(event, name, false)
end

control.OnClientInvoke = function(action: string, ...: any): any
	if action == "start" then
		const library, name = ...
		for _, entry in scenarios do
			if entry.name == name then
				scenario = entry
			end
		end
		current = library
		count, wrong, bytes, time = 0, 0, 0, 0
	elseif action == "stop" then
		const expected = ...
		const deadline = os.clock() + 3
		while (count < expected or pending > 0) and os.clock() < deadline do
			task.wait()
		end
		return { count = count, wrong = wrong, bytes = bytes, time = time }
	end
	return true
end
