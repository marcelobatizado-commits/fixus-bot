--[[
    FIXUS BOT v17
    made by fickus

    - Floating F (top-left, photo position)
    - Player multi-select + confirmation
    - Mode cycle: OFF / FIGHT / KILL
    - Auto-run to selected targets + return
    - Louder UI sounds
    - Purple neon effects
]]

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local SoundService = game:GetService("SoundService")
local Debris = game:GetService("Debris")
local RunService = game:GetService("RunService")

local LocalPlayer = Players.LocalPlayer
if not LocalPlayer then return end

local GUI_NAME = "FixusBotInterface"
local BASE_WIDTH = 420
local BASE_HEIGHT = 450
local MIN_SCALE = 0.98
local MAX_SCALE = 1.25
local SOUND_ID = "rbxassetid://129059161751944"
local SOUND_VOLUME = 0.28

local COLORS = {
    Background = Color3.fromRGB(16, 8, 26),
    Panel = Color3.fromRGB(20, 11, 32),
    Header = Color3.fromRGB(36, 19, 53),
    Purple = Color3.fromRGB(143, 43, 238),
    Neon = Color3.fromRGB(179, 61, 255),
    Bright = Color3.fromRGB(199, 89, 255),
    Deep = Color3.fromRGB(76, 25, 119),
    Text = Color3.fromRGB(247, 241, 253),
    Muted = Color3.fromRGB(166, 148, 184),
    Green = Color3.fromRGB(36, 190, 91),
    Red = Color3.fromRGB(222, 42, 69),
    Button = Color3.fromRGB(57, 42, 76),
    Row = Color3.fromRGB(34, 18, 50),
    Selected = Color3.fromRGB(75, 29, 111),
}

local Connections, ActiveTweens = {}, {}
local Destroyed, Running, PendingSelection, RosterClosing = false, false, false, false
local ParticleToken, ActiveGesture = 0, nil
local DraftSelection, ConfirmedSelection, PlayerRows = {}, {}, {}
local Mode, BotToken = 0, 0
local StartCFrame, CurrentTargetUserId = nil, nil
local ScreenGui, Main, Roster, Floating, ModeButton, ModeLabel

local function Connect(signal, callback)
    local c = signal:Connect(callback)
    table.insert(Connections, c)
    return c
end

local function RemoveTween(a)
    for i, cur in ipairs(ActiveTweens) do
        if cur == a then table.remove(ActiveTweens, i) break end
    end
end

local function PlayTween(object, duration, properties, style)
    if Destroyed or not object or not object.Parent then return nil end
    local anim = TweenService:Create(object, TweenInfo.new(duration, style or Enum.EasingStyle.Quint, Enum.EasingDirection.Out), properties)
    table.insert(ActiveTweens, anim)
    local completed
    completed = anim.Completed:Connect(function()
        if completed then completed:Disconnect() end
        RemoveTween(anim)
    end)
    anim:Play()
    return anim
end

local function PlaySound()
    if Destroyed or SOUND_ID == "" then return end
    local s = Instance.new("Sound")
    s.SoundId = SOUND_ID
    s.Volume = SOUND_VOLUME
    s.PlaybackSpeed = 1.05
    s.Parent = SoundService
    local ok = pcall(function() s:Play() end)
    if ok then Debris:AddItem(s, 3) else s:Destroy() end
end

local function Cleanup()
    if Destroyed then return end
    Destroyed = true
    Running = false
    PendingSelection = false
    ParticleToken += 1
    BotToken += 1
    ActiveGesture = nil
    for _, c in ipairs(Connections) do pcall(function() c:Disconnect() end) end
    table.clear(Connections)
    for _, a in ipairs(table.clone(ActiveTweens)) do pcall(function() a:Cancel() end) end
    table.clear(ActiveTweens)
    if ScreenGui and ScreenGui.Parent then ScreenGui:Destroy() end
end

local function GetViewport()
    local cam = workspace.CurrentCamera
    return cam and cam.ViewportSize or Vector2.new(800, 600)
end

local function GetGuiParent()
    local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui") or LocalPlayer:WaitForChild("PlayerGui", 5)
    if not pg then error("PlayerGui unavailable.") end
    return pg
end

local GuiParent = GetGuiParent()
local prev = GuiParent:FindFirstChild(GUI_NAME)
if prev then prev:Destroy() end

local function New(className, props, parent)
    local o = Instance.new(className)
    for k, v in pairs(props or {}) do o[k] = v end
    o.Parent = parent
    return o
end

local function Corner(o, r) return New("UICorner", {CornerRadius = UDim.new(0, r)}, o) end
local function Stroke(o, c, t, tr) return New("UIStroke", {Color = c, Thickness = t or 1, Transparency = tr or 0}, o) end
local function Gradient(o, a, b, rot) return New("UIGradient", {Color = ColorSequence.new(a, b), Rotation = rot or 90}, o) end

local function Label(parent, text, size, pos, font, color)
    return New("TextLabel", {
        BackgroundTransparency = 1, Size = size, Position = pos,
        Text = text, Font = font or Enum.Font.GothamMedium,
        TextColor3 = color or COLORS.Text, TextSize = 14,
        TextXAlignment = Enum.TextXAlignment.Center, TextYAlignment = Enum.TextYAlignment.Center,
        TextWrapped = false,
    }, parent)
end

ScreenGui = New("ScreenGui", {
    Name = GUI_NAME, ResetOnSpawn = false, IgnoreGuiInset = true,
    DisplayOrder = 999999, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, GuiParent)
Connect(ScreenGui.Destroying, function() if not Destroyed then Cleanup() end end)

-- Loading
local Loading = New("Frame", {Size = UDim2.fromScale(1,1), BackgroundColor3 = COLORS.Background, BorderSizePixel = 0, ZIndex = 100}, ScreenGui)
Gradient(Loading, Color3.fromRGB(40,15,64), COLORS.Background, 35)
local LoadingTitle = Label(Loading, "FIXUS", UDim2.fromOffset(320,70), UDim2.new(0.5,-160,0.39,-35), Enum.Font.GothamBlack, COLORS.Text)
LoadingTitle.TextSize = 49
LoadingTitle.ZIndex = 101
local LoadingBy = Label(Loading, "made by fickus", UDim2.fromOffset(260,32), UDim2.new(0.5,-130,0.48,-16), Enum.Font.GothamBold, COLORS.Bright)
LoadingBy.TextSize = 18
LoadingBy.ZIndex = 101
local LoadTrack = New("Frame", {Size = UDim2.fromOffset(300,12), AnchorPoint = Vector2.new(0.5,0.5), Position = UDim2.new(0.5,0,0.62,0), BackgroundColor3 = Color3.fromRGB(55,35,72), BorderSizePixel = 0, ZIndex = 101}, Loading)
Corner(LoadTrack, 20)
Stroke(LoadTrack, COLORS.Deep, 1, 0.1)
local LoadFill = New("Frame", {Size = UDim2.new(0,0,1,0), BackgroundColor3 = COLORS.Purple, BorderSizePixel = 0, ZIndex = 102}, LoadTrack)
Corner(LoadFill, 20)
Gradient(LoadFill, COLORS.Deep, COLORS.Bright, 0)
for i = 1, 24 do
    local x, y = math.random(5,95)/100, math.random(10,95)/100
    local p = New("Frame", {Size = UDim2.fromOffset(math.random(3,7), math.random(3,7)), Position = UDim2.fromScale(x,y), BackgroundColor3 = COLORS.Bright, BorderSizePixel = 0, ZIndex = 101}, Loading)
    Corner(p, 10)
    PlayTween(p, 3, {Position = UDim2.fromScale(x, math.max(0,y-0.12)), BackgroundTransparency = 1}, Enum.EasingStyle.Sine)
    Debris:AddItem(p, 3.2)
end
local loadAnim = PlayTween(LoadFill, 3, {Size = UDim2.fromScale(1,1)}, Enum.EasingStyle.Linear)
if loadAnim then loadAnim.Completed:Wait() else task.wait(3) end
if Destroyed or not ScreenGui.Parent then return end
PlayTween(LoadingTitle, 0.35, {TextTransparency = 1, Position = UDim2.new(0.5,-160,0.35,-35)}, Enum.EasingStyle.Quint)
PlayTween(LoadingBy, 0.35, {TextTransparency = 1}, Enum.EasingStyle.Quint)
PlayTween(LoadTrack, 0.3, {BackgroundTransparency = 1}, Enum.EasingStyle.Quint)
PlayTween(LoadFill, 0.3, {BackgroundTransparency = 1}, Enum.EasingStyle.Quint)
local exitT = PlayTween(Loading, 0.45, {BackgroundTransparency = 1}, Enum.EasingStyle.Quint)
if exitT then exitT.Completed:Wait() else task.wait(0.45) end
if Destroyed or not ScreenGui.Parent then return end
Loading:Destroy()

local function MaximumScale()
    local s = GetViewport()
    return math.max(0.35, math.min(MAX_SCALE, s.X*0.92/BASE_WIDTH, s.Y*0.84/BASE_HEIGHT))
end
local function MinimumEffectiveScale() return math.min(MIN_SCALE, MaximumScale()) end
local function ClampScale(v) return math.clamp(v, MinimumEffectiveScale(), MaximumScale()) end
local currentScale = ClampScale(1.05)

Main = New("Frame", {
    Name = "FixusMain", AnchorPoint = Vector2.new(0.5,0.5), Position = UDim2.fromScale(0.5,0.5),
    Size = UDim2.fromOffset(BASE_WIDTH, BASE_HEIGHT), BackgroundColor3 = COLORS.Panel,
    BorderSizePixel = 0, ClipsDescendants = false, ZIndex = 10,
}, ScreenGui)
Corner(Main, 23)
Stroke(Main, COLORS.Neon, 1.8, 0)
Gradient(Main, Color3.fromRGB(28,15,43), Color3.fromRGB(13,7,21), 90)
local MainScale = New("UIScale", {Scale = currentScale}, Main)

local Header = New("Frame", {Name = "MainHeader", Size = UDim2.new(1,0,0,61), BackgroundColor3 = COLORS.Header, BorderSizePixel = 0, Active = true, ZIndex = 11}, Main)
Corner(Header, 21)
local MainTitle = Label(Header, "FIXUS BOT", UDim2.new(1,-115,1,0), UDim2.fromOffset(19,0), Enum.Font.GothamBold, COLORS.Text)
MainTitle.TextSize = 23
MainTitle.TextXAlignment = Enum.TextXAlignment.Left
MainTitle.ZIndex = 12

local function HeaderButton(name, text, offset, bg)
    local b = New("TextButton", {
        Name = name, Size = UDim2.fromOffset(29,29), Position = UDim2.new(1, offset, 0, 16),
        BackgroundColor3 = bg, BorderSizePixel = 0, Text = text, TextColor3 = COLORS.Text,
        TextSize = 19, Font = Enum.Font.GothamBold, AutoButtonColor = false, ZIndex = 14,
    }, Header)
    Corner(b, 9)
    return b
end
local MinimizeButton = HeaderButton("Minimize", "−", -74, COLORS.Button)
local CloseButton = HeaderButton("Close", "×", -38, COLORS.Red)

local Status = Label(Main, "Inactive", UDim2.new(1,-40,0,32), UDim2.fromOffset(20,77), Enum.Font.GothamMedium, COLORS.Muted)
Status.TextSize = 18
Status.TextXAlignment = Enum.TextXAlignment.Left
Status.ZIndex = 15

local SliderGlow = New("Frame", {Size = UDim2.new(1,-38,0,70), Position = UDim2.fromOffset(19,137), BackgroundColor3 = COLORS.Neon, BackgroundTransparency = 0.85, BorderSizePixel = 0, ZIndex = 11}, Main)
Corner(SliderGlow, 19)
local Track = New("Frame", {Name = "StartStopTrack", Size = UDim2.new(1,-42,0,62), Position = UDim2.fromOffset(21,141), BackgroundColor3 = COLORS.Green, BorderSizePixel = 0, ClipsDescendants = true, ZIndex = 12}, Main)
Corner(Track, 16)
Stroke(Track, COLORS.Neon, 1.6, 0)
local ParticleLayer = New("Frame", {Size = UDim2.fromScale(1,1), BackgroundTransparency = 1, ClipsDescendants = true, ZIndex = 13}, Track)
local SlideText = Label(Track, "SLIDE TO START", UDim2.new(1,-65,1,0), UDim2.fromOffset(33,0), Enum.Font.GothamBold, Color3.new(1,1,1))
SlideText.TextScaled = true
SlideText.ZIndex = 16
New("UITextSizeConstraint", {MinTextSize = 10, MaxTextSize = 16}, SlideText)
local Knob = New("TextButton", {
    Name = "SliderHandle", AnchorPoint = Vector2.new(0,0.5), Position = UDim2.new(0,5,0.5,0),
    Size = UDim2.fromOffset(52,52), BackgroundColor3 = Color3.fromRGB(247,235,255), BorderSizePixel = 0,
    Text = "›", TextColor3 = COLORS.Deep, TextSize = 36, Font = Enum.Font.GothamBold, AutoButtonColor = false, ZIndex = 18,
}, Track)
Corner(Knob, 14)
Stroke(Knob, COLORS.Bright, 1.5, 0)

local Instruction = Label(Main, "Slide to start  •  Select targets  •  Choose mode", UDim2.new(1,-40,0,24), UDim2.fromOffset(20,218), Enum.Font.GothamMedium, COLORS.Muted)
Instruction.TextSize = 12
Instruction.ZIndex = 15

-- MODE BUTTON
ModeButton = New("TextButton", {
    Name = "ModeButton", Size = UDim2.new(1,-42,0,44), Position = UDim2.fromOffset(21,265),
    BackgroundColor3 = COLORS.Deep, BorderSizePixel = 0, Text = "", AutoButtonColor = false, ZIndex = 16,
}, Main)
Corner(ModeButton, 12)
Stroke(ModeButton, COLORS.Neon, 1.4, 0.2)
ModeLabel = Label(ModeButton, "MODE: OFF", UDim2.fromScale(1,1), UDim2.fromOffset(0,0), Enum.Font.GothamBold, COLORS.Muted)
ModeLabel.TextSize = 15
ModeLabel.ZIndex = 17
local ModeParticleLayer = New("Frame", {Size = UDim2.fromScale(1,1), BackgroundTransparency = 1, ClipsDescendants = true, ZIndex = 16}, ModeButton)

local function EmitModeParticles(c1, c2)
    if Destroyed or not ModeButton.Parent then return end
    for i = 1, 8 do
        local x, y = math.random(12,340), math.random(6,36)
        local d = New("Frame", {Size = UDim2.fromOffset(4,4), Position = UDim2.fromOffset(x,y), BackgroundColor3 = (i%2==0) and c1 or c2, BorderSizePixel = 0, ZIndex = 18}, ModeParticleLayer)
        Corner(d, 8)
        PlayTween(d, 0.55, {Position = UDim2.fromOffset(x+math.random(-16,16), y-math.random(12,26)), BackgroundTransparency = 1, Size = UDim2.fromOffset(1,1)}, Enum.EasingStyle.Sine)
        Debris:AddItem(d, 0.65)
    end
end

local function UpdateModeVisual()
    if Mode == 0 then
        ModeLabel.Text = "MODE: OFF"
        ModeLabel.TextColor3 = COLORS.Muted
        PlayTween(ModeButton, 0.2, {BackgroundColor3 = COLORS.Deep})
    elseif Mode == 1 then
        ModeLabel.Text = "MODE: FIGHT"
        ModeLabel.TextColor3 = COLORS.Bright
        PlayTween(ModeButton, 0.2, {BackgroundColor3 = Color3.fromRGB(95,35,150)})
        EmitModeParticles(COLORS.Neon, COLORS.Red)
    else
        ModeLabel.Text = "MODE: KILL"
        ModeLabel.TextColor3 = Color3.fromRGB(255,130,150)
        PlayTween(ModeButton, 0.2, {BackgroundColor3 = Color3.fromRGB(140,28,55)})
        EmitModeParticles(COLORS.Red, COLORS.Neon)
    end
    PlaySound()
end

ModeButton.Activated:Connect(function()
    if Destroyed then return end
    Mode = (Mode + 1) % 3
    UpdateModeVisual()
end)

local Signature = Label(Main, "made by fickus", UDim2.new(1,-40,0,28), UDim2.fromOffset(20,360), Enum.Font.GothamBold, COLORS.Bright)
Signature.TextSize = 18
Signature.ZIndex = 15

local ResizeHandle = New("TextButton", {Name = "ResizeHandle", AnchorPoint = Vector2.new(1,1), Position = UDim2.new(1,-5,1,-5), Size = UDim2.fromOffset(30,30), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 20}, Main)
local Grip = New("Frame", {AnchorPoint = Vector2.new(0.5,0.5), Position = UDim2.fromScale(0.5,0.5), Size = UDim2.fromOffset(23,4), Rotation = -45, BackgroundColor3 = COLORS.Bright, BorderSizePixel = 0, ZIndex = 21}, ResizeHandle)
Corner(Grip, 5)
Stroke(Grip, COLORS.Deep, 1, 0)

-- Floating F - position from your photo (top-left)
Floating = New("TextButton", {
    Name = "FixusFloatingF", AnchorPoint = Vector2.new(0.5,0.5), Position = UDim2.fromScale(0.055, 0.065),
    Size = UDim2.fromOffset(65,65), BackgroundColor3 = COLORS.Background, BorderSizePixel = 0,
    Text = "F", TextColor3 = COLORS.Bright, TextSize = 34, Font = Enum.Font.GothamBlack,
    AutoButtonColor = false, Visible = false, ZIndex = 50,
}, ScreenGui)
Corner(Floating, 17)
Stroke(Floating, COLORS.Bright, 2, 0)
Gradient(Floating, Color3.fromRGB(43,17,66), COLORS.Background, 45)

-- Roster
Roster = New("Frame", {
    Name = "PlayerSelection", AnchorPoint = Vector2.new(0.5,0.5), Position = UDim2.fromScale(0.73,0.5),
    Size = UDim2.fromOffset(330,410), BackgroundColor3 = COLORS.Panel, BorderSizePixel = 0,
    Active = true, Visible = false, ZIndex = 40,
}, ScreenGui)
Corner(Roster, 21)
Stroke(Roster, COLORS.Neon, 1.8, 0)
Gradient(Roster, Color3.fromRGB(30,15,47), COLORS.Background, 90)
local RosterScale = New("UIScale", {Scale = 1}, Roster)
local RosterHeader = New("Frame", {Name = "RosterHeader", Size = UDim2.new(1,0,0,51), BackgroundColor3 = COLORS.Header, BorderSizePixel = 0, Active = true, ZIndex = 41}, Roster)
Corner(RosterHeader, 19)
local RosterTitle = Label(RosterHeader, "PLAYER LIST", UDim2.new(1,-64,1,0), UDim2.fromOffset(15,0), Enum.Font.GothamBold, COLORS.Text)
RosterTitle.TextSize = 18
RosterTitle.TextXAlignment = Enum.TextXAlignment.Left
RosterTitle.ZIndex = 42
local RosterClose = New("TextButton", {Name = "RosterClose", Size = UDim2.fromOffset(29,29), Position = UDim2.new(1,-38,0,11), BackgroundColor3 = COLORS.Red, BorderSizePixel = 0, Text = "×", TextColor3 = COLORS.Text, TextSize = 19, Font = Enum.Font.GothamBold, AutoButtonColor = false, ZIndex = 43}, RosterHeader)
Corner(RosterClose, 9)
local RosterSubtitle = Label(Roster, "SELECT PLAYERS  •  MULTI-SELECT", UDim2.new(1,-24,0,22), UDim2.fromOffset(12,58), Enum.Font.GothamBold, COLORS.Bright)
RosterSubtitle.TextSize = 10
local PlayerCount = Label(Roster, "0 PLAYERS ONLINE", UDim2.new(1,-24,0,20), UDim2.fromOffset(12,82), Enum.Font.GothamMedium, COLORS.Muted)
PlayerCount.TextSize = 11
local Scroll = New("ScrollingFrame", {Name = "PlayerScroll", Size = UDim2.new(1,-22,1,-173), Position = UDim2.fromOffset(11,109), BackgroundColor3 = Color3.fromRGB(13,7,23), BackgroundTransparency = 0.1, BorderSizePixel = 0, ScrollBarThickness = 4, ScrollBarImageColor3 = COLORS.Neon, CanvasSize = UDim2.new(0,0,0,0), AutomaticCanvasSize = Enum.AutomaticSize.Y, ZIndex = 42}, Roster)
Corner(Scroll, 12)
Stroke(Scroll, COLORS.Deep, 1, 0.35)
local ListLayout = New("UIListLayout", {Padding = UDim.new(0,6), SortOrder = Enum.SortOrder.LayoutOrder}, Scroll)
New("UIPadding", {PaddingTop = UDim.new(0,7), PaddingBottom = UDim.new(0,7), PaddingLeft = UDim.new(0,7), PaddingRight = UDim.new(0,7)}, Scroll)
local Footer = New("Frame", {BackgroundTransparency = 1, Size = UDim2.new(1,-20,0,43), Position = UDim2.new(0,10,1,-52), ZIndex = 45}, Roster)
local CancelButton = New("TextButton", {Name = "CancelButton", Size = UDim2.new(1,0,1,0), BackgroundColor3 = COLORS.Red, BorderSizePixel = 0, Text = "CANCEL", TextColor3 = COLORS.Text, TextSize = 13, Font = Enum.Font.GothamBold, AutoButtonColor = false, ZIndex = 46}, Footer)
Corner(CancelButton, 11)
local ConfirmButton = New("TextButton", {Name = "ConfirmButton", Size = UDim2.new(0.48,0,1,0), Position = UDim2.new(0.52,0,0,0), BackgroundColor3 = COLORS.Purple, BorderSizePixel = 0, Text = "CONFIRM", TextColor3 = COLORS.Text, TextSize = 13, Font = Enum.Font.GothamBold, AutoButtonColor = false, Visible = false, ZIndex = 46}, Footer)
Corner(ConfirmButton, 11)
Stroke(ConfirmButton, COLORS.Neon, 1, 0.2)

local function CountSelection(sel)
    local n = 0
    for _ in pairs(sel) do n += 1 end
    return n
end

local function UpdateFooter()
    local n = CountSelection(DraftSelection)
    if n > 0 then
        CancelButton.Size = UDim2.new(0.48,0,1,0)
        ConfirmButton.Visible = true
        ConfirmButton.Text = "CONFIRM (" .. n .. ")"
    else
        CancelButton.Size = UDim2.new(1,0,1,0)
        ConfirmButton.Visible = false
    end
end

local function ClearRows()
    for _, ch in ipairs(Scroll:GetChildren()) do
        if ch:IsA("GuiObject") and ch ~= ListLayout and not ch:IsA("UIPadding") then ch:Destroy() end
    end
end

local function CreatePlayerRow(target)
    local id = target.UserId
    local row = New("TextButton", {
        Name = "Player_"..id, Size = UDim2.new(1,-2,0,46),
        BackgroundColor3 = DraftSelection[id] and COLORS.Selected or COLORS.Row,
        BorderSizePixel = 0, Text = "", AutoButtonColor = false, ClipsDescendants = true, ZIndex = 44,
    }, Scroll)
    Corner(row, 11)
    local rowStroke = Stroke(row, DraftSelection[id] and COLORS.Neon or COLORS.Deep, 1, DraftSelection[id] and 0 or 0.65)
    local name = Label(row, target.DisplayName, UDim2.new(1,-70,0,21), UDim2.fromOffset(11,3), Enum.Font.GothamBold, COLORS.Text)
    name.TextSize = 12
    name.TextXAlignment = Enum.TextXAlignment.Left
    name.TextTruncate = Enum.TextTruncate.AtEnd
    name.ZIndex = 45
    local username = Label(row, "@"..target.Name, UDim2.new(1,-70,0,16), UDim2.fromOffset(11,24), Enum.Font.GothamMedium, COLORS.Muted)
    username.TextSize = 9
    username.TextXAlignment = Enum.TextXAlignment.Left
    username.TextTruncate = Enum.TextTruncate.AtEnd
    username.ZIndex = 45
    local check = Label(row, DraftSelection[id] and "✓" or "+", UDim2.fromOffset(32,32), UDim2.new(1,-39,0.5,-16), Enum.Font.GothamBold, DraftSelection[id] and COLORS.Bright or COLORS.Muted)
    check.Name = "Check"
    check.TextSize = 22
    check.ZIndex = 46
    PlayerRows[id] = row
    row.Activated:Connect(function()
        if Destroyed or not target.Parent then return end
        if DraftSelection[id] then
            DraftSelection[id] = nil
            row.BackgroundColor3 = COLORS.Row
            check.Text = "+"
            check.TextColor3 = COLORS.Muted
            rowStroke.Color = COLORS.Deep
            rowStroke.Transparency = 0.65
        else
            DraftSelection[id] = true
            row.BackgroundColor3 = COLORS.Selected
            check.Text = "✓"
            check.TextColor3 = COLORS.Bright
            rowStroke.Color = COLORS.Neon
            rowStroke.Transparency = 0
        end
        PlaySound()
        UpdateFooter()
    end)
end

local function RefreshPlayers()
    if Destroyed or not Scroll.Parent then return end
    ClearRows()
    table.clear(PlayerRows)
    local list = Players:GetPlayers()
    table.sort(list, function(a,b) return string.lower(a.Name) < string.lower(b.Name) end)
    for i, t in ipairs(list) do
        CreatePlayerRow(t)
        if PlayerRows[t.UserId] then PlayerRows[t.UserId].LayoutOrder = i end
    end
    PlayerCount.Text = #list .. " PLAYERS ONLINE"
    UpdateFooter()
end

local function ClampFrame(frame)
    if not frame or not frame.Parent then return end
    local screen = GetViewport()
    local size = frame.AbsoluteSize
    local pos = frame.Position
    local cx = screen.X * pos.X.Scale + pos.X.Offset
    local cy = screen.Y * pos.Y.Scale + pos.Y.Offset
    local hw = math.min(size.X/2, screen.X/2)
    local hh = math.min(size.Y/2, screen.Y/2)
    cx = math.clamp(cx, hw, screen.X - hw)
    cy = math.clamp(cy, hh, screen.Y - hh)
    frame.Position = UDim2.new(pos.X.Scale, cx - screen.X * pos.X.Scale, pos.Y.Scale, cy - screen.Y * pos.Y.Scale)
end

local function SetRosterScale()
    local s = GetViewport()
    RosterScale.Scale = math.max(0.55, math.min(1, s.X*0.92/330, s.Y*0.82/410))
end

local function OpenRoster()
    if Destroyed or RosterClosing then return end
    Roster.Position = UDim2.fromScale(0.73, 0.5)
    SetRosterScale()
    local ts = RosterScale.Scale
    RosterScale.Scale = ts * 0.88
    Roster.Visible = true
    PlaySound()
    PlayTween(RosterScale, 0.22, {Scale = ts}, Enum.EasingStyle.Back)
    RefreshPlayers()
    ClampFrame(Roster)
end

local function CloseRoster(cb)
    if not Roster.Visible then if cb then cb() end return end
    if RosterClosing then return end
    RosterClosing = true
    PlaySound()
    local a = PlayTween(RosterScale, 0.18, {Scale = RosterScale.Scale * 0.86}, Enum.EasingStyle.Quad)
    if a then
        a.Completed:Once(function()
            if Destroyed then return end
            if RosterClosing then Roster.Visible = false RosterClosing = false end
            if cb then cb() end
        end)
    else
        Roster.Visible = false
        RosterClosing = false
        if cb then cb() end
    end
end

local function SpawnSliderParticle()
    if Destroyed or not Running then return end
    local scale = math.max(MainScale.Scale, 0.01)
    local w = ParticleLayer.AbsoluteSize.X / scale
    local h = ParticleLayer.AbsoluteSize.Y / scale
    if w < 15 or h < 15 then return end
    local x = math.random(7, math.max(8, math.floor(w-7)))
    local sz = math.random(3,6)
    local d = New("Frame", {Size = UDim2.fromOffset(sz,sz), Position = UDim2.fromOffset(x, h+5), BackgroundColor3 = math.random(1,2)==1 and COLORS.Neon or COLORS.Bright, BackgroundTransparency = 0.05, BorderSizePixel = 0, ZIndex = 14}, ParticleLayer)
    Corner(d, 10)
    local dur = math.random(65,105)/100
    PlayTween(d, dur, {Position = UDim2.fromOffset(x+math.random(-10,10), -math.random(6,13)), BackgroundTransparency = 1, Size = UDim2.fromOffset(1,1)}, Enum.EasingStyle.Sine)
    Debris:AddItem(d, dur+0.1)
end

local function StartParticleStream()
    ParticleToken += 1
    local token = ParticleToken
    task.spawn(function()
        while not Destroyed and Running and ParticleToken == token and Track.Parent do
            SpawnSliderParticle()
            task.wait(0.075)
        end
    end)
end
local function StopParticleStream() ParticleToken += 1 end

local function SliderBounds()
    local scale = math.max(MainScale.Scale, 0.01)
    local left = 5
    local tw = Track.AbsoluteSize.X / scale
    local kw = Knob.AbsoluteSize.X / scale
    return left, math.max(left, tw - kw - 5), scale
end

local function SetKnob(ratio, animate)
    local left, right = SliderBounds()
    local x = left + (right-left) * math.clamp(ratio, 0, 1)
    local target = UDim2.new(0, x, 0.5, 0)
    if animate then PlayTween(Knob, 0.2, {Position = target}) else Knob.Position = target end
end

local function UpdateSliderText()
    if Running then
        SlideText.Text = "SLIDE TO STOP"
        SlideText.Position = UDim2.fromOffset(5,0)
        SlideText.Size = UDim2.new(1,-60,1,0)
    elseif PendingSelection then
        SlideText.Text = "CHOOSE PLAYERS"
        SlideText.Position = UDim2.fromOffset(5,0)
        SlideText.Size = UDim2.new(1,-60,1,0)
    else
        SlideText.Text = "SLIDE TO START"
        SlideText.Position = UDim2.fromOffset(32,0)
        SlideText.Size = UDim2.new(1,-65,1,0)
    end
end

local function ResetSlider()
    Running = false
    PendingSelection = false
    StopParticleStream()
    BotToken += 1
    Status.Text = "Inactive"
    Status.TextColor3 = COLORS.Muted
    Knob.Text = "›"
    UpdateSliderText()
    PlayTween(Track, 0.2, {BackgroundColor3 = COLORS.Green})
    PlayTween(Knob, 0.2, {BackgroundColor3 = Color3.fromRGB(247,235,255)})
    SetKnob(0, true)
    PlaySound()
end

local function GetChar()
    local c = LocalPlayer.Character
    if not c then return nil, nil, nil end
    return c, c:FindFirstChildOfClass("Humanoid"), c:FindFirstChild("HumanoidRootPart")
end

local function RunTo(hum, root, pos, timeout)
    if not hum or not root then return false end
    pcall(function() hum.WalkSpeed = 22 hum:MoveTo(pos) end)
    local t0 = os.clock()
    while os.clock() - t0 < (timeout or 12) do
        if Destroyed or not Running then return false end
        if not root.Parent then return false end
        if (root.Position - pos).Magnitude < 4.5 then return true end
        task.wait(0.1)
    end
    return false
end

local function StartBotLoop()
    BotToken += 1
    local token = BotToken
    task.spawn(function()
        local _, hum, root = GetChar()
        if not hum or not root then return end
        StartCFrame = root.CFrame
        local queue = {}
        for uid in pairs(ConfirmedSelection) do table.insert(queue, uid) end
        table.sort(queue)
        if #queue == 0 then return end
        for _, uid in ipairs(queue) do
            if Destroyed or not Running or BotToken ~= token or Mode == 0 then break end
            local plr = Players:GetPlayerByUserId(uid)
            if plr and plr.Character then
                local tr = plr.Character:FindFirstChild("HumanoidRootPart")
                if tr then
                    CurrentTargetUserId = uid
                    Status.Text = "Running to " .. (plr.DisplayName or plr.Name)
                    Status.TextColor3 = COLORS.Bright
                    RunTo(hum, root, tr.Position, 14)
                    task.wait(0.3)
                end
            end
        end
        if not Destroyed and Running and BotToken == token and StartCFrame then
            Status.Text = "Returning..."
            local _, h2, r2 = GetChar()
            if h2 and r2 then RunTo(h2, r2, StartCFrame.Position, 12) end
        end
        if BotToken == token then
            CurrentTargetUserId = nil
            if Running then Status.Text = "Active" Status.TextColor3 = COLORS.Bright end
        end
    end)
end

local function SetRunning(value)
    Running = value
    Status.Text = Running and "Active" or "Inactive"
    Status.TextColor3 = Running and COLORS.Bright or COLORS.Muted
    Knob.Text = Running and "‹" or "›"
    UpdateSliderText()
    PlayTween(Track, 0.22, {BackgroundColor3 = Running and COLORS.Red or COLORS.Green})
    PlayTween(Knob, 0.18, {BackgroundColor3 = Running and Color3.fromRGB(255,231,237) or Color3.fromRGB(247,235,255)})
    SetKnob(Running and 1 or 0, true)
    PlaySound()
    if Running then
        StartParticleStream()
        if Mode ~= 0 and next(ConfirmedSelection) then StartBotLoop() end
    else
        StopParticleStream()
        BotToken += 1
        CurrentTargetUserId = nil
    end
end

local function CancelPendingStart()
    if Destroyed then return end
    table.clear(DraftSelection)
    table.clear(ConfirmedSelection)
    CloseRoster(function() if not Destroyed then ResetSlider() end end)
end

local function ConfirmPlayers()
    if Destroyed or not PendingSelection then return end
    if CountSelection(DraftSelection) < 1 then
        Status.Text = "Select at least one player"
        Status.TextColor3 = COLORS.Red
        return
    end
    table.clear(ConfirmedSelection)
    for uid in pairs(DraftSelection) do ConfirmedSelection[uid] = true end
    PendingSelection = false
    local n = CountSelection(ConfirmedSelection)
    CloseRoster(function()
        if Destroyed then return end
        SetRunning(true)
        Instruction.Text = n .. " PLAYERS SELECTED"
    end)
end

CancelButton.Activated:Connect(function() if not Destroyed then CancelPendingStart() end end)
RosterClose.Activated:Connect(function() if not Destroyed then CancelPendingStart() end end)
ConfirmButton.Activated:Connect(ConfirmPlayers)

Connect(Players.PlayerAdded, function() if Roster.Visible then RefreshPlayers() end end)
Connect(Players.PlayerRemoving, function(t)
    DraftSelection[t.UserId] = nil
    ConfirmedSelection[t.UserId] = nil
    if Roster.Visible then RefreshPlayers() end
    if Running and CountSelection(ConfirmedSelection) == 0 then
        table.clear(DraftSelection)
        ResetSlider()
    end
end)

local function BeginSelection()
    if Destroyed or PendingSelection or Running then return end
    PendingSelection = true
    table.clear(DraftSelection)
    Status.Text = "Select at least one player"
    Status.TextColor3 = COLORS.Bright
    UpdateSliderText()
    PlayTween(Track, 0.18, {BackgroundColor3 = COLORS.Green})
    SetKnob(1, true)
    OpenRoster()
end

local function UpdateSliderGesture(g, pos)
    local left, right, scale = SliderBounds()
    local grab = g.Extra.Grab or 0
    local px = pos.X - Track.AbsolutePosition.X - grab
    local x = math.clamp(px/scale, left, right)
    Knob.Position = UDim2.new(0, x, 0.5, 0)
    g.Extra.Ratio = (x - left) / math.max(1, right - left)
end

local function DragFrame(frame, g, pos)
    local delta = pos - g.StartPointer
    local orig = g.StartPosition
    local screen = GetViewport()
    local size = frame.AbsoluteSize
    local cx = screen.X * orig.X.Scale + orig.X.Offset + delta.X
    local cy = screen.Y * orig.Y.Scale + orig.Y.Offset + delta.Y
    local hw = math.min(size.X/2, screen.X/2)
    local hh = math.min(size.Y/2, screen.Y/2)
    cx = math.clamp(cx, hw, screen.X - hw)
    cy = math.clamp(cy, hh, screen.Y - hh)
    frame.Position = UDim2.new(orig.X.Scale, cx - screen.X * orig.X.Scale, orig.Y.Scale, cy - screen.Y * orig.Y.Scale)
end

local function ResizeMain(g, pos)
    local delta = pos - g.StartPointer
    local change = math.max(delta.X/BASE_WIDTH, delta.Y/BASE_HEIGHT)
    currentScale = ClampScale(g.Extra.StartScale + change)
    MainScale.Scale = currentScale
    SetKnob(Running and 1 or 0, false)
end

local DRAG_THRESHOLD = 8
local function IsPointerStart(input)
    return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
end
local function Inside(obj, pt)
    local p, s = obj.AbsolutePosition, obj.AbsoluteSize
    return pt.X >= p.X and pt.X <= p.X+s.X and pt.Y >= p.Y and pt.Y <= p.Y+s.Y
end
local function BeginGesture(kind, input, frame, extra)
    if Destroyed or ActiveGesture or not IsPointerStart(input) then return false end
    ActiveGesture = {Kind = kind, Input = input, InputType = input.UserInputType, StartPointer = input.Position, StartPosition = frame.Position, Moved = false, Extra = extra or {}}
    return true
end

Connect(Header.InputBegan, function(input)
    if not IsPointerStart(input) then return end
    if Inside(MinimizeButton, input.Position) or Inside(CloseButton, input.Position) then return end
    BeginGesture("Main", input, Main)
end)
Connect(RosterHeader.InputBegan, function(input)
    if not IsPointerStart(input) then return end
    if Inside(RosterClose, input.Position) then return end
    BeginGesture("Roster", input, Roster)
end)
Connect(Floating.InputBegan, function(input)
    if not IsPointerStart(input) then return end
    BeginGesture("Floating", input, Floating)
end)
Connect(Knob.InputBegan, function(input)
    if not IsPointerStart(input) then return end
    BeginGesture("Slider", input, Track, {Grab = input.Position.X - Knob.AbsolutePosition.X, Ratio = Running and 1 or 0})
end)
Connect(ResizeHandle.InputBegan, function(input)
    if not IsPointerStart(input) then return end
    BeginGesture("Resize", input, Main, {StartScale = currentScale})
end)

local function ProcessMovement(input)
    local g = ActiveGesture
    if not g then return end
    local pos = input.Position
    if (pos - g.StartPointer).Magnitude >= DRAG_THRESHOLD then g.Moved = true end
    if g.Kind == "Main" then DragFrame(Main, g, pos)
    elseif g.Kind == "Roster" then DragFrame(Roster, g, pos)
    elseif g.Kind == "Floating" then if g.Moved then DragFrame(Floating, g, pos) end
    elseif g.Kind == "Slider" then UpdateSliderGesture(g, pos)
    elseif g.Kind == "Resize" then ResizeMain(g, pos) end
end

Connect(UserInputService.InputChanged, function(input)
    if ActiveGesture and ActiveGesture.InputType == Enum.UserInputType.MouseButton1 and input.UserInputType == Enum.UserInputType.MouseMovement then ProcessMovement(input) end
end)
Connect(UserInputService.TouchMoved, function(input)
    if ActiveGesture and ActiveGesture.InputType == Enum.UserInputType.Touch and ActiveGesture.Input == input then ProcessMovement(input) end
end)

local function RestoreFromFloating()
    if Destroyed or not Floating.Visible then return end
    Main.Visible = true
    Floating.Visible = false
    PlaySound()
end

local function EndGesture(input)
    local g = ActiveGesture
    if not g then return end
    local ok = (g.InputType == Enum.UserInputType.Touch and g.Input == input) or (g.InputType == Enum.UserInputType.MouseButton1 and input.UserInputType == Enum.UserInputType.MouseButton1)
    if not ok then return end
    ActiveGesture = nil
    if g.Kind == "Slider" then
        local ratio = g.Extra.Ratio or 0
        if not Running and not PendingSelection and ratio >= 0.84 then BeginSelection()
        elseif Running and ratio <= 0.16 then
            table.clear(DraftSelection)
            table.clear(ConfirmedSelection)
            ResetSlider()
        else SetKnob((PendingSelection or Running) and 1 or 0, true) end
    elseif g.Kind == "Floating" and not g.Moved then
        RestoreFromFloating()
    end
end

Connect(UserInputService.InputEnded, function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 then EndGesture(input) end
end)
Connect(UserInputService.TouchEnded, function(input)
    if input.UserInputType == Enum.UserInputType.Touch then EndGesture(input) end
end)

Connect(MinimizeButton.Activated, function()
    if Destroyed then return end
    Main.Visible = false
    Floating.Position = UDim2.fromScale(0.055, 0.065)
    Floating.Visible = true
    PlaySound()
end)

Connect(Floating.Activated, function()
    if Destroyed or ActiveGesture then return end
    RestoreFromFloating()
end)

Connect(CloseButton.Activated, function() Cleanup() end)

local cameraConnection
local function BindCamera()
    if cameraConnection then cameraConnection:Disconnect() cameraConnection = nil end
    local cam = workspace.CurrentCamera
    if cam then
        cameraConnection = cam:GetPropertyChangedSignal("ViewportSize"):Connect(function()
            if Destroyed then return end
            currentScale = ClampScale(currentScale)
            MainScale.Scale = currentScale
            ClampFrame(Main)
            if Roster.Visible then SetRosterScale() ClampFrame(Roster) end
            if Floating.Visible then ClampFrame(Floating) end
            SetKnob((Running or PendingSelection) and 1 or 0, false)
        end)
        table.insert(Connections, cameraConnection)
    end
end
BindCamera()
Connect(workspace:GetPropertyChangedSignal("CurrentCamera"), BindCamera)

UpdateSliderText()
SetKnob(0, false)
print("[Fixus Bot] v17 loaded - made by fickus")
