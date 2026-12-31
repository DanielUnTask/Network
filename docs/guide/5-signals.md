# Signals

A signal connects scripts of the same side, without sending anything over the network. Use it where you would use a
`BindableEvent`. For example, so that the shop tells the interface that the coins changed.

```luau
--- ReplicatedStorage.Signals
return Network.createSignals {
	CoinsChanged = Network.ref(Network.u32),
	RoundEnded = Network.ref(),
}
```

```luau
Signals.CoinsChanged:Connect(function(coins)
	print(`You have {coins} coins`)
end)

Signals.CoinsChanged:Fire(100)
```

They are objects of [Signal](https://github.com/DanielUnTask/Signal), with types.

> [!NOTE]
> The server and each client have their own signals. Firing one on the server does nothing on the clients.

## Differences with a remote

| | Signal | Remote |
| --- | --- | --- |
| Goes to | The same side | The other side |
| Tables | The same table, not a copy | A copy |
| Data types | Only for the editor, nothing is checked when it runs | Encoded and checked |
| Without connections | The message is lost | Up to 256 are kept |

As nothing is encoded, a signal can carry what a remote cannot, such as functions or tables with methods. Use
`Network.any` for those.

## Fire and FireImmediate

`Fire()` runs the callbacks after the current thread has finished. `FireImmediate()` runs them before the next line:

```luau
Signals.RoundEnded:Connect(function()
	print("2")
end)

Signals.RoundEnded:Fire()
print("1")
-- 1, 2
```

Use `Fire()` unless you need the result right away.

---

Previous: [Requests](4-requests.md) | [Documentation](../README.md) | Next: [Data Types](6-data-types.md)
