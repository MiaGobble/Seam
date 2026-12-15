--[[
	Console output for subcommands.

	Subcommands print through an `Output` instead of calling `print` directly, so tests can capture what they print.
	Nothing here exits the process; subcommands return exit codes instead.

	The console writes warnings and errors to stderr with `io.ewrite` and everything else to stdout with `io.write`, so
	redirecting stdout keeps the output and still shows problems in the terminal. Neither is buffered the way `print`
	is, so a message such as the command about to run shows up before that command finishes, and the two streams stay
	in order in a terminal. Needs Lute 1.0.1-nightly.20261119 or newer: older builds have no `io.ewrite`, and block
	forever in `io.write` when stdout is redirected to a file.

	Example:
	```luau
	const Out, Lines = Output.CreateCapture()
	Out.Error("something failed")
	print(Lines[1]) -- Error: something failed
	```
]]

const Output = {}

-- Types
export type Output = {
	Plain : (message : string) -> (), -- Plain text, e.g. a rendered module
	Info : (message : string) -> (),
	Success : (message : string) -> (),
	Warn : (message : string) -> (),
	Error : (message : string) -> (),
	Verbose : (message : string) -> (), -- Low-importance detail
}

-- Imports
const io = require("@std/io")
const process = require("@std/process")

const AnsiFormat = require("./lib/ansiFormat")

const function WriteLine(message : string)
	io.write(message, "\n")
end

const function WriteErrorLine(message : string)
	io.ewrite(message, "\n")
end

const function CreateColoredWriter(color : string, write : (message : string) -> ()) : (message : string) -> ()
	-- https://no-color.org
	const NoColor = process.env.NO_COLOR
	if NoColor and NoColor ~= "" then
		return write
	end

	return function(message : string)
		write(AnsiFormat.ColorForeground(message, color))
	end
end

--[=[
	Creates an output that prints to the terminal, with colours unless `NO_COLOR` is set. Warnings and errors go to
	stderr.

	@return Output -- The console output
]=]
function Output.CreateConsole() : Output
	return {
		Plain = WriteLine,
		Info = CreateColoredWriter("Cyan", WriteLine),
		Success = CreateColoredWriter("Green", WriteLine),
		Warn = CreateColoredWriter("Yellow", WriteErrorLine),
		Error = CreateColoredWriter("Red", WriteErrorLine),
		Verbose = CreateColoredWriter("Bright Black", WriteLine),
	}
end

--[=[
	Creates an output that records messages instead of printing them.

	@return Output -- The capturing output
	@return {string} -- The list it appends `"<Level>: <message>"` lines to
]=]
function Output.CreateCapture() : (Output, {string})
	const Lines : {string} = {}
	const function CreateRecorder(level : string) : (message : string) -> ()
		return function(message : string)
			table.insert(Lines, `{level}: {message}`)
		end
	end

	return {
		Plain = CreateRecorder("Plain"),
		Info = CreateRecorder("Info"),
		Success = CreateRecorder("Success"),
		Warn = CreateRecorder("Warn"),
		Error = CreateRecorder("Error"),
		Verbose = CreateRecorder("Verbose"),
	}, Lines
end

return Output
