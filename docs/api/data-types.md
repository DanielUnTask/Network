# Data Types

All of them are in `Network`, such as `Network.u8`. To choose one, see
[the guide](../guide/6-data-types.md#which-one-to-use).

- [Numbers](#numbers)
- [Primitives](#primitives)
- Containers: [optional()](#optional) [array()](#array) [map()](#map) [set()](#set) [struct()](#struct)
  [literal()](#literal) [variant()](#variant)
- [Vectors and CFrames](#vectors-and-cframes)
- [Colors and sequences](#colors-and-sequences)
- [Instances and enums](#instances-and-enums)
- [Other types of Roblox](#other-types-of-roblox)
- [Dynamic](#dynamic)

## Numbers

| Data type | Bytes | Range |
| --- | --- | --- |
| `u8` | 1 | 0 to 255 |
| `u16` | 2 | 0 to 65,535 |
| `u24` | 3 | 0 to 16,777,215 |
| `u32` | 4 | 0 to 4,294,967,295 |
| `i8` | 1 | -128 to 127 |
| `i16` | 2 | -32,768 to 32,767 |
| `i24` | 3 | -8,388,608 to 8,388,607 |
| `i32` | 4 | -2,147,483,648 to 2,147,483,647 |
| `varint` | 1 to 5 | The one of `u32`. Up to 127 takes 1 byte, and up to 16,383 takes 2 |
| `zigzag` | 1 to 5 | The one of `i32`. From -64 to 63 takes 1 byte |
| `f16` | 2 | Decimals up to 65,504, with around 3 digits |
| `f32` | 4 | Decimals with around 7 digits |
| `f64` | 8 | Any number of Luau, exact |
| `integer(min, max)` | 1 to 4 | Integers between two limits, with the fewest bytes possible |
| `quantized(min, max, bytes?)` | 1, 2 or 3 | Decimals between two limits. 2 bytes by default |

- **Details**

    An integer that is out of range, or has decimals, throws an error when it is sent.

    `quantized` rounds to 255, 65,535 or 16,777,215 steps, depending on its bytes. What is outside of the limits becomes
    the closest limit.

- **Example**

    ```luau
    const Level = Network.integer(1, 100) -- 1 byte
    const Volume = Network.quantized(0, 1, 1) -- 1 byte, in steps of 0.004
    ```

## Primitives

| Data type | Bytes | Value |
| --- | --- | --- |
| `bool` | 1 | `boolean` |
| `string` | 1 + length | `string` |
| `buffer` | 1 + length | `buffer` |
| `nothing` | 0 | `nil`, for the kinds of a `variant` without a value |

- **Details**

    `bool` takes 1 bit inside `array(bool)`, and in a `struct` with two or more.

    The length of a `string` or a `buffer` takes 1 byte up to 127, and 2 up to 16,383.

## optional()

A value that can be nil.

- **Type**

    ```luau
    function optional<T>(value: DataType<T>): DataType<T?>
    ```

- **Bytes**

    1, plus the value if there is one.

## array()

A list.

- **Type**

    ```luau
    function array<T>(value: DataType<T>): DataType<{ T }>
    ```

- **Bytes**

    1 for the length, 2 from 128 elements on, plus the elements. `array(bool)` puts 8 of them in each byte.

- **Details**

    The list cannot have nil in the middle. For that, use a `map` with `u8` or `varint` keys.

## map()

A table with keys that are not known beforehand.

- **Type**

    ```luau
    function map<K, V>(key: DataType<K>, value: DataType<V>): DataType<{ [K]: V }>
    ```

- **Bytes**

    1 for the length, 2 from 128 pairs on, plus the keys and the values.

- **Example**

    ```luau
    const Prices = Network.map(Network.string, Network.u32)
    -- { Sword = 50, Bow = 75 }
    ```

## set()

A table that only says which values are in it.

- **Type**

    ```luau
    function set<T>(value: DataType<T>): DataType<{ [T]: boolean }>
    ```

- **Bytes**

    1 for the length, 2 from 128 values on, plus the values.

- **Details**

    The keys whose value is false are not sent.

- **Example**

    ```luau
    const Unlocked = Network.set(Network.string)
    -- { Forest = true, Desert = true }
    ```

## struct()

A table with fixed fields.

- **Type**

    ```luau
    function struct<F>(fields: F): DataType<{ [keyof<F>]: Infer<F[...]> }>
    ```

- **Bytes**

    The ones of its fields. The names are not sent. Two or more `bool` fields share their bytes, 8 in each one.

- **Example**

    ```luau
    const Item = Network.struct {
        id = Network.u16,
        name = Network.string,
        note = Network.optional(Network.string),
    }
    -- { id: number, name: string, note: string? }
    ```

## literal()

One of the values you give it.

- **Type**

    ```luau
    function literal<T>(...: T): DataType<T>
    ```

- **Bytes**

    1. It takes up to 256 values.

- **Details**

    Both sides need the same values in the same order.

    The type is `string` or `number` unless you write the exact one.

- **Example**

    ```luau
    const Team = Network.literal<<"red" | "blue">>("red", "blue")
    ```

## variant()

One of several data types.

- **Type**

    ```luau
    function variant<V>(kinds: V): DataType<{ kind: "name", value: T } | ...>
    ```

- **Bytes**

    1 for the kind, plus the value. It takes up to 256 kinds.

- **Example**

    ```luau
    const Action = Network.variant {
        Damage = Network.u8,
        Heal = Network.struct { amount = Network.f32 },
        Leave = Network.nothing,
    }
    -- { kind = "Damage", value = 25 }
    -- { kind = "Leave" }
    ```

## Vectors and CFrames

| Data type | Bytes | Value |
| --- | --- | --- |
| `vec2` | 8 | `Vector2` |
| `vec3` | 12 | `Vector3` |
| `vec2f16` | 4 | `Vector2` with around 3 digits |
| `vec3f16` | 6 | `Vector3` with around 3 digits |
| `vec2int16` | 4 | `Vector2int16` |
| `vec3int16` | 6 | `Vector3int16` |
| `cframe` | 24 | `CFrame` |
| `cframecompact` | 18 | `CFrame` with the exact position, and a rotation error under 0.05 degrees |

- **Details**

    With `f16`, the farther from 0 the less precise: an error of up to 0.03 at 100, and of 0.25 at 1,000. It is good for
    directions and distances, and not for positions in a big map.

## Colors and sequences

| Data type | Bytes | Value |
| --- | --- | --- |
| `color3` | 3 | `Color3` with 256 steps per channel |
| `color3f16` | 6 | `Color3` with more precision, and values over 1 |
| `brickcolor` | 2 | `BrickColor` |
| `numbersequence` | 1 + 12 per keypoint | `NumberSequence` |
| `colorsequence` | 1 + 7 per keypoint | `ColorSequence` with 256 steps per channel |
| `numberrange` | 8 | `NumberRange` |

## Instances and enums

| Data type | Bytes | Value |
| --- | --- | --- |
| `instance` | 2 | `Instance?` |
| `instanceof(class)` | 2 | The class you write, or nil |
| `enum(Enum.X)` | 1 to 5 | An item of that enum |

- **Details**

    The value of an instance is nil when it does not exist on the side that receives, or when `instanceof` gets one of
    another class. Roblox adds a few bytes for each one, outside the buffer.

    Almost all the enums take 1 or 2 bytes.

- **Example**

    ```luau
    const Target = Network.instanceof<<BasePart>>("BasePart")
    const Key = Network.enum(Enum.KeyCode)
    ```

## Other types of Roblox

| Data type | Bytes | Value |
| --- | --- | --- |
| `udim` | 8 | `UDim` |
| `udim2` | 16 | `UDim2` |
| `rect` | 16 | `Rect` |
| `font` | 4 + family | `Font` |
| `ray` | 24 | `Ray` |
| `region3` | 24 | `Region3` |
| `region3int16` | 12 | `Region3int16` |
| `pathwaypoint` | 14 + label | `PathWaypoint` |
| `physicalproperties` | 24 | `PhysicalProperties` |
| `datetime` | 8 | `DateTime` |
| `tweeninfo` | 15 | `TweenInfo` |
| `faces` | 1 | `Faces` |
| `axes` | 1 | `Axes` |

## Dynamic

| Data type | Bytes | Value |
| --- | --- | --- |
| `any` | 1 + value | Anything that Roblox can send |
| `tuple` | 1 + values | Any amount of `any`. It is not a data type: it has to be the only argument |

- **Details**

    The first byte says what the value is. Integers from 0 to 127 fit in that same byte.

    The tables can have up to 64 levels, and any kind of keys. A table that contains itself, a function or a thread
    throws an error.

    The names of the fields are sent, unlike in a `struct`.

---

Previous: [Remotes](remotes.md) | [Documentation](../README.md) | Next: [Types](types.md)
