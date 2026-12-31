--!strict
--!optimize 2
--- Requires
const t = require("../types")
const create = require("./create")
const constants = require("../constants")

--- Types
type DataType<T = unknown> = t.DataType<T>

--- Constructor
const function refine<T>(source_type: DataType<T>)
	const value_read = source_type.read

	return function(refine_fn: (value: T) -> (boolean, string?)): DataType<T>
		return create<<T>>({
			--- Containers pack the plain `bool` in bits but not this one, another name makes both
			--- sides notice if only one of them refines it
			name = if source_type.name == "bool" then "refined bool" else source_type.name,
			write = source_type.write,
			read = @native function(buff, offset, refs)
				const size, value = value_read(buff, offset, refs)
				const success, reason = refine_fn(value)
				if not success then
					error(
						`[{constants.SCOPE_NAME}]: Failed to validate value '{tostring(value)}'{if reason
							then `: {reason}`
							else ""}`
					)
				end
				return size, value
			end,
			size = source_type.size,
		})
	end
end

return refine
