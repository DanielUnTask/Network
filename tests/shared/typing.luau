--!strict
--- Never executed, luau-lsp checks it. Lines with `EXPECT ERROR` must fail
const Network = require(game:GetService("ReplicatedStorage").Packages.Network)

return function()
	const signals = Network.createSignals {
		Hello = Network.ref(Network.u8),
		Empty = Network.ref(),
	}
	signals.Hello:Fire(1)
	signals.Empty:Fire()
	signals.Hello:Connect(function(value)
		const _: number = value
	end)

	const definitions = {
		Any = Network.use(Network.tuple),
		Static = Network.use(Network.u8, Network.string, Network.vec3),
		Data = Network.use(Network.struct {
			hp = Network.u8,
			tags = Network.array(Network.struct { id = Network.string }),
			title = Network.optional(Network.string),
		}),
		Even = Network.use(Network.refine(Network.u8)(function(value)
			return value % 2 == 0, "not even"
		end)),
		Position = Network.unreliable(Network.vec3),
		Sequences = Network.unreliable(Network.numbersequence, Network.colorsequence),
		Shorts = Network.use(Network.vec2int16, Network.vec3int16),
		Action = Network.use(Network.variant { Damage = Network.u8, Heal = Network.struct { amount = Network.f32 } }),
		Key = Network.use(Network.enum(Enum.KeyCode), Network.set(Network.string)),
		Team = Network.use(Network.literal<<"red" | "blue">>("red", "blue")),
		Target = Network.use(Network.instanceof<<Player>>("Player"), Network.udim2, Network.tweeninfo),
		Get = Network.request(Network.use(Network.string), Network.ref(Network.u8, Network.string)),
	}

	const client = Network.client(definitions)
	client.Any:FireServer(1, "a", true)
	client.Static:FireServer(1, "a", Vector3.zero)
	client.Static:Connect(function(a, b, c)
		const _a: number, _b: string, _c: Vector3 = a, b, c
	end)
	client.Data:FireServer { hp = 1, tags = { { id = "a" } } }
	client.Data:Connect(function(data)
		const _hp: number = data.hp
		const _id: string = data.tags[1].id
		const _title: string? = data.title
	end)
	client.Even:FireServer(2)
	client.Sequences:FireServer(NumberSequence.new(1), ColorSequence.new(Color3.new()))
	client.Shorts:FireServer(Vector2int16.new(1, 2), Vector3int16.new(1, 2, 3))
	client.Position:FireServer(Vector3.zero)
	client.Action:FireServer { kind = "Damage", value = 5 }
	client.Action:Connect(function(action)
		if action.kind == "Damage" then
			const _damage: number = action.value
		else
			const _heal: number = action.value.amount
		end
	end)
	client.Key:FireServer(Enum.KeyCode.E, { a = true })
	client.Key:Connect(function(key)
		const _key: Enum.KeyCode = key
	end)
	client.Team:FireServer("red")
	client.Target:Connect(function(target, size, info)
		const _target: Player?, _size: UDim2, _info: TweenInfo = target, size, info
	end)
	const amount, name = client.Get:CallSync("x")
	const _amount: number, _name: string = amount, name

	const server = Network.create(definitions)
	server.Static:FireAllClients(1, "a", Vector3.zero)
	server.Static:Connect(function(player, a)
		const _id: number, _a: number = player.UserId, a
	end)
	server.Static:FireFor({}, 1, "a", Vector3.zero)
	server.Static:FireFilter(function(player, id, text, position)
		const _id: number, _text: string, _x: number = id, text, position.X
		return player.UserId > 0
	end, 1, "a", Vector3.zero)
	server.Get:SetCallback(function(player, key)
		return #key, player.Name
	end)

	signals.Hello:Fire("no") -- EXPECT ERROR
	client.Static:FireServer("no", "a", Vector3.zero) -- EXPECT ERROR
	client.Data:FireServer { hp = "no", tags = {} } -- EXPECT ERROR
	client.Position:FireServer(5) -- EXPECT ERROR
	client.Action:FireServer { kind = "Nope", value = 5 } -- EXPECT ERROR
	client.Key:FireServer(Enum.Material.Neon, {}) -- EXPECT ERROR
	client.Team:FireServer("green") -- EXPECT ERROR
	client.Get:CallSync(5) -- EXPECT ERROR
	client.Nope:FireServer() -- EXPECT ERROR
	server.Static:FireAllClients(1, 2, Vector3.zero) -- EXPECT ERROR
	server.Static:FireFilter(function(_player)
		return true
	end, "no", "a", Vector3.zero) -- EXPECT ERROR
	server.Static:FireFor(5, 1, "a", Vector3.zero) -- EXPECT ERROR
	const _bad: string = client.Get:CallSync("x") -- EXPECT ERROR
	server.Get:SetCallback(function()
		return "no", "a" -- EXPECT ERROR
	end)
	Network.createSignals { Bad = definitions.Get } -- EXPECT ERROR
end
