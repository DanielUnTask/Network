# Introduction

In Roblox, the server and the clients talk through instances: a `RemoteEvent` for each message, a `RemoteFunction` for
each question. They accept anything, so the editor cannot tell you what a remote expects, and every message carries more
bytes than it needs.

With Network you write what each remote carries, and it does the rest:

- **Types.** The editor completes the names and checks the arguments on both sides.
- **Less data.** A number from 0 to 255 takes one byte, and the names of the fields are never sent.
- **Checked messages.** A client cannot send a text where the server expects a number.
- **One RemoteEvent.** All the messages of a frame travel together, instead of one by one.

It has three parts:

- **Remotes** send messages between the server and the clients.
- **Requests** ask the server for something and wait for the answer. They replace `RemoteFunction`.
- **Signals** send messages inside the same side. They replace `BindableEvent`.

A small example. The server creates a remote:

```luau
const Remotes = Network.create {
	Damage = Network.use(Network.u8, Network.vec3),
}

Remotes.Damage:Connect(function(player, amount, position)
	print(`{player.Name} did {amount} of damage at {position}`)
end)
```

And the client uses it:

```luau
const Remotes = Network.client {
	Damage = Network.ref(Network.u8, Network.vec3),
}

Remotes.Damage:FireServer(25, Vector3.new(0, 5, 0))
```

Every example in these docs assumes this at the top:

```luau
const ReplicatedStorage = game:GetService("ReplicatedStorage")
const Network = require(ReplicatedStorage.Packages.Network)
```

---

[Documentation](../README.md) | Next: [Installation](2-installation.md)
