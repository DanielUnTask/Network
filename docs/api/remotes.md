# Remotes

What `create()`, `client()` and `createSignals()` return. In the types, `A...` are the arguments of the definition and
`R...` the results.

- [ServerRemote](#serverremote)
- [ClientRemote](#clientremote)
- [ServerRequest](#serverrequest)
- [ClientRequest](#clientrequest)
- [Signal](#signal)
- [Connection](#connection)

## ServerRemote

A `ref()`, `use()` or `unreliable()` on the server.

| Method | |
| --- | --- |
| `FireClient(player, A...)` | Sends to a player |
| `FireFor({ player }, A...)` | Sends to a list of players |
| `FireAllClients(A...)` | Sends to everyone |
| `FireExcept(player, A...)` | Sends to everyone but that player |
| `FireFilter((player, A...) -> boolean, A...)` | Sends to the players for which the function returns true |
| `Connect((player, A...) -> ())` | Runs the function with every message. Returns a [Connection](#connection) |
| `Once((player, A...) -> ())` | The same, with the first message only |
| `Wait()` | Yields until the next message, and returns `player, A...` |
| `DisconnectAll()` | Removes all the connections |

- **Details**

    The messages for several players are encoded once and copied, unless they have instances. `FireAllClients()` is
    faster than calling `FireClient()` for each one.

    `FireFilter()` calls the function for all the players before it sends anything. It should not yield.

    Sending to a player that has left does nothing.

    `DisconnectAll()` also cancels the threads that are in `Wait()`.

## ClientRemote

A `ref()`, `use()` or `unreliable()` on the client.

| Method | |
| --- | --- |
| `FireServer(A...)` | Sends to the server |
| `Connect((A...) -> ())` | Runs the function with every message. Returns a [Connection](#connection) |
| `Once((A...) -> ())` | The same, with the first message only |
| `Wait()` | Yields until the next message, and returns `A...` |
| `DisconnectAll()` | Removes all the connections |

- **Details**

    On both sides, the messages that arrive before the first `Connect()`, `Once()` or `Wait()` are kept, up to 256.
    After that first one, a message without connections is lost.

## ServerRequest

A `request()` on the server.

| Method | |
| --- | --- |
| `SetCallback((player, A...) -> R...)` | Sets the function that answers |

- **Details**

    There is only one function, and a new one replaces it. It can yield.

    If it throws an error, the error is shown on the server and the client only knows that it failed.

## ClientRequest

A `request()` on the client.

| Method | |
| --- | --- |
| `CallSync(A...)` | Yields until the server answers, and returns `R...` |

- **Details**

    Throws an error when the function of the server fails, or when there is no answer in 30 seconds.

## Signal

What `createSignals()` returns. It is an object of [Signal](https://github.com/DanielUnTask/Signal).

| Method | |
| --- | --- |
| `Fire(A...)` | Runs the callbacks after the current thread |
| `FireImmediate(A...)` | Runs the callbacks before the next line |
| `Connect((A...) -> ())` | Runs the function every time. Returns a [Connection](#connection) |
| `Once((A...) -> ())` | The same, only the first time |
| `Wait()` | Yields until the next time, and returns `A...` |
| `GetConnections()` | A list with the connections |
| `DisconnectAll()` | Removes all the connections |
| `Destroy()` | Removes all the connections, and using it again throws an error |

## Connection

| Method | |
| --- | --- |
| `Disconnect()` | Stops running the function |
| `Destroy()` | The same as `Disconnect()` |

---

Previous: [Network](network.md) | [Documentation](../README.md) | Next: [Data Types](data-types.md)
