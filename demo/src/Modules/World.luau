local World = {}

-- Constants
const STAGE_CENTER = 0.3 -- Middle of the stage, as a share of the screen width
const FLOOR_SIZE = 240
const GRID_SPACING = 8
const GRID_LINE_WIDTH = 0.08
const LIGHT_HEIGHT = 40
const FIELD_OF_VIEW = 40 -- Narrow, so parts away from the middle of the screen do not skew

-- Services
const ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Imports
local Data = ReplicatedStorage.Data
local SharedModules = ReplicatedStorage.SharedModules
local Packages = SharedModules.Packages
local Palette = require(Data.Palette)
local Seam = require(Packages.Seam)

local function CreateGridLine(scope : any, parent : Instance, size : Vector3, position : Vector3)
	return scope:New("Part", {
		Name = "GridLine",
		Anchored = true,
		CanCollide = false,
		CastShadow = false,
		Material = Enum.Material.SmoothPlastic,
		Color = Palette.Divider,
		Size = size,
		Position = position,
		Parent = parent,
	})
end

-- Gets a camera CFrame that shows focus in the middle of the stage, not the middle of the screen
function World.FrameStage(eye : Vector3, focus : Vector3) : CFrame
	local Camera = workspace.CurrentCamera
	local Viewport = Camera.ViewportSize
	local Distance = (focus - eye).Magnitude
	local HalfHeight = Distance * math.tan(math.rad(Camera.FieldOfView) / 2)
	local HalfWidth = HalfHeight * Viewport.X / Viewport.Y

	return CFrame.lookAt(eye, focus) * CFrame.new((0.5 - STAGE_CENTER) * 2 * HalfWidth, 0, 0)
end

-- Builds a floor and a light that the scope cleans up, and lets the scene drive the camera
function World.Build(scope : any, cameraCFrame : any) : Model
	local Camera = workspace.CurrentCamera

	Camera.CameraType = Enum.CameraType.Scriptable
	Camera.FieldOfView = FIELD_OF_VIEW

	-- Hydrated without the scope, so destroying the scope never destroys the camera
	Seam.New(Camera, {
		CFrame = cameraCFrame,
	})

	local Model = scope:New("Model", {
		Name = "World",
		Parent = workspace,

		[Seam.Children] = {
			scope:New("Part", {
				Name = "Floor",
				Anchored = true,
				Material = Enum.Material.SmoothPlastic,
				Color = Palette.Background,
				Size = Vector3.new(FLOOR_SIZE, 1, FLOOR_SIZE),
				Position = Vector3.new(0, -0.5, 0),
			}),

			scope:New("Part", {
				Name = "Light",
				Anchored = true,
				CanCollide = false,
				Transparency = 1,
				Position = Vector3.new(0, LIGHT_HEIGHT, 10),

				[Seam.Children] = {
					scope:New("PointLight", {
						Range = 60,
						Brightness = 1.5,
						Color = Palette.Accent,
						Shadows = true,
					}),
				},
			}),
		},
	})

	for offset = -FLOOR_SIZE / 2, FLOOR_SIZE / 2, GRID_SPACING do
		CreateGridLine(scope, Model, Vector3.new(FLOOR_SIZE, 0.02, GRID_LINE_WIDTH), Vector3.new(0, 0.01, offset))
		CreateGridLine(scope, Model, Vector3.new(GRID_LINE_WIDTH, 0.02, FLOOR_SIZE), Vector3.new(offset, 0.01, 0))
	end

	return Model
end

return World
