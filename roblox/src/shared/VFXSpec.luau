--!strict
local VFXSpec = {}

export type Value = any
export type Node = {
	class: string,
	name: string,
	props: { [string]: Value }?,
	children: { Node }?,
}
export type BuildOptions = {
	at: CFrame?,
	assets: { [string]: string }?,
	enabled: boolean?,
}

local PARTICLE = {
	"Acceleration",
	"Brightness",
	"Color",
	"Drag",
	"EmissionDirection",
	"Enabled",
	"FlipbookFramerate",
	"FlipbookLayout",
	"FlipbookMode",
	"FlipbookStartRandom",
	"Lifetime",
	"LightEmission",
	"LightInfluence",
	"LockedToPart",
	"Orientation",
	"Rate",
	"RotSpeed",
	"Rotation",
	"Shape",
	"ShapeInOut",
	"ShapePartial",
	"ShapeStyle",
	"Size",
	"Speed",
	"SpreadAngle",
	"Squash",
	"Texture",
	"TimeScale",
	"Transparency",
	"VelocityInheritance",
	"WindAffectsDrag",
	"ZOffset",
}
local BEAM = {
	"Attachment0",
	"Attachment1",
	"Brightness",
	"Color",
	"CurveSize0",
	"CurveSize1",
	"Enabled",
	"FaceCamera",
	"LightEmission",
	"LightInfluence",
	"Segments",
	"Texture",
	"TextureLength",
	"TextureMode",
	"TextureSpeed",
	"Transparency",
	"Width0",
	"Width1",
	"ZOffset",
}
local TRAIL = {
	"Attachment0",
	"Attachment1",
	"Brightness",
	"Color",
	"Enabled",
	"FaceCamera",
	"Lifetime",
	"LightEmission",
	"LightInfluence",
	"MaxLength",
	"MinLength",
	"Texture",
	"TextureLength",
	"TextureMode",
	"Transparency",
	"WidthScale",
}
local PART = {
	"Size",
	"CFrame",
	"Transparency",
	"Color",
	"Material",
	"Reflectance",
	"Anchored",
	"CanCollide",
	"CanQuery",
	"CanTouch",
	"CastShadow",
	"Massless",
}
local PROPS: { [string]: { string } } = {
	ParticleEmitter = PARTICLE,
	Beam = BEAM,
	Trail = TRAIL,
	Attachment = { "CFrame", "Visible" },
	Part = table.move(PART, 1, #PART, 2, { "Shape" }),
	MeshPart = table.move(PART, 1, #PART, 3, { "MeshId", "TextureID" }),
	SpecialMesh = { "MeshType", "MeshId", "TextureId", "Scale", "Offset", "VertexColor" },
	Decal = { "Texture", "Face", "Transparency", "Color3", "ZIndex" },
	Texture = { "Texture", "Face", "Transparency", "Color3", "StudsPerTileU", "StudsPerTileV" },
	Weld = { "Part0", "Part1", "C0", "C1" },
	Motor6D = { "Part0", "Part1", "C0", "C1" },
	Snap = { "Part0", "Part1", "C0", "C1" },
	WeldConstraint = { "Part0", "Part1" },
	PointLight = { "Brightness", "Color", "Range", "Shadows", "Enabled" },
	SpotLight = { "Brightness", "Color", "Range", "Shadows", "Enabled", "Angle", "Face" },
	SurfaceLight = { "Brightness", "Color", "Range", "Shadows", "Enabled", "Angle", "Face" },
	Highlight = {
		"Adornee",
		"DepthMode",
		"Enabled",
		"FillColor",
		"FillTransparency",
		"OutlineColor",
		"OutlineTransparency",
	},
	Sound = { "SoundId", "Volume", "PlaybackSpeed", "Looped", "Playing" },
	Model = {},
	Folder = {},
}
VFXSpec.classes = PROPS

local CONTENT = { Texture = true, MeshId = true, TextureID = true, TextureId = true, SoundId = true }

local function round(n: number): number
	if n ~= n or n == math.huge or n == -math.huge then
		return n
	end
	return math.round(n * 1000) / 1000
end

local function encode(value: any, refs: { [Instance]: { number } }): Value
	local t = typeof(value)
	if t == "number" then
		return round(value)
	elseif t == "boolean" or t == "string" then
		return value
	elseif t == "Color3" then
		return { c3 = { math.round(value.R * 255), math.round(value.G * 255), math.round(value.B * 255) } }
	elseif t == "Vector3" then
		return { v3 = { round(value.X), round(value.Y), round(value.Z) } }
	elseif t == "Vector2" then
		return { v2 = { round(value.X), round(value.Y) } }
	elseif t == "CFrame" then
		local c = { value:GetComponents() }
		for i, n in c do
			c[i] = round(n)
		end
		return { cf = c }
	elseif t == "NumberRange" then
		return { nr = { round(value.Min), round(value.Max) } }
	elseif t == "NumberSequence" then
		local keys = {}
		for _, k in value.Keypoints do
			table.insert(keys, { round(k.Time), round(k.Value), round(k.Envelope) })
		end
		return { ns = keys }
	elseif t == "ColorSequence" then
		local keys = {}
		for _, k in value.Keypoints do
			local c = k.Value
			table.insert(keys, { round(k.Time), math.round(c.R * 255), math.round(c.G * 255), math.round(c.B * 255) })
		end
		return { cs = keys }
	elseif t == "EnumItem" then
		return { e = tostring(value.EnumType) .. "." .. value.Name }
	elseif t == "Instance" then
		local path = refs[value]
		return if path then { ref = path } else nil
	end
	return nil
end

local function same(a: Value, b: Value): boolean
	if type(a) ~= "table" or type(b) ~= "table" then
		return a == b
	end
	for k, v in a do
		if not same(v, b[k]) then
			return false
		end
	end
	for k in b do
		if a[k] == nil then
			return false
		end
	end
	return true
end

local defaults: { [string]: Instance | false } = {}
local function defaultOf(class: string): Instance?
	if defaults[class] == nil then
		local ok, made = pcall(Instance.new, class)
		defaults[class] = if ok then made else false
	end
	local d = defaults[class]
	return if d then d else nil
end

local function pivotOf(root: Instance): CFrame
	if root:IsA("BasePart") then
		return (root :: BasePart).CFrame
	elseif root:IsA("PVInstance") then
		return (root :: any):GetPivot()
	end
	return CFrame.identity
end

function VFXSpec.capture(root: Instance): Node
	local refs: { [Instance]: { number } } = {}
	local function index(inst: Instance, path: { number })
		refs[inst] = path
		for i, child in inst:GetChildren() do
			local p = table.clone(path)
			table.insert(p, i)
			index(child, p)
		end
	end
	index(root, {})
	local origin = pivotOf(root)
	local function walk(inst: Instance): Node
		local node: Node = { class = inst.ClassName, name = inst.Name }
		local list = PROPS[inst.ClassName]
		if list then
			local props = {}
			local base = defaultOf(inst.ClassName)
			for _, key in list do
				local ok, raw = pcall(function()
					return (inst :: any)[key]
				end)
				if not ok then
					continue
				end
				if key == "CFrame" and inst:IsA("BasePart") then
					raw = origin:ToObjectSpace(raw)
				end
				local value = encode(raw, refs)
				if value == nil then
					continue
				end
				if base and not (key == "CFrame" and inst:IsA("BasePart")) then
					local okBase, baseRaw = pcall(function()
						return (base :: any)[key]
					end)
					if okBase and same(value, encode(baseRaw, refs)) then
						continue
					end
				end
				props[key] = value
			end
			if next(props) then
				node.props = props
			end
		end
		local children = {}
		for _, child in inst:GetChildren() do
			table.insert(children, walk(child))
		end
		if #children > 0 then
			node.children = children
		end
		return node
	end
	return walk(root)
end

local function decode(value: Value, assets: { [string]: string }?): any
	if type(value) ~= "table" then
		if type(value) == "string" and string.sub(value, 1, 6) == "asset:" then
			return if assets then assets[string.sub(value, 7)] or "" else ""
		end
		return value
	end
	if value.c3 then
		return Color3.fromRGB(value.c3[1], value.c3[2], value.c3[3])
	elseif value.v3 then
		return Vector3.new(value.v3[1], value.v3[2], value.v3[3])
	elseif value.v2 then
		return Vector2.new(value.v2[1], value.v2[2])
	elseif value.cf then
		return CFrame.new(table.unpack(value.cf))
	elseif value.nr then
		return NumberRange.new(value.nr[1], value.nr[2])
	elseif value.ns then
		local keys: { any } = {}
		for _, k in value.ns do
			keys[#keys + 1] = (NumberSequenceKeypoint :: any).new(k[1], k[2], k[3] or 0)
		end
		return NumberSequence.new(keys)
	elseif value.cs then
		local keys: { any } = {}
		for _, k in value.cs do
			keys[#keys + 1] = (ColorSequenceKeypoint :: any).new(k[1], Color3.fromRGB(k[2], k[3], k[4]))
		end
		return ColorSequence.new(keys)
	elseif value.e then
		local enumName, itemName = string.match(value.e, "^(.-)%.([^.]+)$")
		return (Enum :: any)[enumName][itemName]
	end
	return nil
end

function VFXSpec.build(spec: Node, parent: Instance?, options: BuildOptions?): Instance
	local at = if options and options.at then options.at else CFrame.identity
	local assets = if options then options.assets else nil
	local forceEnabled = if options then options.enabled else nil
	local pending: { { inst: Instance, key: string, path: { number } } } = {}
	local function make(node: Node): Instance
		local inst = Instance.new(node.class)
		inst.Name = node.name
		if node.props then
			for key, value in node.props do
				if type(value) == "table" and value.ref then
					table.insert(pending, { inst = inst, key = key, path = value.ref })
					continue
				end
				local decoded = decode(value, assets)
				if key == "CFrame" and inst:IsA("BasePart") then
					decoded = at * decoded
				end
				if decoded ~= nil then
					(inst :: any)[key] = decoded
				end
			end
		end
		if forceEnabled ~= nil and (inst:IsA("ParticleEmitter") or inst:IsA("Beam") or inst:IsA("Trail")) then
			(inst :: any).Enabled = forceEnabled
		end
		if node.children then
			for _, child in node.children do
				make(child).Parent = inst
			end
		end
		return inst
	end
	local root = make(spec)
	for _, link in pending do
		local target: Instance = root
		for _, i in link.path do
			target = target:GetChildren()[i]
		end
		(link.inst :: any)[link.key] = target
	end
	if parent then
		root.Parent = parent
	end
	return root
end

function VFXSpec.assets(spec: Node): { string }
	local seen, list = {}, {}
	local function walk(node: Node)
		if node.props then
			for key, value in node.props do
				if CONTENT[key] and type(value) == "string" and value ~= "" and not seen[value] then
					seen[value] = true
					table.insert(list, value)
				end
			end
		end
		if node.children then
			for _, child in node.children do
				walk(child)
			end
		end
	end
	walk(spec)
	table.sort(list)
	return list
end

function VFXSpec.emit(root: Instance, count: number?)
	for _, d in root:GetDescendants() do
		if d:IsA("ParticleEmitter") then
			d:Emit(count or (d:GetAttribute("EmitCount") :: number?) or math.max(1, math.round(d.Rate / 10)))
		end
	end
end

return VFXSpec
