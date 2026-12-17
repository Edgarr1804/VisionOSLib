-- VisionOS UI Library | Glassmorphism + Dynamic Island + Damped Spring Physics

local cloneref = cloneref or function(v) return v end
local gethui = gethui or function() return cloneref(game:GetService("CoreGui")) end

local TweenService = cloneref(game:GetService("TweenService"))
local UserInputService = cloneref(game:GetService("UserInputService"))
local RunService = cloneref(game:GetService("RunService"))

local _isMobile = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled

local VisionOS = {}
VisionOS.__index = VisionOS

-- THEME & GLASS PALETTE
local ACCENT_THEMES = {
	blue    = { label = "Blue",    color = Color3.fromRGB(68, 146, 255) },
	cyan    = { label = "Cyan",    color = Color3.fromRGB(64, 198, 255) },
	emerald = { label = "Emerald", color = Color3.fromRGB(48, 214, 144) },
	rose    = { label = "Rose",    color = Color3.fromRGB(244, 102, 148) },
}

local GLASS_PRESETS = {
	clear    = { label = "Clear",    card = 0.22, island = 0.12 },
	balanced = { label = "Balanced", card = 0.14, island = 0.05 },
	deep     = { label = "Deep",     card = 0.05, island = 0.02 },
}

local GLASS = {
	ISLAND_BG = Color3.fromRGB(9, 10, 14),
	CARD_BG   = Color3.fromRGB(16, 18, 24),
	BENTO_BG  = Color3.fromRGB(12, 14, 19),
	INSET_BG  = Color3.fromRGB(11, 13, 18),
	SURFACE   = Color3.fromRGB(255, 255, 255),
	TEXT      = Color3.fromRGB(246, 248, 255),
	MUTED     = Color3.fromRGB(178, 186, 204),
	SUBTLE    = Color3.fromRGB(124, 132, 152),
	INK       = Color3.fromRGB(14, 16, 22),
	BLUE      = Color3.fromRGB(68, 146, 255),
	CYAN      = Color3.fromRGB(82, 206, 255),
	GREEN     = Color3.fromRGB(48, 214, 144),
	AMBER     = Color3.fromRGB(255, 194, 64),
	RED       = Color3.fromRGB(255, 86, 102),
	WHITE     = Color3.fromRGB(255, 255, 255),
}

local T = {
	MICRO  = TweenInfo.new(0.14, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
	FAST   = TweenInfo.new(0.22, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
	MORPH  = TweenInfo.new(0.38, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
	CLOSE  = TweenInfo.new(0.26, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
	SPRING = TweenInfo.new(0.34, Enum.EasingStyle.Back,  Enum.EasingDirection.Out),
	DRAG   = TweenInfo.new(0.06, Enum.EasingStyle.Quad,  Enum.EasingDirection.Out),
}

VisionOS.Colors = GLASS
VisionOS.Themes = ACCENT_THEMES
VisionOS.GlassPresets = GLASS_PRESETS

-- CORE HELPERS
local function tween(obj, info, props)
	local tw = TweenService:Create(obj, info, props)
	tw:Play()
	return tw
end

local function create(className, props)
	local inst = Instance.new(className)
	local parent = nil
	if props then
		for k, v in pairs(props) do
			if k == "Parent" then parent = v else inst[k] = v end
		end
	end
	if parent then inst.Parent = parent end
	return inst
end

local function addGlassRim(parent, thickness, baseTransparency)
	local stroke = create("UIStroke", {
		Parent = parent,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Color = GLASS.WHITE,
		Transparency = baseTransparency or 0.74,
		Thickness = thickness or 1.1,
	})
	pcall(function() stroke.BorderStrokePosition = Enum.BorderStrokePosition.Inner end)
	local grad = create("UIGradient", {
		Parent = stroke,
		Rotation = 90,
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.10),
			NumberSequenceKeypoint.new(0.45, 0.72),
			NumberSequenceKeypoint.new(0.78, 0.78),
			NumberSequenceKeypoint.new(1, 0.40),
		}),
	})
	return stroke, grad
end

local function addDepthShadows(parent)
	pcall(function()
		create("UIShadow", {
			Parent = parent, Name = "DarkGlow", Color = Color3.new(0, 0, 0),
			BlurRadius = UDim.new(0, 34), Offset = UDim2.fromOffset(0, 14),
			Transparency = 0.54, ZIndex = -2,
		})
		create("UIShadow", {
			Parent = parent, Name = "Contact", Color = Color3.new(0, 0, 0),
			BlurRadius = UDim.new(0, 9), Offset = UDim2.fromOffset(0, 3),
			Transparency = 0.64, ZIndex = -1,
		})
	end)
end

local function stepSpring(s, dt, omega, zeta, eps, vEps)
	dt = math.min(dt or 0.016, 0.1)
	local n = math.clamp(math.ceil(dt * 240), 1, 24)
	local h = dt / n
	for _ = 1, n do
		s.v += (-omega * omega * (s.x - s.g) - 2 * zeta * omega * s.v) * h
		s.x += s.v * h
	end
	if math.abs(s.x - s.g) < (eps or 0.05) and math.abs(s.v) < (vEps or 0.5) then
		s.x, s.v = s.g, 0
	end
end

local function formatSliderValue(val, step)
	local s = tostring(step)
	local dot = string.find(s, ".", 1, true)
	if dot then
		local decimals = #s - dot
		return string.format("%." .. decimals .. "f", val)
	end
	return tostring(math.floor(val + 0.5))
end

local function addHoverGlass(btn, hoverBoost)
	btn.Active = true
	local alpha = math.clamp(hoverBoost or 0.08, 0.03, 0.22)
	local hoverTrans = 1 - alpha
	local pressTrans = 1 - math.min(0.26, alpha + 0.06)
	local corner = btn:FindFirstChildOfClass("UICorner")
	local overlay = create("Frame", {
		Parent = btn,
		Name = "_HoverOverlay",
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundColor3 = GLASS.WHITE,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = (btn.ZIndex or 5) + 1,
	})
	if corner then
		create("UICorner", { Parent = overlay, CornerRadius = corner.CornerRadius })
	end
	local hovered = false
	btn.MouseEnter:Connect(function()
		hovered = true
		tween(overlay, T.MICRO, { BackgroundTransparency = hoverTrans })
	end)
	btn.MouseLeave:Connect(function()
		hovered = false
		tween(overlay, T.MICRO, { BackgroundTransparency = 1 })
	end)
	btn.MouseButton1Down:Connect(function()
		tween(overlay, T.MICRO, { BackgroundTransparency = pressTrans })
	end)
	btn.MouseButton1Up:Connect(function()
		tween(overlay, T.MICRO, { BackgroundTransparency = hovered and hoverTrans or 1 })
	end)
end

local function createChevronGlyph(parent, zIndex, color)
	local col, z = color or GLASS.MUTED, zIndex or 8
	local holder = create("Frame", {
		Parent = parent, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 1),
		Size = UDim2.new(0, 10, 0, 8), BackgroundTransparency = 1, ZIndex = z,
	})
	for _, spec in ipairs({ { 0.32, 40 }, { 0.68, -40 } }) do
		local bar = create("Frame", {
			Parent = holder, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(spec[1], 0, 0.5, 0),
			Size = UDim2.new(0, 6, 0, 1.6), Rotation = spec[2], BackgroundColor3 = col, BorderSizePixel = 0, ZIndex = z,
		})
		create("UICorner", { Parent = bar, CornerRadius = UDim.new(1, 0) })
	end
	return holder
end

local function makeTabIcon(parent, kind, initCol)
	local box = create("Frame", {
		Parent = parent, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 9, 0.5, 0),
		Size = UDim2.new(0, 14, 0, 14), BackgroundTransparency = 1, ZIndex = 9,
	})
	local parts = {}
	local function p(pos, sz, r)
		local f = create("Frame", {
			Parent = box, Position = pos, Size = sz, BackgroundColor3 = initCol, BorderSizePixel = 0, ZIndex = 9,
		})
		create("UICorner", { Parent = f, CornerRadius = UDim.new(r or 1, 0) })
		parts[#parts + 1] = f
		return f
	end
	if kind == "grid" then
		p(UDim2.new(0, 1, 0, 1), UDim2.new(0, 5, 0, 5), 0.35)
		p(UDim2.new(0, 8, 0, 1), UDim2.new(0, 5, 0, 5), 0.35)
		p(UDim2.new(0, 1, 0, 8), UDim2.new(0, 5, 0, 5), 0.35)
		p(UDim2.new(0, 8, 0, 8), UDim2.new(0, 5, 0, 5), 0.35)
	elseif kind == "list" then
		p(UDim2.new(0, 1, 0, 2), UDim2.new(0, 12, 0, 3), 1)
		p(UDim2.new(0, 1, 0, 6), UDim2.new(0, 12, 0, 3), 1)
		p(UDim2.new(0, 1, 0, 10), UDim2.new(0, 12, 0, 3), 1)
	elseif kind == "user" then
		p(UDim2.new(0, 4, 0, 1), UDim2.new(0, 6, 0, 6), 1)
		p(UDim2.new(0, 1, 0, 8), UDim2.new(0, 12, 0, 5), 1)
	elseif kind == "music" then
		p(UDim2.new(0, 2, 0, 9), UDim2.new(0, 4, 0, 4), 1)
		p(UDim2.new(0, 8, 0, 8), UDim2.new(0, 4, 0, 4), 1)
		p(UDim2.new(0, 5, 0, 2), UDim2.new(0, 2, 0, 9), 1)
		p(UDim2.new(0, 11, 0, 1), UDim2.new(0, 2, 0, 9), 1)
		p(UDim2.new(0, 5, 0, 1), UDim2.new(0, 8, 0, 2), 1)
	elseif kind == "spark" then
		p(UDim2.new(0, 6, 0, 1), UDim2.new(0, 2, 0, 12), 1)
		p(UDim2.new(0, 1, 0, 6), UDim2.new(0, 12, 0, 2), 1)
		p(UDim2.new(0, 4, 0, 4), UDim2.new(0, 6, 0, 6), 1)
	elseif kind == "mic" then
		p(UDim2.new(0, 5, 0, 1), UDim2.new(0, 4, 0, 7), 1)
		p(UDim2.new(0, 3, 0, 6), UDim2.new(0, 8, 0, 2), 1)
		p(UDim2.new(0, 6, 0, 8), UDim2.new(0, 2, 0, 4), 1)
		p(UDim2.new(0, 4, 0, 11), UDim2.new(0, 6, 0, 2), 1)
	else
		p(UDim2.new(0, 1, 0, 3), UDim2.new(0, 12, 0, 2), 1)
		p(UDim2.new(0, 8, 0, 1), UDim2.new(0, 4, 0, 6), 1)
		p(UDim2.new(0, 1, 0, 9), UDim2.new(0, 12, 0, 2), 1)
		p(UDim2.new(0, 3, 0, 7), UDim2.new(0, 4, 0, 6), 1)
	end
	return parts
end

local function getFitScale(targetW, targetH)
	local cam = workspace.CurrentCamera
	local vp = cam and cam.ViewportSize
	if not vp then return 1 end
	return math.clamp(math.min(1, (vp.X - 24) / targetW, (vp.Y - 96) / targetH), 0.55, 1)
end

local function resolveAccentColor(c)
	if typeof(c) == "Color3" then return c end
	if type(c) == "string" then
		local low = c:lower()
		if ACCENT_THEMES[low] then return ACCENT_THEMES[low].color end
		if low == "green" then return GLASS.GREEN end
		if low == "amber" or low == "yellow" then return GLASS.AMBER end
		if low == "red" then return GLASS.RED end
		if low == "muted" then return GLASS.MUTED end
	end
	return GLASS.BLUE
end

-- =========================================================
-- WINDOW CONSTRUCTOR
-- =========================================================
function VisionOS:CreateWindow(opts)
	opts = opts or {}
	local title     = tostring(opts.Title or "VisionOS")
	local version   = tostring(opts.Version or "V1")
	local baseSize  = opts.Size or Vector2.new(640, 420)
	local guiName   = tostring(opts.Name or "VisionOS_UI")
	local toggleKey = opts.ToggleKey or Enum.KeyCode.RightShift
	local topY      = opts.TopY or 14
	local pillW     = 220
	local pillH     = 38
	local alertW    = 304
	local alertH    = 42
	local railW     = 114
	local railStepY = 33

	local guiParent = gethui()
	for _, oldName in ipairs({ guiName, guiName .. "_Alerts" }) do
		local old = guiParent:FindFirstChild(oldName)
		if old then old:Destroy() end
	end

	local alive = true
	local conns = {}
	local function track(c)
		if c then table.insert(conns, c) end
		return c
	end

	local state = {
		expanded      = opts.StartExpanded ~= false,
		hidden        = false,
		docked        = true,
		dockMode      = (opts.Dock == "left") and "left" or "top",
		inPillAlert   = false,
		alertToken    = 0,
		hideToken     = 0,
		accentKey     = ACCENT_THEMES[opts.Accent] and opts.Accent or "blue",
		glassKey      = GLASS_PRESETS[opts.Glass] and opts.Glass or "balanced",
		activeTab     = nil,
		tabs          = {},
		tabOrder      = {},
		sliders       = {},
		accentButtons = {},
	}

	local accentCol = ACCENT_THEMES[state.accentKey].color
	local glassPreset = GLASS_PRESETS[state.glassKey]

	local rootGui = create("ScreenGui", {
		Name = guiName, ResetOnSpawn = false, IgnoreGuiInset = true,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 9999, Parent = guiParent,
	})
	local alertGui = create("ScreenGui", {
		Name = guiName .. "_Alerts", ResetOnSpawn = false, IgnoreGuiInset = true,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 10000, Parent = guiParent,
	})

	local alertHolder = create("Frame", {
		Parent = alertGui, AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, topY + baseSize.Y + 22),
		Size = UDim2.new(0, 306, 0, 180), BackgroundTransparency = 1,
	})
	create("UIListLayout", {
		Parent = alertHolder, HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Top, Padding = UDim.new(0, 6),
	})

	local windowRoot = create("Frame", {
		Parent = rootGui, Name = "WindowRoot", AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, topY), Size = UDim2.new(0, baseSize.X, 0, baseSize.Y),
		BackgroundTransparency = 1, Visible = true,
	})
	local rootScale = create("UIScale", { Parent = windowRoot, Scale = getFitScale(baseSize.X, baseSize.Y) })

	-- Main visionOS Glass Island
	local island = create("Frame", {
		Parent = windowRoot, Name = "VisionIsland", Size = UDim2.new(1, 0, 1, 0),
		BackgroundColor3 = GLASS.CARD_BG, BackgroundTransparency = glassPreset.card,
		BorderSizePixel = 0, ClipsDescendants = true, Active = true, ZIndex = 2,
	})
	local islandCorner = create("UICorner", { Parent = island, CornerRadius = UDim.new(0, 26) })
	local islandRim, islandRimGrad = addGlassRim(island, 1.15, 0.58)
	addDepthShadows(island)

	local islandSheen = create("Frame", {
		Parent = island, Name = "GlassSheen", Size = UDim2.new(1, 0, 1, 0),
		BackgroundColor3 = GLASS.WHITE, BackgroundTransparency = 0.96, BorderSizePixel = 0, ZIndex = 2,
	})
	local islandSheenCorner = create("UICorner", { Parent = islandSheen, CornerRadius = UDim.new(0, 26) })
	create("UIGradient", { Parent = islandSheen, Rotation = 135, Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.42, 0.86),
		NumberSequenceKeypoint.new(1, 0.45),
	}) })

	local accentWash = create("Frame", {
		Parent = island, Name = "AccentWash", Size = UDim2.new(1, 0, 1, 0),
		BackgroundColor3 = accentCol, BackgroundTransparency = 0.91, BorderSizePixel = 0, ZIndex = 2,
	})
	local accentWashCorner = create("UICorner", { Parent = accentWash, CornerRadius = UDim.new(0, 26) })
	create("UIGradient", { Parent = accentWash, Rotation = 90, Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.15),
		NumberSequenceKeypoint.new(0.26, 0.78),
		NumberSequenceKeypoint.new(0.46, 1),
		NumberSequenceKeypoint.new(1, 1),
	}) })

	local topHighlight = create("Frame", {
		Parent = island, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 0),
		Size = UDim2.new(0.70, 0, 0, 1), BackgroundColor3 = GLASS.WHITE, BackgroundTransparency = 0.58, BorderSizePixel = 0, ZIndex = 3,
	})
	create("UIGradient", { Parent = topHighlight, Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1),
	}) })

	local accentGlow = create("Frame", {
		Parent = island, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 0),
		Size = UDim2.new(0.74, 0, 0, 2), BackgroundColor3 = accentCol, BackgroundTransparency = 0.78, BorderSizePixel = 0, ZIndex = 2,
	})
	create("UIGradient", { Parent = accentGlow, Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.15), NumberSequenceKeypoint.new(1, 1),
	}) })

	local grabBar = create("TextButton", {
		Parent = windowRoot, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 1, 8),
		Size = UDim2.new(0, 74, 0, 5), BackgroundColor3 = GLASS.WHITE, BackgroundTransparency = 0.55,
		AutoButtonColor = false, Active = true, Text = "", Visible = true, ZIndex = 4,
	})
	create("UICorner", { Parent = grabBar, CornerRadius = UDim.new(1, 0) })
	grabBar.MouseEnter:Connect(function() if grabBar.Visible then tween(grabBar, T.FAST, { Size = UDim2.new(0, 98, 0, 6), BackgroundTransparency = 0.2 }) end end)
	grabBar.MouseLeave:Connect(function() if grabBar.Visible then tween(grabBar, T.FAST, { Size = UDim2.new(0, 74, 0, 5), BackgroundTransparency = 0.55 }) end end)

	-- Collapsed Dynamic Island Pill View
	local pillView = create("Frame", { Parent = island, Name = "PillView", Size = UDim2.new(1, 0, 0, pillH), BackgroundTransparency = 1, Visible = false, ZIndex = 4 })
	local pillTap = create("TextButton", { Parent = pillView, Size = UDim2.new(1, -38, 1, 0), BackgroundTransparency = 1, Active = true, Text = "", ZIndex = 5 })
	local waveBox = create("Frame", { Parent = pillView, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 12, 0.5, 0), Size = UDim2.new(0, 20, 0, 14), BackgroundTransparency = 1 })
	local waveBars = {}
	for i = 1, 5 do
		local bar = create("Frame", {
			Parent = waveBox, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, (i - 1) * 4.2 + 2, 0.5, 0),
			Size = UDim2.new(0, 2, 0, 4), BackgroundColor3 = accentCol, BorderSizePixel = 0,
		})
		create("UICorner", { Parent = bar, CornerRadius = UDim.new(1, 0) })
		waveBars[i] = bar
	end
	local pillTitle = create("TextLabel", {
		Parent = pillView, BackgroundTransparency = 1, Position = UDim2.new(0, 38, 0, 0), Size = UDim2.new(1, -78, 1, 0),
		Font = Enum.Font.GothamMedium, Text = title .. " · Ready", TextColor3 = GLASS.TEXT, TextSize = 11,
		TextTruncate = Enum.TextTruncate.AtEnd, TextXAlignment = Enum.TextXAlignment.Left,
	})
	local pillToggleBtn = create("TextButton", {
		Parent = pillView, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -5, 0.5, 0), Size = UDim2.new(0, 26, 0, 26),
		BackgroundColor3 = GLASS.SURFACE, BackgroundTransparency = 0.9, AutoButtonColor = false, Active = true, Text = "", ZIndex = 6,
	})
	create("UICorner", { Parent = pillToggleBtn, CornerRadius = UDim.new(1, 0) })
	create("UIStroke", { Parent = pillToggleBtn, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = GLASS.WHITE, Transparency = 0.84, Thickness = 1 })
	createChevronGlyph(pillToggleBtn, 7, GLASS.MUTED)
	addHoverGlass(pillToggleBtn, 0.08)

	-- Dynamic Island Alert View (when collapsed)
	local iaView = create("Frame", { Parent = island, Name = "IslandAlertView", Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Visible = false, ZIndex = 6 })
	local iaTap = create("TextButton", { Parent = iaView, Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Active = true, Text = "", ZIndex = 7 })
	local iaDot = create("Frame", { Parent = iaView, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 15, 0.5, -1), Size = UDim2.new(0, 7, 0, 7), BackgroundColor3 = accentCol, BorderSizePixel = 0 })
	create("UICorner", { Parent = iaDot, CornerRadius = UDim.new(1, 0) })
	local iaText = create("TextLabel", {
		Parent = iaView, BackgroundTransparency = 1, Position = UDim2.new(0, 30, 0, 0), Size = UDim2.new(1, -44, 1, -3),
		Font = Enum.Font.GothamMedium, Text = "", TextColor3 = GLASS.TEXT, TextSize = 11, TextTruncate = Enum.TextTruncate.AtEnd, TextXAlignment = Enum.TextXAlignment.Left,
	})
	local iaBar = create("Frame", {
		Parent = iaView, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 14, 1, -3), Size = UDim2.new(1, -28, 0, 2),
		BackgroundColor3 = accentCol, BackgroundTransparency = 0.25, BorderSizePixel = 0,
	})
	create("UICorner", { Parent = iaBar, CornerRadius = UDim.new(1, 0) })

	-- Expanded Card Shell (Left Side Rail + Content Column)
	local cardView = create("Frame", { Parent = island, Name = "CardView", Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Visible = true, ZIndex = 4 })
	create("UIPadding", { Parent = cardView, PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 14), PaddingTop = UDim.new(0, 12), PaddingBottom = UDim.new(0, 12) })

	local sideRail = create("Frame", {
		Parent = cardView, Name = "SideRail", Size = UDim2.new(0, railW, 1, 0),
		BackgroundColor3 = GLASS.BENTO_BG, BackgroundTransparency = 0.22, BorderSizePixel = 0, ClipsDescendants = true, ZIndex = 5,
	})
	create("UICorner", { Parent = sideRail, CornerRadius = UDim.new(0, 18) })
	addGlassRim(sideRail, 1, 0.84)

	local railHdr = create("Frame", { Parent = sideRail, Name = "RailHeader", Size = UDim2.new(1, 0, 0, 40), BackgroundTransparency = 1, Active = true, ZIndex = 6 })
	create("TextLabel", {
		Parent = railHdr, BackgroundTransparency = 1, Position = UDim2.new(0, 10, 0, 6), Size = UDim2.new(1, -20, 0, 14),
		Font = Enum.Font.GothamBold, Text = title, TextColor3 = GLASS.TEXT, TextSize = 10,
		TextTruncate = Enum.TextTruncate.AtEnd, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 7,
	})
	local railVerTag = create("TextLabel", {
		Parent = railHdr, Position = UDim2.new(0, 10, 0, 22), Size = UDim2.new(0, 28, 0, 13),
		BackgroundColor3 = accentCol, BackgroundTransparency = 0.80, Font = Enum.Font.GothamBold, Text = version,
		TextColor3 = accentCol, TextSize = 8, ZIndex = 7,
	})
	create("UICorner", { Parent = railVerTag, CornerRadius = UDim.new(1, 0) })

	create("Frame", {
		Parent = sideRail, Position = UDim2.new(0, 10, 0, 41), Size = UDim2.new(1, -20, 0, 1),
		BackgroundColor3 = GLASS.WHITE, BackgroundTransparency = 0.92, BorderSizePixel = 0, ZIndex = 6,
	})

	local railList = create("ScrollingFrame", {
		Parent = sideRail, Name = "RailList", Position = UDim2.new(0, 6, 0, 47), Size = UDim2.new(1, -12, 1, -53),
		BackgroundTransparency = 1, BorderSizePixel = 0, CanvasSize = UDim2.new(0, 0, 0, 0),
		ScrollBarThickness = 0, TopImage = "", BottomImage = "", ZIndex = 6,
	})
	local tabThumb = create("Frame", {
		Parent = railList, Position = UDim2.new(0, 0, 0, 0), Size = UDim2.new(1, 0, 0, 30),
		BackgroundColor3 = GLASS.WHITE, BackgroundTransparency = 0.06, BorderSizePixel = 0, Visible = false, ZIndex = 7,
	})
	create("UICorner", { Parent = tabThumb, CornerRadius = UDim.new(0, 11) })
	addGlassRim(tabThumb, 1, 0.55)

	local contentHost = create("Frame", {
		Parent = cardView, Name = "ContentHost", Position = UDim2.new(0, railW + 10, 0, 0),
		Size = UDim2.new(1, -(railW + 10), 1, 0), BackgroundTransparency = 1, ZIndex = 5,
	})

	local hdr = create("Frame", { Parent = contentHost, Name = "CardHeader", Size = UDim2.new(1, 0, 0, 30), BackgroundTransparency = 1, Active = true, ZIndex = 5 })
	local cardDot = create("Frame", { Parent = hdr, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 6, 0.5, 0), Size = UDim2.new(0, 7, 0, 7), BackgroundColor3 = accentCol, BorderSizePixel = 0, ZIndex = 6 })
	create("UICorner", { Parent = cardDot, CornerRadius = UDim.new(1, 0) })

	local pageTitleLbl = create("TextLabel", {
		Parent = hdr, BackgroundTransparency = 1, Position = UDim2.new(0, 17, 0, 1), Size = UDim2.new(1, -165, 0, 15),
		Font = Enum.Font.GothamBold, Text = title, TextColor3 = GLASS.TEXT, TextSize = 13,
		TextTruncate = Enum.TextTruncate.AtEnd, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 6,
	})
	local pageSubLbl = create("TextLabel", {
		Parent = hdr, BackgroundTransparency = 1, Position = UDim2.new(0, 17, 0, 16), Size = UDim2.new(1, -165, 0, 12),
		Font = Enum.Font.Gotham, Text = "", TextColor3 = GLASS.SUBTLE, TextSize = 9,
		TextTruncate = Enum.TextTruncate.AtEnd, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 6,
	})

	local statusBadge = create("TextLabel", {
		Parent = hdr, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -60, 0.5, 0), Size = UDim2.new(0, 0, 0, 18),
		AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = GLASS.SURFACE, BackgroundTransparency = 0.92,
		Font = Enum.Font.GothamBold, Text = "READY", TextColor3 = GLASS.MUTED, TextSize = 9, ZIndex = 6,
	})
	create("UICorner", { Parent = statusBadge, CornerRadius = UDim.new(1, 0) })
	create("UIPadding", { Parent = statusBadge, PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) })

	local collapseBtn = create("TextButton", {
		Parent = hdr, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -30, 0.5, 0), Size = UDim2.new(0, 26, 0, 26),
		BackgroundColor3 = GLASS.SURFACE, BackgroundTransparency = 0.9, AutoButtonColor = false, Active = true,
		Font = Enum.Font.GothamBold, Text = "–", TextColor3 = GLASS.MUTED, TextSize = 14, ZIndex = 8,
	})
	create("UICorner", { Parent = collapseBtn, CornerRadius = UDim.new(1, 0) })
	addHoverGlass(collapseBtn, 0.08)

	local hideBtn = create("TextButton", {
		Parent = hdr, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), Size = UDim2.new(0, 26, 0, 26),
		BackgroundColor3 = GLASS.SURFACE, BackgroundTransparency = 0.9, AutoButtonColor = false, Active = true,
		Font = Enum.Font.GothamBold, Text = "×", TextColor3 = GLASS.MUTED, TextSize = 15, ZIndex = 8,
	})
	create("UICorner", { Parent = hideBtn, CornerRadius = UDim.new(1, 0) })
	addHoverGlass(hideBtn, 0.08)

	local pageHost = create("Frame", {
		Parent = contentHost, Name = "PageHost", Position = UDim2.new(0, 0, 0, 36),
		Size = UDim2.new(1, 0, 1, -36), BackgroundTransparency = 1, ClipsDescendants = true, ZIndex = 5,
	})

	local restoreChip = create("TextButton", {
		Parent = rootGui, Name = "RestoreChip", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, topY),
		Size = UDim2.new(0, 78, 0, 28), BackgroundColor3 = GLASS.ISLAND_BG, BackgroundTransparency = 0.12,
		AutoButtonColor = false, Active = true, Visible = false, BorderSizePixel = 0,
		Font = Enum.Font.GothamBold, Text = "Show UI", TextColor3 = GLASS.TEXT, TextSize = 10, ZIndex = 20,
	})
	create("UICorner", { Parent = restoreChip, CornerRadius = UDim.new(1, 0) })
	addGlassRim(restoreChip, 1.1, 0.65)
	addHoverGlass(restoreChip, 0.08)
	local restoreChipScale = create("UIScale", { Parent = restoreChip, Scale = 0.85 })

	-- SPRING-PHYSICS MORPH & DRAG CONTROLLER
	local ISPR = {
		w  = { x = baseSize.X, v = 0, g = baseSize.X },
		h  = { x = baseSize.Y, v = 0, g = baseSize.Y },
		r  = { x = 26, v = 0, g = 26 },
		sc = { x = getFitScale(baseSize.X, baseSize.Y), v = 0, g = getFitScale(baseSize.X, baseSize.Y) },
		omega = 16, zeta = 0.80,
		hoverPeek = false,
	}

	local function getDockedLayout()
		if state.dockMode == "left" then
			return Vector2.new(0, 0.5), UDim2.new(0, 14, 0.5, 0)
		end
		return Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, topY)
	end

	local function applyDockedPos(instant)
		if not state.docked then return end
		local ap, pos = getDockedLayout()
		windowRoot.AnchorPoint = ap
		if instant then windowRoot.Position = pos else tween(windowRoot, T.SPRING, { Position = pos }) end
	end

	local function clampWindowPosition(animate)
		local cam = workspace.CurrentCamera
		local vp = cam and cam.ViewportSize
		if not vp then return end
		local w, h = windowRoot.AbsoluteSize.X, windowRoot.AbsoluteSize.Y
		local ax, ay = windowRoot.AnchorPoint.X, windowRoot.AnchorPoint.Y
		local minX, maxX = w * ax + 10, math.max(w * ax + 10, vp.X - w * (1 - ax) - 10)
		local minY, maxY = h * ay + 10, math.max(h * ay + 10, vp.Y - math.min(h, 60) * (1 - ay) - 10)
		local curX = windowRoot.AbsolutePosition.X + w * ax
		local curY = windowRoot.AbsolutePosition.Y + h * ay
		local dest = UDim2.new(0, math.clamp(curX, minX, maxX), 0, math.clamp(curY, minY, maxY))
		if animate then tween(windowRoot, T.SPRING, { Position = dest }) else windowRoot.Position = dest end
	end

	local function morphTo(w, h, r, bg, bgTrans, rimTrans, info, instant)
		local fit = getFitScale(w, h)
		local alertY = (state.dockMode == "left") and (topY + 12) or (topY + (h * fit) + 22)
		ISPR.w.g, ISPR.h.g, ISPR.r.g, ISPR.sc.g = w, h, r, fit
		ISPR.omega = state.expanded and 15.5 or (state.inPillAlert and 17.5 or 19.0)
		ISPR.zeta  = state.expanded and 0.78 or (state.inPillAlert and 0.74 or 0.88)

		if instant then
			ISPR.w.x, ISPR.w.v = w, 0
			ISPR.h.x, ISPR.h.v = h, 0
			ISPR.r.x, ISPR.r.v = r, 0
			ISPR.sc.x, ISPR.sc.v = fit, 0
			windowRoot.Size = UDim2.new(0, w, 0, h)
			rootScale.Scale = fit
			island.BackgroundColor3 = bg
			island.BackgroundTransparency = bgTrans
			local rU = UDim.new(0, r)
			islandCorner.CornerRadius = rU; islandSheenCorner.CornerRadius = rU; accentWashCorner.CornerRadius = rU
			islandRim.Transparency = rimTrans
			alertHolder.Position = UDim2.new(0.5, 0, 0, alertY)
			return
		end
		tween(island, info, { BackgroundColor3 = bg, BackgroundTransparency = bgTrans })
		tween(islandRim, info, { Transparency = rimTrans })
		tween(alertHolder, info, { Position = UDim2.new(0.5, 0, 0, alertY) })
	end

	local function syncIslandState(instant)
		if state.hidden then return end
		local gp = GLASS_PRESETS[state.glassKey] or GLASS_PRESETS.balanced
		if state.expanded then
			cardView.Visible = true; pillView.Visible = false; iaView.Visible = false
			grabBar.Visible = true
			morphTo(baseSize.X, baseSize.Y, 26, GLASS.CARD_BG, gp.card, 0.58, T.MORPH, instant)
			applyDockedPos(instant)
		else
			cardView.Visible = false; grabBar.Visible = false
			applyDockedPos(instant)
			if state.inPillAlert then
				iaView.Visible = true; pillView.Visible = false
				morphTo(alertW, alertH, 21, GLASS.ISLAND_BG, gp.island, 0.62, T.SPRING, instant)
			else
				pillView.Visible = true; iaView.Visible = false
				morphTo(pillW, pillH, 19, GLASS.ISLAND_BG, gp.island, 0.70, T.CLOSE, instant)
			end
		end
	end

	local function attachDrag(handle, onTap)
		local dragging, moved, dragInput, dragStart = false, false, nil, nil
		local startAbsX, startAbsY = 0, 0
		local stateConn = nil

		handle.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				dragging, moved, dragStart = true, false, input.Position
				local ax, ay = windowRoot.AnchorPoint.X, windowRoot.AnchorPoint.Y
				startAbsX = windowRoot.AbsolutePosition.X + (windowRoot.AbsoluteSize.X * ax)
				startAbsY = windowRoot.AbsolutePosition.Y + (windowRoot.AbsoluteSize.Y * ay)

				if stateConn then stateConn:Disconnect(); stateConn = nil end
				stateConn = input.Changed:Connect(function()
					if (input.UserInputState == Enum.UserInputState.End or input.UserInputState == Enum.UserInputState.Cancel) and dragging then
						dragging = false
						if stateConn then stateConn:Disconnect(); stateConn = nil end
						if not alive then return end
						if moved then
							local cam = workspace.CurrentCamera
							local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
							local absCenter = windowRoot.AbsolutePosition.X + (windowRoot.AbsoluteSize.X * 0.5)
							if state.dockMode == "left" and windowRoot.AbsolutePosition.X < 56 then
								state.docked = true; applyDockedPos(false)
							elseif state.dockMode == "top" and math.abs(absCenter - vp.X * 0.5) < 52 and windowRoot.AbsolutePosition.Y < topY + 52 then
								state.docked = true; applyDockedPos(false)
							else
								state.docked = false; clampWindowPosition(true)
							end
						elseif onTap then
							onTap()
						end
					end
				end)
			end
		end)

		handle.InputChanged:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
				dragInput = input
			end
		end)

		track(UserInputService.InputChanged:Connect(function(input)
			if dragging and (input == dragInput or input.UserInputType == Enum.UserInputType.MouseMovement) then
				local delta = input.Position - dragStart
				if not moved and delta.Magnitude >= 12 then moved = true; state.docked = false end
				if moved then
					local cam = workspace.CurrentCamera
					local vp = cam and cam.ViewportSize
					local ax, ay = windowRoot.AnchorPoint.X, windowRoot.AnchorPoint.Y
					local nx, ny = startAbsX + delta.X, startAbsY + delta.Y
					if vp then
						local w, h = windowRoot.AbsoluteSize.X, windowRoot.AbsoluteSize.Y
						nx = math.clamp(nx, w * ax + 8, math.max(w * ax + 8, vp.X - w * (1 - ax) - 8))
						ny = math.clamp(ny, h * ay + 8, math.max(h * ay + 8, vp.Y - 48 * (1 - ay) - 8))
					end
					tween(windowRoot, T.DRAG, { Position = UDim2.new(0, nx, 0, ny) })
				end
			end
		end))
	end

	-- Spring physics + reactive rim + pill wave loop
	local rimRot, waveT = 90, 0
	track(RunService.RenderStepped:Connect(function(dt)
		if not alive or not rootGui.Parent or state.hidden then return end

		if not state.expanded and not state.inPillAlert then
			ISPR.w.g = pillW + (ISPR.hoverPeek and 10 or 0)
		end

		stepSpring(ISPR.w, dt, ISPR.omega, ISPR.zeta)
		stepSpring(ISPR.h, dt, ISPR.omega, ISPR.zeta)
		stepSpring(ISPR.r, dt, ISPR.omega, ISPR.zeta)
		stepSpring(ISPR.sc, dt, ISPR.omega, ISPR.zeta, 0.001, 0.01)

		local cw = math.max(40, math.floor(ISPR.w.x + 0.5))
		local ch = math.max(24, math.floor(ISPR.h.x + 0.5))
		if windowRoot.Size.X.Offset ~= cw or windowRoot.Size.Y.Offset ~= ch then
			windowRoot.Size = UDim2.new(0, cw, 0, ch)
		end
		local cr = math.max(6, math.floor(ISPR.r.x + 0.5))
		if islandCorner.CornerRadius.Offset ~= cr then
			local rU = UDim.new(0, cr)
			islandCorner.CornerRadius = rU; islandSheenCorner.CornerRadius = rU; accentWashCorner.CornerRadius = rU
		end
		if math.abs(rootScale.Scale - ISPR.sc.x) > 0.0005 then
			rootScale.Scale = math.max(0.01, ISPR.sc.x)
		end

		if not _isMobile and windowRoot.Visible then
			local mouse = UserInputService:GetMouseLocation()
			local center = island.AbsolutePosition + (island.AbsoluteSize * 0.5)
			local diff = ((math.deg(math.atan2(mouse.Y - center.Y, mouse.X - center.X)) + 90 - rimRot + 540) % 360) - 180
			rimRot += diff * math.min(1, dt * 8)
			islandRimGrad.Rotation = rimRot
		end

		if pillView.Visible then
			waveT += dt * 5.2
			for i, bar in ipairs(waveBars) do
				local w = (i == 3) and 1.0 or ((i == 2 or i == 4) and 0.78 or 0.55)
				local v = math.sin(waveT + i * 1.1) * 0.5 + 0.5
				bar.Size = UDim2.new(0, 2, 0, 3 + v * 7 * w)
			end
		end
	end))

	-- WINDOW METHODS
	local Window = {}
	local hideTween = nil

	function Window:SetExpanded(expand)
		if state.expanded == expand then return end
		state.expanded = expand
		if expand then
			ISPR.hoverPeek = false
			state.inPillAlert = false
			state.alertToken += 1
		end
		syncIslandState(false)
	end

	function Window:SetHidden(hide)
		if state.hidden == hide then return end
		state.hidden = hide; state.hideToken += 1
		local myTok = state.hideToken
		if hideTween then hideTween:Cancel(); hideTween = nil end
		if hide then
			ISPR.hoverPeek = false
			hideTween = tween(rootScale, T.MICRO, { Scale = 0.01 })
			hideTween.Completed:Connect(function()
				if state.hideToken == myTok and state.hidden then windowRoot.Visible = false end
			end)
			restoreChip.Visible = true; restoreChipScale.Scale = 0.82
			tween(restoreChipScale, T.SPRING, { Scale = 1 })
		else
			restoreChip.Visible = false; windowRoot.Visible = true
			syncIslandState(true)
			local w = state.expanded and baseSize.X or (state.inPillAlert and alertW or pillW)
			local h = state.expanded and baseSize.Y or (state.inPillAlert and alertH or pillH)
			local fit = getFitScale(w, h)
			ISPR.sc.x, ISPR.sc.v, ISPR.sc.g = fit * 0.84, 0, fit
		end
	end

	function Window:SetToggleKey(newKey)
		toggleKey = newKey
	end

	function Window:SetStatus(text, color)
		statusBadge.Text = tostring(text or "READY")
		local col = color and resolveAccentColor(color) or GLASS.MUTED
		tween(statusBadge, T.FAST, { TextColor3 = col })
		tween(cardDot, T.FAST, { BackgroundColor3 = col })
		pillTitle.Text = title .. " · " .. tostring(text or "Ready")
	end

	function Window:SetAccent(themeKey)
		local th = ACCENT_THEMES[themeKey]
		if not th then return end
		state.accentKey = themeKey
		accentCol = th.color
		tween(accentGlow, T.FAST, { BackgroundColor3 = th.color })
		tween(accentWash, T.FAST, { BackgroundColor3 = th.color })
		tween(railVerTag, T.FAST, { BackgroundColor3 = th.color, TextColor3 = th.color })
		tween(cardDot, T.FAST, { BackgroundColor3 = th.color })
		for _, bar in ipairs(waveBars) do tween(bar, T.FAST, { BackgroundColor3 = th.color }) end
		for _, sl in ipairs(state.sliders) do sl.refreshTheme() end
		for _, btn in ipairs(state.accentButtons) do
			if btn and btn.Parent then
				tween(btn, T.FAST, { BackgroundColor3 = th.color })
			end
		end
	end

	function Window:SetGlass(presetKey)
		if not GLASS_PRESETS[presetKey] then return end
		state.glassKey = presetKey
		syncIslandState(false)
	end

	function Window:SetDock(mode)
		if mode ~= "top" and mode ~= "left" then return end
		state.dockMode = mode
		state.docked = true
		applyDockedPos(false)
		syncIslandState(false)
	end

	function Window:Notify(nTitle, nText, duration, accent)
		local dur = duration or 3.2
		local col = resolveAccentColor(accent or state.accentKey)
		if not state.expanded and not state.hidden then
			state.alertToken += 1
			local myTok = state.alertToken
			state.inPillAlert = true
			iaDot.BackgroundColor3 = col; iaText.Text = tostring(nText); iaBar.BackgroundColor3 = col
			iaBar.Size = UDim2.new(1, -28, 0, 2)
			syncIslandState(false)
			tween(iaBar, TweenInfo.new(dur, Enum.EasingStyle.Linear), { Size = UDim2.new(0, 0, 0, 2) })
			task.delay(dur, function()
				if state.alertToken == myTok and alive then
					state.inPillAlert = false
					syncIslandState(false)
				end
			end)
			return
		end

		local slot = create("Frame", { Parent = alertHolder, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1 })
		local pill = create("Frame", {
			Parent = slot, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, -6), Size = UDim2.new(0, 286, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = GLASS.CARD_BG, BackgroundTransparency = 0.08, BorderSizePixel = 0, ClipsDescendants = true,
		})
		create("UICorner", { Parent = pill, CornerRadius = UDim.new(0, 16) })
		addGlassRim(pill, 1, 0.74)
		local row = create("Frame", { Parent = pill, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y })
		create("UIPadding", { Parent = row, PaddingLeft = UDim.new(0, 13), PaddingRight = UDim.new(0, 13), PaddingTop = UDim.new(0, 9), PaddingBottom = UDim.new(0, 9) })
		local dot = create("Frame", { Parent = row, Position = UDim2.new(0, 0, 0, 4), Size = UDim2.new(0, 7, 0, 7), BackgroundColor3 = col, BorderSizePixel = 0 })
		create("UICorner", { Parent = dot, CornerRadius = UDim.new(1, 0) })
		local stack = create("Frame", { Parent = row, BackgroundTransparency = 1, Position = UDim2.new(0, 14, 0, 0), Size = UDim2.new(1, -14, 0, 0), AutomaticSize = Enum.AutomaticSize.Y })
		create("UIListLayout", { Parent = stack, Padding = UDim.new(0, 1) })
		create("TextLabel", { Parent = stack, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 13), Font = Enum.Font.GothamBold, Text = tostring(nTitle), TextColor3 = GLASS.TEXT, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left })
		create("TextLabel", { Parent = stack, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Font = Enum.Font.Gotham, Text = tostring(nText), TextColor3 = GLASS.MUTED, TextSize = 11, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left })
		local sc = create("UIScale", { Parent = pill, Scale = 0.86 })
		tween(sc, T.SPRING, { Scale = 1 }); tween(pill, T.SPRING, { Position = UDim2.new(0.5, 0, 0, 0) })
		task.delay(dur, function()
			if not slot or not slot.Parent then return end
			local out = tween(sc, T.MICRO, { Scale = 0.01 })
			out.Completed:Connect(function() if slot and slot.Parent then slot:Destroy() end end)
		end)
	end

	function Window:Destroy()
		alive = false
		if hideTween then hideTween:Cancel(); hideTween = nil end
		for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
		table.clear(conns)
		if rootGui and rootGui.Parent then rootGui:Destroy() end
		if alertGui and alertGui.Parent then alertGui:Destroy() end
	end

	local function selectTab(tabId)
		if state.activeTab == tabId then return end
		state.activeTab = tabId
		local idx = table.find(state.tabOrder, tabId) or 1
		tabThumb.Visible = true
		tween(tabThumb, T.SPRING, { Position = UDim2.new(0, 0, 0, (idx - 1) * railStepY) })
		for id, tObj in pairs(state.tabs) do
			local active = (id == tabId)
			local col = active and GLASS.INK or GLASS.MUTED
			tween(tObj.label, T.MICRO, { TextColor3 = col })
			for _, part in ipairs(tObj.iconParts) do tween(part, T.MICRO, { BackgroundColor3 = col }) end
			tObj.page.Visible = active
			if active then
				pageTitleLbl.Text = tObj.title
				pageSubLbl.Text = tObj.subtitle
				tObj.page.Position = UDim2.new(0, 0, 0, 10)
				tween(tObj.page, T.FAST, { Position = UDim2.new(0, 0, 0, 0) })
			end
		end
	end

	-- TAB & BENTO CARD BUILDERS
	function Window:AddTab(tabOpts)
		tabOpts = tabOpts or {}
		local tabId = tabOpts.Id or ("tab_" .. tostring(#state.tabOrder + 1))
		local tabTitle = tostring(tabOpts.Title or "Tab")
		local tabSub = tostring(tabOpts.Subtitle or "")
		local tabIcon = tabOpts.Icon or "grid"
		local idx = #state.tabOrder + 1
		table.insert(state.tabOrder, tabId)
		railList.CanvasSize = UDim2.new(0, 0, 0, idx * railStepY)

		local isFirst = (idx == 1)
		local btn = create("TextButton", {
			Parent = railList, Position = UDim2.new(0, 0, 0, (idx - 1) * railStepY), Size = UDim2.new(1, 0, 0, 30),
			BackgroundTransparency = 1, AutoButtonColor = false, Active = true, Text = "", ZIndex = 8,
		})
		create("UICorner", { Parent = btn, CornerRadius = UDim.new(0, 11) })
		addHoverGlass(btn, 0.06)

		local iconParts = makeTabIcon(btn, tabIcon, isFirst and GLASS.INK or GLASS.MUTED)
		local lbl = create("TextLabel", {
			Parent = btn, BackgroundTransparency = 1, Position = UDim2.new(0, 29, 0, 0), Size = UDim2.new(1, -33, 1, 0),
			Font = Enum.Font.GothamBold, Text = tabTitle, TextSize = 10,
			TextColor3 = isFirst and GLASS.INK or GLASS.MUTED, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 9,
		})

		local page = create("ScrollingFrame", {
			Parent = pageHost, Name = tabId .. "_Page", Size = UDim2.new(1, 0, 1, 0),
			BackgroundTransparency = 1, BorderSizePixel = 0, CanvasSize = UDim2.new(0, 0, 0, 0),
			AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 3,
			ScrollBarImageColor3 = GLASS.MUTED, ScrollBarImageTransparency = 0.5, TopImage = "", BottomImage = "",
			Visible = false, ZIndex = 5,
		})
		create("UIPadding", { Parent = page, PaddingRight = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6) })
		create("UIListLayout", { Parent = page, SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 8) })

		state.tabs[tabId] = { title = tabTitle, subtitle = tabSub, btn = btn, label = lbl, iconParts = iconParts, page = page }
		btn.MouseButton1Click:Connect(function() selectTab(tabId) end)
		if isFirst then selectTab(tabId) end

		local Tab = { Page = page }

		function Tab:AddCard(cardOpts)
			cardOpts = cardOpts or {}
			local card = create("Frame", {
				Parent = page, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
				BackgroundColor3 = GLASS.BENTO_BG, BackgroundTransparency = 0.16, BorderSizePixel = 0, ZIndex = 5,
			})
			create("UICorner", { Parent = card, CornerRadius = UDim.new(0, 16) })
			addGlassRim(card, 1, 0.85)
			create("UIPadding", { Parent = card, PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12), PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 10) })
			create("UIListLayout", { Parent = card, SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 7) })

			if cardOpts.Title and cardOpts.Title ~= "" then
				create("TextLabel", {
					Parent = card, LayoutOrder = 0, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 15),
					Font = Enum.Font.GothamBold, Text = tostring(cardOpts.Title), TextColor3 = GLASS.TEXT, TextSize = 11,
					TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 7,
				})
			end
			if cardOpts.Description and cardOpts.Description ~= "" then
				create("TextLabel", {
					Parent = card, LayoutOrder = 1, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
					Font = Enum.Font.Gotham, Text = tostring(cardOpts.Description), TextColor3 = GLASS.SUBTLE, TextSize = 9,
					TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 7,
				})
			end

			local Card = { Frame = card }
			local orderCounter = 10
			local function nextOrder() orderCounter += 1; return orderCounter end

			function Card:AddButton(bOpts)
				bOpts = bOpts or {}
				local useAcc = bOpts.Accent == true
				local bgCol = useAcc and accentCol or GLASS.SURFACE
				local txtCol = useAcc and GLASS.WHITE or GLASS.TEXT
				local b = create("TextButton", {
					Parent = card, LayoutOrder = nextOrder(), Size = UDim2.new(1, 0, 0, 28),
					BackgroundColor3 = bgCol, BackgroundTransparency = useAcc and 0.18 or 0.90,
					AutoButtonColor = false, Active = true, BorderSizePixel = 0,
					Font = Enum.Font.GothamBold, Text = tostring(bOpts.Text or "Button"), TextColor3 = txtCol, TextSize = 10, ZIndex = 7,
				})
				create("UICorner", { Parent = b, CornerRadius = UDim.new(1, 0) })
				addGlassRim(b, 1, useAcc and 0.55 or 0.84)
				addHoverGlass(b, 0.08)
				if useAcc then
					table.insert(state.accentButtons, b)
				end
				b.MouseButton1Click:Connect(function()
					if type(bOpts.Callback) == "function" then bOpts.Callback() end
				end)
				return b
			end

			function Card:AddToggle(tOpts)
				tOpts = tOpts or {}
				local val = (tOpts.Default == true)
				local labelText = tostring(tOpts.Text or "Toggle")
				local onCol = resolveAccentColor(tOpts.Color or "green")

				local b = create("TextButton", {
					Parent = card, LayoutOrder = nextOrder(), Size = UDim2.new(1, 0, 0, 28),
					BackgroundColor3 = GLASS.SURFACE, BackgroundTransparency = 0.90,
					AutoButtonColor = false, Active = true, BorderSizePixel = 0,
					Font = Enum.Font.GothamBold, Text = "", TextColor3 = GLASS.MUTED, TextSize = 10, ZIndex = 7,
				})
				create("UICorner", { Parent = b, CornerRadius = UDim.new(1, 0) })
				local rim = addGlassRim(b, 1, 0.85)
				addHoverGlass(b, 0.08)

				local function render(v, fire)
					val = (v == true)
					b.Text = labelText .. (val and ": On" or ": Off")
					if val then
						tween(b, T.FAST, { BackgroundColor3 = onCol, BackgroundTransparency = 0.78, TextColor3 = onCol })
						tween(rim, T.FAST, { Color = onCol, Transparency = 0.45 })
					else
						tween(b, T.FAST, { BackgroundColor3 = GLASS.SURFACE, BackgroundTransparency = 0.90, TextColor3 = GLASS.MUTED })
						tween(rim, T.FAST, { Color = GLASS.WHITE, Transparency = 0.85 })
					end
					if fire and type(tOpts.Callback) == "function" then tOpts.Callback(val) end
				end

				b.MouseButton1Click:Connect(function() render(not val, true) end)
				render(val, false)
				return { Set = function(_, v) render(v, false) end, Get = function() return val end, Button = b }
			end

			function Card:AddSlider(sOpts)
				sOpts = sOpts or {}
				local minV = sOpts.Min or 0
				local maxV = sOpts.Max or 100
				local stepV = sOpts.Step or 1
				local curV = sOpts.Default or minV
				local suffix = tostring(sOpts.Suffix or "")

				local box = create("Frame", {
					Parent = card, LayoutOrder = nextOrder(), Size = UDim2.new(1, 0, 0, 44),
					BackgroundColor3 = GLASS.INSET_BG, BackgroundTransparency = 0.25, BorderSizePixel = 0, ZIndex = 7,
				})
				create("UICorner", { Parent = box, CornerRadius = UDim.new(0, 10) })
				addGlassRim(box, 1, 0.88)

				create("TextLabel", {
					Parent = box, BackgroundTransparency = 1, Position = UDim2.new(0, 9, 0, 4), Size = UDim2.new(0.55, -9, 0, 14),
					Font = Enum.Font.GothamBold, Text = tostring(sOpts.Title or "Slider"), TextColor3 = GLASS.SUBTLE, TextSize = 9, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 8,
				})
				local valLbl = create("TextLabel", {
					Parent = box, BackgroundTransparency = 1, Position = UDim2.new(0.55, 0, 0, 4), Size = UDim2.new(0.45, -9, 0, 14),
					Font = Enum.Font.GothamBold, Text = "", TextColor3 = GLASS.CYAN, TextSize = 9, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 8,
				})

				local minusBtn = create("TextButton", {
					Parent = box, Position = UDim2.new(0, 7, 0, 21), Size = UDim2.new(0, 18, 0, 18),
					BackgroundColor3 = GLASS.SURFACE, BackgroundTransparency = 0.88, AutoButtonColor = false, Active = true,
					Font = Enum.Font.GothamBold, Text = "-", TextColor3 = GLASS.TEXT, TextSize = 11, ZIndex = 9,
				})
				create("UICorner", { Parent = minusBtn, CornerRadius = UDim.new(1, 0) })
				addHoverGlass(minusBtn, 0.08)

				local plusBtn = create("TextButton", {
					Parent = box, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -7, 0, 21), Size = UDim2.new(0, 18, 0, 18),
					BackgroundColor3 = GLASS.SURFACE, BackgroundTransparency = 0.88, AutoButtonColor = false, Active = true,
					Font = Enum.Font.GothamBold, Text = "+", TextColor3 = GLASS.TEXT, TextSize = 11, ZIndex = 9,
				})
				create("UICorner", { Parent = plusBtn, CornerRadius = UDim.new(1, 0) })
				addHoverGlass(plusBtn, 0.08)

				local trackHit = create("TextButton", {
					Parent = box, Position = UDim2.new(0, 30, 0, 20), Size = UDim2.new(1, -60, 0, 20),
					BackgroundTransparency = 1, AutoButtonColor = false, Active = true, Text = "", ZIndex = 9,
				})
				local trackBar = create("Frame", {
					Parent = trackHit, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 0, 0.5, 0), Size = UDim2.new(1, 0, 0, 5),
					BackgroundColor3 = GLASS.SURFACE, BackgroundTransparency = 0.86, BorderSizePixel = 0, ClipsDescendants = true, ZIndex = 8,
				})
				create("UICorner", { Parent = trackBar, CornerRadius = UDim.new(1, 0) })

				local fillBar = create("Frame", {
					Parent = trackBar, Size = UDim2.new(0, 0, 1, 0), BackgroundColor3 = accentCol, BorderSizePixel = 0, ZIndex = 9,
				})
				create("UICorner", { Parent = fillBar, CornerRadius = UDim.new(1, 0) })

				local knob = create("Frame", {
					Parent = trackHit, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 0, 0.5, 0),
					Size = UDim2.new(0, 11, 0, 11), BackgroundColor3 = GLASS.WHITE, BorderSizePixel = 0, ZIndex = 10,
				})
				create("UICorner", { Parent = knob, CornerRadius = UDim.new(1, 0) })

				local function setVal(v, fire)
					local snapped = math.floor((math.clamp(v, minV, maxV) - minV) / stepV + 0.5) * stepV + minV
					curV = math.clamp(snapped, minV, maxV)
					local alpha = (maxV > minV) and ((curV - minV) / (maxV - minV)) or 0
					fillBar.Size = UDim2.new(alpha, 0, 1, 0)
					fillBar.BackgroundColor3 = accentCol
					knob.Position = UDim2.new(alpha, 0, 0.5, 0)
					valLbl.Text = formatSliderValue(curV, stepV) .. suffix
					if fire and type(sOpts.Callback) == "function" then sOpts.Callback(curV) end
				end

				local dragging = false
				local function fromX(xPos)
					local a = math.clamp((xPos - trackHit.AbsolutePosition.X) / math.max(1, trackHit.AbsoluteSize.X), 0, 1)
					setVal(minV + a * (maxV - minV), true)
				end
				trackHit.InputBegan:Connect(function(inp)
					if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
						dragging = true; fromX(inp.Position.X)
					end
				end)
				track(UserInputService.InputChanged:Connect(function(inp)
					if dragging and (inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch) then
						fromX(inp.Position.X)
					end
				end))
				track(UserInputService.InputEnded:Connect(function(inp)
					if dragging and (inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch) then
						dragging = false
					end
				end))
				minusBtn.MouseButton1Click:Connect(function() setVal(curV - stepV, true) end)
				plusBtn.MouseButton1Click:Connect(function() setVal(curV + stepV, true) end)

				setVal(curV, false)
				local handle = {
					Set = function(_, v) setVal(v, false) end,
					Get = function() return curV end,
					refreshTheme = function() fillBar.BackgroundColor3 = accentCol end,
				}
				table.insert(state.sliders, handle)
				return handle
			end

			function Card:AddInput(iOpts)
				iOpts = iOpts or {}
				local wrap = create("Frame", {
					Parent = card, LayoutOrder = nextOrder(), Size = UDim2.new(1, 0, 0, 28),
					BackgroundColor3 = GLASS.INSET_BG, BackgroundTransparency = 0.25, BorderSizePixel = 0, ZIndex = 7,
				})
				create("UICorner", { Parent = wrap, CornerRadius = UDim.new(1, 0) })
				addGlassRim(wrap, 1, 0.84)
				local box = create("TextBox", {
					Parent = wrap, BackgroundTransparency = 1, Position = UDim2.new(0, 12, 0, 0), Size = UDim2.new(1, -24, 1, 0),
					ClearTextOnFocus = false, Font = Enum.Font.Gotham,
					PlaceholderText = tostring(iOpts.Placeholder or "Enter text..."), PlaceholderColor3 = GLASS.SUBTLE,
					Text = tostring(iOpts.Default or ""), TextColor3 = GLASS.TEXT, TextSize = 10,
					TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 8,
				})
				box.FocusLost:Connect(function(enterPressed)
					if type(iOpts.Callback) == "function" then iOpts.Callback(box.Text, enterPressed) end
				end)
				return box
			end

			function Card:AddCycle(cOpts)
				cOpts = cOpts or {}
				local options = cOpts.Options or { "Option 1", "Option 2" }
				local idx = 1
				if type(cOpts.Default) == "number" then
					idx = math.clamp(cOpts.Default, 1, #options)
				elseif cOpts.Default ~= nil then
					idx = table.find(options, cOpts.Default) or 1
				end
				local prefix = tostring(cOpts.Title or "Mode") .. ": "

				local b = create("TextButton", {
					Parent = card, LayoutOrder = nextOrder(), Size = UDim2.new(1, 0, 0, 28),
					BackgroundColor3 = GLASS.SURFACE, BackgroundTransparency = 0.90,
					AutoButtonColor = false, Active = true, BorderSizePixel = 0,
					Font = Enum.Font.GothamBold, Text = prefix .. tostring(options[idx]), TextColor3 = GLASS.CYAN, TextSize = 10, ZIndex = 7,
				})
				create("UICorner", { Parent = b, CornerRadius = UDim.new(1, 0) })
				addGlassRim(b, 1, 0.84)
				addHoverGlass(b, 0.08)

				local function setChoice(target, fire)
					local newIdx = type(target) == "number" and target or table.find(options, target)
					if not newIdx then return end
					idx = math.clamp(newIdx, 1, #options)
					b.Text = prefix .. tostring(options[idx])
					if fire and type(cOpts.Callback) == "function" then cOpts.Callback(options[idx], idx) end
				end

				b.MouseButton1Click:Connect(function()
					setChoice((idx % #options) + 1, true)
				end)

				return {
					Set = function(_, target) setChoice(target, false) end,
					Get = function() return options[idx], idx end,
					Button = b,
				}
			end

			return Card
		end

		return Tab
	end

	-- INTERACTION WIRING
	pillView.MouseEnter:Connect(function() ISPR.hoverPeek = true end)
	pillView.MouseLeave:Connect(function() ISPR.hoverPeek = false end)

	attachDrag(hdr)
	attachDrag(railHdr)
	attachDrag(pillTap, function() Window:SetExpanded(true) end)
	attachDrag(iaTap, function() Window:SetExpanded(true) end)

	local lastGrabClick = 0
	attachDrag(grabBar, function()
		local now = os.clock()
		if now - lastGrabClick < 0.35 then Window:SetExpanded(false) end
		lastGrabClick = now
	end)

	pillToggleBtn.MouseButton1Click:Connect(function() Window:SetExpanded(true) end)
	collapseBtn.MouseButton1Click:Connect(function() Window:SetExpanded(false) end)
	hideBtn.MouseButton1Click:Connect(function() Window:SetHidden(true) end)
	restoreChip.MouseButton1Click:Connect(function() Window:SetHidden(false) end)

	track(UserInputService.InputBegan:Connect(function(input, gp)
		if gp then return end
		if toggleKey and input.KeyCode == toggleKey then
			Window:SetHidden(not state.hidden)
		end
	end))

	syncIslandState(true)
	return Window
end

return VisionOS
