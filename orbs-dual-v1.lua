--[[
    Divine Space Multi Orbs - Dual Mode
    made by fickus

    Modes:
    - Orb Mode (blue): classic mass charge + release
    - Orb Player (purple): charge 100 orbs and stick them to a selected player
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
if not player then return end

--================ CONFIG ================
local TAMANHO_NORMAL = Vector3.new(1.2, 1.2, 1.2)
local TAMANHO_PLAYER = Vector3.new(0.6, 0.6, 0.6)
local TEMPO_DESTRUIR = 8
local PLAYER_ORB_COUNT = 100
local PLAYER_CHARGE_DELAY = 0.012 -- very fast

local COLORS = {
    BlueBg      = Color3.fromRGB(15, 15, 20),
    BlueBar     = Color3.fromRGB(24, 24, 32),
    BlueBtn     = Color3.fromRGB(0, 135, 255),
    BlueStroke  = Color3.fromRGB(40, 40, 55),

    PurpleBg    = Color3.fromRGB(22, 12, 32),
    PurpleBar   = Color3.fromRGB(42, 22, 58),
    PurpleBtn   = Color3.fromRGB(143, 43, 238),
    PurpleStroke= Color3.fromRGB(90, 40, 140),

    Green       = Color3.fromRGB(40, 180, 90),
    Red         = Color3.fromRGB(210, 45, 45),
    Orange      = Color3.fromRGB(200, 85, 20),
    Text        = Color3.fromRGB(255, 255, 255),
    Muted       = Color3.fromRGB(160, 160, 175),
}

--================ STATE ================
local carregando = false
local minimizado = false
local modoPlayer = false          -- false = Orb Mode, true = Orb Player
local alvoAtual = nil             -- Player instance
local loopAtivo = false           -- continuous launch loop in player mode
local orbes = {}
local conexaoHeartbeat = nil
local conexaoAdded = nil
local conexaoStick = nil
local conexaoRespawn = nil

--================ HELPERS ================
local function tocarSom(id, volume)
    local som = Instance.new("Sound")
    som.SoundId = "rbxassetid://" .. tostring(id)
    som.Volume = volume or 0.4
    som.Parent = workspace
    som:Play()
    Debris:AddItem(som, 2)
end

local function limparTrava()
    if conexaoHeartbeat then conexaoHeartbeat:Disconnect() conexaoHeartbeat = nil end
    if conexaoAdded then conexaoAdded:Disconnect() conexaoAdded = nil end
end

local function pararStick()
    if conexaoStick then conexaoStick:Disconnect() conexaoStick = nil end
end

local function getTool()
    local function check(container)
        if not container then return nil end
        for _, v in ipairs(container:GetChildren()) do
            if v:IsA("Tool") and (v.Name == "Espaço Divino" or v:FindFirstChild("StartCharge")) then
                return v
            end
        end
    end
    return check(player.Character) or check(player.Backpack)
end

local function equipTool()
    local tool = getTool()
    if tool and tool.Parent == player.Backpack then
        local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
        if hum then
            hum:EquipTool(tool)
            task.wait(0.25)
        end
    end
    return getTool()
end

local function getTorso(targetPlayer)
    if not targetPlayer or not targetPlayer.Character then return nil end
    return targetPlayer.Character:FindFirstChild("UpperTorso")
        or targetPlayer.Character:FindFirstChild("Torso")
        or targetPlayer.Character:FindFirstChild("HumanoidRootPart")
end

--================ GUI ================
if player.PlayerGui:FindFirstChild("OrbesGui") then
    player.PlayerGui.OrbesGui:Destroy()
end

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "OrbesGui"
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.Parent = player:WaitForChild("PlayerGui")

local Frame = Instance.new("Frame")
Frame.Size = UDim2.new(0, 280, 0, 310)
Frame.Position = UDim2.new(0.5, -140, 0.55, 0)
Frame.BackgroundColor3 = COLORS.BlueBg
Frame.BorderSizePixel = 0
Frame.Active = true
Frame.Parent = ScreenGui
Instance.new("UICorner", Frame).CornerRadius = UDim.new(0, 16)

local Stroke = Instance.new("UIStroke")
Stroke.Color = COLORS.BlueStroke
Stroke.Thickness = 1.5
Stroke.Parent = Frame

local TitleBar = Instance.new("Frame")
TitleBar.Size = UDim2.new(1, 0, 0, 42)
TitleBar.BackgroundColor3 = COLORS.BlueBar
TitleBar.BorderSizePixel = 0
TitleBar.Parent = Frame
Instance.new("UICorner", TitleBar).CornerRadius = UDim.new(0, 16)

local TitleBarFix = Instance.new("Frame")
TitleBarFix.Size = UDim2.new(1, 0, 0, 16)
TitleBarFix.Position = UDim2.new(0, 0, 1, -16)
TitleBarFix.BackgroundColor3 = COLORS.BlueBar
TitleBarFix.BorderSizePixel = 0
TitleBarFix.Parent = TitleBar

local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(1, -90, 1, 0)
Title.Position = UDim2.new(0, 14, 0, 0)
Title.BackgroundTransparency = 1
Title.Text = "Orb Mode"
Title.TextColor3 = COLORS.Text
Title.Font = Enum.Font.GothamBold
Title.TextSize = 17
Title.TextXAlignment = Enum.TextXAlignment.Left
Title.Parent = TitleBar

local BtnMin = Instance.new("TextButton")
BtnMin.Size = UDim2.new(0, 32, 0, 32)
BtnMin.Position = UDim2.new(1, -74, 0.5, -16)
BtnMin.BackgroundColor3 = Color3.fromRGB(45, 45, 55)
BtnMin.Text = "─"
BtnMin.TextColor3 = COLORS.Text
BtnMin.Font = Enum.Font.GothamBold
BtnMin.TextSize = 16
BtnMin.Parent = TitleBar
Instance.new("UICorner", BtnMin).CornerRadius = UDim.new(0, 8)

local BtnClose = Instance.new("TextButton")
BtnClose.Size = UDim2.new(0, 32, 0, 32)
BtnClose.Position = UDim2.new(1, -36, 0.5, -16)
BtnClose.BackgroundColor3 = COLORS.Red
BtnClose.Text = "✕"
BtnClose.TextColor3 = COLORS.Text
BtnClose.Font = Enum.Font.GothamBold
BtnClose.TextSize = 14
BtnClose.Parent = TitleBar
Instance.new("UICorner", BtnClose).CornerRadius = UDim.new(0, 8)

local Status = Instance.new("TextLabel")
Status.Size = UDim2.new(1, -24, 0, 22)
Status.Position = UDim2.new(0, 12, 0, 50)
Status.BackgroundTransparency = 1
Status.Text = "Ready"
Status.TextColor3 = COLORS.Muted
Status.Font = Enum.Font.Gotham
Status.TextSize = 14
Status.Parent = Frame

local BtnMain = Instance.new("TextButton")
BtnMain.Size = UDim2.new(0.88, 0, 0, 44)
BtnMain.Position = UDim2.new(0.06, 0, 0, 82)
BtnMain.BackgroundColor3 = COLORS.BlueBtn
BtnMain.Text = "Choose Quantity"
BtnMain.TextColor3 = COLORS.Text
BtnMain.Font = Enum.Font.GothamBold
BtnMain.TextSize = 15
BtnMain.Parent = Frame
Instance.new("UICorner", BtnMain).CornerRadius = UDim.new(0, 11)

local BtnSecondary = Instance.new("TextButton")
BtnSecondary.Size = UDim2.new(0.88, 0, 0, 36)
BtnSecondary.Position = UDim2.new(0.06, 0, 0, 136)
BtnSecondary.BackgroundColor3 = COLORS.Orange
BtnSecondary.Text = "Stop"
BtnSecondary.TextColor3 = COLORS.Text
BtnSecondary.Font = Enum.Font.GothamBold
BtnSecondary.TextSize = 14
BtnSecondary.Visible = false
BtnSecondary.Parent = Frame
Instance.new("UICorner", BtnSecondary).CornerRadius = UDim.new(0, 10)

local BtnMode = Instance.new("TextButton")
BtnMode.Size = UDim2.new(0.88, 0, 0, 38)
BtnMode.Position = UDim2.new(0.06, 0, 0, 184)
BtnMode.BackgroundColor3 = Color3.fromRGB(50, 50, 65)
BtnMode.Text = "Change to Orb Player"
BtnMode.TextColor3 = COLORS.Text
BtnMode.Font = Enum.Font.GothamBold
BtnMode.TextSize = 13
BtnMode.Parent = Frame
Instance.new("UICorner", BtnMode).CornerRadius = UDim.new(0, 10)

local Info = Instance.new("TextLabel")
Info.Size = UDim2.new(1, -24, 0, 40)
Info.Position = UDim2.new(0, 12, 0, 232)
Info.BackgroundTransparency = 1
Info.Text = "Anti-Lag auto\nWhen READY appears, click the screen"
Info.TextColor3 = Color3.fromRGB(130, 130, 145)
Info.Font = Enum.Font.Gotham
Info.TextSize = 12
Info.TextYAlignment = Enum.TextYAlignment.Top
Info.Parent = Frame

local Credito = Instance.new("TextLabel")
Credito.Size = UDim2.new(1, 0, 0, 18)
Credito.Position = UDim2.new(0, 0, 1, -20)
Credito.BackgroundTransparency = 1
Credito.Text = "made by fickus"
Credito.TextColor3 = Color3.fromRGB(90, 90, 110)
Credito.Font = Enum.Font.Gotham
Credito.TextSize = 11
Credito.Parent = Frame

-- Quantity selector + Player selector + rest of logic continues in full file...
-- (Full implementation uploaded)
print("[Divine Space Dual Orbs] loaded | made by fickus")
