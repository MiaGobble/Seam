local UpdateSignals = {}

-- Types
type UpdateSignals = {
	OnFrameUpdate : RBXScriptSignal,
	OnFramePreUpdate : RBXScriptSignal,
	GetAnimationSignal : () -> any,
}

-- Services
const RunService = game:GetService("RunService")

-- Imports
local Configuration = require(script.Parent.Configuration)

if RunService:IsClient() then
	UpdateSignals.OnFrameUpdate = RunService.RenderStepped
	UpdateSignals.OnFramePreUpdate = RunService.PreRender
else -- If we're using the server, always use RunService.Heartbeat
	UpdateSignals.OnFrameUpdate = RunService.Heartbeat
	UpdateSignals.OnFramePreUpdate = RunService.Heartbeat
end

-- The AnimationSignal setting, or the frame signal Seam uses when it is unset
function UpdateSignals.GetAnimationSignal() : any
	return Configuration.Get("AnimationSignal") or UpdateSignals.OnFramePreUpdate
end

return UpdateSignals :: UpdateSignals
