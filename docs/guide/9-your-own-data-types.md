# Your Own Data Types

Most of the time a `struct` or a `refine()` is enough. Make a data type when you want to write the bytes yourself.

`Network.createType()` needs three things: how to write a value, how to read it, and how many bytes it takes.

```luau
--- A number from 0 to 1 in a single byte
const Percent = Network.createType<<number>>({
	name = "percent",
	size = 1,
	write = function(buff, offset, value)
		buffer.writeu8(buff, offset, math.round(value * 255))
		return 1
	end,
	read = function(buff, offset)
		return 1, buffer.readu8(buff, offset) / 255
	end,
})
```

- `write` puts the value at `offset`, and returns how many bytes it used.
- `read` returns how many bytes it used, and then the value.
- `size` has to be exactly what `write` returns. If they differ, sending throws an error.
- `name` is shown in the errors, and is what the client and the server compare. Give each data type its own.

Now it works like the others, also inside of them:

```luau
const Remotes = Network.create {
	Volume = Network.use(Percent),
	Levels = Network.use(Network.array(Percent)),
}
```

## A size that changes

When the size depends on the value, `size` is a function. This one writes a short text, with its length first:

```luau
const ShortText = Network.createType<<string>>({
	name = "short text",
	size = function(value)
		return 1 + #value
	end,
	write = function(buff, offset, value)
		assert(#value < 256, "the text is too long")
		buffer.writeu8(buff, offset, #value)
		buffer.writestring(buff, offset + 1, value)
		return 1 + #value
	end,
	read = function(buff, offset)
		const length = buffer.readu8(buff, offset)
		return 1 + length, buffer.readstring(buff, offset + 1, length)
	end,
})
```

## Using other data types

A data type is a table with these same functions, so you can call them. This one sends a class of your game as its id:

```luau
type Weapon = { id: number, name: string }

const Weapons: { [number]: Weapon } = {
	[1] = { id = 1, name = "Sword" },
	[2] = { id = 2, name = "Bow" },
}

const WeaponType = Network.createType<<Weapon>>({
	name = "weapon",
	size = Network.u16.size :: any,
	write = function(buff, offset, value, refs)
		return Network.u16.write(buff, offset, value.id, refs)
	end,
	read = function(buff, offset, refs)
		const size, id = Network.u16.read(buff, offset, refs)
		return size, assert(Weapons[id], "unknown weapon")
	end,
})
```

`refs` is the table where the instances travel. Pass it along even if you do not use it.

An error inside `read` discards the message, so it is a good place to reject what is not valid.

---

Previous: [Validation](8-validation.md) | [Documentation](../README.md) | Next: [How It Works](10-how-it-works.md)
