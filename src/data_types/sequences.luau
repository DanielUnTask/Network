--!strict
--!optimize 2
--- Both start with the amount of keypoints in one byte, Roblox allows 20

--- Requires
const create = require("./create")
const colors = require("./colors")
const constants = require("../constants")

--- Constants
const BYTE = constants.CODECS.BYTE
const FLOAT = constants.CODECS.FLOAT
const COLOR3_SIZE = colors.color3.size :: number

--- Time, value and envelope
const NUMBER_KEYPOINT_SIZE = FLOAT * 3
--- Time and color
const COLOR_KEYPOINT_SIZE = FLOAT + COLOR3_SIZE

const numbersequence = create<<NumberSequence>>({
	name = "numbersequence",
	write = @native function(buff, offset, value)
		const keypoints = value.Keypoints
		buffer.writeu8(buff, offset, #keypoints)
		local cursor = offset + BYTE
		for _, keypoint in keypoints do
			buffer.writef32(buff, cursor, keypoint.Time)
			buffer.writef32(buff, cursor + FLOAT, keypoint.Value)
			buffer.writef32(buff, cursor + FLOAT * 2, keypoint.Envelope)
			cursor += NUMBER_KEYPOINT_SIZE
		end
		return cursor - offset
	end,
	read = @native function(buff, offset)
		const count = buffer.readu8(buff, offset)
		const keypoints: { NumberSequenceKeypoint } = table.create(count) :: any
		local cursor = offset + BYTE
		for index = 1, count do
			keypoints[index] = NumberSequenceKeypoint.new(
				buffer.readf32(buff, cursor),
				buffer.readf32(buff, cursor + FLOAT),
				buffer.readf32(buff, cursor + FLOAT * 2)
			)
			cursor += NUMBER_KEYPOINT_SIZE
		end
		return cursor - offset, NumberSequence.new(keypoints)
	end,
	size = function(value)
		return BYTE + #value.Keypoints * NUMBER_KEYPOINT_SIZE
	end,
})

--- Colors use 8 bits per channel, like `color3`
const colorsequence = create<<ColorSequence>>({
	name = "colorsequence",
	write = @native function(buff, offset, value, refs)
		const keypoints = value.Keypoints
		buffer.writeu8(buff, offset, #keypoints)
		local cursor = offset + BYTE
		for _, keypoint in keypoints do
			buffer.writef32(buff, cursor, keypoint.Time)
			colors.color3.write(buff, cursor + FLOAT, keypoint.Value, refs)
			cursor += COLOR_KEYPOINT_SIZE
		end
		return cursor - offset
	end,
	read = @native function(buff, offset, refs)
		const count = buffer.readu8(buff, offset)
		const keypoints: { ColorSequenceKeypoint } = table.create(count) :: any
		local cursor = offset + BYTE
		for index = 1, count do
			const _, color = colors.color3.read(buff, cursor + FLOAT, refs)
			keypoints[index] = ColorSequenceKeypoint.new(buffer.readf32(buff, cursor), color)
			cursor += COLOR_KEYPOINT_SIZE
		end
		return cursor - offset, ColorSequence.new(keypoints)
	end,
	size = function(value)
		return BYTE + #value.Keypoints * COLOR_KEYPOINT_SIZE
	end,
})

return table.freeze({
	numbersequence = numbersequence,
	colorsequence = colorsequence,
})
