--!nocheck

local process = require("@lune/process")
local World = require("@harness/World")

local Bench = {}

function Bench.workspace(): string
	local path = process.env.RODEX_WORKSPACE or process.env.RODEXBOT_WORKSPACE
	assert(path and #path > 0, "RODEX_WORKSPACE is not set")
	return path
end

function Bench.server(shared, options)
	local opts = { project = Bench.workspace() }
	if shared then
		opts.scheduler = shared.scheduler
		opts.backend = shared.backend
	end
	for key, value in options or {} do
		opts[key] = value
	end
	return World.new(opts)
end

function Bench.module(world, path: string)
	local ok, result = pcall(world.require, world, path)
	if not ok then
		error("CONTRACT: could not load " .. path .. ": " .. tostring(result), 2)
	end
	return result
end

return Bench
