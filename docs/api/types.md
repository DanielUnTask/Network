# Types

## Infer

The type of the value of a data type.

```luau
type Infer<T> = index<T, "infer">
```

```luau
const Item = Network.struct { id = Network.u16, name = Network.string }

type Item = Network.Infer<typeof(Item)>
-- { id: number, name: string }
```

Nothing has a field `infer` when the game runs. It is only for the types.

## DataType

What [`createType()`](network.md#createtype) returns, and what every data type is.

```luau
type DataType<T> = {
    read infer: T,
    read name: string,
    read size: number | (value: T) -> number,
    read write: (buff: buffer, offset: number, value: T, refs: { [any]: any }) -> number,
    read read: (buff: buffer, offset: number, refs: { [any]: any }) -> (number, T),
}
```

## Remotes

To write the type of a remote, for example in the parameter of a function. Give them the types of the arguments:

```luau
const function sendTwice(remote: Network.ClientRemote<number, string>)
    remote:FireServer(1, "a")
    remote:FireServer(2, "b")
end
```

| Type | |
| --- | --- |
| `ServerRemote<A...>` | [ServerRemote](remotes.md#serverremote) |
| `ClientRemote<A...>` | [ClientRemote](remotes.md#clientremote) |
| `ServerRequest<A..., R...>` | [ServerRequest](remotes.md#serverrequest) |
| `ClientRequest<A..., R...>` | [ClientRequest](remotes.md#clientrequest) |
| `Signal<A...>` | [Signal](remotes.md#signal) |
| `Connection<A...>` | [Connection](remotes.md#connection) |

The requests have two groups, so they need parentheses:

```luau
type Buy = Network.ClientRequest<(string), (boolean, number)>
```

---

Previous: [Data Types](data-types.md) | [Documentation](../README.md)
