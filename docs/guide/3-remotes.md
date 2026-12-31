# Remotes

A remote sends messages between the server and the clients. The server creates them, and the clients ask for them by
their name.

```luau
--- Server
const Remotes = Network.create {
	Chat = Network.use(Network.string),
}
```

```luau
--- Client
const Remotes = Network.client {
	Chat = Network.ref(Network.string),
}
```

The key is the name of the remote. `use()` and `ref()` list what it carries, in order: up to 8
[data types](6-data-types.md).

> [!NOTE]
> `use` and `ref` are the same function. The two names are only there to read better on each side.

## Sending

From the client there is only one destination:

```luau
Remotes.Chat:FireServer("hello")
```

From the server there are five:

```luau
Remotes.Chat:FireClient(player, "only for you")
Remotes.Chat:FireFor({ player, friend }, "for this list")
Remotes.Chat:FireAllClients("for everyone")
Remotes.Chat:FireExcept(player, "for everyone else")
Remotes.Chat:FireFilter(isNear, "for those who pass the filter")
```

`FireFilter()` takes a function that decides who gets the message. It runs once per player, with the player and the same
arguments that you send:

```luau
Remotes.Explosion:FireFilter(function(player, position)
	const character = player.Character
	return character ~= nil and (character:GetPivot().Position - position).Magnitude < 200
end, Vector3.new(0, 5, 0))
```

An argument that does not fit throws an error in the line that sends it. For example, 300 in a `u8`.

## Receiving

On the server, the first argument is always the player that sent it:

```luau
Remotes.Chat:Connect(function(player, text)
	print(`{player.Name}: {text}`)
end)
```

On the client there is no player:

```luau
const connection = Remotes.Chat:Connect(function(text)
	print(text)
end)

connection:Disconnect()
```

`Once()` listens to a single message, and `Wait()` stops the thread until the next one:

```luau
const text = Remotes.Chat:Wait()
```

The messages that arrive before the first connection are not lost. They are kept, up to 256 per remote, and delivered
when something connects.

## Sharing the definitions

Writing the same thing on both sides gets old. Put it in a module that both can see:

```luau
--- ReplicatedStorage.Definitions
return {
	Chat = Network.ref(Network.string),
	Damage = Network.ref(Network.u8, Network.vec3),
}
```

```luau
--- Server
const Remotes = Network.create(Definitions)
```

```luau
--- Client
const Remotes = Network.client(Definitions)
```

If you write them twice and they do not match, `Network.client()` throws an error that says which remote is different:

```
[Network]: 'Chat' is (u8) on the client but (string) on the server
```

## When you do not know what comes

`Network.tuple` accepts any amount of any value, like a normal `RemoteEvent`:

```luau
Anything = Network.ref(Network.tuple)
```

It has to be the only argument. Use it to try things or for data that really changes, because it gives up the types, the
checks and part of the savings.

## Waiting for the server

`Network.client()` stops the thread until the server has created all the remotes it asks for. After 5 seconds it shows a
warning with the name that is missing, which usually is a typo.

`Network.start()` only waits for the server to start. You do not need to call it, because `create()` and `client()` do.

---

Previous: [Installation](2-installation.md) | [Documentation](../README.md) | Next: [Requests](4-requests.md)
