local WorldMeetsUI = {}

-- Types
type Dummy = {
	Name : string,
	Part : Part,
	Health : any,
}

-- Constants
const MAX_HEALTH = 100
const DUMMY_SIZE = Vector3.new(3, 6, 3)
const DUMMY_NAMES = {"Ada", "Bo", "Cy"}
const DUMMY_SPACING = 11
const BAR_SIZE = UDim2.fromOffset(120, 10)
const FLASH_COLOR = Color3.fromHex("#ff6b6b")
const HEAL_COLOR = Color3.fromHex("#69ff94")
const NUMBER_LIFETIME = 0.9
const DRONE_HEIGHT = 11
const DRONE_INFO = TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)
const HITS = { -- {Dummy index, damage}
	{1, 25},
	{2, 40},
	{3, 15},
	{2, 35},
	{1, 35},
	{2, 25},
}
const MARGIN = 64
const TOP = 56
const ROW_HEIGHT = 34
const FOCUS = Vector3.new(0, 4, 0)
const EYE = Vector3.new(0, 30, 70)

-- Services
const ReplicatedStorage = game:GetService("ReplicatedStorage")
const TweenService = game:GetService("TweenService")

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

WorldMeetsUI.Title = "World meets UI"
WorldMeetsUI.Features = {"Attribute", "FollowAttribute", "OnAttributeChanged", "OnChanged", "FollowProperty"}
WorldMeetsUI.IsInWorld = true
WorldMeetsUI.Code = [[
local Health = Scope:Value(100)

-- The server sets the attribute, the state follows it
local Dummy = Scope:New("Part", {
	[Attribute "Health"] = 100,
	[FollowAttribute "Health"] = Health,

	[OnAttributeChanged "Health"] = function()
		Flash:Set(1)
	end,
})

-- One state feeds the health bar above the dummy
-- and the list on screen
local Fill = Scope:Spring(Scope:Computed(function(use)
	return use(Health) / 100
end), 14, 0.8)

Scope:OnChanged(Health, function(_, health)
	Tilt:SetTarget(if health <= 0 then 90 else 0)
end)

-- Anything can move the drone; the state keeps up
Scope:New(Drone, {
	[FollowProperty "Position"] = DronePosition,
})
]]

local function CreateHealthBar(scope : any, fill : any, flash : any)
	return scope:New("BillboardGui", {
		Name = "HealthBar",
		Size = BAR_SIZE,
		StudsOffset = Vector3.new(0, DUMMY_SIZE.Y / 2 + 1.5, 0),
		LightInfluence = 0,

		[Seam.Children] = {
			scope:New("Frame", {
				Name = "Track",
				Size = UDim2.fromScale(1, 1),
				BackgroundColor3 = Palette.Chip,
				BorderSizePixel = 0,

				[Seam.Children] = {
					scope:New("Frame", {
						Name = "Fill",
						BorderSizePixel = 0,

						Size = scope:Computed(function(use)
							return UDim2.fromScale(math.max(use(fill), 0), 1)
						end),

						BackgroundColor3 = scope:Computed(function(use)
							return Palette.Heading:Lerp(FLASH_COLOR, math.clamp(use(flash), 0, 1))
						end),
					}),
				},
			}),
		},
	})
end

-- Floats a number up from the dummy, then lets Lifetime clean it away
local function ShowNumber(scope : any, part : Part, amount : number)
	local Rise = scope:Spring(0, 8, 0.7)

	Rise:SetTarget(3)

	scope:New("BillboardGui", {
		Name = "Number",
		Size = UDim2.fromOffset(80, 40),
		Adornee = part,
		LightInfluence = 0,
		AlwaysOnTop = true,
		Parent = part,

		StudsOffset = scope:Computed(function(use)
			return Vector3.new(1.5, DUMMY_SIZE.Y / 2 + use(Rise), 0)
		end),

		[Seam.Lifetime] = NUMBER_LIFETIME,

		[Seam.Children] = {
			Text(scope, {
				Size = UDim2.fromScale(1, 1),
				AutomaticSize = Enum.AutomaticSize.None,
				FontFace = Font.new(Palette.HeadingFont.Family, Enum.FontWeight.Bold),
				Text = if amount < 0 then tostring(amount) else `+{amount}`,
				TextSize = 28,
				TextColor3 = if amount < 0 then FLASH_COLOR else HEAL_COLOR,
				TextXAlignment = Enum.TextXAlignment.Center,
			}),
		},
	})
end

local function CreateDummy(scope : any, parent : Instance, index : number) : Dummy
	local Health = scope:Value(MAX_HEALTH)
	local Flash = scope:Spring(0, 12, 1)
	local Tilt = scope:Spring(0, 9, 0.45)
	local Base = CFrame.new((index - 2) * DUMMY_SPACING, DUMMY_SIZE.Y / 2, 0)
	local LastHealth = MAX_HEALTH
	local Part : Part

	local Fill = scope:Spring(scope:Computed(function(use)
		return use(Health) / MAX_HEALTH
	end), 14, 0.8)

	Part = scope:New("Part", {
		Name = DUMMY_NAMES[index],
		Anchored = true,
		Material = Enum.Material.SmoothPlastic,
		Size = DUMMY_SIZE,
		Parent = parent,

		Color = scope:Computed(function(use)
			return Palette.Body:Lerp(FLASH_COLOR, math.clamp(use(Flash), 0, 1))
		end),

		-- Tips over around its bottom edge
		CFrame = scope:Computed(function(use)
			local Pivot = Base * CFrame.new(0, -DUMMY_SIZE.Y / 2, -DUMMY_SIZE.Z / 2)

			return Pivot * CFrame.Angles(math.rad(-use(Tilt)), 0, 0) * CFrame.new(0, DUMMY_SIZE.Y / 2, DUMMY_SIZE.Z / 2)
		end),

		[Seam.Attribute "Health"] = MAX_HEALTH,
		[Seam.FollowAttribute "Health"] = Health,

		[Seam.OnAttributeChanged "Health"] = function()
			if Part == nil then -- The Attribute line above fires while New is still building the part
				return
			end

			local NewHealth = Part:GetAttribute("Health")

			if NewHealth == LastHealth then
				return
			end

			if NewHealth < LastHealth then
				Flash:Set(1)
			end

			ShowNumber(scope, Part, NewHealth - LastHealth)
			LastHealth = NewHealth
		end,

		[Seam.Children] = {
			CreateHealthBar(scope, Fill, Flash),
		},
	})

	scope:OnChanged(Health, function(_, health)
		Tilt:SetTarget(if health <= 0 then 90 else 0)
	end)

	return {
		Name = DUMMY_NAMES[index],
		Part = Part,
		Health = Health,
	}
end

local function CreateHealthRow(scope : any, parent : Frame, dummy : Dummy, index : number)
	return Text(scope, {
		Name = dummy.Name,
		Position = UDim2.fromOffset(0, (index - 1) * ROW_HEIGHT),
		FontFace = Palette.CodeFont,
		TextSize = 20,
		Parent = parent,

		Text = scope:Computed(function(use)
			local Health = use(dummy.Health)

			return if Health <= 0 then `{dummy.Name}  down` else `{dummy.Name}  {Health} hp`
		end),

		TextColor3 = scope:Computed(function(use)
			return if use(dummy.Health) <= 0 then Palette.Muted else Palette.Heading
		end),
	})
end

local function GetDronePosition(dummy : Dummy) : Vector3
	return dummy.Part.Position * Vector3.new(1, 0, 1) + Vector3.new(0, DRONE_HEIGHT, 0)
end

local function MoveDrone(drone : Part, position : Vector3)
	TweenService:Create(drone, DRONE_INFO, {Position = position}):Play()
	Timeline.WaitExact(DRONE_INFO.Time + 0.1)
end

local function SetHealth(dummy : Dummy, health : number)
	dummy.Part:SetAttribute("Health", math.max(health, 0))
end

function WorldMeetsUI.Play(scope : any, stage : Frame)
	local DronePosition = scope:Value(Vector3.new(0, DRONE_HEIGHT, 0))
	local Dummies = {}

	local Model = World.Build(scope, World.FrameStage(EYE, FOCUS))

	for index = 1, #DUMMY_NAMES do
		Dummies[index] = CreateDummy(scope, Model, index)
	end

	-- A plain TweenService tween moves the drone, outside of Seam
	local Drone = scope:New("Part", {
		Name = "Drone",
		Anchored = true,
		CanCollide = false,
		Shape = Enum.PartType.Ball,
		Material = Enum.Material.Neon,
		Color = Palette.Accent,
		Size = Vector3.one * 1.4,
		Position = DronePosition:Get(),
		Parent = Model,

		[Seam.FollowProperty "Position"] = DronePosition,
	})

	local List = scope:New("Frame", {
		Name = "Health",
		Position = UDim2.fromOffset(MARGIN, TOP),
		Size = UDim2.fromOffset(320, ROW_HEIGHT * #Dummies),
		BackgroundTransparency = 1,
		Parent = stage,
	})

	for index, dummy in Dummies do
		CreateHealthRow(scope, List, dummy, index)
	end

	Text(scope, {
		Name = "Drone",
		Position = UDim2.fromOffset(MARGIN, TOP + ROW_HEIGHT * #Dummies + 16),
		FontFace = Palette.CodeFont,
		TextSize = 16,
		TextColor3 = Palette.Muted,
		Parent = stage,

		Text = scope:Computed(function(use)
			local Position = use(DronePosition)

			return `drone  {("%.1f, %.1f, %.1f"):format(Position.X, Position.Y, Position.Z)}`
		end),
	})

	Timeline.Wait(0.8)

	for _, hit in HITS do
		local Target = Dummies[hit[1]]

		MoveDrone(Drone, GetDronePosition(Target))
		SetHealth(Target, Target.Part:GetAttribute("Health") - hit[2])
		Timeline.Wait(0.5)
	end

	MoveDrone(Drone, Vector3.new(0, DRONE_HEIGHT, 0))
	Timeline.Wait(0.6)

	for _, dummy in Dummies do
		SetHealth(dummy, MAX_HEALTH)
		Timeline.Wait(0.25)
	end

	Timeline.Wait(1.8)
end

return WorldMeetsUI
