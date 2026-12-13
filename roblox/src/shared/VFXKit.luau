--!strict
local Debris = game:GetService("Debris")

export type Role = "Core" | "Body" | "Backdrop" | "Motion" | "Contact" | "Debris" | "Tail" | "Light"
export type Tier = "Basic" | "Skill" | "BigSkill" | "Ultimate"

export type EmitterProps = {
	Texture: string?,
	Color: ColorSequence?,
	Size: NumberSequence?,
	Transparency: NumberSequence?,
	Squash: NumberSequence?,
	Lifetime: NumberRange?,
	Speed: NumberRange?,
	Rotation: NumberRange?,
	RotSpeed: NumberRange?,
	SpreadAngle: Vector2?,
	Acceleration: Vector3?,
	Drag: number?,
	LightEmission: number?,
	LightInfluence: number?,
	Brightness: number?,
	ZOffset: number?,
	Rate: number?,
	TimeScale: number?,
	VelocityInheritance: number?,
	LockedToPart: boolean?,
	Orientation: Enum.ParticleOrientation?,
	EmissionDirection: Enum.NormalId?,
	Shape: Enum.ParticleEmitterShape?,
	ShapeStyle: Enum.ParticleEmitterShapeStyle?,
	ShapeInOut: Enum.ParticleEmitterShapeInOut?,
	ShapePartial: number?,
	FlipbookLayout: Enum.ParticleFlipbookLayout?,
	FlipbookMode: Enum.ParticleFlipbookMode?,
	FlipbookFramerate: NumberRange?,
	FlipbookStartRandom: boolean?,
}

export type BeamProps = {
	Texture: string?,
	Color: ColorSequence?,
	Transparency: NumberSequence?,
	Width0: number?,
	Width1: number?,
	CurveSize0: number?,
	CurveSize1: number?,
	Segments: number?,
	TextureLength: number?,
	TextureSpeed: number?,
	TextureMode: Enum.TextureMode?,
	LightEmission: number?,
	LightInfluence: number?,
	Brightness: number?,
	ZOffset: number?,
	FaceCamera: boolean?,
}

export type LightProps = {
	Brightness: number?,
	Range: number?,
	Color: Color3?,
	Shadows: boolean?,
}

export type EmitterLayer = {
	kind: "Emitter",
	name: string,
	role: Role,
	at: number,
	offset: CFrame?,
	mode: "Burst" | "Stream",
	count: number?,
	duration: number?,
	props: EmitterProps,
}

export type BeamLayer = {
	kind: "Beam",
	name: string,
	role: Role,
	at: number,
	from: CFrame,
	to: CFrame,
	duration: number,
	props: BeamProps,
}

export type LightLayer = {
	kind: "Light",
	name: string,
	role: Role,
	at: number,
	offset: CFrame?,
	duration: number,
	props: LightProps,
}

export type Layer = EmitterLayer | BeamLayer | LightLayer

export type Recipe = {
	name: string,
	tier: Tier,
	maxParticles: number?,
	layers: { Layer },
}

export type PlayOptions = {
	reducedFlash: boolean?,
	density: number?,
	lights: boolean?,
}

export type Handle = {
	root: Instance,
	finish: number,
	cancel: (self: Handle) -> (),
}

local TIER_SECONDS: { [Tier]: number } = { Basic = 0.8, Skill = 2, BigSkill = 4, Ultimate = 15 }
local DEFAULT_MAX_PARTICLES = 400
local UNIT = { "LightEmission", "LightInfluence" }

local VFXKit = {}
VFXKit.tierSeconds = TIER_SECONDS
VFXKit.roles = { "Core", "Body", "Backdrop", "Motion", "Contact", "Debris", "Tail", "Light" } :: { Role }

local function finite(value: any): boolean
	return type(value) == "number" and value == value and value > -math.huge and value < math.huge
end

local function sequenceAll(sequence: NumberSequence?, value: number): boolean
	if not sequence then
		return false
	end
	for _, keypoint in sequence.Keypoints do
		if keypoint.Value ~= value or keypoint.Envelope ~= 0 then
			return false
		end
	end
	return true
end

local function lifetimeMax(layer: EmitterLayer): number
	return if layer.props.Lifetime then layer.props.Lifetime.Max else 10
end

local function layerEnd(layer: Layer): number
	if layer.kind == "Emitter" then
		return layer.at + (if layer.mode == "Stream" then layer.duration or 0 else 0) + lifetimeMax(layer)
	end
	return layer.at + layer.duration
end

function VFXKit.duration(recipe: Recipe): number
	local finish = 0
	for _, layer in recipe.layers do
		finish = math.max(finish, layerEnd(layer))
	end
	return finish
end

function VFXKit.particleCount(recipe: Recipe): number
	local total = 0
	for _, layer in recipe.layers do
		if layer.kind == "Emitter" then
			total += if layer.mode == "Burst" then layer.count or 0 else (layer.props.Rate or 0) * (layer.duration or 0)
		end
	end
	return total
end

function VFXKit.validate(recipe: Recipe): (boolean, { string })
	local problems: { string } = {}
	local function report(message: string)
		table.insert(problems, message)
	end
	if type(recipe.name) ~= "string" or recipe.name == "" then
		report("name must be a non-empty string")
	end
	local budget = TIER_SECONDS[recipe.tier]
	if not budget then
		report("tier must be Basic, Skill, BigSkill or Ultimate")
	end
	if #recipe.layers == 0 then
		report("a recipe needs at least one layer")
	end
	local names: { [string]: boolean } = {}
	for index, layer in recipe.layers do
		local label = "layer " .. index .. " (" .. tostring(layer.name) .. ")"
		if type(layer.name) ~= "string" or layer.name == "" or names[layer.name] then
			report(label .. ": names must be unique and non-empty")
		else
			names[layer.name] = true
		end
		if not table.find(VFXKit.roles, layer.role) then
			report(label .. ": role must be one of the eight layer roles")
		end
		if not finite(layer.at) or layer.at < 0 then
			report(label .. ": at must be a finite number of seconds >= 0")
		end
		local props = layer.props :: any
		for _, field in UNIT do
			if props[field] ~= nil and (not finite(props[field]) or props[field] < 0 or props[field] > 1) then
				report(label .. ": " .. field .. " must be between 0 and 1")
			end
		end
		if layer.kind == "Emitter" then
			if layer.mode == "Burst" then
				if not finite(layer.count) or (layer.count :: number) < 1 then
					report(label .. ": a Burst layer needs count >= 1; it plays with Emit(count)")
				end
				if (props.Rate or 0) ~= 0 then
					report(label .. ": a Burst layer must leave Rate at 0, or it also streams while enabled")
				end
			elseif layer.mode == "Stream" then
				if not finite(layer.duration) or (layer.duration :: number) <= 0 then
					report(label .. ": a Stream layer needs duration > 0")
				end
				if not finite(props.Rate) or (props.Rate :: number) <= 0 then
					report(label .. ": a Stream layer needs Rate > 0")
				end
			else
				report(label .. ": mode must be Burst or Stream")
			end
			if sequenceAll(props.Transparency, 1) then
				report(label .. ": Transparency is 1 for the whole life, so nothing shows")
			end
			if sequenceAll(props.Size, 0) then
				report(label .. ": Size is 0 for the whole life, so nothing shows")
			end
			if not props.Lifetime then
				report(label .. ": set Lifetime; the engine default of 5 to 10 seconds outlives most effects")
			elseif props.Lifetime.Min <= 0 or props.Lifetime.Max > 20 then
				report(label .. ": Lifetime must be above 0 and at most 20 seconds")
			end
		elseif layer.kind == "Beam" or layer.kind == "Light" then
			if not finite(layer.duration) or layer.duration <= 0 then
				report(label .. ": duration must be > 0")
			end
			if layer.kind == "Beam" and (typeof(layer.from) ~= "CFrame" or typeof(layer.to) ~= "CFrame") then
				report(label .. ": a Beam needs both from and to")
			end
		else
			report(label .. ": kind must be Emitter, Beam or Light")
		end
	end
	if #problems == 0 then
		if budget and VFXKit.duration(recipe) > budget then
			report(
				string.format(
					"lasts %.2fs including particle lifetimes; the %s tier allows %ss",
					VFXKit.duration(recipe),
					recipe.tier,
					tostring(budget)
				)
			)
		end
		local limit = recipe.maxParticles or DEFAULT_MAX_PARTICLES
		if VFXKit.particleCount(recipe) > limit then
			report(string.format("spawns %d particles; the budget is %d", VFXKit.particleCount(recipe), limit))
		end
	end
	return #problems == 0, problems
end

local function apply(instance: Instance, props: { [string]: any })
	for key, value in props do
		(instance :: any)[key] = value
	end
end

local function attach(root: BasePart, name: string, offset: CFrame?): Attachment
	local attachment = Instance.new("Attachment")
	attachment.Name = name
	attachment.CFrame = offset or CFrame.identity
	attachment.Parent = root
	return attachment
end

function VFXKit.play(recipe: Recipe, at: CFrame, parent: Instance, options: PlayOptions?): Handle
	local ok, problems = VFXKit.validate(recipe)
	assert(ok, "invalid VFX recipe:\n" .. table.concat(problems, "\n"))
	local reducedFlash = options ~= nil and options.reducedFlash == true
	local skipLights = reducedFlash or (options ~= nil and options.lights == false)
	local density = if options ~= nil and options.density ~= nil then options.density else 1
	assert(density > 0 and density <= 1, "density must be in (0, 1]")
	local root = Instance.new("Part")
	root.Name = recipe.name
	root.Anchored = true
	root.CanCollide = false
	root.CanQuery = false
	root.CanTouch = false
	root.Transparency = 1
	root.Size = Vector3.one
	root.CFrame = at
	local cancelled = false
	local finish = VFXKit.duration(recipe)
	for _, layer in recipe.layers do
		if layer.kind == "Light" and skipLights then
			continue
		end
		local instance: Instance
		if layer.kind == "Emitter" then
			local emitter = Instance.new("ParticleEmitter")
			apply(emitter, layer.props :: any)
			emitter.Enabled = false
			if layer.mode == "Burst" then
				emitter.Rate = 0
			end
			emitter.Rate *= density
			emitter.Parent = attach(root, layer.name, layer.offset)
			instance = emitter
		elseif layer.kind == "Beam" then
			local beam = Instance.new("Beam")
			apply(beam, layer.props :: any)
			beam.Attachment0 = attach(root, layer.name .. "From", layer.from)
			beam.Attachment1 = attach(root, layer.name .. "To", layer.to)
			beam.Enabled = false
			beam.Parent = root
			instance = beam
		else
			local light = Instance.new("PointLight")
			apply(light, layer.props :: any)
			light.Enabled = false
			light.Parent = attach(root, layer.name, layer.offset)
			instance = light
		end
		instance.Name = layer.name
		task.delay(layer.at, function()
			if cancelled then
				return
			end
			if layer.kind == "Emitter" and layer.mode == "Burst" then
				(instance :: ParticleEmitter):Emit(math.max(1, math.round((layer.count :: number) * density)))
				return
			end
			(instance :: any).Enabled = true
			local span = if layer.kind == "Emitter" then layer.duration :: number else layer.duration
			task.delay(span, function()
				if not cancelled then
					(instance :: any).Enabled = false
				end
			end)
		end)
	end
	root.Parent = parent
	Debris:AddItem(root, finish + 0.1)
	local handle = {
		root = root :: Instance,
		finish = finish,
		cancel = function(_self: Handle)
			cancelled = true
			root:Destroy()
		end,
	}
	return handle
end

return VFXKit
