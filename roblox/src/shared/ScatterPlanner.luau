--!strict

export type Exclusion = { center: Vector3, radius: number }

export type Ground = (x: number, z: number) -> (Vector3?, Vector3?)

export type Options = {
	rng: Random,
	origin: Vector3,
	size: Vector2,
	count: number,
	spacing: number,
	attempts: number?,
	exclusions: { Exclusion }?,
	existing: { Vector3 }?,
	ground: Ground?,
	maxSlope: number?,
	randomYaw: boolean?,
}

export type Plan = {
	cframes: { CFrame },
	tries: number,
	rejected: { [string]: number },
}

local ScatterPlanner = {}

local UP = Vector3.new(0, 1, 0)

local function cellKey(x: number, z: number): string
	return (x + 0) .. ":" .. (z + 0)
end

local function horizontal(a: Vector3, b: Vector3): number
	local dx, dz = a.X - b.X, a.Z - b.Z
	return math.sqrt(dx * dx + dz * dz)
end

local function insideExclusion(point: Vector3, exclusions: { Exclusion }): boolean
	for _, zone in exclusions do
		if horizontal(point, zone.center) < zone.radius then
			return true
		end
	end
	return false
end

function ScatterPlanner.plan(options: Options): Plan
	assert(options.count >= 0 and options.count % 1 == 0, "count must be a whole number")
	assert(options.spacing > 0, "spacing must be positive")
	assert(options.size.X > 0 and options.size.Y > 0, "size must be positive on both axes")
	local attempts = options.attempts or 30
	assert(attempts >= 1, "attempts must be at least 1")
	local exclusions = options.exclusions or {}
	local maxSlope = options.maxSlope
	local cosLimit = if maxSlope then math.cos(math.rad(maxSlope)) else nil
	local spacing = options.spacing
	local cell = spacing / math.sqrt(2)
	local grid: { [string]: { Vector3 } } = {}
	local rejected = { spacing = 0, exclusion = 0, ground = 0, slope = 0 }

	local function remember(point: Vector3)
		local key = cellKey(math.floor(point.X / cell), math.floor(point.Z / cell))
		local bucket = grid[key]
		if bucket == nil then
			bucket = {}
			grid[key] = bucket
		end
		table.insert(bucket, point)
	end

	local function crowded(point: Vector3): boolean
		local cx, cz = math.floor(point.X / cell), math.floor(point.Z / cell)
		for ix = cx - 2, cx + 2 do
			for iz = cz - 2, cz + 2 do
				local bucket = grid[cellKey(ix, iz)]
				if bucket then
					for _, other in bucket do
						if horizontal(point, other) < spacing then
							return true
						end
					end
				end
			end
		end
		return false
	end

	local existing: { Vector3 } = options.existing or {}
	for _, point in existing do
		remember(point)
	end

	local cframes: { CFrame } = {}
	local budget = options.count * attempts
	local tries = 0
	while #cframes < options.count and tries < budget do
		tries += 1
		local x = options.origin.X + options.rng:NextNumber(0, options.size.X)
		local z = options.origin.Z + options.rng:NextNumber(0, options.size.Y)
		local yaw = if options.randomYaw then options.rng:NextNumber(0, 2 * math.pi) else 0
		local candidate = Vector3.new(x, options.origin.Y, z)
		if insideExclusion(candidate, exclusions) then
			rejected.exclusion += 1
			continue
		end
		if crowded(candidate) then
			rejected.spacing += 1
			continue
		end
		local position = candidate
		if options.ground then
			local hit, normal = options.ground(x, z)
			if hit == nil then
				rejected.ground += 1
				continue
			end
			if cosLimit and (normal == nil or not (normal.Unit:Dot(UP) >= cosLimit)) then
				rejected.slope += 1
				continue
			end
			position = hit
		end
		remember(Vector3.new(x, position.Y, z))
		table.insert(cframes, CFrame.new(position) * CFrame.Angles(0, yaw, 0))
	end

	return { cframes = cframes, tries = tries, rejected = rejected }
end

function ScatterPlanner.check(
	points: { Vector3 },
	spacing: number,
	origin: Vector3,
	size: Vector2,
	exclusions: { Exclusion }?
): { string }
	local problems = {}
	for index, point in points do
		if point.X < origin.X or point.X > origin.X + size.X or point.Z < origin.Z or point.Z > origin.Z + size.Y then
			table.insert(problems, string.format("point %d is outside the area", index))
		end
		if exclusions and insideExclusion(point, exclusions) then
			table.insert(problems, string.format("point %d is inside an exclusion zone", index))
		end
		for other = index + 1, #points do
			if horizontal(point, points[other]) < spacing then
				table.insert(
					problems,
					string.format("points %d and %d are closer than %g studs", index, other, spacing)
				)
			end
		end
	end
	return problems
end

return ScatterPlanner
