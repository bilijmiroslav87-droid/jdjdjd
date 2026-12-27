--!strict
-- ============================================================================
-- NURSULTAN STUDIO :: UNSTABLE SMP FFA EDITION (Single LocalScript)
-- Drop this single LocalScript into: StarterPlayer -> StarterPlayerScripts
-- Menu: RightShift on PC or the NS button; touch controls are not Studio-verified.
-- Auto Mace optionally uses the game's existing Controller_5 and network modules.
-- Elytra integration and compatibility with the target place remain unverified.
-- ============================================================================

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Stats = game:GetService("Stats")
local TextService = game:GetService("TextService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

-- Remove old instance if reloaded
local existingGui = PlayerGui:FindFirstChild("NursultanUnstableFFA")
if existingGui then
	existingGui:Destroy()
end

-- ============================================================================
-- 1. CONFIG & THEMES
-- ============================================================================
type ThemePalette = {
	Name: string,
	Accent1: Color3,
	Accent2: Color3,
	Background: Color3,
	Surface: Color3,
	SurfaceElevated: Color3,
	Stroke: Color3,
	TextPrimary: Color3,
	TextMuted: Color3,
	Success: Color3,
	Danger: Color3,
	Warning: Color3,
}

local CONFIG = {
	ClientName = "NURSULTAN",
	ClientTag = "FFA",
	Version = "v2.0",
	MenuKey = Enum.KeyCode.RightShift,
	ElytraSwapKey = Enum.KeyCode.R,
	-- Tool name keywords matched in Backpack / Character (case-insensitive substring)
	ToolKeywords = {
		Mace = { "mace", "hammer", "heavy" },
		Sword = { "sword", "katana", "blade", "axe" },
		Elytra = { "elytra", "wings", "glider" },
		WindCharge = { "wind", "charge", "breeze" },
		Heal = { "gapple", "golden", "apple", "totem", "heal", "potion" },
	},
	QuickBarModules = {
		"ElytraMace",
		"ElytraSwap",
		"AutoMace",
		"ElytraTarget",
		"KillAura",
		"Fly",
	},
}

local THEME_ORDER = { "NursultanViolet", "CyberCyan", "BloodCrimson", "AuroraEmerald" }
local THEMES: { [string]: ThemePalette } = {
	NursultanViolet = {
		Name = "Nursultan Violet",
		Accent1 = Color3.fromRGB(167, 139, 250),
		Accent2 = Color3.fromRGB(129, 140, 248),
		Background = Color3.fromRGB(15, 17, 23),
		Surface = Color3.fromRGB(24, 27, 36),
		SurfaceElevated = Color3.fromRGB(39, 43, 56),
		Stroke = Color3.fromRGB(73, 77, 94),
		TextPrimary = Color3.fromRGB(245, 246, 250),
		TextMuted = Color3.fromRGB(179, 184, 199),
		Success = Color3.fromRGB(52, 211, 153),
		Danger = Color3.fromRGB(248, 113, 113),
		Warning = Color3.fromRGB(251, 191, 36),
	},
	CyberCyan = {
		Name = "Cyber Cyan",
		Accent1 = Color3.fromRGB(34, 211, 238),
		Accent2 = Color3.fromRGB(59, 130, 246),
		Background = Color3.fromRGB(10, 15, 22),
		Surface = Color3.fromRGB(16, 24, 36),
		SurfaceElevated = Color3.fromRGB(24, 35, 52),
		Stroke = Color3.fromRGB(43, 66, 94),
		TextPrimary = Color3.fromRGB(240, 249, 255),
		TextMuted = Color3.fromRGB(138, 165, 192),
		Success = Color3.fromRGB(45, 212, 191),
		Danger = Color3.fromRGB(244, 63, 94),
		Warning = Color3.fromRGB(250, 204, 21),
	},
	BloodCrimson = {
		Name = "Blood Crimson",
		Accent1 = Color3.fromRGB(244, 63, 94),
		Accent2 = Color3.fromRGB(249, 115, 22),
		Background = Color3.fromRGB(18, 11, 14),
		Surface = Color3.fromRGB(27, 17, 21),
		SurfaceElevated = Color3.fromRGB(39, 25, 31),
		Stroke = Color3.fromRGB(82, 46, 56),
		TextPrimary = Color3.fromRGB(255, 242, 244),
		TextMuted = Color3.fromRGB(178, 140, 148),
		Success = Color3.fromRGB(52, 211, 153),
		Danger = Color3.fromRGB(251, 113, 133),
		Warning = Color3.fromRGB(251, 191, 36),
	},
	AuroraEmerald = {
		Name = "Aurora Emerald",
		Accent1 = Color3.fromRGB(16, 185, 129),
		Accent2 = Color3.fromRGB(6, 182, 212),
		Background = Color3.fromRGB(10, 18, 16),
		Surface = Color3.fromRGB(16, 28, 25),
		SurfaceElevated = Color3.fromRGB(24, 42, 38),
		Stroke = Color3.fromRGB(43, 78, 70),
		TextPrimary = Color3.fromRGB(238, 253, 248),
		TextMuted = Color3.fromRGB(136, 176, 166),
		Success = Color3.fromRGB(74, 222, 128),
		Danger = Color3.fromRGB(248, 113, 113),
		Warning = Color3.fromRGB(251, 191, 36),
	},
}

local Theme = {
	CurrentKey = "NursultanViolet",
	Current = THEMES.NursultanViolet,
	TweenFast = TweenInfo.new(0.16, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),
	TweenMed = TweenInfo.new(0.25, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
}

local themeListeners: { (ThemePalette, string) -> () } = {}
local trackedGradients: { [UIGradient]: { Speed: number } } = {}

local function tween(inst: Instance, info: TweenInfo, props: { [string]: any }): Tween
	local tw = TweenService:Create(inst, info, props)
	tw:Play()
	return tw
end

local function getAccentSeq(): ColorSequence
	local p = Theme.Current
	return ColorSequence.new({
		ColorSequenceKeypoint.new(0, p.Accent1),
		ColorSequenceKeypoint.new(0.5, p.Accent2),
		ColorSequenceKeypoint.new(1, p.Accent1),
	})
end

local function attachGradient(parent: GuiObject | UIStroke, rot: number?, speed: number?): UIGradient
	local g = Instance.new("UIGradient")
	g.Color = getAccentSeq()
	g.Rotation = rot or 0
	g.Parent = parent
	trackedGradients[g] = { Speed = speed or 0 }
	g.Destroying:Connect(function()
		trackedGradients[g] = nil
	end)
	return g
end

local function getAnimatedAccent(offset: number?): Color3
	local t = (math.sin(os.clock() * 2.2 + (offset or 0)) + 1) * 0.5
	return Theme.Current.Accent1:Lerp(Theme.Current.Accent2, t)
end

local function onThemeChanged(cb: (ThemePalette, string) -> ())
	table.insert(themeListeners, cb)
end

local function setTheme(key: string)
	local pal = THEMES[key]
	if not pal then
		return
	end
	Theme.CurrentKey = key
	Theme.Current = pal
	local seq = getAccentSeq()
	for g in pairs(trackedGradients) do
		if g.Parent then
			g.Color = seq
		else
			trackedGradients[g] = nil
		end
	end
	for _, cb in ipairs(themeListeners) do
		task.spawn(cb, pal, key)
	end
end

local function addCorner(parent: Instance, r: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = parent
end

local function addStroke(parent: Instance, thickness: number, transparency: number?): UIStroke
	local s = Instance.new("UIStroke")
	s.Color = Theme.Current.Stroke
	s.Thickness = thickness
	s.Transparency = transparency or 0.25
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = parent
	return s
end

local function makeDraggable(handle: GuiObject, target: GuiObject)
	local dragging = false
	local dragStart = Vector2.zero
	local startPos = UDim2.new()
	handle.InputBegan:Connect(function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragStart = Vector2.new(input.Position.X, input.Position.Y)
			startPos = target.Position
		end
	end)
	UserInputService.InputChanged:Connect(function(input: InputObject)
		if not dragging then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
			local d = Vector2.new(input.Position.X, input.Position.Y) - dragStart
			target.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
		end
	end)
	UserInputService.InputEnded:Connect(function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end)
end

-- ============================================================================
-- 2. CHARACTER & TOOL HELPERS (UNSTABLE SMP FFA)
-- ============================================================================
local function getCharParts(player: Player): (Model?, Humanoid?, BasePart?)
	local char = player.Character
	if not char then
		return nil, nil, nil
	end
	local hum = char:FindFirstChildOfClass("Humanoid")
	local root = char:FindFirstChild("HumanoidRootPart")
	if not hum or not root or not root:IsA("BasePart") then
		return char, nil, nil
	end
	return char, hum, root
end

local function findToolByKeywords(keywords: { string }): Tool?
	local char = LocalPlayer.Character
	local backpack = LocalPlayer:FindFirstChildOfClass("Backpack")

	local function matches(toolName: string): boolean
		local lower = string.lower(toolName)
		for _, kw in ipairs(keywords) do
			if string.find(lower, kw, 1, true) then
				return true
			end
		end
		return false
	end

	if char then
		for _, item in ipairs(char:GetChildren()) do
			if item:IsA("Tool") and matches(item.Name) then
				return item
			end
		end
	end
	if backpack then
		for _, item in ipairs(backpack:GetChildren()) do
			if item:IsA("Tool") and matches(item.Name) then
				return item
			end
		end
	end
	return nil
end

local function getEquippedTool(): Tool?
	local char = LocalPlayer.Character
	if not char then
		return nil
	end
	return char:FindFirstChildOfClass("Tool")
end

local function equipTool(tool: Tool?): boolean
	if not tool then
		return false
	end
	local char, hum = getCharParts(LocalPlayer)
	if not char or not hum or hum.Health <= 0 then
		return false
	end
	if tool.Parent ~= char then
		hum:EquipTool(tool)
	end
	return true
end

local function pickBestTarget(maxRange: number, priority: string, teamCheck: boolean): Player?
	local _, myHum, myRoot = getCharParts(LocalPlayer)
	if not myHum or not myRoot or myHum.Health <= 0 then
		return nil
	end
	local best: Player? = nil
	local bestScore = math.huge
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= LocalPlayer then
			if not (teamCheck and LocalPlayer.Team and plr.Team == LocalPlayer.Team) then
				local _, tHum, tRoot = getCharParts(plr)
				if tHum and tRoot and tHum.Health > 0 then
					local dist = (tRoot.Position - myRoot.Position).Magnitude
					if dist <= maxRange then
						local score = if priority == "LowestHP" then tHum.Health else dist
						if score < bestScore then
							bestScore = score
							best = plr
						end
					end
				end
			end
		end
	end
	return best
end

-- ============================================================================
-- 3. ROOT SCREENGUI & HUD (Watermark, ArrayList, Target HUD, Notifications)
-- ============================================================================
local rootGui = Instance.new("ScreenGui")
rootGui.Name = "NursultanUnstableFFA"
rootGui.ResetOnSpawn = false
rootGui.IgnoreGuiInset = true
rootGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
rootGui.Parent = PlayerGui

local HUDState = {
	Watermark = true,
	ArrayList = true,
	TargetHUD = true,
	Notifications = true,
	PreviewTargetHUD = false,
}

local activeTarget: Player? = nil
local avatarCache: { [number]: string } = {}
local activeArrayEntries: { [string]: { Frame: Frame, Width: number } } = {}

local function getAvatarThumb(userId: number): string
	local cached = avatarCache[userId]
	if cached ~= nil then
		return cached
	end
	-- Mark the request as pending before yielding so render frames do not start duplicates.
	avatarCache[userId] = ""
	task.spawn(function()
		local ok, url, ready = pcall(function()
			return Players:GetUserThumbnailAsync(userId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size150x150)
		end)
		if ok and ready and type(url) == "string" then
			avatarCache[userId] = url
		else
			task.delay(5, function()
				avatarCache[userId] = nil
			end)
		end
	end)
	return ""
end

-- Watermark
local watermarkFrame = Instance.new("Frame")
watermarkFrame.Name = "Watermark"
watermarkFrame.Position = UDim2.fromOffset(14, 14)
watermarkFrame.Size = UDim2.fromOffset(300, 34)
watermarkFrame.AutomaticSize = Enum.AutomaticSize.X
watermarkFrame.BackgroundColor3 = Theme.Current.Background
watermarkFrame.BackgroundTransparency = 0.12
watermarkFrame.BorderSizePixel = 0
watermarkFrame.ClipsDescendants = true
watermarkFrame.Parent = rootGui
addCorner(watermarkFrame, 9)
local wmStroke = addStroke(watermarkFrame, 1.2, 0.2)

local wmTopLine = Instance.new("Frame")
wmTopLine.Size = UDim2.new(1, 0, 0, 2)
wmTopLine.BorderSizePixel = 0
wmTopLine.BackgroundColor3 = Color3.new(1, 1, 1)
wmTopLine.Parent = watermarkFrame
attachGradient(wmTopLine, 0, 1.1)

local wmContent = Instance.new("Frame")
wmContent.BackgroundTransparency = 1
wmContent.Size = UDim2.new(0, 0, 1, 0)
wmContent.AutomaticSize = Enum.AutomaticSize.X
wmContent.Parent = watermarkFrame

local wmPad = Instance.new("UIPadding")
wmPad.PaddingLeft = UDim.new(0, 12)
wmPad.PaddingRight = UDim.new(0, 12)
wmPad.PaddingTop = UDim.new(0, 2)
wmPad.Parent = wmContent

local wmLayout = Instance.new("UIListLayout")
wmLayout.FillDirection = Enum.FillDirection.Horizontal
wmLayout.VerticalAlignment = Enum.VerticalAlignment.Center
wmLayout.Padding = UDim.new(0, 8)
wmLayout.Parent = wmContent

local wmTitle = Instance.new("TextLabel")
wmTitle.BackgroundTransparency = 1
wmTitle.AutomaticSize = Enum.AutomaticSize.XY
wmTitle.Font = Enum.Font.GothamBold
wmTitle.TextSize = 13
wmTitle.TextColor3 = Color3.new(1, 1, 1)
wmTitle.Text = CONFIG.ClientName
wmTitle.Parent = wmContent
attachGradient(wmTitle, 0, 0.8)

local wmBadge = Instance.new("TextLabel")
wmBadge.BackgroundColor3 = Theme.Current.SurfaceElevated
wmBadge.Size = UDim2.fromOffset(38, 18)
wmBadge.Font = Enum.Font.GothamBold
wmBadge.TextSize = 10
wmBadge.TextColor3 = Theme.Current.Accent1
wmBadge.Text = CONFIG.ClientTag
wmBadge.Parent = wmContent
addCorner(wmBadge, 5)

local wmSub = Instance.new("TextLabel")
wmSub.BackgroundTransparency = 1
wmSub.AutomaticSize = Enum.AutomaticSize.XY
wmSub.Font = Enum.Font.RobotoMono
wmSub.TextSize = 12
wmSub.TextColor3 = Theme.Current.TextMuted
wmSub.Text = "| fps — | ping —"
wmSub.Parent = wmContent

makeDraggable(watermarkFrame, watermarkFrame)

-- ArrayList
local arrayContainer = Instance.new("Frame")
arrayContainer.Name = "ArrayList"
arrayContainer.AnchorPoint = Vector2.new(1, 0)
arrayContainer.Position = UDim2.new(1, -14, 0, 14)
arrayContainer.Size = UDim2.fromOffset(240, 440)
arrayContainer.BackgroundTransparency = 1
arrayContainer.Parent = rootGui

local arrayLayout = Instance.new("UIListLayout")
arrayLayout.FillDirection = Enum.FillDirection.Vertical
arrayLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
arrayLayout.SortOrder = Enum.SortOrder.LayoutOrder
arrayLayout.Padding = UDim.new(0, 3)
arrayLayout.Parent = arrayContainer

local function refreshArraySort()
	local items = {}
	for name, entry in pairs(activeArrayEntries) do
		table.insert(items, { Name = name, Width = entry.Width, Frame = entry.Frame })
	end
	table.sort(items, function(a, b)
		if a.Width == b.Width then
			return a.Name < b.Name
		end
		return a.Width > b.Width
	end)
	for i, it in ipairs(items) do
		it.Frame.LayoutOrder = i
	end
end

local function setArrayModule(name: string, active: boolean, tag: string?)
	local existing = activeArrayEntries[name]
	if not active then
		if existing then
			activeArrayEntries[name] = nil
			local f = existing.Frame
			tween(f, Theme.TweenFast, { Size = UDim2.fromOffset(0, 22), BackgroundTransparency = 1 })
			task.delay(0.18, function()
				if f.Parent then
					f:Destroy()
				end
			end)
			refreshArraySort()
		end
		return
	end

	local displayText = if tag and tag ~= "" then (name .. "  " .. tag) else name
	local sz = TextService:GetTextSize(displayText, 12, Enum.Font.Gotham, Vector2.new(300, 22))
	local width = math.ceil(sz.X) + 20

	if existing then
		existing.Width = width
		local lbl = existing.Frame:FindFirstChild("Label")
		if lbl and lbl:IsA("TextLabel") then
			lbl.Text = displayText
		end
		tween(existing.Frame, Theme.TweenFast, { Size = UDim2.fromOffset(width, 22) })
		refreshArraySort()
		return
	end

	local row = Instance.new("Frame")
	row.Size = UDim2.fromOffset(0, 22)
	row.BackgroundColor3 = Theme.Current.Background
	row.BackgroundTransparency = 0.16
	row.BorderSizePixel = 0
	row.ClipsDescendants = true
	row.Parent = arrayContainer
	addCorner(row, 5)

	local bar = Instance.new("Frame")
	bar.AnchorPoint = Vector2.new(1, 0)
	bar.Position = UDim2.fromScale(1, 0)
	bar.Size = UDim2.new(0, 3, 1, 0)
	bar.BorderSizePixel = 0
	bar.BackgroundColor3 = Color3.new(1, 1, 1)
	bar.Parent = row
	attachGradient(bar, 90, 0.9)

	local lbl = Instance.new("TextLabel")
	lbl.Name = "Label"
	lbl.Position = UDim2.fromOffset(8, 0)
	lbl.Size = UDim2.new(1, -16, 1, 0)
	lbl.BackgroundTransparency = 1
	lbl.Font = Enum.Font.Gotham
	lbl.TextSize = 12
	lbl.TextXAlignment = Enum.TextXAlignment.Right
	lbl.TextColor3 = Theme.Current.TextPrimary
	lbl.Text = displayText
	lbl.Parent = row

	activeArrayEntries[name] = { Frame = row, Width = width }
	tween(row, Theme.TweenFast, { Size = UDim2.fromOffset(width, 22) })
	refreshArraySort()
end

-- Target HUD
local targetCard = Instance.new("Frame")
targetCard.Name = "TargetHUD"
targetCard.AnchorPoint = Vector2.new(0.5, 1)
targetCard.Position = UDim2.new(0.5, 0, 1, -108)
targetCard.Size = UDim2.fromOffset(252, 76)
targetCard.BackgroundColor3 = Theme.Current.Background
targetCard.BackgroundTransparency = 0.1
targetCard.BorderSizePixel = 0
targetCard.Visible = false
targetCard.Parent = rootGui
addCorner(targetCard, 12)
local targetStroke = addStroke(targetCard, 1.3, 0.15)
attachGradient(targetStroke, 45, 0.7)

local avatarWrap = Instance.new("Frame")
avatarWrap.Position = UDim2.fromOffset(10, 11)
avatarWrap.Size = UDim2.fromOffset(54, 54)
avatarWrap.BackgroundColor3 = Theme.Current.SurfaceElevated
avatarWrap.BorderSizePixel = 0
avatarWrap.ClipsDescendants = true
avatarWrap.Parent = targetCard
addCorner(avatarWrap, 10)
local avStroke = addStroke(avatarWrap, 1.2, 0.2)

local targetAvatar = Instance.new("ImageLabel")
targetAvatar.Size = UDim2.fromScale(1, 1)
targetAvatar.BackgroundTransparency = 1
targetAvatar.Image = ""
targetAvatar.Parent = avatarWrap

local targetNameLbl = Instance.new("TextLabel")
targetNameLbl.Position = UDim2.fromOffset(74, 10)
targetNameLbl.Size = UDim2.fromOffset(122, 18)
targetNameLbl.BackgroundTransparency = 1
targetNameLbl.Font = Enum.Font.GothamBold
targetNameLbl.TextSize = 14
targetNameLbl.TextXAlignment = Enum.TextXAlignment.Left
targetNameLbl.TextTruncate = Enum.TextTruncate.AtEnd
targetNameLbl.TextColor3 = Theme.Current.TextPrimary
targetNameLbl.Text = "Target"
targetNameLbl.Parent = targetCard

local targetBadge = Instance.new("TextLabel")
targetBadge.AnchorPoint = Vector2.new(1, 0)
targetBadge.Position = UDim2.new(1, -10, 0, 10)
targetBadge.Size = UDim2.fromOffset(48, 18)
targetBadge.BackgroundColor3 = Theme.Current.SurfaceElevated
targetBadge.Font = Enum.Font.GothamBold
targetBadge.TextSize = 10
targetBadge.TextColor3 = Theme.Current.Success
targetBadge.Text = "WIN"
targetBadge.Parent = targetCard
addCorner(targetBadge, 5)

local targetDistLbl = Instance.new("TextLabel")
targetDistLbl.Position = UDim2.fromOffset(74, 29)
targetDistLbl.Size = UDim2.fromOffset(166, 14)
targetDistLbl.BackgroundTransparency = 1
targetDistLbl.Font = Enum.Font.RobotoMono
targetDistLbl.TextSize = 11
targetDistLbl.TextXAlignment = Enum.TextXAlignment.Left
targetDistLbl.TextColor3 = Theme.Current.TextMuted
targetDistLbl.Text = "0.0 st"
targetDistLbl.Parent = targetCard

local hpTrack = Instance.new("Frame")
hpTrack.Position = UDim2.fromOffset(74, 49)
hpTrack.Size = UDim2.fromOffset(166, 16)
hpTrack.BackgroundColor3 = Theme.Current.SurfaceElevated
hpTrack.BorderSizePixel = 0
hpTrack.ClipsDescendants = true
hpTrack.Parent = targetCard
addCorner(hpTrack, 6)

local targetHpFill = Instance.new("Frame")
targetHpFill.Size = UDim2.fromScale(1, 1)
targetHpFill.BackgroundColor3 = Color3.new(1, 1, 1)
targetHpFill.BorderSizePixel = 0
targetHpFill.Parent = hpTrack
addCorner(targetHpFill, 6)
attachGradient(targetHpFill, 0, 0.9)

local targetHpText = Instance.new("TextLabel")
targetHpText.Size = UDim2.fromScale(1, 1)
targetHpText.BackgroundTransparency = 1
targetHpText.Font = Enum.Font.GothamBold
targetHpText.TextSize = 10
targetHpText.TextColor3 = Color3.new(1, 1, 1)
targetHpText.Text = "100 / 100 HP"
targetHpText.ZIndex = 2
targetHpText.Parent = hpTrack

makeDraggable(targetCard, targetCard)

-- Notifications
local notifContainer = Instance.new("Frame")
notifContainer.Name = "Notifications"
notifContainer.AnchorPoint = Vector2.new(1, 1)
notifContainer.Position = UDim2.new(1, -14, 1, -18)
notifContainer.Size = UDim2.fromOffset(252, 300)
notifContainer.BackgroundTransparency = 1
notifContainer.Parent = rootGui

local notifLayout = Instance.new("UIListLayout")
notifLayout.FillDirection = Enum.FillDirection.Vertical
notifLayout.VerticalAlignment = Enum.VerticalAlignment.Bottom
notifLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
notifLayout.Padding = UDim.new(0, 6)
notifLayout.Parent = notifContainer

local function notify(title: string, msg: string, positive: boolean?)
	if not HUDState.Notifications then
		return
	end
	local p = Theme.Current
	local card = Instance.new("Frame")
	card.Size = UDim2.fromOffset(0, 46)
	card.BackgroundColor3 = p.Background
	card.BackgroundTransparency = 0.08
	card.BorderSizePixel = 0
	card.ClipsDescendants = true
	card.Parent = notifContainer
	addCorner(card, 9)
	addStroke(card, 1, 0.25)

	local col = if positive == false then p.Danger elseif positive == true then p.Success else p.Accent1
	local bar = Instance.new("Frame")
	bar.Size = UDim2.new(0, 3, 1, 0)
	bar.BorderSizePixel = 0
	bar.BackgroundColor3 = col
	bar.Parent = card

	local tLbl = Instance.new("TextLabel")
	tLbl.Position = UDim2.fromOffset(12, 6)
	tLbl.Size = UDim2.new(1, -18, 0, 16)
	tLbl.BackgroundTransparency = 1
	tLbl.Font = Enum.Font.GothamBold
	tLbl.TextSize = 12
	tLbl.TextXAlignment = Enum.TextXAlignment.Left
	tLbl.TextColor3 = p.TextPrimary
	tLbl.Text = title
	tLbl.Parent = card

	local mLbl = Instance.new("TextLabel")
	mLbl.Position = UDim2.fromOffset(12, 23)
	mLbl.Size = UDim2.new(1, -18, 0, 15)
	mLbl.BackgroundTransparency = 1
	mLbl.Font = Enum.Font.Gotham
	mLbl.TextSize = 11
	mLbl.TextXAlignment = Enum.TextXAlignment.Left
	mLbl.TextColor3 = p.TextMuted
	mLbl.Text = msg
	mLbl.Parent = card

	local timer = Instance.new("Frame")
	timer.AnchorPoint = Vector2.new(0, 1)
	timer.Position = UDim2.fromScale(0, 1)
	timer.Size = UDim2.new(1, 0, 0, 2)
	timer.BorderSizePixel = 0
	timer.BackgroundColor3 = col
	timer.Parent = card

	tween(card, Theme.TweenFast, { Size = UDim2.fromOffset(240, 46) })
	tween(timer, TweenInfo.new(2.2, Enum.EasingStyle.Linear), { Size = UDim2.new(0, 0, 0, 2) })
	task.delay(2.25, function()
		if card.Parent then
			local tw = tween(card, Theme.TweenFast, { Size = UDim2.fromOffset(0, 46), BackgroundTransparency = 1 })
			tw.Completed:Wait()
			card:Destroy()
		end
	end)
end

-- ============================================================================
-- 4. VISUALS & COSMETICS (ESP, Target Ring, Jump Circles, China Hat, Trails)
-- ============================================================================
local VisualState = {
	ESPEnabled = false,
	ESPMode = "Full", -- Full | Chams | Tags
	ESPTeamCheck = false,
	TargetRing = true,
	JumpCircles = false,
	ChinaHat = false,
	Trails = false,
	HitParticles = true,
	CustomFOV = false,
	FOVValue = 98,
	Fullbright = false,
}

local visualsFolder = workspace:FindFirstChild("NursultanVisuals") :: Folder?
if not visualsFolder then
	local f = Instance.new("Folder")
	f.Name = "NursultanVisuals"
	f.Parent = workspace
	visualsFolder = f
end

local origLighting = {
	Brightness = Lighting.Brightness,
	ClockTime = Lighting.ClockTime,
	Ambient = Lighting.Ambient,
	OutdoorAmbient = Lighting.OutdoorAmbient,
	FogEnd = Lighting.FogEnd,
	GlobalShadows = Lighting.GlobalShadows,
}
local defaultFOV = if workspace.CurrentCamera then workspace.CurrentCamera.FieldOfView else 70

local espMap: { [Player]: { HL: Highlight?, BB: BillboardGui?, HP: Frame?, Info: TextLabel? } } = {}
local chinaHatPart: Part? = nil
local trailInstances: { Instance } = {}

local targetRingPart = Instance.new("Part")
targetRingPart.Name = "NS_TargetRing"
targetRingPart.Anchored = true
targetRingPart.CanCollide = false
targetRingPart.CanQuery = false
targetRingPart.CanTouch = false
targetRingPart.CastShadow = false
targetRingPart.Material = Enum.Material.Neon
targetRingPart.Shape = Enum.PartType.Cylinder
targetRingPart.Size = Vector3.new(0.12, 4.4, 4.4)
targetRingPart.Transparency = 1
targetRingPart.Parent = visualsFolder

local function clearESP(plr: Player)
	local rec = espMap[plr]
	if not rec then
		return
	end
	if rec.HL then
		rec.HL:Destroy()
	end
	if rec.BB then
		rec.BB:Destroy()
	end
	espMap[plr] = nil
end

local function createESP(plr: Player)
	clearESP(plr)
	if plr == LocalPlayer or not VisualState.ESPEnabled then
		return
	end
	if VisualState.ESPTeamCheck and LocalPlayer.Team and plr.Team == LocalPlayer.Team then
		return
	end
	local char, _, root = getCharParts(plr)
	if not char or not root then
		return
	end

	local rec: { HL: Highlight?, BB: BillboardGui?, HP: Frame?, Info: TextLabel? } = {}

	if VisualState.ESPMode == "Full" or VisualState.ESPMode == "Chams" then
		local hl = Instance.new("Highlight")
		hl.Adornee = char
		hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
		hl.FillColor = Theme.Current.Accent1
		hl.OutlineColor = Theme.Current.Accent2
		hl.FillTransparency = 0.62
		hl.OutlineTransparency = 0.1
		hl.Parent = visualsFolder
		rec.HL = hl
	end

	if VisualState.ESPMode == "Full" or VisualState.ESPMode == "Tags" then
		local bb = Instance.new("BillboardGui")
		bb.Adornee = root
		bb.AlwaysOnTop = true
		bb.Size = UDim2.fromOffset(132, 48)
		bb.StudsOffset = Vector3.new(0, 3.6, 0)
		bb.Parent = visualsFolder

		local card = Instance.new("Frame")
		card.Size = UDim2.fromScale(1, 1)
		card.BackgroundColor3 = Theme.Current.Background
		card.BackgroundTransparency = 0.22
		card.BorderSizePixel = 0
		card.Parent = bb
		addCorner(card, 7)
		local st = addStroke(card, 1, 0.25)
		st.Color = Theme.Current.Accent1

		local nLbl = Instance.new("TextLabel")
		nLbl.Position = UDim2.fromOffset(6, 4)
		nLbl.Size = UDim2.new(1, -12, 0, 15)
		nLbl.BackgroundTransparency = 1
		nLbl.Font = Enum.Font.GothamBold
		nLbl.TextSize = 11
		nLbl.TextColor3 = Theme.Current.TextPrimary
		nLbl.TextTruncate = Enum.TextTruncate.AtEnd
		nLbl.Text = plr.DisplayName
		nLbl.Parent = card

		local iLbl = Instance.new("TextLabel")
		iLbl.Position = UDim2.fromOffset(6, 19)
		iLbl.Size = UDim2.new(1, -12, 0, 12)
		iLbl.BackgroundTransparency = 1
		iLbl.Font = Enum.Font.RobotoMono
		iLbl.TextSize = 10
		iLbl.TextColor3 = Theme.Current.TextMuted
		iLbl.Text = "0 st | 100 HP"
		iLbl.Parent = card

		local hpBg = Instance.new("Frame")
		hpBg.Position = UDim2.fromOffset(6, 35)
		hpBg.Size = UDim2.new(1, -12, 0, 6)
		hpBg.BackgroundColor3 = Theme.Current.SurfaceElevated
		hpBg.BorderSizePixel = 0
		hpBg.ClipsDescendants = true
		hpBg.Parent = card
		addCorner(hpBg, 3)

		local hpFill = Instance.new("Frame")
		hpFill.Size = UDim2.fromScale(1, 1)
		hpFill.BackgroundColor3 = Theme.Current.Accent1
		hpFill.BorderSizePixel = 0
		hpFill.Parent = hpBg
		addCorner(hpFill, 3)

		rec.BB = bb
		rec.HP = hpFill
		rec.Info = iLbl
	end

	espMap[plr] = rec
end

local function rebuildESP()
	for plr in pairs(espMap) do
		clearESP(plr)
	end
	if not VisualState.ESPEnabled then
		return
	end
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= LocalPlayer then
			createESP(plr)
		end
	end
end

local function spawnJumpCircle(pos: Vector3)
	local ring = Instance.new("Part")
	ring.Anchored = true
	ring.CanCollide = false
	ring.CanQuery = false
	ring.CanTouch = false
	ring.CastShadow = false
	ring.Material = Enum.Material.Neon
	ring.Color = getAnimatedAccent(0)
	ring.Transparency = 0.15
	ring.Shape = Enum.PartType.Cylinder
	ring.Size = Vector3.new(0.08, 1.4, 1.4)
	ring.CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90))
	ring.Parent = visualsFolder

	local inner = Instance.new("Part")
	inner.Anchored = true
	inner.CanCollide = false
	inner.CanQuery = false
	inner.CanTouch = false
	inner.CastShadow = false
	inner.Material = Enum.Material.Neon
	inner.Color = Theme.Current.Accent2
	inner.Transparency = 0.35
	inner.Shape = Enum.PartType.Cylinder
	inner.Size = Vector3.new(0.05, 0.8, 0.8)
	inner.CFrame = ring.CFrame
	inner.Parent = visualsFolder

	tween(ring, TweenInfo.new(0.65, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
		Size = Vector3.new(0.04, 7.2, 7.2),
		Transparency = 1,
	})
	tween(inner, TweenInfo.new(0.55, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
		Size = Vector3.new(0.03, 5.2, 5.2),
		Transparency = 1,
	})
	task.delay(0.7, function()
		ring:Destroy()
		inner:Destroy()
	end)
end

local function spawnHitParticles(pos: Vector3, count: number?)
	if not VisualState.HitParticles then
		return
	end
	local anchor = Instance.new("Part")
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.Transparency = 1
	anchor.Size = Vector3.new(0.2, 0.2, 0.2)
	anchor.Position = pos
	anchor.Parent = visualsFolder

	local em = Instance.new("ParticleEmitter")
	em.Color = getAccentSeq()
	em.LightEmission = 1
	em.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.35),
		NumberSequenceKeypoint.new(1, 0),
	})
	em.Lifetime = NumberRange.new(0.25, 0.5)
	em.Speed = NumberRange.new(7, 16)
	em.SpreadAngle = Vector2.new(180, 180)
	em.Rate = 0
	em.Parent = anchor
	em:Emit(count or 16)

	task.delay(0.65, function()
		anchor:Destroy()
	end)
end

local function refreshChinaHat()
	if chinaHatPart then
		chinaHatPart:Destroy()
		chinaHatPart = nil
	end
	if not VisualState.ChinaHat then
		return
	end
	local char = LocalPlayer.Character
	local head = if char then char:FindFirstChild("Head") else nil
	if not char or not head or not head:IsA("BasePart") then
		return
	end

	local hat = Instance.new("Part")
	hat.Name = "NS_ChinaHat"
	hat.CanCollide = false
	hat.CanQuery = false
	hat.CanTouch = false
	hat.Massless = true
	hat.CastShadow = false
	hat.Transparency = 1
	hat.Size = Vector3.new(0.4, 0.4, 0.4)
	hat.CFrame = head.CFrame * CFrame.new(0, 0.85, 0)
	hat.Parent = char

	local cone = Instance.new("ConeHandleAdornment")
	cone.Name = "NS_ChinaHatCone"
	cone.Adornee = hat
	cone.CFrame = CFrame.Angles(math.rad(90), 0, 0)
	cone.Height = 0.72
	cone.Radius = 1.45
	cone.Color3 = Theme.Current.Accent1
	cone.Transparency = 0.22
	cone.AlwaysOnTop = false
	cone.ZIndex = 1
	cone.Parent = hat

	local weld = Instance.new("WeldConstraint")
	weld.Part0 = head
	weld.Part1 = hat
	weld.Parent = hat
	chinaHatPart = hat
end

local function refreshTrails()
	for _, inst in ipairs(trailInstances) do
		if inst and inst.Parent then
			inst:Destroy()
		end
	end
	table.clear(trailInstances)
	if not VisualState.Trails then
		return
	end
	local _, _, root = getCharParts(LocalPlayer)
	if not root then
		return
	end

	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, 1.6, 0)
	a0.Parent = root
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, -1.6, 0)
	a1.Parent = root

	local trail = Instance.new("Trail")
	trail.Attachment0 = a0
	trail.Attachment1 = a1
	trail.Lifetime = 0.55
	trail.MinLength = 0.08
	trail.LightEmission = 0.95
	trail.Color = getAccentSeq()
	trail.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.18),
		NumberSequenceKeypoint.new(0.7, 0.55),
		NumberSequenceKeypoint.new(1, 1),
	})
	trail.WidthScale = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(1, 0.2),
	})
	trail.Parent = root

	table.insert(trailInstances, a0)
	table.insert(trailInstances, a1)
	table.insert(trailInstances, trail)
end

local function applyFullbright()
	if VisualState.Fullbright then
		Lighting.Brightness = 2.6
		Lighting.ClockTime = 14
		Lighting.Ambient = Color3.fromRGB(165, 165, 185)
		Lighting.OutdoorAmbient = Color3.fromRGB(165, 165, 185)
		Lighting.FogEnd = 100000
		Lighting.GlobalShadows = false
	else
		Lighting.Brightness = origLighting.Brightness
		Lighting.ClockTime = origLighting.ClockTime
		Lighting.Ambient = origLighting.Ambient
		Lighting.OutdoorAmbient = origLighting.OutdoorAmbient
		Lighting.FogEnd = origLighting.FogEnd
		Lighting.GlobalShadows = origLighting.GlobalShadows
	end
end

-- ============================================================================
-- 5. MODULE REGISTRY (UNSTABLE SMP FFA + MOVEMENT + VISUALS + COSMETICS + HUD)
-- ============================================================================
type SettingDef = {
	Key: string,
	Label: string,
	Kind: "Slider" | "Toggle" | "Mode",
	Value: any,
	Min: number?,
	Max: number?,
	Step: number?,
	Suffix: string?,
	Options: { string }?,
}

type ModuleDef = {
	Id: string,
	Name: string,
	Category: "Combat" | "Elytra" | "Movement" | "Visuals" | "Cosmetics" | "HUD",
	Description: string,
	Enabled: boolean,
	ShowInArrayList: boolean,
	Settings: { SettingDef },
	ModeTagFn: (() -> string?)?,
	OnToggle: ((boolean) -> ())?,
	OnSettingChanged: ((string, any) -> ())?,
}

local ModulesList: { ModuleDef } = {}
local ModulesById: { [string]: ModuleDef } = {}
local toggleCallbacks: { (string, boolean) -> () } = {}
local nativeCombat = nil

local function getSetting(modId: string, key: string): any
	local m = ModulesById[modId]
	if not m then
		return nil
	end
	for _, s in ipairs(m.Settings) do
		if s.Key == key then
			return s.Value
		end
	end
	return nil
end

local function setSetting(modId: string, key: string, val: any)
	local m = ModulesById[modId]
	if not m then
		return
	end
	for _, s in ipairs(m.Settings) do
		if s.Key == key then
			s.Value = val
			break
		end
	end
	if m.OnSettingChanged then
		m.OnSettingChanged(key, val)
	end
	if m.Enabled and m.ShowInArrayList then
		setArrayModule(m.Name, true, if m.ModeTagFn then m.ModeTagFn() else nil)
	end
end

local function setModuleEnabled(modId: string, state: boolean, silent: boolean?)
	local m = ModulesById[modId]
	if not m or m.Enabled == state then
		return
	end
	if state and nativeCombat and (modId == "ElytraMace" or modId == "ElytraTarget" or modId == "ElytraSwap") then
		notify(m.Name, "Native Elytra integration unavailable", false)
		warn("[Nursultan] Native Elytra integration is not implemented for this controller build.")
		return
	end
	if state then
		local conflicts = {
			Fly = { "ElytraMace", "ElytraTarget", "ElytraSwap", "TargetStrafe" },
			ElytraMace = { "Fly", "ElytraTarget", "ElytraSwap", "TargetStrafe" },
			ElytraTarget = { "Fly", "ElytraMace", "ElytraSwap", "TargetStrafe" },
			ElytraSwap = { "Fly", "ElytraMace", "ElytraTarget", "TargetStrafe" },
			TargetStrafe = { "Fly", "ElytraMace", "ElytraTarget", "ElytraSwap" },
		}
		for _, otherId in ipairs(conflicts[modId] or {}) do
			if ModulesById[otherId] and ModulesById[otherId].Enabled then
				setModuleEnabled(otherId, false)
			end
		end
	end
	m.Enabled = state
	if m.OnToggle then
		m.OnToggle(state)
	end
	if m.ShowInArrayList then
		setArrayModule(m.Name, state, if m.ModeTagFn then m.ModeTagFn() else nil)
	end
	if not silent then
		notify(m.Name, if state then "Enabled" else "Disabled", state)
	end
	for _, cb in ipairs(toggleCallbacks) do
		task.spawn(cb, modId, state)
	end
end

local function toggleModule(modId: string)
	local m = ModulesById[modId]
	if m then
		setModuleEnabled(modId, not m.Enabled)
	end
end

local function registerMod(def: ModuleDef)
	table.insert(ModulesList, def)
	ModulesById[def.Id] = def
end

-- Physics / Flight / Elytra state
local flyVel: LinearVelocity? = nil
local flyAtt: Attachment? = nil
local elytraVel: LinearVelocity? = nil
local elytraAtt: Attachment? = nil
local savedCanCollide: { [BasePart]: boolean } = {}
local strafeAngle = 0
local spinAngle = 0
local lastAuraSwing = 0
local lastMaceSmash = 0
local lastWindUse = 0
local lastHealUse = 0
local peakFallY = 0
local elytraMacePhase: "Climb" | "Dive" = "Climb"
local lastFireworkBoost = 0

local function cleanupLinearVel(vel: LinearVelocity?, att: Attachment?)
	if vel then
		vel:Destroy()
	end
	if att then
		att:Destroy()
	end
end

local function stopFly()
	cleanupLinearVel(flyVel, flyAtt)
	flyVel = nil
	flyAtt = nil
end

local function startFly()
	stopFly()
	local _, _, root = getCharParts(LocalPlayer)
	if not root then
		return
	end
	local att = Instance.new("Attachment")
	att.Name = "NS_FlyAtt"
	att.Parent = root
	local lv = Instance.new("LinearVelocity")
	lv.Name = "NS_FlyVel"
	lv.Attachment0 = att
	lv.MaxForce = math.huge
	lv.VectorVelocity = Vector3.zero
	lv.RelativeTo = Enum.ActuatorRelativeTo.World
	lv.Parent = root
	flyAtt = att
	flyVel = lv
end

local function stopElytra()
	cleanupLinearVel(elytraVel, elytraAtt)
	elytraVel = nil
	elytraAtt = nil
end

local function startElytra()
	stopElytra()
	local _, _, root = getCharParts(LocalPlayer)
	if not root then
		return
	end
	local elytraTool = findToolByKeywords(CONFIG.ToolKeywords.Elytra)
	if elytraTool then
		equipTool(elytraTool)
	end
	local att = Instance.new("Attachment")
	att.Name = "NS_ElytraAtt"
	att.Parent = root
	local lv = Instance.new("LinearVelocity")
	lv.Name = "NS_ElytraVel"
	lv.Attachment0 = att
	lv.MaxForce = math.huge
	lv.VectorVelocity = root.AssemblyLinearVelocity
	lv.RelativeTo = Enum.ActuatorRelativeTo.World
	lv.Parent = root
	elytraAtt = att
	elytraVel = lv
end

-- ==================== REGISTER MODULES ====================
-- ELYTRA & MACE (UNSTABLE SMP FFA CORE)
registerMod({
	Id = "ElytraMace",
	Name = "Elytra Mace",
	Category = "Elytra",
	Description = "Unstable SMP combo: climb, dive on target, swap to Mace, smash & boost",
	Enabled = false,
	ShowInArrayList = true,
	Settings = {
		{ Key = "Range", Label = "Lock Range", Kind = "Slider", Value = 90, Min = 25, Max = 180, Step = 5, Suffix = " st" },
		{ Key = "ClimbHeight", Label = "Dive Height", Kind = "Slider", Value = 28, Min = 12, Max = 60, Step = 2, Suffix = " st" },
		{ Key = "DiveSpeed", Label = "Dive Speed", Kind = "Slider", Value = 78, Min = 35, Max = 130, Step = 2, Suffix = "" },
		{ Key = "SmashDist", Label = "Smash Trigger", Kind = "Slider", Value = 11, Min = 6, Max = 20, Step = 1, Suffix = " st" },
		{ Key = "Priority", Label = "Target Priority", Kind = "Mode", Value = "Closest", Options = { "Closest", "LowestHP" } },
		{ Key = "TeamCheck", Label = "Ignore Team", Kind = "Toggle", Value = false },
	},
	ModeTagFn = function()
		return elytraMacePhase
	end,
	OnToggle = function(state)
		if state then
			elytraMacePhase = "Climb"
			startElytra()
		else
			if not ModulesById["ElytraSwap"].Enabled and not ModulesById["ElytraTarget"].Enabled then
				stopElytra()
			end
		end
	end,
})

registerMod({
	Id = "ElytraTarget",
	Name = "Elytra Target",
	Category = "Elytra",
	Description = "Locks onto enemy in mid-air and steers Elytra with velocity prediction",
	Enabled = false,
	ShowInArrayList = true,
	Settings = {
		{ Key = "Range", Label = "Lock Range", Kind = "Slider", Value = 110, Min = 30, Max = 200, Step = 5, Suffix = " st" },
		{ Key = "Speed", Label = "Chase Speed", Kind = "Slider", Value = 72, Min = 30, Max = 130, Step = 2, Suffix = "" },
		{ Key = "Lead", Label = "Prediction", Kind = "Slider", Value = 0.25, Min = 0, Max = 0.6, Step = 0.05, Suffix = "s" },
		{ Key = "KeepDist", Label = "Orbit Offset", Kind = "Slider", Value = 6, Min = 0, Max = 16, Step = 1, Suffix = " st" },
		{ Key = "Priority", Label = "Priority", Kind = "Mode", Value = "Closest", Options = { "Closest", "LowestHP" } },
		{ Key = "TeamCheck", Label = "Ignore Team", Kind = "Toggle", Value = false },
	},
	ModeTagFn = function()
		return tostring(getSetting("ElytraTarget", "Priority"))
	end,
	OnToggle = function(state)
		if state then
			startElytra()
		else
			if not ModulesById["ElytraSwap"].Enabled and not ModulesById["ElytraMace"].Enabled then
				stopElytra()
			end
		end
	end,
})

registerMod({
	Id = "ElytraSwap",
	Name = "Elytra Swap",
	Category = "Elytra",
	Description = "Instant Elytra glide toggle (Key R / Mobile Quick Bar) + Space boost",
	Enabled = false,
	ShowInArrayList = true,
	Settings = {
		{ Key = "GlideSpeed", Label = "Glide Speed", Kind = "Slider", Value = 66, Min = 28, Max = 120, Step = 2, Suffix = "" },
		{ Key = "BoostPower", Label = "Firework Boost", Kind = "Slider", Value = 95, Min = 50, Max = 150, Step = 5, Suffix = "" },
	},
	ModeTagFn = function()
		return tostring(getSetting("ElytraSwap", "GlideSpeed"))
	end,
	OnToggle = function(state)
		if state then
			startElytra()
		else
			if not ModulesById["ElytraTarget"].Enabled and not ModulesById["ElytraMace"].Enabled then
				stopElytra()
			end
		end
	end,
})

registerMod({
	Id = "AutoMace",
	Name = "Auto Mace",
	Category = "Combat",
	Description = "Native: hold mace and aim while falling; tools: swap and activate",
	Enabled = false,
	ShowInArrayList = true,
	Settings = {
		{ Key = "Range", Label = "Smash Range", Kind = "Slider", Value = 13, Min = 6, Max = 24, Step = 1, Suffix = " st" },
		{ Key = "MinFall", Label = "Min Fall Height", Kind = "Slider", Value = 6, Min = 2, Max = 25, Step = 1, Suffix = " st" },
		{ Key = "SwapBack", Label = "Swap Back Sword", Kind = "Toggle", Value = true },
		{ Key = "TeamCheck", Label = "Ignore Team", Kind = "Toggle", Value = false },
	},
	ModeTagFn = function()
		return tostring(getSetting("AutoMace", "MinFall")) .. "st"
	end,
})

registerMod({
	Id = "AutoWindCharge",
	Name = "Wind Charge",
	Category = "Combat",
	Description = "Auto-uses WindCharge tool / vertical impulse for instant Mace height",
	Enabled = false,
	ShowInArrayList = true,
	Settings = {
		{ Key = "LaunchPower", Label = "Bounce Power", Kind = "Slider", Value = 78, Min = 45, Max = 130, Step = 3, Suffix = "" },
		{ Key = "Cooldown", Label = "Cooldown", Kind = "Slider", Value = 1.4, Min = 0.5, Max = 4.0, Step = 0.1, Suffix = "s" },
	},
})

registerMod({
	Id = "KillAura",
	Name = "KillAura",
	Category = "Combat",
	Description = "Auto-swings equipped melee tool + tracks target for Target HUD",
	Enabled = false,
	ShowInArrayList = true,
	Settings = {
		{ Key = "Range", Label = "Range", Kind = "Slider", Value = 16, Min = 6, Max = 28, Step = 1, Suffix = " st" },
		{ Key = "CPS", Label = "Attack CPS", Kind = "Slider", Value = 7, Min = 2, Max = 14, Step = 1, Suffix = "/s" },
		{ Key = "FaceTarget", Label = "Rotate To Target", Kind = "Toggle", Value = true },
		{ Key = "Priority", Label = "Priority", Kind = "Mode", Value = "Closest", Options = { "Closest", "LowestHP" } },
		{ Key = "TeamCheck", Label = "Ignore Team", Kind = "Toggle", Value = false },
	},
	ModeTagFn = function()
		return tostring(getSetting("KillAura", "Priority"))
	end,
})

registerMod({
	Id = "TargetStrafe",
	Name = "TargetStrafe",
	Category = "Combat",
	Description = "Orbits smoothly around locked target during FFA fights",
	Enabled = false,
	ShowInArrayList = true,
	Settings = {
		{ Key = "Radius", Label = "Orbit Radius", Kind = "Slider", Value = 7, Min = 4, Max = 14, Step = 0.5, Suffix = " st" },
		{ Key = "Speed", Label = "Orbit Speed", Kind = "Slider", Value = 34, Min = 18, Max = 64, Step = 1, Suffix = "" },
	},
})

registerMod({
	Id = "AutoHeal",
	Name = "Auto Gapple",
	Category = "Combat",
	Description = "Auto-equips & uses Gapple / Totem / Heal tool on low HP",
	Enabled = false,
	ShowInArrayList = true,
	Settings = {
		{ Key = "Threshold", Label = "HP Threshold", Kind = "Slider", Value = 45, Min = 15, Max = 85, Step = 5, Suffix = "%" },
	},
	ModeTagFn = function()
		return tostring(getSetting("AutoHeal", "Threshold")) .. "%"
	end,
})

registerMod({
	Id = "SpinBot",
	Name = "SpinBot",
	Category = "Combat",
	Description = "High-speed HvH character spin visual",
	Enabled = false,
	ShowInArrayList = true,
	Settings = {
		{ Key = "SpinSpeed", Label = "Spin Speed", Kind = "Slider", Value = 20, Min = 6, Max = 38, Step = 1, Suffix = " rad" },
	},
	OnToggle = function(state)
		local _, hum = getCharParts(LocalPlayer)
		if hum then
			hum.AutoRotate = not state
		end
	end,
})

-- MOVEMENT
registerMod({
	Id = "Speed",
	Name = "Speed",
	Category = "Movement",
	Description = "Custom WalkSpeed with optional AutoBhop",
	Enabled = false,
	ShowInArrayList = true,
	Settings = {
		{ Key = "WalkSpeed", Label = "Walk Speed", Kind = "Slider", Value = 34, Min = 16, Max = 80, Step = 1, Suffix = "" },
		{ Key = "AutoBhop", Label = "Auto Bhop", Kind = "Toggle", Value = true },
	},
	ModeTagFn = function()
		return tostring(getSetting("Speed", "WalkSpeed"))
	end,
	OnToggle = function(state)
		local _, hum = getCharParts(LocalPlayer)
		if hum then
			hum.WalkSpeed = if state then (getSetting("Speed", "WalkSpeed") :: number) else 16
		end
	end,
	OnSettingChanged = function(key, val)
		if key == "WalkSpeed" and ModulesById["Speed"].Enabled then
			local _, hum = getCharParts(LocalPlayer)
			if hum then
				hum.WalkSpeed = val
			end
		end
	end,
})

registerMod({
	Id = "HighJump",
	Name = "HighJump",
	Category = "Movement",
	Description = "Boosted JumpPower for Mace setups",
	Enabled = false,
	ShowInArrayList = true,
	Settings = {
		{ Key = "JumpPower", Label = "Jump Power", Kind = "Slider", Value = 95, Min = 50, Max = 170, Step = 2, Suffix = "" },
	},
	ModeTagFn = function()
		return tostring(getSetting("HighJump", "JumpPower"))
	end,
	OnToggle = function(state)
		local _, hum = getCharParts(LocalPlayer)
		if hum then
			hum.UseJumpPower = true
			hum.JumpPower = if state then (getSetting("HighJump", "JumpPower") :: number) else 50
		end
	end,
	OnSettingChanged = function(key, val)
		if key == "JumpPower" and ModulesById["HighJump"].Enabled then
			local _, hum = getCharParts(LocalPlayer)
			if hum then
				hum.UseJumpPower = true
				hum.JumpPower = val
			end
		end
	end,
})

registerMod({
	Id = "Fly",
	Name = "Fly",
	Category = "Movement",
	Description = "Smooth 3D flight for PC keys and Mobile joystick",
	Enabled = false,
	ShowInArrayList = true,
	Settings = {
		{ Key = "FlySpeed", Label = "Fly Speed", Kind = "Slider", Value = 60, Min = 20, Max = 130, Step = 2, Suffix = "" },
	},
	OnToggle = function(state)
		if state then
			startFly()
		else
			stopFly()
		end
	end,
})

registerMod({
	Id = "AirJump",
	Name = "AirJump",
	Category = "Movement",
	Description = "Infinite mid-air jumps on PC and Mobile",
	Enabled = false,
	ShowInArrayList = true,
	Settings = {},
})

registerMod({
	Id = "NoClip",
	Name = "NoClip",
	Category = "Movement",
	Description = "Phase through walls cleanly",
	Enabled = false,
	ShowInArrayList = true,
	Settings = {},
	OnToggle = function(state)
		if not state then
			for part, prev in pairs(savedCanCollide) do
				if part and part.Parent then
					part.CanCollide = prev
				end
			end
			table.clear(savedCanCollide)
		end
	end,
})

-- VISUALS
registerMod({
	Id = "ESP",
	Name = "Player ESP",
	Category = "Visuals",
	Description = "Chams Highlight + Name, Distance, and Health bar",
	Enabled = false,
	ShowInArrayList = true,
	Settings = {
		{ Key = "Mode", Label = "ESP Style", Kind = "Mode", Value = "Full", Options = { "Full", "Chams", "Tags" } },
		{ Key = "TeamCheck", Label = "Ignore Team", Kind = "Toggle", Value = false },
	},
	ModeTagFn = function()
		return tostring(getSetting("ESP", "Mode"))
	end,
	OnToggle = function(state)
		VisualState.ESPEnabled = state
		rebuildESP()
	end,
	OnSettingChanged = function(key, val)
		if key == "Mode" then
			VisualState.ESPMode = val
		elseif key == "TeamCheck" then
			VisualState.ESPTeamCheck = val
		end
		if VisualState.ESPEnabled then
			rebuildESP()
		end
	end,
})

registerMod({
	Id = "TargetRing",
	Name = "Target ESP",
	Category = "Visuals",
	Description = "Nursultan-style 3D glowing ring bobbing around target",
	Enabled = true,
	ShowInArrayList = false,
	Settings = {},
	OnToggle = function(state)
		VisualState.TargetRing = state
	end,
})

registerMod({
	Id = "CustomFOV",
	Name = "Custom FOV",
	Category = "Visuals",
	Description = "Wide PvP camera field of view",
	Enabled = false,
	ShowInArrayList = true,
	Settings = {
		{ Key = "FOV", Label = "Field of View", Kind = "Slider", Value = 98, Min = 70, Max = 120, Step = 1, Suffix = "°" },
	},
	ModeTagFn = function()
		return tostring(getSetting("CustomFOV", "FOV")) .. "°"
	end,
	OnToggle = function(state)
		local camera = workspace.CurrentCamera
		if state and camera then
			defaultFOV = camera.FieldOfView
		elseif not state and camera then
			camera.FieldOfView = defaultFOV
		end
		VisualState.CustomFOV = state
		VisualState.FOVValue = getSetting("CustomFOV", "FOV")
	end,
	OnSettingChanged = function(key, val)
		if key == "FOV" then
			VisualState.FOVValue = val
		end
	end,
})

registerMod({
	Id = "Fullbright",
	Name = "Fullbright",
	Category = "Visuals",
	Description = "Removes dark shadows and fog",
	Enabled = false,
	ShowInArrayList = true,
	Settings = {},
	OnToggle = function(state)
		VisualState.Fullbright = state
		applyFullbright()
	end,
})

-- COSMETICS
registerMod({
	Id = "ChinaHat",
	Name = "China Hat",
	Category = "Cosmetics",
	Description = "Glowing animated Nursultan neon cone above head",
	Enabled = false,
	ShowInArrayList = true,
	Settings = {},
	OnToggle = function(state)
		VisualState.ChinaHat = state
		refreshChinaHat()
	end,
})

registerMod({
	Id = "JumpCircles",
	Name = "Jump Circles",
	Category = "Cosmetics",
	Description = "Expanding neon rings under your feet on jump",
	Enabled = false,
	ShowInArrayList = true,
	Settings = {},
	OnToggle = function(state)
		VisualState.JumpCircles = state
	end,
})

registerMod({
	Id = "Trails",
	Name = "Neon Trails",
	Category = "Cosmetics",
	Description = "Smooth theme-colored ribbon trail behind character",
	Enabled = false,
	ShowInArrayList = true,
	Settings = {},
	OnToggle = function(state)
		VisualState.Trails = state
		refreshTrails()
	end,
})

registerMod({
	Id = "HitParticles",
	Name = "Hit Particles",
	Category = "Cosmetics",
	Description = "Neon spark burst on Mace smash and KillAura hits",
	Enabled = true,
	ShowInArrayList = false,
	Settings = {},
	OnToggle = function(state)
		VisualState.HitParticles = state
	end,
})

-- HUD
local centerCrosshair = Instance.new("Frame")
centerCrosshair.Name = "Crosshair"
centerCrosshair.AnchorPoint = Vector2.new(0.5, 0.5)
centerCrosshair.Position = UDim2.fromScale(0.5, 0.5)
centerCrosshair.Size = UDim2.fromOffset(22, 22)
centerCrosshair.BackgroundTransparency = 1
centerCrosshair.Visible = false
centerCrosshair.Parent = rootGui
for _, sizeAndPosition in ipairs({
	{ UDim2.fromOffset(2, 7), UDim2.fromOffset(10, 0) },
	{ UDim2.fromOffset(2, 7), UDim2.fromOffset(10, 15) },
	{ UDim2.fromOffset(7, 2), UDim2.fromOffset(0, 10) },
	{ UDim2.fromOffset(7, 2), UDim2.fromOffset(15, 10) },
}) do
	local bar = Instance.new("Frame")
	bar.Size = sizeAndPosition[1]
	bar.Position = sizeAndPosition[2]
	bar.BackgroundColor3 = Color3.fromRGB(245, 245, 250)
	bar.BorderSizePixel = 0
	bar.Parent = centerCrosshair
end

local speedReadout = Instance.new("TextLabel")
speedReadout.Name = "SpeedReadout"
speedReadout.AnchorPoint = Vector2.new(0, 1)
speedReadout.Position = UDim2.new(0, 16, 1, -20)
speedReadout.Size = UDim2.fromOffset(150, 34)
speedReadout.BackgroundColor3 = Theme.Current.Background
speedReadout.BackgroundTransparency = 0.15
speedReadout.BorderSizePixel = 0
speedReadout.Font = Enum.Font.GothamBold
speedReadout.TextSize = 14
speedReadout.TextColor3 = Theme.Current.TextPrimary
speedReadout.Text = "SPEED  —"
speedReadout.Visible = false
speedReadout.Parent = rootGui
addCorner(speedReadout, 8)
addStroke(speedReadout, 1, 0.25)

registerMod({
	Id = "Crosshair",
	Name = "Crosshair",
	Category = "HUD",
	Description = "Fixed center-screen crosshair",
	Enabled = false,
	ShowInArrayList = false,
	Settings = {},
	OnToggle = function(state)
		centerCrosshair.Visible = state
	end,
})

registerMod({
	Id = "SpeedReadout",
	Name = "Speed HUD",
	Category = "HUD",
	Description = "Horizontal speed in studs per second",
	Enabled = false,
	ShowInArrayList = false,
	Settings = {},
	OnToggle = function(state)
		speedReadout.Visible = state
	end,
})

registerMod({
	Id = "Watermark",
	Name = "Watermark",
	Category = "HUD",
	Description = "Draggable top-left glass bar with FPS, ping & time",
	Enabled = true,
	ShowInArrayList = false,
	Settings = {},
	OnToggle = function(state)
		HUDState.Watermark = state
		watermarkFrame.Visible = state
	end,
})

registerMod({
	Id = "ArrayList",
	Name = "ArrayList",
	Category = "HUD",
	Description = "Top-right animated list of active modules",
	Enabled = true,
	ShowInArrayList = false,
	Settings = {},
	OnToggle = function(state)
		HUDState.ArrayList = state
		arrayContainer.Visible = state
	end,
})

registerMod({
	Id = "TargetHUD",
	Name = "Target HUD",
	Category = "HUD",
	Description = "Draggable target card with avatar, HP & WIN badge",
	Enabled = true,
	ShowInArrayList = false,
	Settings = {},
	OnToggle = function(state)
		HUDState.TargetHUD = state
	end,
})

registerMod({
	Id = "Notifications",
	Name = "Notifications",
	Category = "HUD",
	Description = "Bottom-right animated toggle toasts",
	Enabled = true,
	ShowInArrayList = false,
	Settings = {},
	OnToggle = function(state)
		HUDState.Notifications = state
	end,
})

-- ============================================================================
-- 6. CLICKGUI + MOBILE FLOATING TOGGLE + MOBILE QUICK BAR
-- ============================================================================
local CATEGORIES = {
	{ Id = "Elytra", Label = "Elytra & Mace", Icon = "❖" },
	{ Id = "Combat", Label = "Combat", Icon = "⚔" },
	{ Id = "Movement", Label = "Movement", Icon = "⚡" },
	{ Id = "Visuals", Label = "Visuals", Icon = "◎" },
	{ Id = "Cosmetics", Label = "Cosmetics", Icon = "✦" },
	{ Id = "HUD", Label = "HUD", Icon = "▣" },
	{ Id = "Themes", Label = "Themes", Icon = "◈" },
}

local isMenuOpen = false
local quickBarEnabled = false -- Enable it in HUD when needed.
local hudScales = {}
for _, widget in ipairs({ watermarkFrame, arrayContainer, targetCard, notifContainer, speedReadout }) do
	local scale = Instance.new("UIScale")
	scale.Parent = widget
	table.insert(hudScales, scale)
end
local function updateHudScale()
	local camera = workspace.CurrentCamera
	local width = if camera then camera.ViewportSize.X else 1280
	local scale = math.clamp(width / 640, 0.5, 0.8)
	for _, widgetScale in ipairs(hudScales) do
		widgetScale.Scale = scale
	end
end
updateHudScale()
local tabButtons: { [string]: { Btn: TextButton, Ind: Frame, Lbl: TextLabel, Icon: TextLabel } } = {}
local switchUpdaters: { [string]: (boolean) -> () } = {}
local quickBarUpdaters: { [string]: (boolean) -> () } = {}

local function calcScale(): number
	local cam = workspace.CurrentCamera
	if not cam then
		return 1
	end
	local vp = cam.ViewportSize
	-- Keep the menu compact on desktop and constrain it to smaller touch screens.
	return math.max(0.2, math.min((vp.X - 24) / 650, (vp.Y - 40) / 430, 0.78))
end

local overlayDim = Instance.new("TextButton")
overlayDim.Size = UDim2.fromScale(1, 1)
overlayDim.BackgroundColor3 = Color3.new(0, 0, 0)
overlayDim.BackgroundTransparency = 1
overlayDim.Text = ""
overlayDim.AutoButtonColor = false
overlayDim.Visible = false
overlayDim.ZIndex = 25
overlayDim.Parent = rootGui

local mainFrame = Instance.new("Frame")
mainFrame.Name = "ClickGUI"
mainFrame.AnchorPoint = Vector2.new(0.5, 0.5)
mainFrame.Position = UDim2.fromScale(0.5, 0.5)
mainFrame.Size = UDim2.fromOffset(650, 430)
mainFrame.BackgroundColor3 = Theme.Current.Background
mainFrame.BackgroundTransparency = 0.06
mainFrame.BorderSizePixel = 0
mainFrame.ClipsDescendants = true
mainFrame.Visible = false
mainFrame.ZIndex = 30
mainFrame.Parent = rootGui
addCorner(mainFrame, 16)
local mainStroke = addStroke(mainFrame, 1.5, 0.15)
attachGradient(mainStroke, 35, 0.6)

local mainScale = Instance.new("UIScale")
mainScale.Scale = calcScale()
mainScale.Parent = mainFrame

local topEdge = Instance.new("Frame")
topEdge.Size = UDim2.new(1, 0, 0, 2)
topEdge.BorderSizePixel = 0
topEdge.BackgroundColor3 = Color3.new(1, 1, 1)
topEdge.ZIndex = 32
topEdge.Parent = mainFrame
attachGradient(topEdge, 0, 1.0)

local sidebar = Instance.new("Frame")
sidebar.Size = UDim2.new(0, 178, 1, 0)
sidebar.BackgroundColor3 = Theme.Current.Surface
sidebar.BackgroundTransparency = 0.15
sidebar.BorderSizePixel = 0
sidebar.ZIndex = 31
sidebar.Parent = mainFrame

local brandTitle = Instance.new("TextLabel")
brandTitle.Position = UDim2.fromOffset(16, 16)
brandTitle.Size = UDim2.new(1, -24, 0, 22)
brandTitle.BackgroundTransparency = 1
brandTitle.Font = Enum.Font.GothamBold
brandTitle.TextSize = 16
brandTitle.TextXAlignment = Enum.TextXAlignment.Left
brandTitle.TextColor3 = Color3.new(1, 1, 1)
brandTitle.Text = CONFIG.ClientName
brandTitle.ZIndex = 32
brandTitle.Parent = sidebar
attachGradient(brandTitle, 0, 0.8)

local brandSub = Instance.new("TextLabel")
brandSub.Position = UDim2.fromOffset(16, 37)
brandSub.Size = UDim2.new(1, -24, 0, 14)
brandSub.BackgroundTransparency = 1
brandSub.Font = Enum.Font.RobotoMono
brandSub.TextSize = 10
brandSub.TextXAlignment = Enum.TextXAlignment.Left
brandSub.TextColor3 = Theme.Current.TextMuted
brandSub.Text = "UNSTABLE FFA " .. CONFIG.Version
brandSub.ZIndex = 32
brandSub.Parent = sidebar

local tabList = Instance.new("Frame")
tabList.Position = UDim2.fromOffset(10, 62)
tabList.Size = UDim2.new(1, -20, 1, -96)
tabList.BackgroundTransparency = 1
tabList.ZIndex = 32
tabList.Parent = sidebar

local tabLayout = Instance.new("UIListLayout")
tabLayout.FillDirection = Enum.FillDirection.Vertical
tabLayout.Padding = UDim.new(0, 5)
tabLayout.Parent = tabList

local footerHint = Instance.new("TextLabel")
footerHint.AnchorPoint = Vector2.new(0, 1)
footerHint.Position = UDim2.new(0, 14, 1, -10)
footerHint.Size = UDim2.new(1, -24, 0, 16)
footerHint.BackgroundTransparency = 1
footerHint.Font = Enum.Font.RobotoMono
footerHint.TextSize = 10
footerHint.TextXAlignment = Enum.TextXAlignment.Left
footerHint.TextColor3 = Theme.Current.TextMuted
footerHint.Text = if UserInputService.TouchEnabled then "Tap NS | Drag HUDs" else "RShift: Menu | R: Elytra"
footerHint.ZIndex = 32
footerHint.Parent = sidebar

local rightPane = Instance.new("Frame")
rightPane.Position = UDim2.fromOffset(178, 0)
rightPane.Size = UDim2.new(1, -178, 1, 0)
rightPane.BackgroundTransparency = 1
rightPane.ZIndex = 31
rightPane.Parent = mainFrame

local catTitle = Instance.new("TextLabel")
catTitle.Position = UDim2.fromOffset(18, 16)
catTitle.Size = UDim2.new(1, -76, 0, 26)
catTitle.BackgroundTransparency = 1
catTitle.Font = Enum.Font.GothamBold
catTitle.TextSize = 18
catTitle.TextXAlignment = Enum.TextXAlignment.Left
catTitle.TextColor3 = Theme.Current.TextPrimary
catTitle.Text = "Elytra & Mace"
catTitle.ZIndex = 32
catTitle.Parent = rightPane

local closeBtn = Instance.new("TextButton")
closeBtn.AnchorPoint = Vector2.new(1, 0)
closeBtn.Position = UDim2.new(1, -14, 0, 14)
closeBtn.Size = UDim2.fromOffset(30, 30)
closeBtn.BackgroundColor3 = Theme.Current.SurfaceElevated
closeBtn.Font = Enum.Font.GothamBold
closeBtn.TextSize = 14
closeBtn.TextColor3 = Theme.Current.TextMuted
closeBtn.Text = "✕"
closeBtn.AutoButtonColor = false
closeBtn.ZIndex = 32
closeBtn.Parent = rightPane
addCorner(closeBtn, 8)

local contentScroll = Instance.new("ScrollingFrame")
contentScroll.Position = UDim2.fromOffset(14, 52)
contentScroll.Size = UDim2.new(1, -28, 1, -64)
contentScroll.BackgroundTransparency = 1
contentScroll.BorderSizePixel = 0
contentScroll.ScrollBarThickness = 4
contentScroll.ScrollBarImageColor3 = Theme.Current.Accent1
contentScroll.CanvasSize = UDim2.fromOffset(0, 0)
contentScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
contentScroll.ZIndex = 32
contentScroll.Parent = rightPane

local scrollPad = Instance.new("UIPadding")
scrollPad.PaddingRight = UDim.new(0, 6)
scrollPad.PaddingBottom = UDim.new(0, 10)
scrollPad.Parent = contentScroll

local scrollLayout = Instance.new("UIListLayout")
scrollLayout.FillDirection = Enum.FillDirection.Vertical
scrollLayout.SortOrder = Enum.SortOrder.LayoutOrder
scrollLayout.Padding = UDim.new(0, 9)
scrollLayout.Parent = contentScroll

-- Mobile Quick Bar
local quickBarFrame = Instance.new("Frame")
quickBarFrame.Name = "MobileQuickBar"
quickBarFrame.AnchorPoint = Vector2.new(0.5, 1)
quickBarFrame.Position = UDim2.new(0.5, 0, 1, -16)
quickBarFrame.Size = UDim2.fromOffset(420, 40)
quickBarFrame.AutomaticSize = Enum.AutomaticSize.X
quickBarFrame.BackgroundColor3 = Theme.Current.Background
quickBarFrame.BackgroundTransparency = 0.14
quickBarFrame.BorderSizePixel = 0
quickBarFrame.Visible = quickBarEnabled
quickBarFrame.ZIndex = 15
quickBarFrame.Parent = rootGui
addCorner(quickBarFrame, 12)
local qbStroke = addStroke(quickBarFrame, 1.2, 0.25)
local quickBarScale = Instance.new("UIScale")
quickBarScale.Parent = quickBarFrame
local function updateQuickBarScale()
	local camera = workspace.CurrentCamera
	if camera then
		quickBarScale.Scale = math.min(1, math.max(0.55, (camera.ViewportSize.X - 20) / 420))
	end
end
updateQuickBarScale()

local qbPad = Instance.new("UIPadding")
qbPad.PaddingLeft = UDim.new(0, 6)
qbPad.PaddingRight = UDim.new(0, 6)
qbPad.PaddingTop = UDim.new(0, 5)
qbPad.PaddingBottom = UDim.new(0, 5)
qbPad.Parent = quickBarFrame

local qbLayout = Instance.new("UIListLayout")
qbLayout.FillDirection = Enum.FillDirection.Horizontal
qbLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
qbLayout.VerticalAlignment = Enum.VerticalAlignment.Center
qbLayout.Padding = UDim.new(0, 5)
qbLayout.Parent = quickBarFrame

local SHORT_LABELS = {
	ElytraMace = "E-Mace",
	ElytraSwap = "Elytra",
	AutoMace = "Mace",
	ElytraTarget = "Target",
	KillAura = "Aura",
	Fly = "Fly",
}

for _, modId in ipairs(CONFIG.QuickBarModules) do
	local m = ModulesById[modId]
	if m then
		local btn = Instance.new("TextButton")
		btn.Size = UDim2.fromOffset(62, 30)
		btn.BackgroundColor3 = if m.Enabled then Theme.Current.Accent1 else Theme.Current.SurfaceElevated
		btn.Font = Enum.Font.GothamBold
		btn.TextSize = 11
		btn.TextColor3 = if m.Enabled then Color3.new(1, 1, 1) else Theme.Current.TextMuted
		btn.Text = SHORT_LABELS[modId] or m.Name
		btn.AutoButtonColor = false
		btn.Parent = quickBarFrame
		addCorner(btn, 8)

		quickBarUpdaters[modId] = function(state: boolean)
			tween(btn, Theme.TweenFast, {
				BackgroundColor3 = if state then Theme.Current.Accent1 else Theme.Current.SurfaceElevated,
				TextColor3 = if state then Color3.new(1, 1, 1) else Theme.Current.TextMuted,
			})
		end
		btn.MouseButton1Click:Connect(function()
			toggleModule(modId)
		end)
	end
end

local function setMenuOpen(open: boolean)
	isMenuOpen = open
	HUDState.PreviewTargetHUD = open
	local targetScale = calcScale()
	if open then
		overlayDim.Visible = true
		mainFrame.Visible = true
		mainScale.Scale = targetScale * 0.92
		tween(mainScale, Theme.TweenFast, { Scale = targetScale })
		tween(overlayDim, Theme.TweenFast, { BackgroundTransparency = 0.55 })
	else
		tween(mainScale, Theme.TweenFast, { Scale = targetScale * 0.92 })
		tween(overlayDim, Theme.TweenFast, { BackgroundTransparency = 1 })
		task.delay(0.16, function()
			if not isMenuOpen then
				mainFrame.Visible = false
				overlayDim.Visible = false
			end
		end)
	end
end

overlayDim.MouseButton1Click:Connect(function()
	setMenuOpen(false)
end)
closeBtn.MouseButton1Click:Connect(function()
	setMenuOpen(false)
end)

-- Draggable Floating Toggle Pill (tap toggles menu, drag repositions)
local floatPill = Instance.new("TextButton")
floatPill.Name = "FloatingToggle"
floatPill.AnchorPoint = Vector2.new(0, 0.5)
floatPill.Position = UDim2.new(0, 14, 0.42, 0)
floatPill.Size = UDim2.fromOffset(40, 40)
floatPill.BackgroundColor3 = Theme.Current.Background
floatPill.BackgroundTransparency = 0.08
floatPill.Font = Enum.Font.GothamBold
floatPill.TextSize = 15
floatPill.TextColor3 = Color3.new(1, 1, 1)
floatPill.Text = "NS"
floatPill.AutoButtonColor = false
floatPill.ZIndex = 35
floatPill.Parent = rootGui
addCorner(floatPill, 14)
local pillStroke = addStroke(floatPill, 1.8, 0.1)
attachGradient(pillStroke, 45, 1.0)
attachGradient(floatPill, 0, 0.7)

do
	local pressed = false
	local moved = false
	local startPt = Vector2.zero
	local startPos = floatPill.Position
	floatPill.InputBegan:Connect(function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			pressed = true
			moved = false
			startPt = Vector2.new(input.Position.X, input.Position.Y)
			startPos = floatPill.Position
		end
	end)
	UserInputService.InputChanged:Connect(function(input: InputObject)
		if not pressed then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
			local d = Vector2.new(input.Position.X, input.Position.Y) - startPt
			if d.Magnitude > 8 then
				moved = true
			end
			if moved then
				floatPill.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
			end
		end
	end)
	UserInputService.InputEnded:Connect(function(input: InputObject)
		if not pressed then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			pressed = false
			if not moved then
				setMenuOpen(not isMenuOpen)
			end
		end
	end)
end

-- Setting widget builder
local function buildSettingControl(parent: Instance, modId: string, def: SettingDef)
	local p = Theme.Current
	if def.Kind == "Toggle" then
		local row = Instance.new("Frame")
		row.Size = UDim2.new(1, 0, 0, 30)
		row.BackgroundTransparency = 1
		row.Parent = parent

		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.new(1, -56, 1, 0)
		lbl.BackgroundTransparency = 1
		lbl.Font = Enum.Font.Gotham
		lbl.TextSize = 12
		lbl.TextXAlignment = Enum.TextXAlignment.Left
		lbl.TextColor3 = p.TextMuted
		lbl.Text = def.Label
		lbl.Parent = row

		local btn = Instance.new("TextButton")
		btn.AnchorPoint = Vector2.new(1, 0.5)
		btn.Position = UDim2.new(1, 0, 0.5, 0)
		btn.Size = UDim2.fromOffset(38, 20)
		btn.Text = ""
		btn.AutoButtonColor = false
		btn.BackgroundColor3 = if def.Value then p.Accent1 else p.SurfaceElevated
		btn.Parent = row
		addCorner(btn, 10)

		local knob = Instance.new("Frame")
		knob.AnchorPoint = Vector2.new(0, 0.5)
		knob.Position = if def.Value then UDim2.new(1, -17, 0.5, 0) else UDim2.new(0, 3, 0.5, 0)
		knob.Size = UDim2.fromOffset(14, 14)
		knob.BackgroundColor3 = Color3.new(1, 1, 1)
		knob.BorderSizePixel = 0
		knob.Parent = btn
		addCorner(knob, 7)

		btn.MouseButton1Click:Connect(function()
			local nv = not (getSetting(modId, def.Key) :: boolean)
			setSetting(modId, def.Key, nv)
			tween(btn, Theme.TweenFast, { BackgroundColor3 = if nv then Theme.Current.Accent1 else Theme.Current.SurfaceElevated })
			tween(knob, Theme.TweenFast, { Position = if nv then UDim2.new(1, -17, 0.5, 0) else UDim2.new(0, 3, 0.5, 0) })
		end)

	elseif def.Kind == "Mode" then
		local opts = def.Options or {}
		local row = Instance.new("Frame")
		row.Size = UDim2.new(1, 0, 0, 32)
		row.BackgroundTransparency = 1
		row.Parent = parent

		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.new(0.55, 0, 1, 0)
		lbl.BackgroundTransparency = 1
		lbl.Font = Enum.Font.Gotham
		lbl.TextSize = 12
		lbl.TextXAlignment = Enum.TextXAlignment.Left
		lbl.TextColor3 = p.TextMuted
		lbl.Text = def.Label
		lbl.Parent = row

		local mBtn = Instance.new("TextButton")
		mBtn.AnchorPoint = Vector2.new(1, 0.5)
		mBtn.Position = UDim2.new(1, 0, 0.5, 0)
		mBtn.Size = UDim2.fromOffset(118, 24)
		mBtn.BackgroundColor3 = p.SurfaceElevated
		mBtn.Font = Enum.Font.GothamBold
		mBtn.TextSize = 11
		mBtn.TextColor3 = p.TextPrimary
		mBtn.Text = tostring(def.Value) .. " ▾"
		mBtn.AutoButtonColor = false
		mBtn.Parent = row
		addCorner(mBtn, 6)
		addStroke(mBtn, 1, 0.35)

		mBtn.MouseButton1Click:Connect(function()
			if #opts == 0 then
				return
			end
			local cur = getSetting(modId, def.Key)
			local idx = 1
			for i, o in ipairs(opts) do
				if o == cur then
					idx = i
					break
				end
			end
			local nextOpt = opts[(idx % #opts) + 1]
			setSetting(modId, def.Key, nextOpt)
			mBtn.Text = tostring(nextOpt) .. " ▾"
		end)

	elseif def.Kind == "Slider" then
		local minV = def.Min or 0
		local maxV = def.Max or 100
		local step = def.Step or 1
		local suffix = def.Suffix or ""

		local row = Instance.new("Frame")
		row.Size = UDim2.new(1, 0, 0, 42)
		row.BackgroundTransparency = 1
		row.Parent = parent

		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.new(0.7, 0, 0, 16)
		lbl.BackgroundTransparency = 1
		lbl.Font = Enum.Font.Gotham
		lbl.TextSize = 12
		lbl.TextXAlignment = Enum.TextXAlignment.Left
		lbl.TextColor3 = p.TextMuted
		lbl.Text = def.Label
		lbl.Parent = row

		local vLbl = Instance.new("TextLabel")
		vLbl.AnchorPoint = Vector2.new(1, 0)
		vLbl.Position = UDim2.fromScale(1, 0)
		vLbl.Size = UDim2.fromOffset(72, 16)
		vLbl.BackgroundTransparency = 1
		vLbl.Font = Enum.Font.RobotoMono
		vLbl.TextSize = 11
		vLbl.TextXAlignment = Enum.TextXAlignment.Right
		vLbl.TextColor3 = p.TextPrimary
		vLbl.Text = tostring(def.Value) .. suffix
		vLbl.Parent = row

		local hit = Instance.new("TextButton")
		hit.Position = UDim2.fromOffset(0, 18)
		hit.Size = UDim2.new(1, 0, 0, 22)
		hit.BackgroundTransparency = 1
		hit.Text = ""
		hit.AutoButtonColor = false
		hit.Parent = row

		local track = Instance.new("Frame")
		track.AnchorPoint = Vector2.new(0, 0.5)
		track.Position = UDim2.fromScale(0, 0.5)
		track.Size = UDim2.new(1, 0, 0, 6)
		track.BackgroundColor3 = p.SurfaceElevated
		track.BorderSizePixel = 0
		track.Parent = hit
		addCorner(track, 3)

		local alpha0 = math.clamp(((def.Value :: number) - minV) / math.max(maxV - minV, 0.001), 0, 1)
		local fill = Instance.new("Frame")
		fill.Size = UDim2.fromScale(alpha0, 1)
		fill.BackgroundColor3 = Color3.new(1, 1, 1)
		fill.BorderSizePixel = 0
		fill.Parent = track
		addCorner(fill, 3)
		attachGradient(fill, 0, 0.6)

		local knob = Instance.new("Frame")
		knob.AnchorPoint = Vector2.new(0.5, 0.5)
		knob.Position = UDim2.fromScale(alpha0, 0.5)
		knob.Size = UDim2.fromOffset(14, 14)
		knob.BackgroundColor3 = Color3.new(1, 1, 1)
		knob.BorderSizePixel = 0
		knob.Parent = track
		addCorner(knob, 7)

		local dragging = false
		local function updateX(px: number)
			local a = math.clamp((px - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
			local snapped = math.clamp(math.floor((minV + (maxV - minV) * a) / step + 0.5) * step, minV, maxV)
			snapped = math.floor(snapped * 100 + 0.5) / 100
			local fa = math.clamp((snapped - minV) / math.max(maxV - minV, 0.001), 0, 1)
			fill.Size = UDim2.fromScale(fa, 1)
			knob.Position = UDim2.fromScale(fa, 0.5)
			vLbl.Text = tostring(snapped) .. suffix
			setSetting(modId, def.Key, snapped)
		end

		local activeTouch: InputObject? = nil
		hit.InputBegan:Connect(function(input: InputObject)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				dragging = true
				activeTouch = if input.UserInputType == Enum.UserInputType.Touch then input else nil
				updateX(input.Position.X)
			end
		end)
		local changedConnection = UserInputService.InputChanged:Connect(function(input: InputObject)
			if dragging and (input == activeTouch or (activeTouch == nil and input.UserInputType == Enum.UserInputType.MouseMovement)) then
				updateX(input.Position.X)
			end
		end)
		local endedConnection = UserInputService.InputEnded:Connect(function(input: InputObject)
			if input == activeTouch or (activeTouch == nil and input.UserInputType == Enum.UserInputType.MouseButton1) then
				dragging = false
				activeTouch = nil
			end
		end)
		row.Destroying:Connect(function()
			changedConnection:Disconnect()
			endedConnection:Disconnect()
		end)
	end
end

local function clearContent()
	for _, c in ipairs(contentScroll:GetChildren()) do
		if not c:IsA("UIListLayout") and not c:IsA("UIPadding") then
			c:Destroy()
		end
	end
	table.clear(switchUpdaters)
end

local renderCategory: (string) -> ()

local function renderThemesPage()
	local p = Theme.Current
	for _, key in ipairs(THEME_ORDER) do
		local pal = THEMES[key]
		local card = Instance.new("TextButton")
		card.Size = UDim2.new(1, 0, 0, 62)
		card.BackgroundColor3 = p.Surface
		card.AutoButtonColor = false
		card.Text = ""
		card.Parent = contentScroll
		addCorner(card, 11)
		local st = addStroke(card, if Theme.CurrentKey == key then 1.8 else 1, 0.15)
		if Theme.CurrentKey == key then
			st.Color = pal.Accent1
		end

		local sw = Instance.new("Frame")
		sw.Position = UDim2.fromOffset(12, 13)
		sw.Size = UDim2.fromOffset(36, 36)
		sw.BackgroundColor3 = Color3.new(1, 1, 1)
		sw.BorderSizePixel = 0
		sw.Parent = card
		addCorner(sw, 9)
		local g = Instance.new("UIGradient")
		g.Color = ColorSequence.new(pal.Accent1, pal.Accent2)
		g.Rotation = 45
		g.Parent = sw

		local tLbl = Instance.new("TextLabel")
		tLbl.Position = UDim2.fromOffset(60, 12)
		tLbl.Size = UDim2.new(1, -130, 0, 18)
		tLbl.BackgroundTransparency = 1
		tLbl.Font = Enum.Font.GothamBold
		tLbl.TextSize = 14
		tLbl.TextXAlignment = Enum.TextXAlignment.Left
		tLbl.TextColor3 = p.TextPrimary
		tLbl.Text = pal.Name
		tLbl.Parent = card

		local sLbl = Instance.new("TextLabel")
		sLbl.Position = UDim2.fromOffset(60, 32)
		sLbl.Size = UDim2.new(1, -130, 0, 15)
		sLbl.BackgroundTransparency = 1
		sLbl.Font = Enum.Font.Gotham
		sLbl.TextSize = 11
		sLbl.TextXAlignment = Enum.TextXAlignment.Left
		sLbl.TextColor3 = p.TextMuted
		sLbl.Text = "Live glass palette + animated accent gradient"
		sLbl.Parent = card

		local badge = Instance.new("TextLabel")
		badge.AnchorPoint = Vector2.new(1, 0.5)
		badge.Position = UDim2.new(1, -14, 0.5, 0)
		badge.Size = UDim2.fromOffset(68, 22)
		badge.BackgroundColor3 = if Theme.CurrentKey == key then pal.Accent1 else p.SurfaceElevated
		badge.Font = Enum.Font.GothamBold
		badge.TextSize = 11
		badge.TextColor3 = if Theme.CurrentKey == key then Color3.new(1, 1, 1) else p.TextMuted
		badge.Text = if Theme.CurrentKey == key then "ACTIVE" else "APPLY"
		badge.Parent = card
		addCorner(badge, 6)

		card.MouseButton1Click:Connect(function()
			setTheme(key)
			notify("Theme", pal.Name .. " applied", true)
			renderCategory("Themes")
		end)
	end
end

renderCategory = function(catId: string)
	clearContent()
	for id, tab in pairs(tabButtons) do
		local sel = (id == catId)
		tween(tab.Btn, Theme.TweenFast, { BackgroundTransparency = if sel then 0.1 else 1 })
		tween(tab.Ind, Theme.TweenFast, { Size = if sel then UDim2.new(0, 3, 0.65, 0) else UDim2.new(0, 3, 0, 0) })
		tab.Lbl.TextColor3 = if sel then Theme.Current.TextPrimary else Theme.Current.TextMuted
		tab.Icon.TextColor3 = if sel then Theme.Current.Accent1 else Theme.Current.TextMuted
	end

	for _, c in ipairs(CATEGORIES) do
		if c.Id == catId then
			catTitle.Text = c.Label
			break
		end
	end

	if catId == "Themes" then
		renderThemesPage()
		return
	end

	local p = Theme.Current

	if catId == "HUD" then
		local qCard = Instance.new("Frame")
		qCard.Size = UDim2.new(1, 0, 0, 56)
		qCard.BackgroundColor3 = p.Surface
		qCard.BorderSizePixel = 0
		qCard.Parent = contentScroll
		addCorner(qCard, 11)
		addStroke(qCard, 1, 0.25)

		local qt = Instance.new("TextLabel")
		qt.Position = UDim2.fromOffset(14, 10)
		qt.Size = UDim2.new(1, -80, 0, 18)
		qt.BackgroundTransparency = 1
		qt.Font = Enum.Font.GothamBold
		qt.TextSize = 13
		qt.TextXAlignment = Enum.TextXAlignment.Left
		qt.TextColor3 = p.TextPrimary
		qt.Text = "Mobile Quick Bar"
		qt.Parent = qCard

		local qs = Instance.new("TextLabel")
		qs.Position = UDim2.fromOffset(14, 29)
		qs.Size = UDim2.new(1, -80, 0, 14)
		qs.BackgroundTransparency = 1
		qs.Font = Enum.Font.Gotham
		qs.TextSize = 11
		qs.TextXAlignment = Enum.TextXAlignment.Left
		qs.TextColor3 = p.TextMuted
		qs.Text = "Bottom one-tap bar for E-Mace, Elytra, Mace, Target, Aura, Fly"
		qs.Parent = qCard

		local qSw = Instance.new("TextButton")
		qSw.AnchorPoint = Vector2.new(1, 0.5)
		qSw.Position = UDim2.new(1, -14, 0.5, 0)
		qSw.Size = UDim2.fromOffset(44, 24)
		qSw.Text = ""
		qSw.AutoButtonColor = false
		qSw.BackgroundColor3 = if quickBarEnabled then p.Accent1 else p.SurfaceElevated
		qSw.Parent = qCard
		addCorner(qSw, 12)

		local qK = Instance.new("Frame")
		qK.AnchorPoint = Vector2.new(0, 0.5)
		qK.Position = if quickBarEnabled then UDim2.new(1, -21, 0.5, 0) else UDim2.new(0, 3, 0.5, 0)
		qK.Size = UDim2.fromOffset(18, 18)
		qK.BackgroundColor3 = Color3.new(1, 1, 1)
		qK.BorderSizePixel = 0
		qK.Parent = qSw
		addCorner(qK, 9)

		qSw.MouseButton1Click:Connect(function()
			quickBarEnabled = not quickBarEnabled
			quickBarFrame.Visible = quickBarEnabled
			tween(qSw, Theme.TweenFast, { BackgroundColor3 = if quickBarEnabled then Theme.Current.Accent1 else Theme.Current.SurfaceElevated })
			tween(qK, Theme.TweenFast, { Position = if quickBarEnabled then UDim2.new(1, -21, 0.5, 0) else UDim2.new(0, 3, 0.5, 0) })
		end)
	end

	for modIndex, mod in ipairs(ModulesList) do
		if mod.Category == catId then
			local hasSettings = #mod.Settings > 0
			local expanded = false

			local card = Instance.new("Frame")
			card.LayoutOrder = modIndex
			card.Size = UDim2.new(1, 0, 0, 58)
			card.AutomaticSize = Enum.AutomaticSize.Y
			card.BackgroundColor3 = p.Surface
			card.BorderSizePixel = 0
			card.ClipsDescendants = true
			card.Parent = contentScroll
			addCorner(card, 11)
			local cStroke = addStroke(card, 1.1, 0.25)

			local cLayout = Instance.new("UIListLayout")
			cLayout.FillDirection = Enum.FillDirection.Vertical
			cLayout.SortOrder = Enum.SortOrder.LayoutOrder
			cLayout.Parent = card

			local header = Instance.new("Frame")
			header.LayoutOrder = 1
			header.Size = UDim2.new(1, 0, 0, 58)
			header.BackgroundTransparency = 1
			header.Parent = card

			local hClick = Instance.new("TextButton")
			hClick.Size = UDim2.new(1, -70, 1, 0)
			hClick.BackgroundTransparency = 1
			hClick.Text = ""
			hClick.Parent = header

			local tLbl = Instance.new("TextLabel")
			tLbl.Position = UDim2.fromOffset(14, 11)
			tLbl.Size = UDim2.new(1, -90, 0, 18)
			tLbl.BackgroundTransparency = 1
			tLbl.Font = Enum.Font.GothamBold
			tLbl.TextSize = 14
			tLbl.TextXAlignment = Enum.TextXAlignment.Left
			tLbl.TextColor3 = p.TextPrimary
			tLbl.Text = mod.Name
			tLbl.Parent = header

			local dLbl = Instance.new("TextLabel")
			dLbl.Position = UDim2.fromOffset(14, 30)
			dLbl.Size = UDim2.new(1, -96, 0, 15)
			dLbl.BackgroundTransparency = 1
			dLbl.Font = Enum.Font.Gotham
			dLbl.TextSize = 11
			dLbl.TextXAlignment = Enum.TextXAlignment.Left
			dLbl.TextTruncate = Enum.TextTruncate.AtEnd
			dLbl.TextColor3 = p.TextMuted
			dLbl.Text = mod.Description
			dLbl.Parent = header

			local hint: TextLabel? = nil
			if hasSettings then
				local h = Instance.new("TextLabel")
				h.AnchorPoint = Vector2.new(1, 0.5)
				h.Position = UDim2.new(1, -66, 0.5, 0)
				h.Size = UDim2.fromOffset(20, 20)
				h.BackgroundTransparency = 1
				h.Font = Enum.Font.GothamBold
				h.TextSize = 12
				h.TextColor3 = p.TextMuted
				h.Text = "▸"
				h.Parent = header
				hint = h
			end

			local sw = Instance.new("TextButton")
			sw.AnchorPoint = Vector2.new(1, 0.5)
			sw.Position = UDim2.new(1, -14, 0.5, 0)
			sw.Size = UDim2.fromOffset(50, 30)
			sw.Text = ""
			sw.AutoButtonColor = false
			sw.BackgroundColor3 = if mod.Enabled then p.Accent1 else p.SurfaceElevated
			sw.Parent = header
			addCorner(sw, 12)

			local knob = Instance.new("Frame")
			knob.AnchorPoint = Vector2.new(0, 0.5)
			knob.Position = if mod.Enabled then UDim2.new(1, -21, 0.5, 0) else UDim2.new(0, 3, 0.5, 0)
			knob.Size = UDim2.fromOffset(18, 18)
			knob.BackgroundColor3 = Color3.new(1, 1, 1)
			knob.BorderSizePixel = 0
			knob.Parent = sw
			addCorner(knob, 9)

			local function applyVisual(st: boolean)
				tween(sw, Theme.TweenFast, { BackgroundColor3 = if st then Theme.Current.Accent1 else Theme.Current.SurfaceElevated })
				tween(knob, Theme.TweenFast, { Position = if st then UDim2.new(1, -21, 0.5, 0) else UDim2.new(0, 3, 0.5, 0) })
				cStroke.Color = if st then Theme.Current.Accent1 else Theme.Current.Stroke
				cStroke.Transparency = if st then 0.25 else 0.35
			end
			applyVisual(mod.Enabled)
			switchUpdaters[mod.Id] = applyVisual

			sw.MouseButton1Click:Connect(function()
				toggleModule(mod.Id)
			end)

			if hasSettings then
				local tray = Instance.new("Frame")
				tray.LayoutOrder = 2
				tray.Size = UDim2.new(1, 0, 0, 0)
				tray.AutomaticSize = Enum.AutomaticSize.Y
				tray.BackgroundColor3 = p.Background
				tray.BackgroundTransparency = 0.35
				tray.BorderSizePixel = 0
				tray.Visible = false
				tray.Parent = card

				local tp = Instance.new("UIPadding")
				tp.PaddingLeft = UDim.new(0, 14)
				tp.PaddingRight = UDim.new(0, 14)
				tp.PaddingTop = UDim.new(0, 8)
				tp.PaddingBottom = UDim.new(0, 10)
				tp.Parent = tray

				local tl = Instance.new("UIListLayout")
				tl.FillDirection = Enum.FillDirection.Vertical
				tl.Padding = UDim.new(0, 6)
				tl.Parent = tray

				for _, sd in ipairs(mod.Settings) do
					if mod.Id ~= "AutoMace" or not nativeCombat or sd.Key == "TeamCheck" then
						buildSettingControl(tray, mod.Id, sd)
					end
				end

				hClick.MouseButton1Click:Connect(function()
					expanded = not expanded
					tray.Visible = expanded
					if hint then
						hint.Text = if expanded then "▾" else "▸"
						hint.TextColor3 = if expanded then Theme.Current.Accent1 else Theme.Current.TextMuted
					end
				end)
			else
				hClick.MouseButton1Click:Connect(function()
					toggleModule(mod.Id)
				end)
			end
		end
	end
end

-- Build sidebar tabs
for _, cat in ipairs(CATEGORIES) do
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(1, 0, 0, 36)
	btn.BackgroundColor3 = Theme.Current.SurfaceElevated
	btn.BackgroundTransparency = 1
	btn.Text = ""
	btn.AutoButtonColor = false
	btn.ZIndex = 32
	btn.Parent = tabList
	addCorner(btn, 9)

	local ind = Instance.new("Frame")
	ind.AnchorPoint = Vector2.new(0, 0.5)
	ind.Position = UDim2.new(0, 0, 0.5, 0)
	ind.Size = UDim2.new(0, 3, 0, 0)
	ind.BackgroundColor3 = Color3.new(1, 1, 1)
	ind.BorderSizePixel = 0
	ind.ZIndex = 33
	ind.Parent = btn
	addCorner(ind, 2)
	attachGradient(ind, 90, 0.8)

	local iconLbl = Instance.new("TextLabel")
	iconLbl.Position = UDim2.fromOffset(10, 0)
	iconLbl.Size = UDim2.fromOffset(22, 36)
	iconLbl.BackgroundTransparency = 1
	iconLbl.Font = Enum.Font.GothamBold
	iconLbl.TextSize = 14
	iconLbl.TextColor3 = Theme.Current.TextMuted
	iconLbl.Text = cat.Icon
	iconLbl.ZIndex = 33
	iconLbl.Parent = btn

	local lbl = Instance.new("TextLabel")
	lbl.Position = UDim2.fromOffset(36, 0)
	lbl.Size = UDim2.new(1, -40, 1, 0)
	lbl.BackgroundTransparency = 1
	lbl.Font = Enum.Font.Gotham
	lbl.TextSize = 12
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.TextColor3 = Theme.Current.TextMuted
	lbl.Text = cat.Label
	lbl.ZIndex = 33
	lbl.Parent = btn

	tabButtons[cat.Id] = { Btn = btn, Ind = ind, Lbl = lbl, Icon = iconLbl }
	btn.MouseButton1Click:Connect(function()
		renderCategory(cat.Id)
	end)
end

table.insert(toggleCallbacks, function(modId: string, state: boolean)
	if switchUpdaters[modId] then
		switchUpdaters[modId](state)
	end
	if quickBarUpdaters[modId] then
		quickBarUpdaters[modId](state)
	end
end)

onThemeChanged(function(p)
	watermarkFrame.BackgroundColor3 = p.Background
	wmStroke.Color = p.Stroke
	wmBadge.BackgroundColor3 = p.SurfaceElevated
	wmBadge.TextColor3 = p.Accent1
	wmSub.TextColor3 = p.TextMuted

	targetCard.BackgroundColor3 = p.Background
	avatarWrap.BackgroundColor3 = p.SurfaceElevated
	avStroke.Color = p.Stroke
	targetNameLbl.TextColor3 = p.TextPrimary
	targetDistLbl.TextColor3 = p.TextMuted
	targetBadge.BackgroundColor3 = p.SurfaceElevated
	hpTrack.BackgroundColor3 = p.SurfaceElevated

	mainFrame.BackgroundColor3 = p.Background
	sidebar.BackgroundColor3 = p.Surface
	brandSub.TextColor3 = p.TextMuted
	catTitle.TextColor3 = p.TextPrimary
	closeBtn.BackgroundColor3 = p.SurfaceElevated
	closeBtn.TextColor3 = p.TextMuted
	contentScroll.ScrollBarImageColor3 = p.Accent1
	footerHint.TextColor3 = p.TextMuted
	floatPill.BackgroundColor3 = p.Background
	quickBarFrame.BackgroundColor3 = p.Background
	qbStroke.Color = p.Stroke

	for _, tab in pairs(tabButtons) do
		tab.Btn.BackgroundColor3 = p.SurfaceElevated
	end
	for _, entry in pairs(activeArrayEntries) do
		entry.Frame.BackgroundColor3 = p.Background
		local l = entry.Frame:FindFirstChild("Label")
		if l and l:IsA("TextLabel") then
			l.TextColor3 = p.TextPrimary
		end
	end
	for id, fn in pairs(quickBarUpdaters) do
		local m = ModulesById[id]
		if m then
			fn(m.Enabled)
		end
	end
	if VisualState.ESPEnabled then
		rebuildESP()
	end
	if VisualState.Trails then
		refreshTrails()
	end
end)

-- ============================================================================
-- 7. RUNTIME LOOPS & EVENT HOOKS
-- ============================================================================
-- Optional adapter for the controller layout shown in LUCID 9.60. The menu
-- loads without it; other game builds may expose different APIs.
local nativeMaceLast = 0
local ReplicatedStorage = game:GetService("ReplicatedStorage")
task.spawn(function()
	local client = ReplicatedStorage:WaitForChild("Client", 10)
	local shared = ReplicatedStorage:WaitForChild("Shared", 10)
	local controllers = if client then client:WaitForChild("Controller_5", 10) else nil
	if not shared or not controllers then
		warn("[Nursultan] Reference combat controllers not found; native mace adapter disabled.")
		return
	end
	local function loadModule(parent: Instance, name: string)
		local module = parent:FindFirstChild(name)
		assert(module and module:IsA("ModuleScript"), "Missing ModuleScript " .. parent:GetFullName() .. "." .. name)
		return require(module)
	end
	local ok, result = pcall(function()
		return {
			Combat = loadModule(controllers, "CombatController_5"),
			Entities = loadModule(controllers, "EntityRenderer"),
			Strength = loadModule(controllers, "AttackStrength"),
			Movement = loadModule(controllers, "MovementController_5"),
			Inventory = loadModule(controllers, "InventoryController_5"),
			Camera = loadModule(controllers, "CameraController"),
			Viewmodel = loadModule(controllers, "ViewmodelController"),
			History = loadModule(controllers, "InputHistoryController_5"),
			Keybind = loadModule(controllers, "KeybindController"),
			Powertool = loadModule(controllers, "PowertoolController"),
			Physics = loadModule(shared, "MovementPhysics"),
			Network = loadModule(shared, "Network"),
		}
	end)
	if ok then
		nativeCombat = result
		for _, id in ipairs({ "ElytraMace", "ElytraTarget", "ElytraSwap" }) do
			if ModulesById[id].Enabled then
				setModuleEnabled(id, false)
				notify(ModulesById[id].Name, "Native Elytra integration unavailable", false)
			end
		end
		print("[Nursultan] Reference combat adapter loaded; Auto Mace requires a held mace and a valid target ray.")
	else
		warn("[Nursultan] Reference combat adapter unavailable:", result)
	end
end)

-- Mirrors the reference's normal-range ray and attack request. This sends an
-- attack request, not proof that the server registered a hit.
RunService.Heartbeat:Connect(function()
	local M = nativeCombat
	if not M or not ModulesById.AutoMace.Enabled or isMenuOpen then return end
	local now = os.clock()
	if now - nativeMaceLast < 0.12 then return end
	local ok, err = pcall(function()
		if UserInputService:GetFocusedTextBox() or M.Inventory.isOpen() or M.Keybind.isInputBlocked() then return end
		if not M.Physics.isWorldLoaded() or M.Camera.isViewDetached()
			or M.Entities.isLocalSpectating() or M.Entities.isLocalVanished() then return end
		if M.Movement.isUsingItem() or M.Powertool.isHoldingPowertool()
			or M.Combat.hasPendingSwing() or M.Movement.isGliding() then return end
		local item = M.Inventory.getSelectedItemInfo()
		if not item or item.kind ~= "mace" then return end
		if M.Movement.isOnGround() or M.Movement.getVelocity().Y >= 0 or M.Movement.getFallDistance() <= 0 then return end
		local target, _, hit = M.Combat.getTargetedEntity_5(3)
		if type(target) ~= "table" or target.id == nil or target.player == LocalPlayer
			or target.isInvisible or target.isHidden or target.isVanished
			or typeof(target.position) ~= "Vector3" or typeof(hit) ~= "Vector3"
			or (type(target.health) == "number" and target.health <= 0) then return end
		if getSetting("AutoMace", "TeamCheck") and target.player and LocalPlayer.Team
			and target.player.Team == LocalPlayer.Team then return end
		if type(M.Combat.canFight_5) == "function" and not M.Combat.canFight_5(target) then return end
		if not M.Combat.isInItemRange(item, hit) or not M.Strength.canAttackWithItem(item, 0) then return end
		nativeMaceLast = now
		M.Viewmodel.swing_5()
		M.Network.Fire("client_request_attack_5", target.id, hit - target.position,
			M.Entities.getLastUpdateTick(), target.position, M.Camera.getLookTurn(), target.fromUpdateTick)
		M.History.addAttack_5()
		M.Strength.resetAttackAndSwitchTickers()
	end)
	if not ok then
		warn("[Nursultan Auto Mace] Unsupported controller build:", err)
		setModuleEnabled("AutoMace", false)
		notify("Auto Mace", "Controller error: see Output", false)
	end
end)

local jumpConn: RBXScriptConnection? = nil
local function onCharacterAdded(char: Model)
	if jumpConn then
		jumpConn:Disconnect()
		jumpConn = nil
	end
	local hum = char:WaitForChild("Humanoid", 5)
	if hum and hum:IsA("Humanoid") then
		jumpConn = hum.Jumping:Connect(function(active: boolean)
			if active and VisualState.JumpCircles then
				local _, _, root = getCharParts(LocalPlayer)
				if root then
					spawnJumpCircle(root.Position - Vector3.new(0, 2.8, 0))
				end
			end
		end)
		if ModulesById["Speed"].Enabled then
			hum.WalkSpeed = getSetting("Speed", "WalkSpeed")
		end
		if ModulesById["HighJump"].Enabled then
			hum.UseJumpPower = true
			hum.JumpPower = getSetting("HighJump", "JumpPower")
		end
		if ModulesById["SpinBot"].Enabled then
			hum.AutoRotate = false
		end
		if ModulesById["Fly"].Enabled then
			task.defer(startFly)
		end
		if ModulesById["ElytraSwap"].Enabled or ModulesById["ElytraTarget"].Enabled or ModulesById["ElytraMace"].Enabled then
			task.defer(startElytra)
		end
	end
	task.defer(function()
		refreshChinaHat()
		refreshTrails()
	end)
end

if LocalPlayer.Character then
	onCharacterAdded(LocalPlayer.Character)
end
LocalPlayer.CharacterAdded:Connect(onCharacterAdded)

local function hookOtherPlayer(plr: Player)
	if plr == LocalPlayer then
		return
	end
	plr.CharacterAdded:Connect(function()
		task.wait(0.2)
		if VisualState.ESPEnabled then
			createESP(plr)
		end
	end)
	plr.CharacterRemoving:Connect(function()
		clearESP(plr)
	end)
end
for _, p in ipairs(Players:GetPlayers()) do
	hookOtherPlayer(p)
end
Players.PlayerAdded:Connect(hookOtherPlayer)
Players.PlayerRemoving:Connect(clearESP)

-- Keyboard shortcuts (PC)
UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
	if gameProcessed then
		return
	end
	if input.KeyCode == CONFIG.MenuKey then
		setMenuOpen(not isMenuOpen)
	elseif input.KeyCode == CONFIG.ElytraSwapKey then
		toggleModule("ElytraSwap")
	end
end)

-- AirJump + WindCharge bounce on JumpRequest (works on PC Space & Mobile Jump!)
UserInputService.JumpRequest:Connect(function()
	local _, hum, root = getCharParts(LocalPlayer)
	if not hum or not root or hum.Health <= 0 then
		return
	end
	if ModulesById["AirJump"].Enabled then
		hum:ChangeState(Enum.HumanoidStateType.Jumping)
	end
	if ModulesById["ElytraSwap"].Enabled and elytraVel then
		local now = os.clock()
		if now - lastFireworkBoost > 0.6 then
			lastFireworkBoost = now
			local cam = workspace.CurrentCamera
			local boost = getSetting("ElytraSwap", "BoostPower") :: number
			if cam then
				elytraVel.VectorVelocity = cam.CFrame.LookVector * boost + Vector3.new(0, 18, 0)
			end
			spawnHitParticles(root.Position, 10)
		end
	end
	if ModulesById["AutoWindCharge"].Enabled then
		local now = os.clock()
		local cd = getSetting("AutoWindCharge", "Cooldown") :: number
		if now - lastWindUse >= cd then
			lastWindUse = now
			local wc = findToolByKeywords(CONFIG.ToolKeywords.WindCharge)
			if wc then
				equipTool(wc)
				wc:Activate()
			end
			local power = getSetting("AutoWindCharge", "LaunchPower") :: number
			root.AssemblyLinearVelocity = Vector3.new(root.AssemblyLinearVelocity.X, power, root.AssemblyLinearVelocity.Z)
			spawnJumpCircle(root.Position - Vector3.new(0, 2.5, 0))
		end
	end
end)

-- NoClip
RunService.Stepped:Connect(function()
	if not ModulesById["NoClip"].Enabled then
		return
	end
	local char = LocalPlayer.Character
	if not char then
		return
	end
	for _, d in ipairs(char:GetDescendants()) do
		if d:IsA("BasePart") then
			if savedCanCollide[d] == nil then
				savedCanCollide[d] = d.CanCollide
			end
			d.CanCollide = false
		end
	end
end)

-- RenderStepped: Gradients, Watermark, Target HUD, ESP, China Hat, Target Ring, FOV
local fpsAcc, fpsFrames, shownFps, lastStatTime = 0, 0, 60, 0
local displayedHpAlpha = 1

RunService.RenderStepped:Connect(function(dt: number)
	local now = os.clock()
	local accent = getAnimatedAccent(0)
	if speedReadout.Visible then
		local _, _, root = getCharParts(LocalPlayer)
		if root then
			local velocity = root.AssemblyLinearVelocity
			local horizontal = Vector3.new(velocity.X, 0, velocity.Z).Magnitude
			speedReadout.Text = string.format("SPEED   %.0f st/s", horizontal)
		else
			speedReadout.Text = "SPEED   —"
		end
	end

	for g, meta in pairs(trackedGradients) do
		if not g.Parent then
			trackedGradients[g] = nil
		elseif meta.Speed ~= 0 then
			g.Offset = Vector2.new(math.sin(now * meta.Speed * 0.45) * 0.2, 0)
		end
	end

	-- FOV
	local cam = workspace.CurrentCamera
	if cam and VisualState.CustomFOV then
		cam.FieldOfView = VisualState.FOVValue
	end

	-- Watermark stats
	fpsAcc += dt
	fpsFrames += 1
	if now - lastStatTime >= 0.35 then
		if fpsAcc > 0 then
			shownFps = math.floor(fpsFrames / fpsAcc + 0.5)
		end
		fpsAcc = 0
		fpsFrames = 0
		lastStatTime = now
		if HUDState.Watermark then
			local pingText = "—"
			pcall(function()
				local net = Stats.Network.ServerStatsItem["Data Ping"]
				if net then
					pingText = tostring(math.floor(net:GetValue() + 0.5)) .. " ms"
				end
			end)
			wmSub.Text = string.format("| %d fps | %s | %s", shownFps, pingText, LocalPlayer.DisplayName)
		end
	end

	-- China Hat color
	if chinaHatPart and chinaHatPart.Parent then
		local cone = chinaHatPart:FindFirstChild("NS_ChinaHatCone")
		if cone and cone:IsA("ConeHandleAdornment") then
			cone.Color3 = accent
		end
	end

	-- 3D Target Ring
	local tChar = if activeTarget then activeTarget.Character else nil
	local tRoot = if tChar then tChar:FindFirstChild("HumanoidRootPart") else nil
	if VisualState.TargetRing and tRoot and tRoot:IsA("BasePart") then
		targetRingPart.Transparency = 0.25
		targetRingPart.Color = accent
		targetRingPart.CFrame = CFrame.new(tRoot.Position + Vector3.new(0, math.sin(now * 4.5) * 2.1, 0))
			* CFrame.Angles(0, now * 2.5, math.rad(90))
	else
		targetRingPart.Transparency = 1
	end

	-- Target HUD
	local shownTarget = activeTarget or (if HUDState.PreviewTargetHUD then LocalPlayer else nil)
	local showTH = HUDState.TargetHUD and shownTarget ~= nil
	targetCard.Visible = showTH
	if showTH and shownTarget then
		local sc, sh, sr = getCharParts(shownTarget)
		local _, mh, mr = getCharParts(LocalPlayer)
		local _ = sc
		targetNameLbl.Text = shownTarget.DisplayName
		local thumb = getAvatarThumb(shownTarget.UserId)
		if targetAvatar.Image ~= thumb then
			targetAvatar.Image = thumb
		end
		local hp = if sh then math.max(0, sh.Health) else 0
		local maxHp = if sh and sh.MaxHealth > 0 then sh.MaxHealth else 100
		displayedHpAlpha += (math.clamp(hp / maxHp, 0, 1) - displayedHpAlpha) * math.clamp(dt * 12, 0, 1)
		targetHpFill.Size = UDim2.fromScale(math.max(0.02, displayedHpAlpha), 1)
		targetHpText.Text = string.format("%d / %d HP", math.floor(hp + 0.5), math.floor(maxHp + 0.5))
		if sr and mr then
			targetDistLbl.Text = string.format("%.1f st  |  @%s", (sr.Position - mr.Position).Magnitude, shownTarget.Name)
		else
			targetDistLbl.Text = "@" .. shownTarget.Name
		end
		local myHp = if mh then mh.Health else 100
		if shownTarget == LocalPlayer then
			targetBadge.Text = "PREVIEW"
			targetBadge.TextColor3 = Theme.Current.Accent1
		elseif myHp > hp + 5 then
			targetBadge.Text = "WIN"
			targetBadge.TextColor3 = Theme.Current.Success
		elseif hp > myHp + 5 then
			targetBadge.Text = "LOSE"
			targetBadge.TextColor3 = Theme.Current.Danger
		else
			targetBadge.Text = "EVEN"
			targetBadge.TextColor3 = Theme.Current.Warning
		end
	end

	-- ESP live updates
	if VisualState.ESPEnabled then
		local _, _, mr = getCharParts(LocalPlayer)
		for plr, rec in pairs(espMap) do
			local _, ph, pr = getCharParts(plr)
			if rec.HL then
				rec.HL.FillColor = Theme.Current.Accent1
				rec.HL.OutlineColor = accent
			end
			if ph and pr then
				local hp = math.max(0, ph.Health)
				local maxHp = if ph.MaxHealth > 0 then ph.MaxHealth else 100
				local a = math.clamp(hp / maxHp, 0, 1)
				if rec.HP then
					rec.HP.Size = UDim2.fromScale(a, 1)
					rec.HP.BackgroundColor3 = Theme.Current.Danger:Lerp(Theme.Current.Success, a)
				end
				if rec.Info then
					local dStr = if mr then string.format("%.0f", (pr.Position - mr.Position).Magnitude) else "0"
					rec.Info.Text = string.format("%s st | %d HP", dStr, math.floor(hp + 0.5))
				end
			end
		end
	end
end)

-- Heartbeat: ElytraMace, ElytraTarget, ElytraSwap, AutoMace, KillAura, TargetStrafe, AutoHeal, SpinBot, Fly
RunService.Heartbeat:Connect(function(dt: number)
	local _, myHum, myRoot = getCharParts(LocalPlayer)
	if not myHum or not myRoot or myHum.Health <= 0 then
		return
	end
	local now = os.clock()

	-- Track peak fall height for AutoMace
	if myHum.FloorMaterial == Enum.Material.Air then
		if myRoot.Position.Y > peakFallY then
			peakFallY = myRoot.Position.Y
		end
	else
		peakFallY = myRoot.Position.Y
	end

	-- Determine active target across ElytraMace -> ElytraTarget -> KillAura
	local locked: Player? = nil
	if ModulesById["ElytraMace"].Enabled then
		locked = pickBestTarget(
			getSetting("ElytraMace", "Range"),
			getSetting("ElytraMace", "Priority"),
			getSetting("ElytraMace", "TeamCheck")
		)
	elseif ModulesById["ElytraTarget"].Enabled then
		locked = pickBestTarget(
			getSetting("ElytraTarget", "Range"),
			getSetting("ElytraTarget", "Priority"),
			getSetting("ElytraTarget", "TeamCheck")
		)
	elseif ModulesById["KillAura"].Enabled then
		locked = pickBestTarget(
			getSetting("KillAura", "Range"),
			getSetting("KillAura", "Priority"),
			getSetting("KillAura", "TeamCheck")
		)
	elseif ModulesById["AutoMace"].Enabled then
		locked = pickBestTarget(getSetting("AutoMace", "Range"), "Closest", getSetting("AutoMace", "TeamCheck"))
	end
	activeTarget = locked

	-- 1. ELYTRA MACE COMBO (Climb -> Dive -> Swap Mace -> Smash -> Boost Climb)
	if ModulesById["ElytraMace"].Enabled then
		if not elytraVel or not elytraVel.Parent then
			startElytra()
		end
		if locked and elytraVel then
			local _, tHum, tRoot = getCharParts(locked)
			if tHum and tRoot and tHum.Health > 0 then
				local climbH = getSetting("ElytraMace", "ClimbHeight") :: number
				local diveSpd = getSetting("ElytraMace", "DiveSpeed") :: number
				local smashDist = getSetting("ElytraMace", "SmashDist") :: number
				local hoverGoal = tRoot.Position + Vector3.new(0, climbH, 0)
				local distToTarget = (tRoot.Position - myRoot.Position).Magnitude

				if elytraMacePhase == "Climb" then
					local toGoal = hoverGoal - myRoot.Position
					if toGoal.Magnitude < 6 or (myRoot.Position.Y >= tRoot.Position.Y + climbH - 3 and distToTarget < climbH + 10) then
						elytraMacePhase = "Dive"
						setArrayModule("Elytra Mace", true, "Dive")
					else
						elytraVel.VectorVelocity = toGoal.Unit * diveSpd
					end
				else
					-- Dive phase straight at target + slight prediction
					local leadPos = tRoot.Position + tRoot.AssemblyLinearVelocity * 0.12
					local toEnemy = leadPos - myRoot.Position
					if toEnemy.Magnitude > 0.1 then
						elytraVel.VectorVelocity = toEnemy.Unit * (diveSpd * 1.15)
					end
					if distToTarget <= smashDist and now - lastMaceSmash > 0.35 then
						lastMaceSmash = now
						local mace = findToolByKeywords(CONFIG.ToolKeywords.Mace) or getEquippedTool()
						if mace then
							equipTool(mace)
							mace:Activate()
						end
						spawnHitParticles(tRoot.Position, 22)
						-- Instant firework rebound back into Climb phase
						elytraMacePhase = "Climb"
						setArrayModule("Elytra Mace", true, "Climb")
						elytraVel.VectorVelocity = Vector3.new(0, diveSpd * 1.1, 0)
					end
				end
			end
		elseif elytraVel then
			elytraVel.VectorVelocity = Vector3.new(0, 2, 0)
		end

	-- 2. ELYTRA TARGET (Aerial pursuit + prediction)
	elseif ModulesById["ElytraTarget"].Enabled then
		if not elytraVel or not elytraVel.Parent then
			startElytra()
		end
		if locked and elytraVel then
			local _, tHum, tRoot = getCharParts(locked)
			if tHum and tRoot and tHum.Health > 0 then
				local spd = getSetting("ElytraTarget", "Speed") :: number
				local lead = getSetting("ElytraTarget", "Lead") :: number
				local keepDist = getSetting("ElytraTarget", "KeepDist") :: number
				local predicted = tRoot.Position + tRoot.AssemblyLinearVelocity * lead + Vector3.new(0, 3, 0)
				local diff = predicted - myRoot.Position
				if diff.Magnitude > keepDist + 0.5 then
					elytraVel.VectorVelocity = diff.Unit * spd
				else
					elytraVel.VectorVelocity = tRoot.AssemblyLinearVelocity
				end
			end
		elseif elytraVel then
			local cam = workspace.CurrentCamera
			local spd = getSetting("ElytraTarget", "Speed") :: number
			elytraVel.VectorVelocity = if cam then cam.CFrame.LookVector * (spd * 0.65) else Vector3.zero
		end

	-- 3. ELYTRA SWAP (Free camera-steered glide)
	elseif ModulesById["ElytraSwap"].Enabled then
		if not elytraVel or not elytraVel.Parent then
			startElytra()
		end
		if elytraVel then
			local cam = workspace.CurrentCamera
			local spd = getSetting("ElytraSwap", "GlideSpeed") :: number
			if cam then
				local look = cam.CFrame.LookVector
				-- Slight realistic glide descent unless pitching up
				elytraVel.VectorVelocity = look * spd + Vector3.new(0, -3.5, 0)
			end
		end
	end

	-- 4. AUTO MACE (Manual / WindCharge fall smash)
	if ModulesById["AutoMace"].Enabled and not nativeCombat and not ModulesById["ElytraMace"].Enabled then
		local fallDist = peakFallY - myRoot.Position.Y
		local minFall = getSetting("AutoMace", "MinFall") :: number
		if myHum.FloorMaterial == Enum.Material.Air and myRoot.AssemblyLinearVelocity.Y < -8 and fallDist >= minFall then
			local range = getSetting("AutoMace", "Range") :: number
			local teamCheck = getSetting("AutoMace", "TeamCheck") :: boolean
			local target = pickBestTarget(range, "Closest", teamCheck)
			if target and now - lastMaceSmash > 0.35 then
				local _, _, tr = getCharParts(target)
				if tr then
					lastMaceSmash = now
					local mace = findToolByKeywords(CONFIG.ToolKeywords.Mace)
					if mace then
						equipTool(mace)
						mace:Activate()
						spawnHitParticles(tr.Position, 20)
						if getSetting("AutoMace", "SwapBack") then
							task.delay(0.18, function()
								local sword = findToolByKeywords(CONFIG.ToolKeywords.Sword)
								if sword then
									equipTool(sword)
								end
							end)
						end
					end
				end
			end
		end
	end

	-- 5. KILL AURA (Tool-based auto swing)
	if ModulesById["KillAura"].Enabled and locked then
		local _, tHum, tRoot = getCharParts(locked)
		if tHum and tRoot and tHum.Health > 0 then
			local range = getSetting("KillAura", "Range") :: number
			if (tRoot.Position - myRoot.Position).Magnitude <= range then
				if getSetting("KillAura", "FaceTarget") and not ModulesById["SpinBot"].Enabled then
					local lookAt = Vector3.new(tRoot.Position.X, myRoot.Position.Y, tRoot.Position.Z)
					myRoot.CFrame = myRoot.CFrame:Lerp(CFrame.lookAt(myRoot.Position, lookAt), math.clamp(dt * 18, 0, 1))
				end
				local cps = math.max(1, getSetting("KillAura", "CPS") :: number)
				if now - lastAuraSwing >= (1 / cps) then
					lastAuraSwing = now
					local tool = getEquippedTool() or findToolByKeywords(CONFIG.ToolKeywords.Sword)
					if tool then
						equipTool(tool)
						tool:Activate()
						spawnHitParticles(tRoot.Position, 10)
					end
				end
			end
		end
	end

	-- 6. TARGET STRAFE
	if ModulesById["TargetStrafe"].Enabled and locked then
		local _, tHum, tRoot = getCharParts(locked)
		if tHum and tRoot and tHum.Health > 0 then
			local rad = getSetting("TargetStrafe", "Radius") :: number
			local spd = getSetting("TargetStrafe", "Speed") :: number
			strafeAngle += (spd / math.max(rad, 1)) * dt
			local desired = tRoot.Position + Vector3.new(math.cos(strafeAngle) * rad, 0, math.sin(strafeAngle) * rad)
			local d = Vector3.new(desired.X - myRoot.Position.X, 0, desired.Z - myRoot.Position.Z)
			if d.Magnitude > 0.2 then
				local v = d.Unit * spd
				myRoot.AssemblyLinearVelocity = Vector3.new(v.X, myRoot.AssemblyLinearVelocity.Y, v.Z)
			end
		end
	end

	-- 7. AUTO GAPPLE / HEAL
	if ModulesById["AutoHeal"].Enabled and now - lastHealUse > 1.2 then
		local hpPct = (myHum.Health / math.max(myHum.MaxHealth, 1)) * 100
		if hpPct <= (getSetting("AutoHeal", "Threshold") :: number) then
			local healTool = findToolByKeywords(CONFIG.ToolKeywords.Heal)
			if healTool then
				lastHealUse = now
				local prev = getEquippedTool()
				equipTool(healTool)
				healTool:Activate()
				notify("Auto Gapple", "Used " .. healTool.Name, true)
				if prev and prev ~= healTool then
					task.delay(0.45, function()
						equipTool(prev)
					end)
				end
			end
		end
	end

	-- 8. AUTO BHOP
	if ModulesById["Speed"].Enabled and getSetting("Speed", "AutoBhop") then
		if myHum.MoveDirection.Magnitude > 0.1 and myHum.FloorMaterial ~= Enum.Material.Air then
			myHum.Jump = true
		end
	end

	-- 9. SPINBOT
	if ModulesById["SpinBot"].Enabled then
		spinAngle = (spinAngle + (getSetting("SpinBot", "SpinSpeed") :: number) * dt) % (math.pi * 2)
		myRoot.CFrame = CFrame.new(myRoot.Position) * CFrame.Angles(0, spinAngle, 0)
	end

	-- 10. 3D FLY (PC + Mobile Joystick)
	if ModulesById["Fly"].Enabled then
		if not flyVel or not flyVel.Parent then
			startFly()
		end
		if flyVel then
			local spd = getSetting("Fly", "FlySpeed") :: number
			local cam = workspace.CurrentCamera
			local md = myHum.MoveDirection
			local vert = 0
			if UserInputService:IsKeyDown(Enum.KeyCode.Space) or myHum.Jump then
				vert += 1
			end
			if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) or UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) then
				vert -= 1
			end
			local vel = Vector3.zero
			if md.Magnitude > 0.05 then
				if cam then
					local look = cam.CFrame.LookVector
					local flat = Vector3.new(look.X, 0, look.Z)
					local dot = if flat.Magnitude > 0.01 then md.Unit:Dot(flat.Unit) else 0
					vel = (md.Unit + Vector3.new(0, look.Y * dot * 0.65, 0)).Unit * spd
				else
					vel = md.Unit * spd
				end
			end
			if vert ~= 0 then
				vel += Vector3.new(0, vert * spd * 0.8, 0)
			end
			flyVel.VectorVelocity = vel
		end
	end
end)

-- Responsive viewport resize
if workspace.CurrentCamera then
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
		updateHudScale()
		updateQuickBarScale()
		if isMenuOpen then
			mainScale.Scale = calcScale()
		end
	end)
end

renderCategory("Elytra")
notify("Nursultan FFA", "Loaded! RightShift / tap NS button.", true)
