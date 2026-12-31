--!strict
--- Fires every scenario with every library. Send time is the time spent inside the fire
--- calls plus the flush, which is measured with one connection before and one after the
--- connections of the libraries

--- Services
const Players = game:GetService("Players")
const ReplicatedStorage = game:GetService("ReplicatedStorage")
const RunService = game:GetService("RunService")

--- Constants
const ORDER = { "Network", "Warp", "ByteNet-Max" }
const ROUNDS = 5
const FRAMES = 30

--- Flush timer. Each event is marked once before and once after the libraries connect, so
--- the two marks surround them no matter in which order Roblox runs the connections
local flush_time = 0
local measuring = false
const starts: { [string]: number? } = {}

const function mark(name: string, signal: RBXScriptSignal)
	signal:Connect(function()
		if not measuring then
			return
		end
		const start = starts[name]
		if start then
			flush_time += os.clock() - start
			starts[name] = nil
		else
			starts[name] = os.clock()
		end
	end)
end

mark("PostSimulation", RunService.PostSimulation)
mark("Heartbeat", RunService.Heartbeat)
const factories = require(ReplicatedStorage.Shared.libraries)
const scenarios = require(ReplicatedStorage.Shared.scenarios)
const libraries = {}
for _, name in ORDER do
	libraries[name] = factories[name]()
end
mark("PostSimulation", RunService.PostSimulation)
mark("Heartbeat", RunService.Heartbeat)

const control = Instance.new("RemoteFunction")
control.Name = "BenchControl"
control.Parent = ReplicatedStorage

const player = Players:GetPlayers()[1] or Players.PlayerAdded:Wait()
control:InvokeClient(player, "ready")

const function median(values: { number }): number
	table.sort(values)
	const middle = #values // 2
	return if #values % 2 == 1 then values[middle + 1] else (values[middle] + values[middle + 1]) / 2
end

const function run(library: any, scenario: any, frames: number)
	const fire = library.fire[scenario.name]
	const payloads = scenario.payloads
	const expected = frames * scenario.per_frame
	control:InvokeClient(player, "start", library.name, scenario.name)
	RunService.PreSimulation:Wait()

	flush_time = 0
	local call_time, sent = 0, 0
	for _ = 1, frames do
		const start = os.clock()
		for _ = 1, scenario.per_frame do
			sent += 1
			fire(player, payloads[(sent - 1) % #payloads + 1])
		end
		call_time += os.clock() - start
		RunService.PreSimulation:Wait()
	end
	const send_time = call_time + flush_time
	const result = control:InvokeClient(player, "stop", expected)
	assert(
		result.count == expected and result.wrong == 0,
		`{library.name} {scenario.name}: {result.count} of {expected}, {result.wrong} wrong`
	)
	return send_time / expected * 1e6, result.time / expected * 1e6, result.bytes / expected
end

--- Time of the markers alone
RunService.PreSimulation:Wait()
measuring = true
for _ = 1, 60 do
	RunService.PreSimulation:Wait()
end
const idle = flush_time / 60 * 1e6
assert(idle < 100, `The flush timer is wrong, it measured {idle} us without sending anything`)

const results: { [string]: { [string]: { send: { number }, receive: { number }, bytes: { number } } } } = {}
const errors: { string } = {}
for round = 0, ROUNDS do
	for _, scenario in scenarios do
		results[scenario.name] = results[scenario.name] or {}
		for offset = 1, #ORDER do
			--- The order changes every round, round 0 only warms up
			const library = libraries[ORDER[(offset + round) % #ORDER + 1]]
			if not library.fire[scenario.name] then
				continue
			end
			const success, send, receive, bytes = pcall(run :: any, library, scenario, if round == 0 then 5 else FRAMES)
			if not success then
				table.insert(errors, tostring(send))
			elseif round > 0 then
				const samples = results[scenario.name][library.name] or { send = {}, receive = {}, bytes = {} }
				results[scenario.name][library.name] = samples
				table.insert(samples.send, send)
				table.insert(samples.receive, receive)
				table.insert(samples.bytes, bytes)
			end
		end
	end
end

const lines = {
	"| Scenario | Library | Send (us) | Receive (us) | Bytes |",
	"|---|---|---:|---:|---:|",
}
for _, scenario in scenarios do
	for _, name in ORDER do
		const samples = results[scenario.name][name]
		if samples then
			table.insert(
				lines,
				string.format(
					"| %s | %s | %.2f (%.2f-%.2f) | %.2f (%.2f-%.2f) | %.1f |",
					scenario.name,
					name,
					median(samples.send),
					math.min(unpack(samples.send)),
					math.max(unpack(samples.send)),
					median(samples.receive),
					math.min(unpack(samples.receive)),
					math.max(unpack(samples.receive)),
					median(samples.bytes)
				)
			)
		end
	end
end
table.insert(lines, string.format("Idle flush: %.2f us per frame. Errors: %d", idle, #errors))
for _, message in errors do
	table.insert(lines, message)
end
const report = table.concat(lines, "\n")
print(report)
workspace:SetAttribute("BenchReport", report)
