--!strict
--- What is sent. Both sides build the same payloads because the seed is fixed

export type Scenario = {
	name: string,
	per_frame: number,
	--- Without a schema, ByteNet-Max cannot encode this
	untyped: boolean?,
	payloads: { any },
}

--- Different payloads, so that no library benefits from sending the same bytes again
const VARIANTS = 64

const function build(seed: number, create: (random: Random) -> any): { any }
	const random = Random.new(seed)
	const payloads = {}
	for index = 1, VARIANTS do
		payloads[index] = create(random)
	end
	return payloads
end

const function text(random: Random, length: number): string
	const characters = {}
	for index = 1, length do
		characters[index] = string.char(random:NextInteger(97, 122))
	end
	return table.concat(characters)
end

--- Multiples of 1/8 are exact in 32-bit floats
const function vector(random: Random): Vector3
	return Vector3.new(
		random:NextInteger(-8000, 8000) / 8,
		random:NextInteger(-8000, 8000) / 8,
		random:NextInteger(-8000, 8000) / 8
	)
end

const function list(random: Random, length: number, create: (random: Random) -> any): { any }
	const values = {}
	for index = 1, length do
		values[index] = create(random)
	end
	return values
end

const scenarios: { Scenario } = {
	{
		name = "Small",
		per_frame = 200,
		payloads = build(1, function(random)
			return { id = random:NextInteger(0, 255), name = text(random, 8), position = vector(random) }
		end),
	},
	{
		name = "Text",
		per_frame = 100,
		payloads = build(2, function(random)
			return text(random, 200)
		end),
	},
	{
		name = "Booleans",
		per_frame = 100,
		payloads = build(3, function(random)
			return list(random, 100, function()
				return random:NextNumber() < 0.5
			end)
		end),
	},
	{
		name = "Entities",
		per_frame = 20,
		payloads = build(4, function(random)
			return list(random, 50, function()
				return {
					id = random:NextInteger(0, 65535),
					health = random:NextInteger(0, 100),
					position = vector(random),
				}
			end)
		end),
	},
	{
		name = "Untyped",
		per_frame = 50,
		untyped = true,
		payloads = build(5, function(random)
			return {
				name = text(random, 8),
				alive = random:NextNumber() < 0.5,
				level = random:NextInteger(1, 60000),
				items = list(random, 10, function()
					return random:NextInteger(0, 255)
				end),
			}
		end),
	},
}

return scenarios
