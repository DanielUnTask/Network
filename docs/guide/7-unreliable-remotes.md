# Unreliable Remotes

A normal remote always arrives, and in order. If a message is lost on the way, the next ones wait until it is sent
again. For data that changes all the time that is a waste: the old position of a character is useless once there is a
new one.

`Network.unreliable()` is like `ref()`, but its messages can be lost or arrive in another order:

```luau
const Remotes = Network.create {
	AimAt = Network.unreliable(Network.vec3),
}
```

The rest is the same: `Connect()`, `FireAllClients()` and the other methods.

## When to use it

| Use it for | Do not use it for |
| --- | --- |
| Positions and rotations | Purchases |
| Where a player is aiming | Damage |
| Visual effects | Anything that happens only once and matters |

Ask yourself what happens if a message never arrives. If the answer is "nothing, another one comes soon", it can be
unreliable.

## Limits

- A message can take 900 bytes at most, and sending a bigger one throws an error. Roblox drops the packets over 1000.
- The messages of a frame that do not fit in one packet are split into several, so you can send many small ones.
- A [request](4-requests.md) cannot be unreliable.

---

Previous: [Data Types](6-data-types.md) | [Documentation](../README.md) | Next: [Validation](8-validation.md)
