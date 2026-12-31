--!strict
--!optimize 2
--- Requires
const t = require("../types")

--- Types
type DataType<T = unknown> = t.DataType<T>
type Props<T = unknown> = {
	--- Shown in errors and compared between client and server
	name: string?,
	write: index<DataType<T>, "write">,
	read: index<DataType<T>, "read">,
	size: index<DataType<T>, "size">,
}

--- Constructor
return function<T>(props: Props<T>): DataType<T>
	return table.freeze({
		infer = (nil :: any) :: T,
		name = props.name or "custom",
		write = props.write,
		read = props.read,
		size = props.size,
	})
end
