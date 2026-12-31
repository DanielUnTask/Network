# Data Types

A data type says what a value is and how it is written into the buffer. The smaller the type, the less data is sent.

All of them, with their size, are in the [API](../api/data-types.md). This page helps you to choose.

## Which one to use

| To send | Use |
| --- | --- |
| Health, a level, a slot: 0 to 255 | `u8` |
| Coins or a score | `u32` |
| An amount that is almost always small | `varint` |
| Something that can be negative | `i8` `i16` `i32` `zigzag` |
| A number between two limits you know | `integer(min, max)` |
| A decimal between two limits, such as a volume | `quantized(min, max)` |
| Any decimal | `f32`, or `f64` if you need all the digits |
| Yes or no | `bool` |
| A text | `string` |
| A position | `vec3`, or `vec3f16` if it does not have to be exact |
| The position and rotation of a character | `cframecompact` |
| A player, a part | `instanceof(class)` |
| A key, a material | `enum(Enum.KeyCode)` |
| One of a few names | `literal(...)` |
| Something that can be missing | `optional(T)` |
| No idea | `any` |

The letters of the numbers are `u` for the ones without a sign, `i` for the ones with it, and `f` for decimals. The
number is how many bits they take: a `u8` is one byte.

## Tables

`struct` is a table with fixed fields. Their names are not sent, so long names cost nothing:

```luau
const Item = Network.struct {
	id = Network.u16,
	name = Network.string,
	equipped = Network.bool,
	note = Network.optional(Network.string),
}
```

`array` is a list, `map` has keys that you do not know beforehand, and `set` only cares about which values are in it:

```luau
const Inventory = Network.array(Item)
const Prices = Network.map(Network.string, Network.u32)
const Unlocked = Network.set(Network.string)
```

Data types are values, so you can store them and put them inside each other. The type of the result comes along:

```luau
type Item = Network.Infer<typeof(Item)>
-- { id: number, name: string, equipped: boolean, note: string? }
```

## Several shapes in one remote

`variant` is for messages that can be different things. The value has a `kind`, with the name, and a `value`:

```luau
const Remotes = Network.create {
	Action = Network.use(Network.variant {
		Attack = Network.instanceof<<Player>>("Player"),
		Move = Network.vec3,
		Jump = Network.nothing,
	}),
}

Remotes.Action:Connect(function(player, action)
	if action.kind == "Move" then
		print(action.value.Magnitude) -- here Luau knows that it is a Vector3
	end
end)
```

## Instances

Instances cannot go inside a buffer. They travel next to it, and the buffer only says which one it is.

An instance can exist on one side and not on the other, for example if it is far away with streaming. That is why
`instance` and `instanceof` can always give you `nil`:

```luau
Remotes.Target:Connect(function(player, target)
	if not target then
		return
	end
	print(target.Name)
end)
```

## Types you write by hand

Luau cannot work out the exact type of two of them. Write it between `<<` and `>>`:

```luau
const Target = Network.instanceof<<Player>>("Player") -- Player?
const Team = Network.literal<<"red" | "blue">>("red", "blue") -- "red" | "blue"
```

Without it, `literal` works the same but its type is `string`.

---

Previous: [Signals](5-signals.md) | [Documentation](../README.md) | Next: [Unreliable Remotes](7-unreliable-remotes.md)
