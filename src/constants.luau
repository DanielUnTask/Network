--!strict
const constants = table.freeze({
	--- Size in bytes of every fixed-width value
	CODECS = table.freeze({
		BYTE = 1,
		SHORT = 2,
		INTEGER = 4,
		HALF_FLOAT = 2,
		FLOAT = 4,
		DOUBLE = 8,
	}),

	SCOPE_NAME = "Network" :: "Network",

	--- Names of the RemoteEvent and the UnreliableRemoteEvent, created inside `transport`
	RELIABLE_NAME = "re_event",
	UNRELIABLE_NAME = "unre_event",

	--- Roblox drops unreliable packets over 1000 bytes, this leaves room for its own data
	MAX_UNRELIABLE = 900,

	--- Estimated bytes of each instance sent outside the buffer
	REF_SIZE = 8,

	--- Initial capacity of an outgoing queue, it doubles when it is full
	QUEUE_CAPACITY = 256,

	--- Messages kept per remote while nobody is connected to it
	MAX_PENDING = 256,

	--- Nested tables allowed inside `any` and `tuple`
	MAX_DEPTH = 64,

	--- Seconds before `CallSync` errors when the server does not answer
	CALL_TIMEOUT = 30,

	--- Seconds before warning that a remote was never declared by the server
	DECLARE_WARNING = 5,
})

export type Constants = typeof(constants)
return constants
