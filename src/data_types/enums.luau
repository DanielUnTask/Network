--!strict
--- One enum, sent as the value of the item

--- Requires
const t = require("../types")
const create = require("./create")
const varint = require("./varint")
const constants = require("../constants")

const varint_size = varint.size :: (value: number) -> number

return function<E>(enum: E): t.EnumOf<E>
	const items: { [number]: any } = {}
	for _, item in (enum :: any):GetEnumItems() do
		items[item.Value] = item
	end

	return create<<any>>({
		name = `Enum.{enum}`,
		write = function(buff, offset, value, refs)
			if items[value.Value] ~= value then
				error(`[{constants.SCOPE_NAME}]: Enum.{enum} expected, got {value}`)
			end
			return varint.write(buff, offset, value.Value, refs)
		end,
		read = function(buff, offset, refs)
			const size, value = varint.read(buff, offset, refs)
			const item = items[value]
			if not item then
				error(`[{constants.SCOPE_NAME}]: Enum.{enum} has no item with value {value}`)
			end
			return size, item
		end,
		size = function(value)
			return varint_size(value.Value)
		end,
	}) :: any
end
