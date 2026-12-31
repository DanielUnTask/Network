--!strict
--!optimize 2
--- Messages waiting for the next flush. Each one is stored as:
---   id (varint) | length (varint) | payload

--- Requires
const varint = require("../data_types/varint")
const constants = require("../constants")
const pack = require("../pack")

--- Types
export type Queue = {
	Data: buffer,
	Offset: number,
	Refs: { any },
	--- Refs of finished messages, anything after them was left by a message that failed
	RefCount: number,
}

--- Constants
const SCOPE_NAME = constants.SCOPE_NAME
--- Two varints
const MAX_HEADER = 10

const varint_size = varint.size :: (value: number) -> number

const function grow(self: Queue, needed: number)
	local capacity = buffer.len(self.Data)
	while capacity < needed do
		capacity *= 2
	end
	const data = buffer.create(capacity)
	buffer.copy(data, 0, self.Data, 0, self.Offset)
	self.Data = data
end

const function discard_failed_refs(self: Queue)
	const refs = self.Refs
	for index = #refs, self.RefCount + 1, -1 do
		refs[index] = nil
	end
end

const function new(): Queue
	return {
		Data = buffer.create(constants.QUEUE_CAPACITY),
		Offset = 0,
		Refs = {},
		RefCount = 0,
	}
end

--- Bytes that `push` will add
const function measure(id: number, payload: pack.Pack, ...: any): number
	const size = payload.fixed_size or payload.size(...)
	return varint_size(id) + varint_size(size) + size
end

const write_header = @native function(data: buffer, start: number, id: number, size: number): number
	local offset = start
	if id < 128 then
		buffer.writeu8(data, offset, id)
		offset += 1
	else
		offset += varint.write(data, offset, id, nil :: any)
	end
	if size < 128 then
		buffer.writeu8(data, offset, size)
		return offset + 1
	end
	return offset + varint.write(data, offset, size, nil :: any)
end

--- Returns true when the message used no refs, its bytes can then be copied to other queues.
--- The queue only advances at the end, so a message that errors leaves no trace
const function push(self: Queue, id: number, payload: pack.Pack, ...: any): boolean
	const refs = self.Refs
	const ref_count = self.RefCount
	if #refs > ref_count then
		discard_failed_refs(self)
	end

	const size = payload.fixed_size or payload.size(...)
	const start = self.Offset
	if start + MAX_HEADER + size > buffer.len(self.Data) then
		grow(self, start + MAX_HEADER + size)
	end

	const data = self.Data
	const offset = write_header(data, start, id, size)
	const written = payload.write(data, offset, refs, ...)
	if written ~= size then
		error(`[{SCOPE_NAME}]: A data type wrote {written} bytes but its size is {size}`)
	end

	self.Offset = offset + size
	self.RefCount = #refs
	return self.RefCount == ref_count
end

--- Copies already encoded messages
const function append(self: Queue, source: buffer, start: number, stop: number)
	const size = stop - start
	if self.Offset + size > buffer.len(self.Data) then
		grow(self, self.Offset + size)
	end
	buffer.copy(self.Data, self.Offset, source, start, size)
	self.Offset += size
end

--- Empties the queue, returns nothing when there is nothing to send
const function take(self: Queue): (buffer?, { any }?)
	const size = self.Offset
	if size == 0 then
		return nil, nil
	end
	const data = buffer.create(size)
	buffer.copy(data, 0, self.Data, 0, size)
	self.Offset = 0

	if self.RefCount == 0 then
		return data, nil
	end
	discard_failed_refs(self)
	const refs = self.Refs
	self.Refs = {}
	self.RefCount = 0
	return data, refs
end

return table.freeze({
	new = new,
	measure = measure,
	push = push,
	append = append,
	take = take,
})
