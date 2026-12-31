# How It Works

You do not need this page to use Network. It explains what happens inside, for when something surprises you.

## From one side to the other

```
Remotes.Damage:FireServer(25, position)
        │
        ▼
 1. Encode     the arguments are written into a buffer
        │
        ▼
 2. Queue      it waits with the other messages of the frame
        │
        ▼
 3. Flush      on Heartbeat, everything leaves in one FireServer
        │
        ▼
 4. Split      the other side separates the messages and finds the remote of each one
        │
        ▼
 5. Decode     the arguments are read, and checked
        │
        ▼
 6. Callbacks  what you connected runs
```

**The arguments are encoded when you fire**, not at the end of the frame. You can change a table right after sending it.

**The messages wait until the end of the frame.** Sending ten of them costs almost the same to Roblox as sending one.
On the server, each player has their own queue.

## What a message looks like

```
┌────────┬────────┬─────────────────────┐
│ id     │ length │ arguments           │
│ 1 byte │ 1 byte │ 25, position        │
└────────┴────────┴─────────────────────┘
```

The id says which remote it is. The length lets the other side skip a message that is wrong and go on with the next. Both
take more than one byte only when they go over 127.

So a `u8` and a `vec3` are 15 bytes: 2 of the header, 1 and 12.

## Names and ids

When the server creates a remote, it gives it a number and writes it as an attribute of the RemoteEvent, together with
its data types. The client reads the attribute to learn the number and to check that its definition is the same.

You can see them in the Explorer while playing, inside `Network.transport`:

| Instance | |
| --- | --- |
| `re_event` | The RemoteEvent, with one attribute per remote |
| `unre_event` | The UnreliableRemoteEvent |

As the names are attributes, they follow the rules of Roblox: letters, numbers and `_`, up to 100 characters, and they
cannot start with `RBX`.

## Order

The messages of normal remotes and requests arrive in the order in which they were sent, also between different remotes.
Unreliable ones have no order.

The callbacks run while the messages are read, one after another. If one yields or fails, the next ones run anyway. If
one does heavy work without yielding, the rest have to wait for it.

## Limits

| Limit | |
| --- | --- |
| Arguments of a remote | 8 |
| Messages kept without connections | 256 per remote |
| Time to answer a request | 30 seconds |
| Size of an unreliable message | 900 bytes |
| Nested tables in `any` and `tuple` | 64 |

All but the first one are in `src/constants.luau`.

## Speed

There is a comparison with other libraries in [the benchmarks](../../bench/README.md).

---

Previous: [Your Own Data Types](9-your-own-data-types.md) | [Documentation](../README.md)
