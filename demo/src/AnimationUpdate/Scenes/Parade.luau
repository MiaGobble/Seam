local Parade = {}

-- Constants
const CUBE_COUNT = 10
const CUBE_DELAY = 0.1
const CUBE_SIZE = Vector3.one * 3.5
const CUBE_HEIGHT = 2.6
const HOP_HEIGHT = 4
const HOP_SPEED = 7
const TILT_PER_SPEED = 1 / 60
const MAX_TILT = 0.7
const STOPS = {
	Vector3.new(-18, CUBE_HEIGHT, 12),
	Vector3.new(18, CUBE_HEIGHT, 14),
	Vector3.new(20, CUBE_HEIGHT, -12),
	Vector3.new(-2, CUBE_HEIGHT, -2),
	Vector3.new(-20, CUBE_HEIGHT, -14),
}
const STOP_TIME = 0.9
const PLAY_TIME = 10
const FOCUS = Vector3.new(0, 4, 0)
const EYE_HEIGHT = 44
const INTRO_DISTANCE = 150
const DISTANCE = 78
const ORBIT_SPEED = 0.18

-- Services
const ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Imports
local Data = ReplicatedStorage.Data
local SharedModules = ReplicatedStorage.SharedModules
local Packages = SharedModules.Packages
local Modules = script.Parent.Parent
local Components = Modules.Components
local Palette = require(Data.Palette)
local Seam = require(Packages.Seam)
local Timeline = require(Modules.Timeline)
local World = require(Modules.World)
local Text = require(Components.Text)

Parade.Title = "Animate parts with the same states"
Parade.Features = {"Sequenced", "Delay", "Derivative", "Randomizer"}
Parade.IsInWorld = true
Parade.Code = [[
local Stop = Scope:Sequenced(STOPS, {Looped = true})
local Position = Scope:Spring(Stop, 5, 0.6)
local Velocity = Scope:Derivative(Position)

for index = 0, 9 do
	local Place = Scope:Delay(Position, index * 0.1)
	local Speed = Scope:Delay(Velocity, index * 0.1)

	Scope:New("Part", {
		CFrame = Scope:Computed(function(use)
			return CFrame.new(use(Place)) * Tilt(use(Speed))
		end),

		[Children] = Scope:New("PointLight", {
			Brightness = Scope:Randomizer(0, 0.5, 0.1),
		}),
	})
end

-- Also works on parts
local PartVelocity = Scope:Derivative(FirstPart)
]]

local function GetTilt(velocity : Vector3) : CFrame
	local TiltX = math.clamp(velocity.Z * TILT_PER_SPEED, -MAX_TILT, MAX_TILT)
	local TiltZ = math.clamp(-velocity.X * TILT_PER_SPEED, -MAX_TILT, MAX_TILT)

	return CFrame.Angles(TiltX, 0, TiltZ)
end

local function GetHop() : Vector3
	return Vector3.yAxis * math.abs(math.sin(os.clock() * HOP_SPEED / 2)) * HOP_HEIGHT
end

local function CreateCube(scope : any, parent : Instance, index : number, position : any, velocity : any, color : Color3) : Part
	local Place = scope:Delay(position, index * CUBE_DELAY)
	local Speed = scope:Delay(velocity, index * CUBE_DELAY)

	return scope:New("Part", {
		Name = "Cube",
		Anchored = true,
		CanCollide = false,
		Material = Enum.Material.SmoothPlastic,
		Color = color:Lerp(Palette.Chip, index / CUBE_COUNT),
		Size = CUBE_SIZE * (1 - index / CUBE_COUNT * 0.6),
		Parent = parent,

		CFrame = scope:Computed(function(use)
			return CFrame.new(use(Place)) * GetTilt(use(Speed))
		end),

		[Seam.Children] = {
			scope:New("PointLight", {
				Range = 10,
				Color = Palette.Accent,
				Brightness = scope:Randomizer(0, 0.5, 0.1),
			}),
		},
	})
end

local function CreateSpeedLabel(scope : any, cube : Part)
	local PartVelocity = scope:Derivative(cube)

	scope:New("BillboardGui", {
		Name = "Speed",
		Size = UDim2.fromOffset(200, 32),
		StudsOffset = Vector3.new(0, 4.5, 0),
		LightInfluence = 0,
		Parent = cube,

		[Seam.Children] = {
			Text(scope, {
				Size = UDim2.fromScale(1, 1),
				AutomaticSize = Enum.AutomaticSize.None,
				TextXAlignment = Enum.TextXAlignment.Center,
				FontFace = Palette.CodeFont,
				TextColor3 = Palette.Heading,

				Text = scope:Computed(function(use)
					return `{math.round(use(PartVelocity).Magnitude)} studs/s`
				end),
			}),
		},
	})
end

function Parade.Play(scope : any, _stage : Frame)
	local Distance = scope:Spring(INTRO_DISTANCE, 4, 1)
	local StartTime = os.clock()
	local Keyframes = {}

	for index, stop in STOPS do
		table.insert(Keyframes, {if index == 1 then 0 else STOP_TIME, function()
			return stop
		end})
	end

	local Path = scope:Spring(scope:Sequenced(Keyframes, {
		Looped = true,
		LoopDelayTime = STOP_TIME,
	}), 5, 0.6)

	local Hop = scope:Rendered(GetHop)

	local Position = scope:Computed(function(use)
		return use(Path) + use(Hop)
	end)

	local MirroredPosition = scope:Computed(function(use)
		local Current = use(Path)

		return Vector3.new(-Current.X, Current.Y, -Current.Z) + use(Hop)
	end)

	local Model = World.Build(scope, scope:Rendered(function()
		local Angle = (os.clock() - StartTime) * ORBIT_SPEED - 0.8
		local Direction = Vector3.new(math.sin(Angle), 0, math.cos(Angle))

		return World.FrameStage(Direction * Distance:Get() + Vector3.yAxis * EYE_HEIGHT, FOCUS)
	end))

	local Velocity = scope:Derivative(Path)

	local MirroredVelocity = scope:Computed(function(use)
		return -use(Velocity)
	end)

	for index = 0, CUBE_COUNT - 1 do
		local Cube = CreateCube(scope, Model, index, Position, Velocity, Palette.Body)

		CreateCube(scope, Model, index, MirroredPosition, MirroredVelocity, Palette.Muted)

		if index == 0 then
			CreateSpeedLabel(scope, Cube)
		end
	end

	Distance:SetTarget(DISTANCE)
	Timeline.WaitExact(PLAY_TIME) -- The sequence keeps its own clock
end

return Parade
