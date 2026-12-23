-- Imports
local Modules = script.Parent.Parent.Parent.Modules
local Descriptions = require(Modules.Descriptions)
local Graph = require(Modules.Graph)
local StateManager = require(Modules.StateManager)
local Types = require(Modules.Types)
local Bucket = require(Modules.Bucket)

return Descriptions.Describe(function(callback : () -> any) : Types.ResourceInstance<any>
	local BucketInstance = Bucket.new()
	local CurrentValue = nil
	local CurrentStatus : string = "Idle"
	local CurrentError = nil
	local RequestId = 0
	local ActiveResource : any

	local function EmitChanged()
		Graph.Notify(ActiveResource)
	end

	local function Refresh()
		RequestId += 1
		local ThisRequestId = RequestId

		CurrentStatus = "Loading"
		CurrentError = nil
		EmitChanged()

		task.spawn(function()
			local IsSuccess, Result = pcall(callback)

			if ThisRequestId ~= RequestId then
				return
			end

			if IsSuccess then
				CurrentValue = Result
				CurrentStatus = "Ready"
				CurrentError = nil
			else
				CurrentStatus = "Error"
				CurrentError = Result
			end

			EmitChanged()
		end)
	end

	local function Get() : any
		return CurrentValue
	end

	local function Set(_, newValue : any)
		CurrentValue = newValue
		CurrentStatus = "Ready"
		CurrentError = nil
		EmitChanged()
	end

	local function GetStatus() : string
		return CurrentStatus
	end

	local function SetStatus(_, newStatus : string)
		CurrentStatus = newStatus
		EmitChanged()
	end

	local function GetError() : any
		return CurrentError
	end

	local function SetError(_, newError : any)
		CurrentError = newError
		EmitChanged()
	end

	local function Destroy()
		BucketInstance:Destroy()
		BucketInstance = nil
	end

	ActiveResource = {
		__SEAM_STATE = true,
		__SEAM_OBJECT = "Resource",
		__SEAM_BUCKET = BucketInstance,
		Get = Get,
		Set = Set,
		GetStatus = GetStatus,
		SetStatus = SetStatus,
		GetError = GetError,
		SetError = SetError,
		Refresh = Refresh,
		Bind = StateManager.Bind,
		OnAttached = StateManager.OnAttached,
		Destroy = Destroy,
	}

	Refresh()

	return ActiveResource
end, {Scoping = "Allowed"})
