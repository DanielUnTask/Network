--!strict
const ReplicatedStorage = game:GetService("ReplicatedStorage")
const ServerStorage = game:GetService("ServerStorage")
const Network = require(ReplicatedStorage.Packages.Network)
const definitions = require(ReplicatedStorage.Shared.remotes)
const expect = require(ReplicatedStorage.Shared.expect)

local passed, failed = 0, 0
const function report(name: string, success: boolean, reason: any)
	if success then
		passed += 1
	else
		failed += 1
		warn(`[FAIL] {name}: {reason}`)
	end
end

for name, test in require(script.Parent.codecs) do
	report(`server/{name}`, pcall(test))
end

report("server/signals", pcall(function()
	const signals = Network.createSignals { Hello = Network.ref(Network.u8, Network.any) }
	const payload = {}
	local received: any = nil
	signals.Hello:Connect(function(number, value)
		received = { number, value }
	end)
	signals.Hello:Fire(5, payload)
	task.wait()
	assert(received[1] == 5 and received[2] == payload, "tables are passed by reference")
end))

--- The client waits for the RemoteEvent and for every name, this checks both
task.wait(1)
const remotes = Network.create {
	Any = Network.use(Network.tuple),
	Static = Network.use(Network.u8, Network.string, Network.vec3),
	Empty = definitions.Empty,
	Position = definitions.Position,
	Blob = definitions.Blob,
	Profile = definitions.Profile,
	Instances = definitions.Instances,
	Refined = Network.use(Network.refine(Network.u8)(function(value)
		return value < 10, "too big"
	end)),
	Report = definitions.Report,
	Done = definitions.Done,
	Filtered = definitions.Filtered,
	Mark = definitions.Mark,
	ReadMark = definitions.ReadMark,
	Broken = definitions.Broken,
	Double = definitions.Double,
	Fail = definitions.Fail,
	Echo = definitions.Echo,
}

report("server/duplicated name", pcall(function()
	expect.fails(function()
		Network.create { Any = Network.use(Network.tuple) }
	end, "already created")
end))

remotes.Report:Connect(function(_, name, success, reason)
	report(`client/{name}`, success, reason)
end)
remotes.Done:Once(function()
	print(`[SUMMARY] {passed} passed, {failed} failed`)
	workspace:SetAttribute("TestSummary", `{passed} passed, {failed} failed`)
end)

--- Order between events and requests
local mark = 0
remotes.Mark:Connect(function(_, value)
	mark = value
end)
remotes.ReadMark:SetCallback(function()
	return mark
end)

--- The first callback always errors, the second one and later messages must still work
remotes.Broken:Connect(function()
	error("expected error")
end)
remotes.Broken:Connect(function(player, value)
	remotes.Broken:FireClient(player, value)
end)

--- Only the even numbers pass, the last one tells that all were sent
remotes.Filtered:Connect(function(sender)
	for value = 1, 6 do
		remotes.Filtered:FireFilter(function(player, number, text)
			return player == sender and number % 2 == 0 and text == "a"
		end, value, "a")
	end
	remotes.Filtered:FireFor({}, 50, "nobody")
	remotes.Filtered:FireFor({ sender }, 100, "end")
end)

--- Echoes
remotes.Position:Connect(function(_, index, position)
	remotes.Position:FireAllClients(index, position)
end)
remotes.Any:Connect(function(player, ...)
	remotes.Any:FireClient(player, ...)
end)
remotes.Static:Connect(function(_, number, text, vector)
	remotes.Static:FireAllClients(number, text, vector)
end)
remotes.Profile:Connect(function(player, profile)
	remotes.Profile:FireFor({ player }, profile)
end)
remotes.Refined:Connect(function(player, value)
	remotes.Refined:FireClient(player, value)
end)
remotes.Empty:Connect(function(player)
	const hidden = Instance.new("Folder")
	hidden.Parent = ServerStorage
	--- Only the client can see that `hidden` does not exist
	remotes.Instances:FireClient(player, workspace, hidden, player)
	remotes.Empty:FireExcept(player)
	remotes.Empty:FireClient(player)
end)

--- Set late on purpose, the calls have to wait
task.delay(2, function()
	remotes.Double:SetCallback(function(_, value)
		task.wait(0.1)
		return value * 2, tostring(value)
	end)
	remotes.Fail:SetCallback(function()
		error("secret")
	end)
	remotes.Echo:SetCallback(function(player, ...)
		if ... == "mark" then
			remotes.Mark:FireClient(player, 1)
		end
		return ...
	end)
end)
