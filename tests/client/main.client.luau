--!strict
const ReplicatedStorage = game:GetService("ReplicatedStorage")
const Network = require(ReplicatedStorage.Packages.Network)
const definitions = require(ReplicatedStorage.Shared.remotes)
const expect = require(ReplicatedStorage.Shared.expect)

Network.start()
const remotes = Network.client(definitions)

const function test(name: string, callback: () -> ())
	local success, reason = false, "timed out" :: any
	const thread = coroutine.running()
	const worker = task.spawn(function()
		success, reason = pcall(callback)
		task.defer(thread)
	end)
	const timeout = task.delay(8, function()
		task.cancel(worker)
		task.spawn(thread)
	end)
	coroutine.yield()
	if coroutine.status(timeout) == "suspended" then
		task.cancel(timeout)
	end
	remotes.Report:FireServer(name, success, tostring(reason))
end

test("tuple", function()
	remotes.Any:FireServer(1, nil, "text", { a = { 1, 2 }, b = workspace }, Vector3.one, nil)
	const values = table.pack(remotes.Any:Wait())
	assert(values.n == 6, `got {values.n} values`)
	assert(expect.same({ values[1], values[3], values[4], values[5] }, { 1, "text", { a = { 1, 2 }, b = workspace }, Vector3.one }), "wrong values")
end)

test("static", function()
	remotes.Static:FireServer(200, "hello", Vector3.new(1, 2, 3))
	const number, text, vector = remotes.Static:Wait()
	assert(number == 200 and text == "hello" and vector == Vector3.new(1, 2, 3), "wrong values")
end)

test("messages keep their order", function()
	const received = {}
	const connection = remotes.Static:Connect(function(number)
		table.insert(received, number)
	end)
	for index = 1, 100 do
		remotes.Static:FireServer(index, "", Vector3.zero)
	end
	while #received < 100 do
		task.wait()
	end
	connection:Disconnect()
	for index, value in received do
		assert(index == value, "wrong order")
	end
end)

--- 200 messages need several packets, losing a few is allowed
test("unreliable", function()
	const received = {}
	const connection = remotes.Position:Connect(function(index, position)
		assert(position.X == index, "wrong position")
		received[index] = true
	end)
	for index = 1, 200 do
		remotes.Position:FireServer(index, Vector3.new(index, 0, 0))
	end
	task.wait(1)
	connection:Disconnect()
	local count = 0
	for _ in received do
		count += 1
	end
	assert(count > 150, `only {count} of 200 arrived`)
	expect.fails(function()
		remotes.Blob:FireServer(string.rep("x", 1000))
	end, "limited to")
end)

test("struct", function()
	const profile = {
		coins = 70000,
		tags = { "vip", "beta" },
		title = nil :: string?,
		stats = { speed = 1.5 } :: { [string]: number },
	}
	remotes.Profile:FireServer(profile)
	assert(expect.same(remotes.Profile:Wait(), profile), "wrong profile")
end)

test("instances, missing ones and pending messages", function()
	remotes.Empty:FireServer()
	remotes.Empty:Wait()
	--- `Instances` arrived before this line, it was kept
	const first, missing, player = remotes.Instances:Wait()
	assert(first == workspace, "first instance")
	assert(missing == nil, "missing instance")
	assert(player == game:GetService("Players").LocalPlayer, "instance after a missing one")
end)

test("refined on the server", function()
	remotes.Refined:FireServer(50)
	remotes.Refined:FireServer(5)
	assert(remotes.Refined:Wait() == 5, "the invalid message was not ignored")
end)

test("errors when the arguments are wrong", function()
	expect.fails(function()
		remotes.Static:FireServer(300, "", Vector3.zero)
	end, "u8 expects")
	expect.fails(function()
		(remotes.Static :: any):FireServer(1, 5, Vector3.zero)
	end, "string expected")
end)

test("call", function()
	const results = {}
	for index = 1, 5 do
		task.spawn(function()
			const double, text = remotes.Double:CallSync(-index)
			results[index] = `{double} {text}`
		end)
	end
	while #results < 5 do
		task.wait()
	end
	assert(expect.same(results, { "-2 -1", "-4 -2", "-6 -3", "-8 -4", "-10 -5" }), "wrong results")
end)

test("call errors without leaking the reason", function()
	const success, reason = pcall(function()
		return remotes.Fail:CallSync()
	end)
	assert(not success and not string.find(tostring(reason), "secret", 1, true), tostring(reason))
end)

test("call with tuple", function()
	const values = table.pack(remotes.Echo:CallSync(1, nil, "a", nil))
	assert(values.n == 4 and values[1] == 1 and values[3] == "a", "wrong values")
end)

test("events run before a later request", function()
	for value = 1, 5 do
		remotes.Mark:FireServer(value)
		assert(remotes.ReadMark:CallSync() == value, "the request ran before the event")
	end
end)

test("a callback that errors does not affect the others", function()
	remotes.Broken:FireServer(1)
	remotes.Broken:FireServer(2)
	assert(remotes.Broken:Wait() == 1, "first message")
	assert(remotes.Broken:Wait() == 2, "second message")
end)

test("two threads waiting in a loop", function()
	local resumed = 0
	for _ = 1, 2 do
		task.spawn(function()
			for _ = 1, 100 do
				remotes.Mark:Wait()
				resumed += 1
			end
		end)
	end
	remotes.Echo:CallSync("mark")
	remotes.Echo:CallSync()
	assert(resumed == 2, `resumed {resumed} times`)
end)

test("fire filter and fire for", function()
	const received = {}
	const connection = remotes.Filtered:Connect(function(number)
		table.insert(received, number)
	end)
	remotes.Filtered:FireServer(0, "")
	while received[#received] ~= 100 do
		task.wait()
	end
	connection:Disconnect()
	assert(expect.same(received, { 2, 4, 6, 100 }), table.concat(received, ","))
end)

test("same remote twice", function()
	assert(Network.client({ Static = definitions.Static }).Static == remotes.Static :: any, "the remote was created twice")
end)

test("different definitions", function()
	expect.fails(function()
		Network.client { Static = Network.ref(Network.string) }
	end, "on the client but")
end)

remotes.Done:FireServer()
