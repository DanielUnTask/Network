# Network Documentation

Network is a typed networking library for Roblox. It sends everything through one RemoteEvent, encoded into buffers.

## Guide

Read it in order the first time. It assumes you know what a `RemoteEvent` is. If you do not, start with
[the page of Roblox about them](https://create.roblox.com/docs/scripting/events/remote).

1. [Introduction](guide/1-introduction.md)
2. [Installation](guide/2-installation.md)
3. [Remotes](guide/3-remotes.md)
4. [Requests](guide/4-requests.md)
5. [Signals](guide/5-signals.md)
6. [Data Types](guide/6-data-types.md)
7. [Unreliable Remotes](guide/7-unreliable-remotes.md)
8. [Validation](guide/8-validation.md)
9. [Your Own Data Types](guide/9-your-own-data-types.md)
10. [How It Works](guide/10-how-it-works.md)

## API

| Page | Contents |
| --- | --- |
| [Network](api/network.md) | `create` `client` `createSignals` `ref` `request` and the rest of the functions |
| [Remotes](api/remotes.md) | The methods of what `create`, `client` and `createSignals` return |
| [Data Types](api/data-types.md) | `u8` `string` `struct` `variant` `cframe` and the rest, with their size |
| [Types](api/types.md) | `Infer` `DataType` `ClientRemote` and the other types |
