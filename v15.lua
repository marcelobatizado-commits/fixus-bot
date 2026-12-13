--[[
    FIXUS BOT
    made by fickus

    VISUAL INTERFACE ONLY

    - Larger minimum window
    - Smooth window dragging
    - Smooth player-list dragging
    - Floating F button
    - Slide to Start / Stop
    - Player list with multi-selection
    - Confirmation required before visual activation
    - Cancel and close reset the slider
    - Animated roster open / close
    - Purple neon effects
    - Soft UI sounds
    - Proportional resizing
]]

--============================================================
-- SERVICES
--============================================================

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local SoundService = game:GetService("SoundService")
local Debris = game:GetService("Debris")

local LocalPlayer = Players.LocalPlayer
if not LocalPlayer then return end

--============================================================
-- CONFIGURATION
--============================================================

local GUI_NAME = "FixusBotInterface"

-- This is the reference size. The minimum effective scale
-- is approximately 0.98, except when the viewport is too small.
local BASE_WIDTH = 420
local BASE_HEIGHT = 390

local MIN_SCALE = 0.98
local MAX_SCALE = 1.25

local SOUND_ID = "rbxassetid://129059161751944"
local SOUND_VOLUME = 0.10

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

--============================================================
-- STATE
--============================================================

local Connections = {}
local ActiveTweens = {}

local Destroyed = false
local Running = false
local PendingSelection = false
local RosterClosing = false

local ParticleToken = 0
local ActiveGesture = nil

local DraftSelection = {}
local ConfirmedSelection = {}

local PlayerRows = {}

local ScreenGui
local Main
local Roster
local Floating

--============================================================
-- CONNECTION MANAGEMENT
--============================================================

local function Connect(signal, callback)

    local connection = signal:Connect(callback)

    table.insert(Connections, connection)

    return connection

end

local function RemoveTween(animation)

    for i, current in ipairs(ActiveTweens) do

        if current == animation then
            table.remove(ActiveTweens, i)
            break
        end

    end

end

local function PlayTween(object, duration, properties, style)

    if Destroyed or not object or not object.Parent then
        return nil
    end

    local animation = TweenService:Create(
        object,

        TweenInfo.new(
            duration,
            style or Enum.EasingStyle.Quint,
            Enum.EasingDirection.Out
        ),

        properties
    )

    table.insert(ActiveTweens, animation)

    local completed

    completed = animation.Completed:Connect(function()

        if completed then
            completed:Disconnect()
        end

        RemoveTween(animation)

    end)

    animation:Play()

    return animation

end

local function PlaySound()

    if Destroyed or SOUND_ID == "" then
        return
    end

    local sound = Instance.new("Sound")

    sound.SoundId = SOUND_ID
    sound.Volume = SOUND_VOLUME
    sound.PlaybackSpeed = 1.05
    sound.Parent = SoundService

    local ok = pcall(function()
        sound:Play()
    end)

    if ok then
        Debris:AddItem(sound, 3)
    else
        sound:Destroy()
    end

end

local function Cleanup()

    if Destroyed then return end

    Destroyed = true
    Running = false
    PendingSelection = false
    ParticleToken += 1

    ActiveGesture = nil

    for _, connection in ipairs(Connections) do

        pcall(function()
            connection:Disconnect()
        end)

    end

    table.clear(Connections)

    for _, animation in ipairs(table.clone(ActiveTweens)) do

        pcall(function()
            animation:Cancel()
        end)

    end

    table.clear(ActiveTweens)

    if ScreenGui and ScreenGui.Parent then
        ScreenGui:Destroy()
    end

end

--============================================================
-- VIEWPORT
--============================================================

local function GetViewport()

    local camera = workspace.CurrentCamera

    if camera then
        return camera.ViewportSize
    end

    return Vector2.new(800, 600)

end

--============================================================
-- GUI PARENT
--============================================================

local function GetGuiParent()

    local playerGui = LocalPlayer:FindFirstChildOfClass("PlayerGui")

    if not playerGui then
        playerGui = LocalPlayer:WaitForChild("PlayerGui", 5)
    end

    if not playerGui then
        error("PlayerGui unavailable.")
    end

    return playerGui

end

local GuiParent = GetGuiParent()

local previous = GuiParent:FindFirstChild(GUI_NAME)

if previous then
    previous:Destroy()
end

--============================================================
-- BUILDING HELPERS
--============================================================

local function New(className, properties, parent)

    local object = Instance.new(className)

    for property, value in pairs(properties or {}) do
        object[property] = value
    end

    object.Parent = parent

    return object

end

local function Corner(object, radius)

    return New("UICorner", {
        CornerRadius = UDim.new(0, radius)
    }, object)

end

local function Stroke(object, color, thickness, transparency)

    return New("UIStroke", {
        Color = color,
        Thickness = thickness or 1,
        Transparency = transparency or 0,
    }, object)

end

local function Gradient(object, first, second, rotation)

    return New("UIGradient", {
        Color = ColorSequence.new(first, second),
        Rotation = rotation or 90,
    }, object)

end

local function Label(parent, text, size, position, font, color)

    return New("TextLabel", {

        BackgroundTransparency = 1,

        Size = size,
        Position = position,

        Text = text,
        Font = font or Enum.Font.GothamMedium,

        TextColor3 = color or COLORS.Text,
        TextSize = 14,

        TextXAlignment = Enum.TextXAlignment.Center,
        TextYAlignment = Enum.TextYAlignment.Center,

        TextWrapped = false,

    }, parent)

end

--============================================================
-- SCREEN GUI
--============================================================

ScreenGui = New("ScreenGui", {

    Name = GUI_NAME,

    ResetOnSpawn = false,
    IgnoreGuiInset = true,

    DisplayOrder = 999999,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,

}, GuiParent)

Connect(ScreenGui.Destroying, function()

    if not Destroyed then
        Cleanup()
    end

end)

--============================================================
-- LOADING
--============================================================

local Loading = New("Frame", {

    Size = UDim2.fromScale(1, 1),

    BackgroundColor3 = COLORS.Background,
    BorderSizePixel = 0,

    ZIndex = 100,

}, ScreenGui)

Gradient(
    Loading,
    Color3.fromRGB(40, 15, 64),
    COLORS.Background,
    35
)

local LoadingTitle = Label(

    Loading,
    "FIXUS",

    UDim2.fromOffset(320, 70),
    UDim2.new(0.5, -160, 0.39, -35),

    Enum.Font.GothamBlack,
    COLORS.Text

)

LoadingTitle.TextSize = 49
LoadingTitle.ZIndex = 101

local LoadingBy = Label(

    Loading,
    "made by fickus",

    UDim2.fromOffset(260, 32),
    UDim2.new(0.5, -130, 0.48, -16),

    Enum.Font.GothamBold,
    COLORS.Bright

)

LoadingBy.TextSize = 18
LoadingBy.ZIndex = 101

local LoadTrack = New("Frame", {

    Size = UDim2.fromOffset(300, 12),

    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.new(0.5, 0, 0.62, 0),

    BackgroundColor3 = Color3.fromRGB(55, 35, 72),
    BorderSizePixel = 0,

    ZIndex = 101,

}, Loading)

Corner(LoadTrack, 20)
Stroke(LoadTrack, COLORS.Deep, 1, 0.1)

local LoadFill = New("Frame", {

    Size = UDim2.new(0, 0, 1, 0),

    BackgroundColor3 = COLORS.Purple,
    BorderSizePixel = 0,

    ZIndex = 102,

}, LoadTrack)

Corner(LoadFill, 20)

Gradient(
    LoadFill,
    COLORS.Deep,
    COLORS.Bright,
    0
)

for i = 1, 24 do

    local x = math.random(5, 95) / 100
    local y = math.random(10, 95) / 100

    local particle = New("Frame", {

        Size = UDim2.fromOffset(
            math.random(3, 7),
            math.random(3, 7)
        ),

        Position = UDim2.fromScale(x, y),

        BackgroundColor3 = COLORS.Bright,
        BorderSizePixel = 0,

        ZIndex = 101,

    }, Loading)

    Corner(particle, 10)

    PlayTween(particle, 3, {

        Position = UDim2.fromScale(x, math.max(0, y - 0.12)),
        BackgroundTransparency = 1,

    }, Enum.EasingStyle.Sine)

    Debris:AddItem(particle, 3.2)

end

local loadAnimation = PlayTween(

    LoadFill,
    3,

    {
        Size = UDim2.fromScale(1, 1)
    },

    Enum.EasingStyle.Linear

)

if loadAnimation then
    loadAnimation.Completed:Wait()
else
    task.wait(3)
end

if Destroyed or not ScreenGui.Parent then return end

-- Nice exit animation for loading screen
PlayTween(LoadingTitle, 0.35, {
    TextTransparency = 1,
    Position = UDim2.new(0.5, -160, 0.35, -35),
}, Enum.EasingStyle.Quint)

PlayTween(LoadingBy, 0.35, {
    TextTransparency = 1,
}, Enum.EasingStyle.Quint)

PlayTween(LoadTrack, 0.3, {
    BackgroundTransparency = 1,
}, Enum.EasingStyle.Quint)

PlayTween(LoadFill, 0.3, {
    BackgroundTransparency = 1,
}, Enum.EasingStyle.Quint)

local exitTween = PlayTween(Loading, 0.45, {
    BackgroundTransparency = 1,
}, Enum.EasingStyle.Quint)

if exitTween then
    exitTween.Completed:Wait()
else
    task.wait(0.45)
end

if Destroyed or not ScreenGui.Parent then return end

Loading:Destroy()

--============================================================
-- SCALE FUNCTIONS
--============================================================

local function MaximumScale()

    local screen = GetViewport()

    local widthFit = screen.X * 0.92 / BASE_WIDTH
    local heightFit = screen.Y * 0.84 / BASE_HEIGHT

    return math.max(
        0.35,
        math.min(
            MAX_SCALE,
            widthFit,
            heightFit
        )
    )

end

local function MinimumEffectiveScale()

    return math.min(
        MIN_SCALE,
        MaximumScale()
    )

end

local function ClampScale(value)

    return math.clamp(
        value,
        MinimumEffectiveScale(),
        MaximumScale()
    )

end

local currentScale = ClampScale(1.05)

--============================================================
-- MAIN WINDOW
--============================================================

Main = New("Frame", {

    Name = "FixusMain",

    AnchorPoint = Vector2.new(0.5, 0.5),

    Position = UDim2.fromScale(0.5, 0.5),

    Size = UDim2.fromOffset(
        BASE_WIDTH,
        BASE_HEIGHT
    ),

    BackgroundColor3 = COLORS.Panel,
    BorderSizePixel = 0,

    ClipsDescendants = false,

    ZIndex = 10,

}, ScreenGui)

Corner(Main, 23)
Stroke(Main, COLORS.Neon, 1.8, 0)

Gradient(
    Main,
    Color3.fromRGB(28, 15, 43),
    Color3.fromRGB(13, 7, 21),
    90
)

local MainScale = New("UIScale", {
    Scale = currentScale,
}, Main)

--============================================================
-- HEADER
--============================================================

local Header = New("Frame", {

    Name = "MainHeader",

    Size = UDim2.new(1, 0, 0, 61),

    BackgroundColor3 = COLORS.Header,
    BorderSizePixel = 0,

    Active = true,
    ZIndex = 11,

}, Main)

Corner(Header, 21)

local MainTitle = Label(

    Header,
    "FIXUS BOT",

    UDim2.new(1, -115, 1, 0),
    UDim2.fromOffset(19, 0),

    Enum.Font.GothamBold,
    COLORS.Text

)

MainTitle.TextSize = 23
MainTitle.TextXAlignment = Enum.TextXAlignment.Left
MainTitle.ZIndex = 12

local function HeaderButton(name, text, offset, bg)

    local button = New("TextButton", {

        Name = name,

        Size = UDim2.fromOffset(29, 29),

        Position = UDim2.new(1, offset, 0, 16),

        BackgroundColor3 = bg,
        BorderSizePixel = 0,

        Text = text,
        TextColor3 = COLORS.Text,

        TextSize = 19,
        Font = Enum.Font.GothamBold,

        AutoButtonColor = false,
        ZIndex = 14,

    }, Header)

    Corner(button, 9)

    return button

end

-- Buttons positioned inside the panel.

local MinimizeButton = HeaderButton(
    "Minimize",
    "−",
    -74,
    COLORS.Button
)

local CloseButton = HeaderButton(
    "Close",
    "×",
    -38,
    COLORS.Red
)

--============================================================
-- STATUS
--============================================================

local Status = Label(

    Main,
    "Inactive",

    UDim2.new(1, -40, 0, 32),
    UDim2.fromOffset(20, 77),

    Enum.Font.GothamMedium,
    COLORS.Muted

)

Status.TextSize = 18
Status.TextXAlignment = Enum.TextXAlignment.Left
Status.ZIndex = 15

--============================================================
-- SLIDER
--============================================================

local SliderGlow = New("Frame", {

    Size = UDim2.new(1, -38, 0, 70),

    Position = UDim2.fromOffset(19, 137),

    BackgroundColor3 = COLORS.Neon,
    BackgroundTransparency = 0.85,

    BorderSizePixel = 0,
    ZIndex = 11,

}, Main)

Corner(SliderGlow, 19)

local Track = New("Frame", {

    Name = "StartStopTrack",

    Size = UDim2.new(1, -42, 0, 62),

    Position = UDim2.fromOffset(21, 141),

    BackgroundColor3 = COLORS.Green,
    BorderSizePixel = 0,

    ClipsDescendants = true,
    ZIndex = 12,

}, Main)

Corner(Track, 16)
Stroke(Track, COLORS.Neon, 1.6, 0)

-- Particle layer

local ParticleLayer = New("Frame", {

    Size = UDim2.fromScale(1, 1),

    BackgroundTransparency = 1,
    ClipsDescendants = true,

    ZIndex = 13,

}, Track)

local SlideText = Label(

    Track,
    "SLIDE TO START",

    UDim2.new(1, -65, 1, 0),
    UDim2.fromOffset(33, 0),

    Enum.Font.GothamBold,
    Color3.new(1, 1, 1)

)

SlideText.TextScaled = true
SlideText.ZIndex = 16

New("UITextSizeConstraint", {

    MinTextSize = 10,
    MaxTextSize = 16,

}, SlideText)

local Knob = New("TextButton", {

    Name = "SliderHandle",

    AnchorPoint = Vector2.new(0, 0.5),

    Position = UDim2.new(0, 5, 0.5, 0),

    Size = UDim2.fromOffset(52, 52),

    BackgroundColor3 = Color3.fromRGB(247, 235, 255),
    BorderSizePixel = 0,

    Text = "›",
    TextColor3 = COLORS.Deep,

    TextSize = 36,
    Font = Enum.Font.GothamBold,

    AutoButtonColor = false,
    ZIndex = 18,

}, Track)

Corner(Knob, 14)
Stroke(Knob, COLORS.Bright, 1.5, 0)

--============================================================
-- FOOTER
--============================================================

local Instruction = Label(

    Main,
    "Drag the slider to change status",

    UDim2.new(1, -40, 0, 28),
    UDim2.fromOffset(20, 230),

    Enum.Font.GothamMedium,
    COLORS.Muted

)

Instruction.TextSize = 13
Instruction.ZIndex = 15

local Signature = Label(

    Main,
    "made by fickus",

    UDim2.new(1, -40, 0, 38),
    UDim2.fromOffset(20, 302),

    Enum.Font.GothamBold,
    COLORS.Bright

)

Signature.TextSize = 22
Signature.ZIndex = 15

--============================================================
-- RESIZE LINE
--============================================================

local ResizeHandle = New("TextButton", {

    Name = "ResizeHandle",

    AnchorPoint = Vector2.new(1, 1),

    Position = UDim2.new(1, -5, 1, -5),

    Size = UDim2.fromOffset(30, 30),

    BackgroundTransparency = 1,

    Text = "",
    AutoButtonColor = false,
    ZIndex = 20,

}, Main)

local Grip = New("Frame", {

    AnchorPoint = Vector2.new(0.5, 0.5),

    Position = UDim2.fromScale(0.5, 0.5),

    Size = UDim2.fromOffset(23, 4),

    Rotation = -45,

    BackgroundColor3 = COLORS.Bright,
    BorderSizePixel = 0,

    ZIndex = 21,

}, ResizeHandle)

Corner(Grip, 5)
Stroke(Grip, COLORS.Deep, 1, 0)

--============================================================
-- FLOATING F
--============================================================

Floating = New("TextButton", {

    Name = "FixusFloatingF",

    AnchorPoint = Vector2.new(0.5, 0.5),

    Position = UDim2.fromScale(0.08, 0.14),

    Size = UDim2.fromOffset(65, 65),

    BackgroundColor3 = COLORS.Background,
    BorderSizePixel = 0,

    Text = "F",
    TextColor3 = COLORS.Bright,

    TextSize = 34,
    Font = Enum.Font.GothamBlack,

    AutoButtonColor = false,
    Visible = false,

    ZIndex = 50,

}, ScreenGui)

Corner(Floating, 17)
Stroke(Floating, COLORS.Bright, 2, 0)

Gradient(
    Floating,
    Color3.fromRGB(43, 17, 66),
    COLORS.Background,
    45
)

--============================================================
-- PLAYER LIST WINDOW
--============================================================

Roster = New("Frame", {

    Name = "PlayerSelection",

    AnchorPoint = Vector2.new(0.5, 0.5),

    Position = UDim2.fromScale(0.73, 0.5),

    Size = UDim2.fromOffset(330, 410),

    BackgroundColor3 = COLORS.Panel,
    BorderSizePixel = 0,

    Active = true,
    Visible = false,

    ZIndex = 40,

}, ScreenGui)

Corner(Roster, 21)
Stroke(Roster, COLORS.Neon, 1.8, 0)

Gradient(
    Roster,
    Color3.fromRGB(30, 15, 47),
    COLORS.Background,
    90
)

local RosterScale = New("UIScale", {
    Scale = 1,
}, Roster)

local RosterHeader = New("Frame", {

    Name = "RosterHeader",

    Size = UDim2.new(1, 0, 0, 51),

    BackgroundColor3 = COLORS.Header,
    BorderSizePixel = 0,

    Active = true,
    ZIndex = 41,

}, Roster)

Corner(RosterHeader, 19)

local RosterTitle = Label(

    RosterHeader,
    "PLAYER LIST",

    UDim2.new(1, -64, 1, 0),
    UDim2.fromOffset(15, 0),

    Enum.Font.GothamBold,
    COLORS.Text

)

RosterTitle.TextSize = 18
RosterTitle.TextXAlignment = Enum.TextXAlignment.Left
RosterTitle.ZIndex = 42

local RosterClose = New("TextButton", {

    Name = "RosterClose",

    Size = UDim2.fromOffset(29, 29),

    Position = UDim2.new(1, -38, 0, 11),

    BackgroundColor3 = COLORS.Red,
    BorderSizePixel = 0,

    Text = "×",
    TextColor3 = COLORS.Text,

    TextSize = 19,
    Font = Enum.Font.GothamBold,

    AutoButtonColor = false,
    ZIndex = 43,

}, RosterHeader)

Corner(RosterClose, 9)

local RosterSubtitle = Label(

    Roster,
    "SELECT PLAYERS  •  MULTI-SELECT",

    UDim2.new(1, -24, 0, 22),
    UDim2.fromOffset(12, 58),

    Enum.Font.GothamBold,
    COLORS.Bright

)

RosterSubtitle.TextSize = 10

local PlayerCount = Label(

    Roster,
    "0 PLAYERS ONLINE",

    UDim2.new(1, -24, 0, 20),
    UDim2.fromOffset(12, 82),

    Enum.Font.GothamMedium,
    COLORS.Muted

)

PlayerCount.TextSize = 11

--============================================================
-- SCROLLING PLAYER LIST
--============================================================

local Scroll = New("ScrollingFrame", {

    Name = "PlayerScroll",

    Size = UDim2.new(1, -22, 1, -173),

    Position = UDim2.fromOffset(11, 109),

    BackgroundColor3 = Color3.fromRGB(13, 7, 23),
    BackgroundTransparency = 0.1,

    BorderSizePixel = 0,

    ScrollBarThickness = 4,
    ScrollBarImageColor3 = COLORS.Neon,

    CanvasSize = UDim2.new(0, 0, 0, 0),

    AutomaticCanvasSize = Enum.AutomaticSize.Y,

    ZIndex = 42,

}, Roster)

Corner(Scroll, 12)
Stroke(Scroll, COLORS.Deep, 1, 0.35)

local ListLayout = New("UIListLayout", {

    Padding = UDim.new(0, 6),
    SortOrder = Enum.SortOrder.LayoutOrder,

}, Scroll)

New("UIPadding", {

    PaddingTop = UDim.new(0, 7),
    PaddingBottom = UDim.new(0, 7),
    PaddingLeft = UDim.new(0, 7),
    PaddingRight = UDim.new(0, 7),

}, Scroll)

--============================================================
-- FOOTER BUTTONS
--============================================================

local Footer = New("Frame", {

    BackgroundTransparency = 1,

    Size = UDim2.new(1, -20, 0, 43),

    Position = UDim2.new(0, 10, 1, -52),

    ZIndex = 45,

}, Roster)

local CancelButton = New("TextButton", {

    Name = "CancelButton",

    Size = UDim2.new(1, 0, 1, 0),

    BackgroundColor3 = COLORS.Red,
    BorderSizePixel = 0,

    Text = "CANCEL",
    TextColor3 = COLORS.Text,

    TextSize = 13,
    Font = Enum.Font.GothamBold,

    AutoButtonColor = false,
    ZIndex = 46,

}, Footer)

Corner(CancelButton, 11)

local ConfirmButton = New("TextButton", {

    Name = "ConfirmButton",

    Size = UDim2.new(0.48, 0, 1, 0),

    Position = UDim2.new(0.52, 0, 0, 0),

    BackgroundColor3 = COLORS.Purple,
    BorderSizePixel = 0,

    Text = "CONFIRM",
    TextColor3 = COLORS.Text,

    TextSize = 13,
    Font = Enum.Font.GothamBold,

    AutoButtonColor = false,
    Visible = false,

    ZIndex = 46,

}, Footer)

Corner(ConfirmButton, 11)
Stroke(ConfirmButton, COLORS.Neon, 1, 0.2)

--============================================================
-- SELECTION COUNTS
--============================================================

local function CountSelection(selection)

    local count = 0

    for _ in pairs(selection) do
        count += 1
    end

    return count

end

local function UpdateFooter()

    local count = CountSelection(DraftSelection)

    if count > 0 then

        CancelButton.Size = UDim2.new(0.48, 0, 1, 0)

        ConfirmButton.Visible = true
        ConfirmButton.Text = "CONFIRM (" .. count .. ")"

    else

        CancelButton.Size = UDim2.new(1, 0, 1, 0)
        ConfirmButton.Visible = false

    end

end

--============================================================
-- PLAYER ROW PARTICLES
--============================================================

local function EmitRowParticles(row)

    if Destroyed or not row.Parent then return end

    for i = 1, 7 do

        local x = math.random(30, 245)
        local y = math.random(12, 32)
        local size = math.random(3, 5)

        local particle = New("Frame", {

            Size = UDim2.fromOffset(size, size),

            Position = UDim2.fromOffset(x, y),

            BackgroundColor3 = i % 2 == 0
                and COLORS.Neon
                or COLORS.Bright,

            BackgroundTransparency = 0.1,
            BorderSizePixel = 0,

            ZIndex = 49,

        }, row)

        Corner(particle, 8)

        PlayTween(particle, 0.7, {

            Position = UDim2.fromOffset(
                x + math.random(-12, 12),
                y - math.random(12, 24)
            ),

            BackgroundTransparency = 1,
            Size = UDim2.fromOffset(1, 1),

        }, Enum.EasingStyle.Sine)

        Debris:AddItem(particle, 0.85)

    end

end

--============================================================
-- PLAYER ROW
--============================================================

local function UpdateRow(row, selected)

    row.BackgroundColor3 = selected
        and COLORS.Selected
        or COLORS.Row

    local check = row:FindFirstChild("Check")

    if check then
        check.Text = selected and "✓" or "+"
        check.TextColor3 = selected
            and COLORS.Bright
            or COLORS.Muted
    end

    local outline = row:FindFirstChildOfClass("UIStroke")

    if outline then

        outline.Transparency = selected and 0 or 0.65

        outline.Color = selected
            and COLORS.Neon
            or COLORS.Deep

    end

end

local function CreatePlayerRow(target)

    local id = target.UserId

    local row = New("TextButton", {

        Name = "Player_" .. tostring(id),

        Size = UDim2.new(1, -2, 0, 46),

        BackgroundColor3 = COLORS.Row,
        BorderSizePixel = 0,

        Text = "",
        AutoButtonColor = false,

        ClipsDescendants = true,
        ZIndex = 44,

    }, Scroll)

    Corner(row, 11)
    Stroke(row, COLORS.Deep, 1, 0.65)

    local displayName = Label(

        row,
        target.DisplayName,

        UDim2.new(1, -67, 0, 21),
        UDim2.fromOffset(11, 3),

        Enum.Font.GothamBold,
        COLORS.Text

    )

    displayName.TextSize = 12
    displayName.TextXAlignment = Enum.TextXAlignment.Left
    displayName.TextTruncate = Enum.TextTruncate.AtEnd
    displayName.ZIndex = 45

    local username = Label(

        row,
        "@" .. target.Name,

        UDim2.new(1, -67, 0, 16),
        UDim2.fromOffset(11, 24),

        Enum.Font.GothamMedium,
        COLORS.Muted

    )

    username.TextSize = 9
    username.TextXAlignment = Enum.TextXAlignment.Left
    username.TextTruncate = Enum.TextTruncate.AtEnd
    username.ZIndex = 45

    local check = Label(

        row,
        "+",

        UDim2.fromOffset(32, 32),
        UDim2.new(1, -39, 0.5, -16),

        Enum.Font.GothamBold,
        COLORS.Muted

    )

    check.Name = "Check"
    check.TextSize = 22
    check.ZIndex = 46

    PlayerRows[id] = row

    UpdateRow(row, DraftSelection[id] == true)

    row.Activated:Connect(function()

        if Destroyed or not target.Parent then return end

        if DraftSelection[id] then

            DraftSelection[id] = nil
            UpdateRow(row, false)

        else

            DraftSelection[id] = true
            UpdateRow(row, true)

            EmitRowParticles(row)

        end

        PlaySound()
        UpdateFooter()

    end)

end

--============================================================
-- REFRESH PLAYER LIST
--============================================================

local function RefreshPlayers()

    if Destroyed or not Scroll.Parent then return end

    for _, child in ipairs(Scroll:GetChildren()) do

        if child:IsA("GuiObject")
            and child ~= ListLayout
            and not child:IsA("UIPadding") then

            child:Destroy()

        end

    end

    table.clear(PlayerRows)

    local list = Players:GetPlayers()

    table.sort(list, function(a, b)

        return string.lower(a.Name) < string.lower(b.Name)

    end)

    for index, target in ipairs(list) do

        CreatePlayerRow(target)

        local row = PlayerRows[target.UserId]

        if row then
            row.LayoutOrder = index
        end

    end

    PlayerCount.Text =
        tostring(#list) .. " PLAYERS ONLINE"

    UpdateFooter()

end

--============================================================
-- MAIN WINDOW SCALE AND CLAMP
--============================================================

local function SetMainScale(value)

    local maximum = MaximumScale()

    local minimum = math.min(
        MIN_SCALE,
        maximum
    )

    currentScale = math.clamp(
        value,
        minimum,
        maximum
    )

    MainScale.Scale = currentScale

end

local function ClampFrame(frame)

    if not frame or not frame.Parent then return end

    local screen = GetViewport()
    local size = frame.AbsoluteSize

    local position = frame.Position

    local centerX =
        screen.X * position.X.Scale + position.X.Offset

    local centerY =
        screen.Y * position.Y.Scale + position.Y.Offset

    local halfWidth = math.min(size.X / 2, screen.X / 2)
    local halfHeight = math.min(size.Y / 2, screen.Y / 2)

    centerX = math.clamp(
        centerX,
        halfWidth,
        screen.X - halfWidth
    )

    centerY = math.clamp(
        centerY,
        halfHeight,
        screen.Y - halfHeight
    )

    frame.Position = UDim2.new(

        position.X.Scale,
        centerX - screen.X * position.X.Scale,

        position.Y.Scale,
        centerY - screen.Y * position.Y.Scale

    )

end

--============================================================
-- ROSTER SCALE
--============================================================

local function SetRosterScale()

    local screen = GetViewport()

    local widthFit = screen.X * 0.92 / 330
    local heightFit = screen.Y * 0.82 / 410

    local maximum = math.min(
        1,
        widthFit,
        heightFit
    )

    RosterScale.Scale = math.max(
        0.55,
        maximum
    )

end

--============================================================
-- OPEN PLAYER LIST
--============================================================

local function OpenRoster()

    if Destroyed or RosterClosing then return end

    local screen = GetViewport()

    Roster.Position = UDim2.fromScale(0.73, 0.5)

    SetRosterScale()

    local targetScale = RosterScale.Scale

    RosterScale.Scale = targetScale * 0.88

    Roster.Visible = true

    PlaySound()

    PlayTween(
        RosterScale,
        0.22,
        {Scale = targetScale},
        Enum.EasingStyle.Back
    )

    RefreshPlayers()

    ClampFrame(Roster)

end

--============================================================
-- CLOSE PLAYER LIST WITH ANIMATION
--============================================================

local function CloseRoster(callback)

    if not Roster.Visible then

        if callback then callback() end
        return

    end

    if RosterClosing then
        return
    end

    RosterClosing = true

    PlaySound()

    local animation = PlayTween(

        RosterScale,
        0.18,

        {
            Scale = RosterScale.Scale * 0.86
        },

        Enum.EasingStyle.Quad

    )

    if animation then

        animation.Completed:Once(function()

            if Destroyed then return end

            if RosterClosing then
                Roster.Visible = false
                RosterClosing = false
            end

            if callback then
                callback()
            end

        end)

    else

        Roster.Visible = false
        RosterClosing = false

        if callback then callback() end

    end

end

--============================================================
-- PARTICLES INSIDE SLIDER
--============================================================

local function SpawnSliderParticle()

    if Destroyed or not Running then return end

    local scale = math.max(MainScale.Scale, 0.01)

    local width = ParticleLayer.AbsoluteSize.X / scale
    local height = ParticleLayer.AbsoluteSize.Y / scale

    if width < 15 or height < 15 then return end

    local x = math.random(
        7,
        math.max(8, math.floor(width - 7))
    )

    local size = math.random(3, 6)

    local dot = New("Frame", {

        Size = UDim2.fromOffset(size, size),

        Position = UDim2.fromOffset(
            x,
            height + 5
        ),

        BackgroundColor3 = math.random(1, 2) == 1
            and COLORS.Neon
            or COLORS.Bright,

        BackgroundTransparency = 0.05,
        BorderSizePixel = 0,

        ZIndex = 14,

    }, ParticleLayer)

    Corner(dot, 10)

    local duration = math.random(65, 105) / 100

    PlayTween(dot, duration, {

        Position = UDim2.fromOffset(
            x + math.random(-10, 10),
            -math.random(6, 13)
        ),

        BackgroundTransparency = 1,
        Size = UDim2.fromOffset(1, 1),

    }, Enum.EasingStyle.Sine)

    Debris:AddItem(dot, duration + 0.1)

end

local function StartParticleStream()

    ParticleToken += 1

    local token = ParticleToken

    task.spawn(function()

        while not Destroyed
            and Running
            and ParticleToken == token
            and Track.Parent do

            SpawnSliderParticle()

            task.wait(0.075)

        end

    end)

end

local function StopParticleStream()

    ParticleToken += 1

end

--============================================================
-- SLIDER POSITION
--============================================================

local function SliderBounds()

    local scale = math.max(MainScale.Scale, 0.01)

    local left = 5

    local trackWidth = Track.AbsoluteSize.X / scale
    local knobWidth = Knob.AbsoluteSize.X / scale

    local right = math.max(
        left,
        trackWidth - knobWidth - 5
    )

    return left, right, scale

end

local function SetKnob(ratio, animate)

    local left, right = SliderBounds()

    local x = left + (right - left) * math.clamp(ratio, 0, 1)

    local target = UDim2.new(
        0,
        x,
        0.5,
        0
    )

    if animate then

        PlayTween(Knob, 0.2, {
            Position = target
        })

    else

        Knob.Position = target

    end

end

local function UpdateSliderText()

    if Running then

        SlideText.Text = "SLIDE TO STOP"
        SlideText.Position = UDim2.fromOffset(5, 0)
        SlideText.Size = UDim2.new(1, -60, 1, 0)

    elseif PendingSelection then

        SlideText.Text = "CHOOSE PLAYERS"
        SlideText.Position = UDim2.fromOffset(5, 0)
        SlideText.Size = UDim2.new(1, -60, 1, 0)

    else

        SlideText.Text = "SLIDE TO START"
        SlideText.Position = UDim2.fromOffset(32, 0)
        SlideText.Size = UDim2.new(1, -65, 1, 0)

    end

end

--============================================================
-- RESET SLIDER
--============================================================

local function ResetSlider()

    Running = false
    PendingSelection = false

    StopParticleStream()

    Status.Text = "Inactive"
    Status.TextColor3 = COLORS.Muted

    SlideText.Text = "SLIDE TO START"
    Knob.Text = "›"

    UpdateSliderText()

    PlayTween(Track, 0.2, {
        BackgroundColor3 = COLORS.Green
    })

    PlayTween(Knob, 0.2, {
        BackgroundColor3 = Color3.fromRGB(247, 235, 255)
    })

    SetKnob(0, true)

    PlaySound()

end

--============================================================
-- ACTIVE VISUAL STATE
--============================================================

local function SetRunning(value)

    Running = value

    Status.Text = Running
        and "Active"
        or "Inactive"

    Status.TextColor3 = Running
        and COLORS.Bright
        or COLORS.Muted

    Knob.Text = Running
        and "‹"
        or "›"

    UpdateSliderText()

    PlayTween(Track, 0.22, {

        BackgroundColor3 = Running
            and COLORS.Red
            or COLORS.Green

    })

    PlayTween(Knob, 0.18, {

        BackgroundColor3 = Running
            and Color3.fromRGB(255, 231, 237)
            or Color3.fromRGB(247, 235, 255)

    })

    SetKnob(Running and 1 or 0, true)

    PlaySound()

    if Running then

        StartParticleStream()

    else

        StopParticleStream()

    end

end

--============================================================
-- CANCEL PENDING SELECTION
--============================================================

local function CancelPendingStart()

    if Destroyed then return end

    table.clear(DraftSelection)
    table.clear(ConfirmedSelection)

    CloseRoster(function()

        if not Destroyed then
            ResetSlider()
        end

    end)

end

--============================================================
-- CONFIRM PLAYER SELECTION
--============================================================

local function ConfirmPlayers()

    if Destroyed or not PendingSelection then
        return
    end

    local count = CountSelection(DraftSelection)

    -- Prevent activation without at least one selection.

    if count < 1 then

        Status.Text = "Select at least one player"
        Status.TextColor3 = COLORS.Red

        return

    end

    table.clear(ConfirmedSelection)

    for userId in pairs(DraftSelection) do
        ConfirmedSelection[userId] = true
    end

    PendingSelection = false

    local selectedCount = CountSelection(ConfirmedSelection)

    CloseRoster(function()

        if Destroyed then return end

        SetRunning(true)

        -- Display confirmation count only.
        Instruction.Text = selectedCount
            .. " PLAYERS SELECTED"

    end)

end

--============================================================
-- PLAYER ROWS
--============================================================

local function ClearRows()

    for _, child in ipairs(Scroll:GetChildren()) do

        if child:IsA("GuiObject")
            and child ~= ListLayout
            and not child:IsA("UIPadding") then

            child:Destroy()

        end

    end

end

local function CreatePlayerRow(target)

    local id = target.UserId

    local row = New("TextButton", {

        Name = "Player_" .. tostring(id),

        Size = UDim2.new(1, -2, 0, 46),

        BackgroundColor3 = DraftSelection[id]
            and COLORS.Selected
            or COLORS.Row,

        BorderSizePixel = 0,

        Text = "",
        AutoButtonColor = false,

        ClipsDescendants = true,
        ZIndex = 44,

    }, Scroll)

    Corner(row, 11)

    local rowStroke = Stroke(
        row,
        DraftSelection[id] and COLORS.Neon or COLORS.Deep,
        1,
        DraftSelection[id] and 0 or 0.65
    )

    local name = Label(

        row,
        target.DisplayName,

        UDim2.new(1, -70, 0, 21),
        UDim2.fromOffset(11, 3),

        Enum.Font.GothamBold,
        COLORS.Text

    )

    name.TextSize = 12
    name.TextXAlignment = Enum.TextXAlignment.Left
    name.TextTruncate = Enum.TextTruncate.AtEnd
    name.ZIndex = 45

    local username = Label(

        row,
        "@" .. target.Name,

        UDim2.new(1, -70, 0, 16),
        UDim2.fromOffset(11, 24),

        Enum.Font.GothamMedium,
        COLORS.Muted

    )

    username.TextSize = 9
    username.TextXAlignment = Enum.TextXAlignment.Left
    username.TextTruncate = Enum.TextTruncate.AtEnd
    username.ZIndex = 45

    local check = Label(

        row,
        DraftSelection[id] and "✓" or "+",

        UDim2.fromOffset(32, 32),
        UDim2.new(1, -39, 0.5, -16),

        Enum.Font.GothamBold,
        DraftSelection[id] and COLORS.Bright or COLORS.Muted

    )

    check.Name = "Check"
    check.TextSize = 22
    check.ZIndex = 46

    PlayerRows[id] = row

    row.Activated:Connect(function()

        if Destroyed or not target.Parent then
            return
        end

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

            -- Selection particles remain inside this row.
            for i = 1, 6 do

                local x = math.random(30, 230)
                local y = math.random(8, 34)

                local dot = New("Frame", {

                    Size = UDim2.fromOffset(4, 4),

                    Position = UDim2.fromOffset(x, y),

                    BackgroundColor3 = COLORS.Bright,
                    BorderSizePixel = 0,
                    ZIndex = 47,

                }, row)

                Corner(dot, 10)

                PlayTween(dot, 0.65, {

                    Position = UDim2.fromOffset(
                        x + math.random(-8, 8),
                        y - 18
                    ),

                    BackgroundTransparency = 1,
                    Size = UDim2.fromOffset(1, 1),

                })

                Debris:AddItem(dot, 0.75)

            end

        end

        PlaySound()
        UpdateFooter()

    end)

end

--============================================================
-- REFRESH PLAYERS
--============================================================

local function RefreshPlayers()

    if Destroyed or not Scroll.Parent then return end

    ClearRows()
    table.clear(PlayerRows)

    local list = Players:GetPlayers()

    table.sort(list, function(a, b)

        return string.lower(a.Name) < string.lower(b.Name)

    end)

    for index, target in ipairs(list) do

        CreatePlayerRow(target)

        local row = PlayerRows[target.UserId]

        if row then
            row.LayoutOrder = index
        end

    end

    PlayerCount.Text =
        tostring(#list) .. " PLAYERS ONLINE"

    UpdateFooter()

end

--============================================================
-- CANCEL BUTTON
--============================================================

CancelButton.Activated:Connect(function()

    if Destroyed then return end

    CancelPendingStart()

end)

--============================================================
-- ROSTER CLOSE BUTTON
--============================================================

RosterClose.Activated:Connect(function()

    if Destroyed then return end

    CancelPendingStart()

end)

--============================================================
-- CONFIRM BUTTON
--============================================================

ConfirmButton.Activated:Connect(function()

    ConfirmPlayers()

end)

--============================================================
-- PLAYER JOIN / LEAVE
--============================================================

Connect(Players.PlayerAdded, function()

    if Roster.Visible then
        RefreshPlayers()
    end

end)

Connect(Players.PlayerRemoving, function(target)

    local id = target.UserId

    DraftSelection[id] = nil
    ConfirmedSelection[id] = nil

    if Roster.Visible then
        RefreshPlayers()
    end

    -- If every selected player leaves, clear the visual state.
    if Running and CountSelection(ConfirmedSelection) == 0 then

        table.clear(DraftSelection)
        ResetSlider()

    end

end)

--============================================================
-- OPEN PLAYER PICKER
--============================================================

local function BeginSelection()

    if Destroyed or PendingSelection or Running then
        return
    end

    PendingSelection = true

    table.clear(DraftSelection)

    Status.Text = "Select at least one player"
    Status.TextColor3 = COLORS.Bright

    UpdateSliderText()

    -- Keep the slider green while waiting for confirmation.
    PlayTween(Track, 0.18, {
        BackgroundColor3 = COLORS.Green
    })

    SetKnob(1, true)

    OpenRoster()

end

--============================================================
-- SLIDER INPUT
--============================================================

local function SliderBounds()

    local scale = math.max(MainScale.Scale, 0.01)

    local left = 5

    local width = Track.AbsoluteSize.X / scale
    local knobWidth = Knob.AbsoluteSize.X / scale

    local right = math.max(
        left,
        width - knobWidth - 5
    )

    return left, right, scale

end

local function UpdateSliderGesture(gesture, position)

    local left, right, scale = SliderBounds()

    local grab = gesture.Extra.Grab or 0

    local pixelX =
        position.X - Track.AbsolutePosition.X - grab

    local x = math.clamp(
        pixelX / scale,
        left,
        right
    )

    Knob.Position = UDim2.new(
        0,
        x,
        0.5,
        0
    )

    gesture.Extra.Ratio =
        (x - left) / math.max(1, right - left)

end

--============================================================
-- DELTA-BASED DRAGGING
-- Important:
-- Never reset the frame from AbsolutePosition.
-- Apply only the movement delta to its original UDim2.
-- This prevents the initial vertical jump.
--============================================================

local function DragFrame(frame, gesture, position)

    local delta = position - gesture.StartPointer
    local original = gesture.StartPosition

    local screen = GetViewport()
    local size = frame.AbsoluteSize

    local centerX =
        screen.X * original.X.Scale
        + original.X.Offset
        + delta.X

    local centerY =
        screen.Y * original.Y.Scale
        + original.Y.Offset
        + delta.Y

    local halfWidth = math.min(size.X / 2, screen.X / 2)
    local halfHeight = math.min(size.Y / 2, screen.Y / 2)

    centerX = math.clamp(
        centerX,
        halfWidth,
        screen.X - halfWidth
    )

    centerY = math.clamp(
        centerY,
        halfHeight,
        screen.Y - halfHeight
    )

    frame.Position = UDim2.new(

        original.X.Scale,
        centerX - screen.X * original.X.Scale,

        original.Y.Scale,
        centerY - screen.Y * original.Y.Scale

    )

end

--============================================================
-- RESIZE
--============================================================

local function ResizeMain(gesture, position)

    local delta = position - gesture.StartPointer

    local change = math.max(
        delta.X / BASE_WIDTH,
        delta.Y / BASE_HEIGHT
    )

    currentScale = ClampScale(
        gesture.Extra.StartScale + change
    )

    MainScale.Scale = currentScale

    SetKnob(Running and 1 or 0, false)

end

--============================================================
-- INPUT START
--============================================================

local DRAG_THRESHOLD = 8

local function IsPointerStart(input)

    return input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch

end

local function Inside(object, point)

    local p = object.AbsolutePosition
    local s = object.AbsoluteSize

    return point.X >= p.X
        and point.X <= p.X + s.X
        and point.Y >= p.Y
        and point.Y <= p.Y + s.Y

end

local function BeginGesture(kind, input, frame, extra)

    if Destroyed or ActiveGesture or not IsPointerStart(input) then
        return false
    end

    ActiveGesture = {

        Kind = kind,
        Input = input,
        InputType = input.UserInputType,

        StartPointer = input.Position,
        StartPosition = frame.Position,

        Moved = false,
        Extra = extra or {},

    }

    return true

end

--============================================================
-- MAIN WINDOW DRAG
--============================================================

Connect(Header.InputBegan, function(input)

    if not IsPointerStart(input) then return end

    if Inside(MinimizeButton, input.Position)
        or Inside(CloseButton, input.Position) then

        return

    end

    BeginGesture(
        "Main",
        input,
        Main
    )

end)

--============================================================
-- ROSTER WINDOW DRAG
--============================================================

Connect(RosterHeader.InputBegan, function(input)

    if not IsPointerStart(input) then return end

    if Inside(RosterClose, input.Position) then
        return
    end

    BeginGesture(
        "Roster",
        input,
        Roster
    )

end)

--============================================================
-- FLOATING BUTTON DRAG
--============================================================

Connect(Floating.InputBegan, function(input)

    if not IsPointerStart(input) then return end

    BeginGesture(
        "Floating",
        input,
        Floating
    )

end)

--============================================================
-- SLIDER DRAG
--============================================================

Connect(Knob.InputBegan, function(input)

    if not IsPointerStart(input) then return end

    local grab =
        input.Position.X - Knob.AbsolutePosition.X

    BeginGesture(
        "Slider",
        input,
        Track,
        {
            Grab = grab,
            Ratio = Running and 1 or 0
        }
    )

end)

--============================================================
-- RESIZE DRAG
--============================================================

Connect(ResizeHandle.InputBegan, function(input)

    if not IsPointerStart(input) then return end

    BeginGesture(
        "Resize",
        input,
        Main,
        {
            StartScale = currentScale
        }
    )

end)

--============================================================
-- PROCESS POINTER MOVEMENT
--============================================================

local function ProcessMovement(input)

    local gesture = ActiveGesture

    if not gesture then return end

    local position = input.Position

    if (position - gesture.StartPointer).Magnitude >= DRAG_THRESHOLD then
        gesture.Moved = true
    end

    if gesture.Kind == "Main" then

        DragFrame(Main, gesture, position)

    elseif gesture.Kind == "Roster" then

        DragFrame(Roster, gesture, position)

    elseif gesture.Kind == "Floating" then

        if gesture.Moved then
            DragFrame(Floating, gesture, position)
        end

    elseif gesture.Kind == "Slider" then

        UpdateSliderGesture(gesture, position)

    elseif gesture.Kind == "Resize" then

        ResizeMain(gesture, position)

    end

end

--============================================================
-- MOUSE MOVEMENT
--============================================================

Connect(UserInputService.InputChanged, function(input)

    if not ActiveGesture then return end

    if ActiveGesture.InputType == Enum.UserInputType.MouseButton1
        and input.UserInputType == Enum.UserInputType.MouseMovement then

        ProcessMovement(input)

    end

end)

--============================================================
-- TOUCH MOVEMENT
--============================================================

Connect(UserInputService.TouchMoved, function(input)

    if not ActiveGesture then return end

    if ActiveGesture.InputType == Enum.UserInputType.Touch
        and ActiveGesture.Input == input then

        ProcessMovement(input)

    end

end)

--============================================================
-- END POINTER
--============================================================

local function RestoreFromFloating()
    if Destroyed then return end
    if not Floating.Visible then return end

    Main.Visible = true
    Floating.Visible = false
    PlaySound()
end

local function EndGesture(input)

    local gesture = ActiveGesture

    if not gesture then return end

    local matchingTouch =
        gesture.InputType == Enum.UserInputType.Touch
        and gesture.Input == input

    local matchingMouse =
        gesture.InputType == Enum.UserInputType.MouseButton1
        and input.UserInputType == Enum.UserInputType.MouseButton1

    if not matchingTouch and not matchingMouse then
        return
    end

    ActiveGesture = nil

    if gesture.Kind == "Slider" then

        local ratio = gesture.Extra.Ratio or 0

        if not Running and not PendingSelection and ratio >= 0.84 then

            BeginSelection()

        elseif Running and ratio <= 0.16 then

            table.clear(DraftSelection)
            table.clear(ConfirmedSelection)

            ResetSlider()

        else

            SetKnob(
                PendingSelection or Running and 1 or 0,
                true
            )

        end

    elseif gesture.Kind == "Floating" then

        -- If the user barely moved, treat as a tap -> restore main window
        if not gesture.Moved then
            RestoreFromFloating()
        end

    end

end

Connect(UserInputService.InputEnded, function(input)

    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        EndGesture(input)
    end

end)

Connect(UserInputService.TouchEnded, function(input)

    if input.UserInputType == Enum.UserInputType.Touch then
        EndGesture(input)
    end

end)

--============================================================
-- MINIMIZE
--============================================================

Connect(MinimizeButton.Activated, function()

    if Destroyed then return end

    Main.Visible = false

    Floating.Position = UDim2.fromScale(0.08, 0.14)
    Floating.Visible = true

    PlaySound()

end)

--============================================================
-- RESTORE FROM F
--============================================================

-- Restore is handled in EndGesture so it works reliably on mobile / Delta.
-- Quick tap restores. Drag just moves the button.
Connect(Floating.Activated, function()
    -- Backup for mouse / some executors
    if Destroyed then return end
    if ActiveGesture then return end
    RestoreFromFloating()
end)

--============================================================
-- CLOSE MAIN WINDOW
--============================================================

Connect(CloseButton.Activated, function()

    Cleanup()

end)

--============================================================
-- VIEWPORT CHANGES
--============================================================

local cameraConnection

local function BindCamera()

    if cameraConnection then
        cameraConnection:Disconnect()
        cameraConnection = nil
    end

    local camera = workspace.CurrentCamera

    if camera then

        cameraConnection =
            camera:GetPropertyChangedSignal("ViewportSize"):Connect(function()

                if Destroyed then return end

                currentScale = ClampScale(currentScale)
                MainScale.Scale = currentScale

                ClampFrame(Main)

                if Roster.Visible then

                    SetRosterScale()
                    ClampFrame(Roster)

                end

                if Floating.Visible then
                    ClampFrame(Floating)
                end

                SetKnob(Running or PendingSelection and 1 or 0, false)

            end)

        table.insert(Connections, cameraConnection)

    end

end

BindCamera()

Connect(
    workspace:GetPropertyChangedSignal("CurrentCamera"),
    BindCamera
)

--============================================================
-- INITIAL STATE
--============================================================

UpdateSliderText()

SetKnob(0, false)

print("[Fixus Bot] v15 UI loaded - made by fickus")
