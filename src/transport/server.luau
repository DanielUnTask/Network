--!strict
--!optimize 2
--- Services
const Players = game:GetService("Players")
const RunService = game:GetService("RunService")

--- Requires
const constants = require("../constants")
const pack = require("../pack")
const outbox = require("./outbox")
const reader = require("./reader")

--- Types
type Handler = (player: Player, data: buffer, start: number, stop: number, refs: { [any]: any }) -> ()

--- State
local reliable: RemoteEvent? = nil
local unreliable: UnreliableRemoteEvent? = nil
local last_id = 0
const outboxes: { [Player]: outbox.Outbox } = {}
const handlers: { [number]: Handler } = {}

const function get_outbox(player: Player): outbox.Outbox?
	local player_outbox = outboxes[player]
	if not player_outbox then
		--- Outboxes of players that left are removed by `flush`
		if not player.Parent then
			return nil
		end
		player_outbox = outbox.new()
		outboxes[player] = player_outbox
	end
	return player_outbox
end

const function flush()
	const re_event = reliable :: RemoteEvent
	const unre_event = unreliable :: UnreliableRemoteEvent
	for player, player_outbox in outboxes do
		if not player.Parent then
			outboxes[player] = nil
			continue
		end
		outbox.flush(player_outbox, function(is_unreliable, data, refs)
			if is_unreliable then
				unre_event:FireClient(player, data, refs)
			else
				re_event:FireClient(player, data, refs)
			end
		end)
	end
end

const function receive(player: Player, data: any, refs: any)
	reader(data, refs, player, function(id, message, first, stop, message_refs)
		const handler = handlers[id]
		if handler then
			handler(player, message, first, stop, message_refs)
		end
	end)
end

const function start()
	if reliable then
		return
	end

	const re_event = Instance.new("RemoteEvent")
	re_event.Name = constants.RELIABLE_NAME
	re_event.OnServerEvent:Connect(receive)
	reliable = re_event

	const unre_event = Instance.new("UnreliableRemoteEvent")
	unre_event.Name = constants.UNRELIABLE_NAME
	unre_event.OnServerEvent:Connect(receive)
	unreliable = unre_event

	re_event.Parent = script.Parent
	unre_event.Parent = script.Parent
	RunService.Heartbeat:Connect(flush)
end

--- Clients learn the id of each name through the attributes of the RemoteEvent
const function declare(name: string, signature: string, handler: Handler): number
	const event = reliable :: RemoteEvent
	if event:GetAttribute(name) ~= nil then
		error(`[{constants.SCOPE_NAME}]: '{name}' was already created`, 0)
	end
	last_id += 1
	handlers[last_id] = handler
	event:SetAttribute(name, `{last_id}|{signature}`)
	return last_id
end

const function send(player: Player, id: number, payload: pack.Pack, ...: any)
	const player_outbox = get_outbox(player)
	if player_outbox then
		outbox.push(player_outbox, id, payload, ...)
	end
end

--- Encodes once and copies the bytes, unless the message has refs
const function broadcast(players: { Player }, id: number, payload: pack.Pack, ...: any)
	local source: buffer? = nil
	local start_offset, stop_offset = 0, 0
	for _, player in players do
		const player_outbox = get_outbox(player)
		if not player_outbox then
			continue
		end
		if source then
			outbox.append(player_outbox, payload, source, start_offset, stop_offset)
			continue
		end
		const target, can_copy, offset = outbox.push(player_outbox, id, payload, ...)
		if can_copy then
			source = target.Data
			start_offset, stop_offset = offset, target.Offset
		end
	end
end

const function get_players(ignored: Player?): { Player }
	const players = Players:GetPlayers()
	const index = if ignored then table.find(players, ignored) else nil
	if index then
		table.remove(players, index)
	end
	return players
end

return table.freeze({
	start = start,
	declare = declare,
	send = send,
	broadcast = broadcast,
	get_players = get_players,
})
