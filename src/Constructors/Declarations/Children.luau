-- Imports
local Modules = script.Parent.Parent.Parent.Modules
local Descriptions = require(Modules.Descriptions)
local Graph = require(Modules.Graph)

local function SetParent(child : Instance, parent : Instance)
	child.Parent = parent
end

local function ApplyChildren(parent : Instance, children : {any} | any)
	-- This function just goes through the table and sets the parent of
	-- every thing in there to the determined parent.

	local ChildrenCreated = {}
	local NormalizedChildren : {any} = children

	if typeof(children) == "Instance" then
		NormalizedChildren = {children}
	elseif typeof(children) ~= "table" then
		error(`Invalid children type! Expected table or instance, got {typeof(children)}`)
	end

	for _, child in NormalizedChildren do
		if typeof(child) ~= "Instance" then
			error(`Invalid child type! Expected Instance, got {typeof(child)}`)
		end

		local IsParented = child.Parent == parent or pcall(SetParent, child, parent)

		if IsParented then
			table.insert(ChildrenCreated, child)
		end
	end

	return ChildrenCreated
end

local function GetOldChildren(oldChildren : {Instance}, newChildren : {Instance})
	local DifferenceSet = {}
	local IsKept = {}

	for _, newChild in newChildren do
		IsKept[newChild] = true
	end

	for _, oldChild in oldChildren do
		if not IsKept[oldChild] then
			table.insert(DifferenceSet, oldChild)
		end
	end

	return DifferenceSet
end

return Descriptions.Describe(function(object : Instance, children : any) : {Destroy : () -> ()} | {Instance}
	if typeof(children) ~= "table" or children.__SEAM_OBJECT ~= "ComputedInstance" then
		return ApplyChildren(object, children)
	end

	local ActiveChildren = ApplyChildren(object, children:Get())

	-- When the computed updates, destroy the children it dropped and parent the new ones
	local Connection = Graph.Listen(children, function()
		local DifferenceSet = GetOldChildren(ActiveChildren, children:Get())

		for _, child in DifferenceSet do
			child:Destroy()
		end

		ActiveChildren = ApplyChildren(object, children:Get())
	end)

	local DestroyingConnection = object.Destroying:Connect(function()
		Connection:Disconnect()

		for _, child in ActiveChildren do
			child:Destroy()
		end
	end)

	local Cleanup = {}

	function Cleanup.Destroy()
		if Connection.Connected then
			Connection:Disconnect()
		end

		if DestroyingConnection.Connected then
			DestroyingConnection:Disconnect()
		end

		for _, child in ActiveChildren do
			pcall(child.Destroy, child)
		end

		table.clear(ActiveChildren)
	end

	return Cleanup
end, {Scoping = "Forbidden", IsPropertyKey = true})
