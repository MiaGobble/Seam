local Modules = script.Parent.Parent.Parent.Modules
local Graph = require(Modules.Graph)

local function SetParent(child : Instance, parent : Instance)
	child.Parent = parent
end

local function ApplyChildren(parent : Instance, children : {any} | any)
	-- This function just goes through the table and sets the parent of
	-- every thing in there to the determined parent.

	local ChildrenCreated = {}
	local NormalizedChildren : {any}

	if typeof(children) ~= "table" then
		if typeof(children) == "Instance" then
			NormalizedChildren = {children}
		else
			error(`Invalid children type! Expected table or instance, got {typeof(children)}`)
		end
	else
		NormalizedChildren = children
	end

	for _, child in NormalizedChildren do
		if typeof(child) ~= "Instance" then
			error(`Invalid child type! Expected Instance, got {typeof(child)}`)
		end

		local Success = child.Parent == parent or pcall(SetParent, child, parent)

		if Success then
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

return function(object : Instance, children : any) : {Destroy : () -> nil} | {Instance}
	if typeof(children) == "table" then
		if children.__SEAM_OBJECT and tostring(children.__SEAM_OBJECT) == "ComputedInstance" then
			local ActiveChildren = ApplyChildren(object, children.Value)

			local Connection = Graph.Listen(children, function()
				-- When computed updates, update the children

				local DifferenceSet = GetOldChildren(ActiveChildren, children.Value)

				for _, child in DifferenceSet do
					child:Destroy()
				end

				ActiveChildren = ApplyChildren(object, children.Value)
			end)

			-- Also make sure we clean things up when the parent is destroyed
			local DestroyingConnection = object.Destroying:Connect(function()
				Connection:Disconnect()

				for _, child in ActiveChildren do
					child:Destroy()
				end
			end)

			return {
				Destroy = function()
					if Connection.Connected then
						Connection:Disconnect()
					end

					if DestroyingConnection.Connected then
						DestroyingConnection:Disconnect()
					end

					for _, child in ActiveChildren do
						pcall(function()
							child:Destroy()
						end)
					end

					table.clear(ActiveChildren)
				end,
			}
		end
	end

	-- If it's not a computed instance, just apply the array of children to the parent
	return ApplyChildren(object, children)
end
