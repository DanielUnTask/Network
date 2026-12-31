--!strict
--- Local signals, nothing is encoded because they never leave this side

--- Requires
const Signal = require(script.Parent.Parent.Signal)
const t = require("./types")

return function<D>(definitions: D): t.Resolve<D, "signal">
	const signals = {}
	for name in definitions :: any do
		signals[name] = Signal.new()
	end
	return table.freeze(signals) :: any
end
