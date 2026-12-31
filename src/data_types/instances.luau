--!strict
--!optimize 2
--- Requires
const t = require("../types")
const create = require("./create")
const constants = require("../constants")

--- Constants
const CODECS = constants.CODECS
const MAX_REFS = 2 ^ 16 - 1

--- Values that cannot live in a buffer travel in `refs`, the buffer only stores their index.
--- Index 0 is nil
const ref = create<<any>>({
	name = "ref",
	write = function(buff, offset, value, refs)
		local index = 0
		if value ~= nil then
			index = #refs + 1
			if index > MAX_REFS then
				error(`[{constants.SCOPE_NAME}]: Too many instances in one frame`)
			end
			refs[index] = value
		end
		buffer.writeu16(buff, offset, index)
		return CODECS.SHORT
	end,
	read = function(buff, offset, refs)
		return CODECS.SHORT, refs[buffer.readu16(buff, offset)]
	end,
	size = CODECS.SHORT,
})

--- The receiver gets nil when the instance does not exist on its side
const instance = create<<Instance?>>({
	name = "instance",
	write = function(buff, offset, value, refs)
		if value ~= nil and typeof(value) ~= "Instance" then
			error(`[{constants.SCOPE_NAME}]: Instance expected, got {typeof(value)}`)
		end
		return ref.write(buff, offset, value, refs)
	end,
	read = function(buff, offset, refs)
		const size, value = ref.read(buff, offset, refs)
		return size, if typeof(value) == "Instance" then value else nil
	end,
	size = CODECS.SHORT,
})

--- An instance of a class, use `Network.instanceof<<Player>>("Player")` to give it a type.
--- The receiver gets nil when it does not exist or has another class
const function instanceof<T>(class_name: string): t.DataType<T?>
	return create<<any>>({
		name = `instanceof({class_name})`,
		write = function(buff, offset, value, refs)
			if value ~= nil and not (typeof(value) == "Instance" and (value :: any):IsA(class_name)) then
				error(`[{constants.SCOPE_NAME}]: {class_name} expected, got {typeof(value)}`)
			end
			return ref.write(buff, offset, value, refs)
		end,
		read = function(buff, offset, refs)
			const size, value = ref.read(buff, offset, refs)
			return size, if typeof(value) == "Instance" and (value :: any):IsA(class_name) then value else nil
		end,
		size = CODECS.SHORT,
	}) :: any
end

return table.freeze({
	ref = ref,
	instance = instance,
	instanceof = instanceof,
})
