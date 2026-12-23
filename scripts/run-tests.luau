--[[
    Lune entrypoint for Seam unit tests.

    Usage:
        lune run scripts/run-tests.luau

    Each spec file is one suite named after the file. Specs run with the
    globals below, plus the Roblox datatypes Seam itself sees.
]]

local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local task = require("@lune/task")

local JestGlobals = require("../tests/lune/JestGlobals")
local loadPackage = require("../tests/lune/loadSeam")

local root = process.cwd
local package = loadPackage(`{root}/src`)

local specGlobals = {
	describe = JestGlobals.describe,
	expect = JestGlobals.expect,
	it = function(name, callback)
		JestGlobals.it(name, function()
			package.clearOutput()
			callback()
		end)
	end,
	Seam = package.Seam,
	requirePath = package.requirePath,
	Instance = roblox.Instance,
	task = task,
	step = package.step,
	advance = package.advance,
	changeProperty = package.changeProperty,
	setAttribute = package.setAttribute,
	destroyInstance = package.destroyInstance,
	fireEvent = package.fireEvent,
	takePrints = package.takePrints,
	takeWarns = package.takeWarns,
	takeErrors = package.takeErrors,
}

for name, value in package.datatypes do
	specGlobals[name] = value
end

local specEnvironment = setmetatable(specGlobals, { __index = getfenv() })

local function loadSpecs(directory: string)
	local entries = fs.readDir(directory)

	-- readDir order differs between machines, and specs share one clock
	table.sort(entries)

	for _, entry in entries do
		local fullPath = `{directory}/{entry}`

		if fs.isDir(fullPath) then
			loadSpecs(fullPath)
		elseif entry:sub(-10) == ".spec.luau" then
			JestGlobals.describe(
				entry:sub(1, -11),
				luau.load(fs.readFile(fullPath), {
					debugName = fullPath,
					environment = specEnvironment,
				})
			)
		end
	end
end

loadSpecs(`{root}/tests/specs`)

JestGlobals.run()
