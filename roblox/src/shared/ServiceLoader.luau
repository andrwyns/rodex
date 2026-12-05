--!strict

export type Service = {
	Priority: number?,
	Init: ((self: any, services: { [string]: any }) -> ())?,
	Start: ((self: any, services: { [string]: any }) -> ())?,
}

local ServiceLoader = {}

function ServiceLoader.load(modules: { ModuleScript }): ({ [string]: any }, { string })
	local services: { [string]: any } = {}
	local order: { string } = {}
	for _, module in modules do
		assert(services[module.Name] == nil, "duplicate service name " .. module.Name)
		local ok, result = pcall(require, module)
		if not ok then
			error("ServiceLoader: " .. module:GetFullName() .. " failed to load: " .. tostring(result), 0)
		end
		if type(result) ~= "table" then
			error("ServiceLoader: " .. module:GetFullName() .. " must return a table", 0)
		end
		services[module.Name] = result
		table.insert(order, module.Name)
	end
	table.sort(order, function(a: string, b: string): boolean
		local pa: number = services[a].Priority or 0
		local pb: number = services[b].Priority or 0
		if pa == pb then
			return a < b
		end
		return pa < pb
	end)
	return services, order
end

function ServiceLoader.start(container: Instance): { [string]: any }
	local modules: { ModuleScript } = {}
	for _, child in container:GetChildren() do
		if child:IsA("ModuleScript") then
			table.insert(modules, child)
		end
	end
	local services, order = ServiceLoader.load(modules)
	for _, name in order do
		local service = services[name]
		if service.Init then
			local ok, err = pcall(service.Init, service, services)
			if not ok then
				error("ServiceLoader: " .. name .. ".Init failed: " .. tostring(err), 0)
			end
		end
	end
	for _, name in order do
		local service = services[name]
		if service.Start then
			task.spawn(service.Start, service, services)
		end
	end
	return services
end

return ServiceLoader
