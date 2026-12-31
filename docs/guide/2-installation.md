# Installation

Network needs [Signal](https://github.com/DanielUnTask/Signal) 0.1.10, and looks for it right next to itself. Wally takes
care of it. If you copy the files, they have to be like this:

```
ReplicatedStorage
└── Packages
    ├── Network
    └── Signal
```

> [!WARNING]
> Put it somewhere that clients can see, like `ReplicatedStorage`. The server creates the RemoteEvent inside the
> package, so in `ServerScriptService` the clients would never find it.

## With Wally

Add it to the `wally.toml` of your game and run `wally install`. Signal is installed with it:

```toml
[dependencies]
Network = "danieluntask/network@0.0.9"
```

## Without Wally

1. Download `NetworkPackage.rbxm` from [the latest release](https://github.com/DanielUnTask/Network/releases/latest).
2. In Studio, right-click `ReplicatedStorage`, choose **Insert from File** and select it.

It is a `Packages` folder with Network, Signal and their types. If you already have one, move `Network` and the contents
of `_Index` into yours.

## From the repository

1. Add Signal to the `wally.toml` of your game and run `wally install`:

    ```toml
    [dependencies]
    Signal = "danieluntask/signal@0.1.10"
    ```

2. Add Network as a submodule, or copy the repository into your project:

    ```bash
    git submodule add https://github.com/DanielUnTask/Network.git Submodules/Network
    ```

3. Put its `src` folder next to Signal in your Rojo project:

    ```json
    "Packages": {
      "$path": "Packages",
      "Network": {
        "$path": "Submodules/Network/src"
      }
    }
    ```

## Types

Wally does not export the types of the packages it installs. To get them, run
[wally-package-types](https://github.com/JohnnyMorganz/wally-package-types) after `wally install`.

Network is written for the new Luau type solver. Without it the code runs the same, but nothing is checked or completed.
In VS Code, turn it on with the setting `luau-lsp.fflags.enableNewSolver`.

It works in `--!strict` and in `--!nonstrict`.

---

Previous: [Introduction](1-introduction.md) | [Documentation](../README.md) | Next: [Remotes](3-remotes.md)
