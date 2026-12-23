-- Types
type Root = {
	Parent : Instance?, -- nil once the parent is destroyed
}

-- What one state currently shows
type Group = {
	Root : Root,
	State : any,
	IsOwner : boolean, -- A Computed makes its children, so it destroys the ones it drops. Other states unparent them
	Children : {[Instance] : boolean},
	Groups : {[any] : Group}, -- States inside this state's value, by state
	Connection : any,
}

-- Imports
local Constructors = script.Parent.Parent
local Modules = Constructors.Parent.Modules
local Descriptions = require(Modules.Descriptions)
local Graph = require(Modules.Graph)
local IsState = require(Constructors.Utilities.IsState)

-- Variables
local GroupByChild : {[Instance] : Group} = setmetatable({}, {__mode = "kv"}) :: any -- The last group to show each child
local CreateGroup : (root : Root, state : any) -> Group

local function SetParent(child : Instance, parent : Instance?)
	child.Parent = parent
end

local function TrySetParent(child : Instance, parent : Instance?) : boolean
	return child.Parent == parent or (pcall(SetParent, child, parent))
end

-- Flattens nested tables into one list of instances and states
local function CollectItems(children : any, items : {any})
	for _, child in children do
		if typeof(child) == "Instance" or IsState(child) then
			table.insert(items, child)
		elseif typeof(child) == "table" then
			CollectItems(child, items)
		else
			error(`Invalid child type! Expected Instance, state, or table, got {typeof(child)}`)
		end
	end
end

local function GetItems(children : any) : {any}
	if typeof(children) == "Instance" or IsState(children) then
		return {children}
	elseif typeof(children) ~= "table" then
		error(`Invalid children type! Expected table, instance, or state, got {typeof(children)}`)
	end

	local Items = {}

	CollectItems(children, Items)

	return Items
end

local function ReleaseChild(group : Group, child : Instance, isDestroying : boolean)
	if GroupByChild[child] ~= group then
		return -- Another state shows it now
	end

	GroupByChild[child] = nil

	if isDestroying then
		pcall(child.Destroy, child)
	elseif child.Parent == group.Root.Parent then
		TrySetParent(child, nil)
	end
end

-- Children are only destroyed if every state between them and whatever dropped them is a Computed
local function ReleaseGroup(group : Group, isDestroying : boolean)
	local IsDestroying = isDestroying and group.IsOwner

	group.Connection:Disconnect()

	for child in group.Children do
		ReleaseChild(group, child, IsDestroying)
	end

	for _, nestedGroup in group.Groups do
		ReleaseGroup(nestedGroup, IsDestroying)
	end
end

local function ReleaseDropped(group : Group, items : {any})
	local IsKept = {}

	for _, item in items do
		IsKept[item] = true
	end

	for child in group.Children do
		if not IsKept[child] then
			group.Children[child] = nil
			ReleaseChild(group, child, group.IsOwner)
		end
	end

	for state, nestedGroup in group.Groups do
		if not IsKept[state] then
			group.Groups[state] = nil
			ReleaseGroup(nestedGroup, group.IsOwner)
		end
	end
end

local function UpdateGroup(group : Group)
	local Value = group.State:Get()
	local Items = if Value == nil then {} else GetItems(Value)

	ReleaseDropped(group, Items)

	for _, item in Items do
		if typeof(item) ~= "Instance" then
			group.Groups[item] = group.Groups[item] or CreateGroup(group.Root, item)
		elseif TrySetParent(item, group.Root.Parent) then
			group.Children[item] = true
			GroupByChild[item] = group
		end
	end
end

-- Shows a state's children, and keeps them up to date with it
function CreateGroup(root : Root, state : any) : Group
	local ActiveGroup : Group = {
		Root = root,
		State = state,
		IsOwner = state.__SEAM_OBJECT == "ComputedInstance",
		Children = {},
		Groups = {},
		Connection = nil,
	}

	UpdateGroup(ActiveGroup)

	ActiveGroup.Connection = Graph.Listen(state, function()
		UpdateGroup(ActiveGroup)
	end)

	return ActiveGroup
end

return Descriptions.Describe(function(object : Instance, children : any) : {Destroy : () -> ()} | {Instance}
	local ActiveRoot : Root = {Parent = object}
	local ChildrenCreated : {Instance} = {}
	local Groups : {[any] : Group} = {}

	for _, item in GetItems(children) do
		if typeof(item) ~= "Instance" then
			Groups[item] = Groups[item] or CreateGroup(ActiveRoot, item)
		elseif TrySetParent(item, object) then
			table.insert(ChildrenCreated, item)
		end
	end

	if next(Groups) == nil then
		return ChildrenCreated
	end

	local Cleanup = {}
	local DestroyingConnection : RBXScriptConnection

	function Cleanup.Destroy()
		DestroyingConnection:Disconnect()

		for _, group in Groups do
			ReleaseGroup(group, true)
		end

		table.clear(Groups)
	end

	DestroyingConnection = object.Destroying:Connect(function()
		ActiveRoot.Parent = nil -- What is still parented gets destroyed along with the parent, so nothing is unparented
		Cleanup.Destroy()
	end)

	return Cleanup
end, {Scoping = "Forbidden", IsPropertyKey = true})
