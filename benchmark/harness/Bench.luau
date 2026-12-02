--!nocheck
-- Helpers for hidden benchmark specs. The workspace under test comes from
-- the RODEX_WORKSPACE environment variable (set by score.py).

local process = require("@lune/process")
local World = require("@harness/World")

local Bench = {}

function Bench.workspace(): string
	local path = process.env.RODEX_WORKSPACE or process.env.RODEXBOT_WORKSPACE
	assert(path and #path > 0, "RODEX_WORKSPACE is not set")
	return path
end

-- A simulated server running the agent's project. `shared` (another world)
-- models a second server of the same experience.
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

-- require() a module by DataModel path, failing with a clear message when
-- the contract file is missing.
function Bench.module(world, path: string)
	local ok, result = pcall(world.require, world, path)
	if not ok then
		error("CONTRACT: could not load " .. path .. ": " .. tostring(result), 2)
	end
	return result
end

return Bench
