local Connection = {}
Connection.__index = Connection

-- Types
export type Connection = {
	Disconnect : (self : Connection) -> (),
	Destroy : (self : Connection) -> (),
	Connected : boolean,
}

local function ErrorOnInvalidGet(_, key : any)
	error(`Attempt to get Connection::{key} (not a valid member)`, 2)
end

local function ErrorOnInvalidSet(_, key : any)
	error(`Attempt to set Connection::{key} (not a valid member)`, 2)
end

function Connection.Disconnect(self : Connection)
	if not self.Connected then
		return
	end

	self.Connected = false

	local SignalObject = (self :: any)._Signal

	if SignalObject._HandlerListHead == self then
		SignalObject._HandlerListHead = (self :: any)._Next
	else
		local Previous = SignalObject._HandlerListHead

		while Previous and Previous._Next ~= self do
			Previous = Previous._Next
		end

		if Previous then
			Previous._Next = (self :: any)._Next
		end
	end
end

Connection.Destroy = Connection.Disconnect

setmetatable(Connection, {
	__index = ErrorOnInvalidGet,
	__newindex = ErrorOnInvalidSet,
})

return Connection
