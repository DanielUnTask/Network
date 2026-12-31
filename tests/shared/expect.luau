--!strict
--- Small test harness shared by both sides
const expect = {}

--- Deep comparison, numbers and vectors allow a small error
function expect.same(actual: any, expected: any, epsilon: number?): boolean
	const margin = epsilon or 0
	if typeof(actual) ~= typeof(expected) then
		return false
	elseif type(expected) == "number" then
		return actual == expected or math.abs(actual - expected) <= margin
	elseif typeof(expected) == "Vector3" then
		return (actual - expected).Magnitude <= margin
	elseif typeof(expected) == "CFrame" then
		return actual:FuzzyEq(expected, margin)
	elseif type(expected) == "buffer" then
		return buffer.tostring(actual) == buffer.tostring(expected)
	elseif type(expected) ~= "table" then
		return actual == expected
	end
	for key, value in expected do
		if not expect.same(actual[key], value, epsilon) then
			return false
		end
	end
	for key in actual do
		if expected[key] == nil then
			return false
		end
	end
	return true
end

function expect.fails(callback: () -> (), message: string)
	const success, reason = pcall(callback)
	assert(not success, "expected an error")
	assert(string.find(tostring(reason), message, 1, true), `unexpected error: {reason}`)
end

return expect
