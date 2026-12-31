# Requests

A request is a question from a client to the server that waits for the answer. Use it where you would use a
`RemoteFunction`. It travels through the same RemoteEvent as everything else.

`Network.request()` takes two definitions: what is asked, and what is answered.

```luau
--- Server
const Remotes = Network.create {
	Buy = Network.request(
		Network.use(Network.string), -- the item
		Network.use(Network.bool, Network.u32) -- whether it was bought, and the coins left
	),
}

Remotes.Buy:SetCallback(function(player, item)
	print(`{player.Name} wants {item}`)
	return true, 50
end)
```

```luau
--- Client
const Remotes = Network.client {
	Buy = Network.request(Network.ref(Network.string), Network.ref(Network.bool, Network.u32)),
}

const bought, coins = Remotes.Buy:CallSync("Sword")
```

For a request without arguments, or without results, leave the definition empty: `Network.ref()`.

## When it goes wrong

`CallSync()` throws an error in two cases:

- the function of the server failed;
- there was no answer in 30 seconds.

Wrap it in a `pcall` if the game can go on without the answer:

```luau
const success, bought = pcall(function()
	return Remotes.Buy:CallSync("Sword")
end)

if not success then
	print("Try again later")
end
```

The client only learns that it failed. The real error is shown on the server, so nothing about your code leaks.

## Details

- `SetCallback()` keeps a single function. Calling it again replaces the previous one.
- The function can yield, for example to read a data store. Other requests are answered meanwhile.
- The requests that arrive before `SetCallback()` wait for it.
- Only the client can ask. The server should not depend on a client to answer: use two remotes instead.

---

Previous: [Remotes](3-remotes.md) | [Documentation](../README.md) | Next: [Signals](5-signals.md)
