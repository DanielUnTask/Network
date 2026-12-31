--!strict
--!optimize 2
--- Everything one receiver will get in the next flush

--- Requires
const constants = require("../constants")
const pack = require("../pack")
const queue = require("./queue")

--- Types
export type Outbox = {
	read Reliable: queue.Queue,
	--- One queue per packet, Roblox drops unreliable packets that are too big
	Unreliable: { queue.Queue },
}

--- Constants
const SCOPE_NAME = constants.SCOPE_NAME
const MAX_UNRELIABLE = constants.MAX_UNRELIABLE
const REF_SIZE = constants.REF_SIZE

const function new(): Outbox
	return {
		Reliable = queue.new(),
		Unreliable = { queue.new() },
	}
end

--- Returns the queue where a message of `size` bytes has to go
const function select_queue(self: Outbox, payload: pack.Pack, size: number): queue.Queue
	if not payload.unreliable then
		return self.Reliable
	elseif size > MAX_UNRELIABLE then
		error(`[{SCOPE_NAME}]: Unreliable messages are limited to {MAX_UNRELIABLE} bytes, got {size}`, 0)
	end

	const packets = self.Unreliable
	local last = packets[#packets]
	if last.Offset + last.RefCount * REF_SIZE + size > MAX_UNRELIABLE then
		last = queue.new()
		table.insert(packets, last)
	end
	return last
end

--- Returns the used queue, whether the message can be copied, and where it starts
const function push(self: Outbox, id: number, payload: pack.Pack, ...: any): (queue.Queue, boolean, number)
	const size = if payload.unreliable then queue.measure(id, payload, ...) else 0
	const target = select_queue(self, payload, size)
	const start = target.Offset
	const can_copy = queue.push(target, id, payload, ...)
	return target, can_copy, start
end

--- Copies an already encoded message
const function append(self: Outbox, payload: pack.Pack, source: buffer, start: number, stop: number)
	queue.append(select_queue(self, payload, stop - start), source, start, stop)
end

--- Empties the outbox, `send` is called once per packet
const function flush(self: Outbox, send: (unreliable: boolean, data: buffer, refs: { any }?) -> ())
	const data, refs = queue.take(self.Reliable)
	if data then
		send(false, data, refs)
	end

	const packets = self.Unreliable
	for index, packet in packets do
		const packet_data, packet_refs = queue.take(packet)
		if packet_data then
			send(true, packet_data, packet_refs)
		end
		--- The first one is reused
		if index > 1 then
			packets[index] = nil
		end
	end
end

return table.freeze({
	new = new,
	push = push,
	append = append,
	flush = flush,
})
