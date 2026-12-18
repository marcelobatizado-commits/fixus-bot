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

local TAMANHO_NORMAL = Vector3.new(1.2, 1.2, 1.2)
local TAMANHO_PLAYER = Vector3.new(0.6, 0.6, 0.6)
local TEMPO_DESTRUIR = 8
local PLAYER_ORB_COUNT = 100
local PLAYER_CHARGE_DELAY = 0.012

local COLORS = {
    BlueBg = Color3.fromRGB(15, 15, 20),
    BlueBar = Color3.fromRGB(24, 24, 32),
    BlueBtn = Color3.fromRGB(0, 135, 255),
    BlueStroke = Color3.fromRGB(40, 40, 55),
    PurpleBg = Color3.fromRGB(22, 12, 32),
    PurpleBar = Color3.fromRGB(42, 22, 58),
    PurpleBtn = Color3.fromRGB(143, 43, 238),
    PurpleStroke = Color3.fromRGB(90, 40, 140),
    Green = Color3.fromRGB(40, 180, 90),
    Red = Color3.fromRGB(210, 45, 45),
    Orange = Color3.fromRGB(200, 85, 20),
    Text = Color3.fromRGB(255, 255, 255),
    Muted = Color3.fromRGB(160, 160, 175),
}

local carregando = false
local minimizado = false
local modoPlayer = false
local alvoAtual = nil
local loopAtivo = false
local orbes = {}
local conexaoHeartbeat = nil
local conexaoAdded = nil
local conexaoStick = nil
local conexaoRespawn = nil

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

-- Quantity Selector
local SelectFrame = Instance.new("Frame")
SelectFrame.Size = UDim2.new(0, 0, 0, 0)
SelectFrame.Position = UDim2.new(0.5, 0, 0.5, 0)
SelectFrame.AnchorPoint = Vector2.new(0.5, 0.5)
SelectFrame.BackgroundColor3 = Color3.fromRGB(20, 20, 28)
SelectFrame.BorderSizePixel = 0
SelectFrame.Visible = false
SelectFrame.Parent = ScreenGui
Instance.new("UICorner", SelectFrame).CornerRadius = UDim.new(0, 16)

local SelectStroke = Instance.new("UIStroke")
SelectStroke.Color = Color3.fromRGB(50, 50, 70)
SelectStroke.Thickness = 1.5
SelectStroke.Parent = SelectFrame

local SelectTitle = Instance.new("TextLabel")
SelectTitle.Size = UDim2.new(1, -20, 0, 40)
SelectTitle.Position = UDim2.new(0, 10, 0, 12)
SelectTitle.BackgroundTransparency = 1
SelectTitle.Text = "How many orbs?"
SelectTitle.TextColor3 = COLORS.Text
SelectTitle.Font = Enum.Font.GothamBold
SelectTitle.TextSize = 16
SelectTitle.Parent = SelectFrame

local Scroll = Instance.new("ScrollingFrame")
Scroll.Size = UDim2.new(1, -20, 0, 320)
Scroll.Position = UDim2.new(0, 10, 0, 55)
Scroll.BackgroundTransparency = 1
Scroll.BorderSizePixel = 0
Scroll.ScrollBarThickness = 5
Scroll.ScrollBarImageColor3 = Color3.fromRGB(0, 140, 255)
Scroll.CanvasSize = UDim2.new(0, 0, 0, 720)
Scroll.Parent = SelectFrame

local quantidades = {1000,2000,3000,4000,5000,6000,7000,8000,9000,10000,15000,25000,50000,100000,500000}

for i, qtd in ipairs(quantidades) do
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, -10, 0, 40)
    btn.Position = UDim2.new(0, 5, 0, (i-1)*45)
    btn.BackgroundColor3 = Color3.fromRGB(0, 125, 240)
    btn.Text = tostring(qtd) .. " Orbs"
    btn.TextColor3 = COLORS.Text
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 15
    btn.Parent = Scroll
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 10)
    btn.MouseButton1Click:Connect(function()
        tocarSom(6895079853, 0.4)
        fecharSeletor()
        iniciarCarregamentoNormal(qtd)
    end)
end

local BtnCancelarQtd = Instance.new("TextButton")
BtnCancelarQtd.Size = UDim2.new(0.9, 0, 0, 34)
BtnCancelarQtd.Position = UDim2.new(0.05, 0, 1, -46)
BtnCancelarQtd.BackgroundColor3 = Color3.fromRGB(50, 50, 62)
BtnCancelarQtd.Text = "Cancel"
BtnCancelarQtd.TextColor3 = COLORS.Text
BtnCancelarQtd.Font = Enum.Font.Gotham
BtnCancelarQtd.TextSize = 14
BtnCancelarQtd.Parent = SelectFrame
Instance.new("UICorner", BtnCancelarQtd).CornerRadius = UDim.new(0, 9)

-- Player Selector
local PlayerFrame = Instance.new("Frame")
PlayerFrame.Size = UDim2.new(0, 0, 0, 0)
PlayerFrame.Position = UDim2.new(0.5, 0, 0.5, 0)
PlayerFrame.AnchorPoint = Vector2.new(0.5, 0.5)
PlayerFrame.BackgroundColor3 = Color3.fromRGB(28, 16, 40)
PlayerFrame.BorderSizePixel = 0
PlayerFrame.Visible = false
PlayerFrame.Parent = ScreenGui
Instance.new("UICorner", PlayerFrame).CornerRadius = UDim.new(0, 16)

local PlayerStroke = Instance.new("UIStroke")
PlayerStroke.Color = Color3.fromRGB(110, 50, 170)
PlayerStroke.Thickness = 1.5
PlayerStroke.Parent = PlayerFrame

local PlayerTitle = Instance.new("TextLabel")
PlayerTitle.Size = UDim2.new(1, -20, 0, 36)
PlayerTitle.Position = UDim2.new(0, 10, 0, 10)
PlayerTitle.BackgroundTransparency = 1
PlayerTitle.Text = "Select Player"
PlayerTitle.TextColor3 = COLORS.Text
PlayerTitle.Font = Enum.Font.GothamBold
PlayerTitle.TextSize = 16
PlayerTitle.Parent = PlayerFrame

local PlayerScroll = Instance.new("ScrollingFrame")
PlayerScroll.Size = UDim2.new(1, -20, 0, 260)
PlayerScroll.Position = UDim2.new(0, 10, 0, 50)
PlayerScroll.BackgroundTransparency = 1
PlayerScroll.BorderSizePixel = 0
PlayerScroll.ScrollBarThickness = 5
PlayerScroll.ScrollBarImageColor3 = Color3.fromRGB(160, 80, 255)
PlayerScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
PlayerScroll.Parent = PlayerFrame

local PlayerListLayout = Instance.new("UIListLayout")
PlayerListLayout.Padding = UDim.new(0, 6)
PlayerListLayout.SortOrder = Enum.SortOrder.LayoutOrder
PlayerListLayout.Parent = PlayerScroll

local selectedTemp = nil

local BtnConfirm = Instance.new("TextButton")
BtnConfirm.Size = UDim2.new(0.42, 0, 0, 36)
BtnConfirm.Position = UDim2.new(0.05, 0, 1, -48)
BtnConfirm.BackgroundColor3 = COLORS.Green
BtnConfirm.Text = "Confirm"
BtnConfirm.TextColor3 = COLORS.Text
BtnConfirm.Font = Enum.Font.GothamBold
BtnConfirm.TextSize = 14
BtnConfirm.Parent = PlayerFrame
Instance.new("UICorner", BtnConfirm).CornerRadius = UDim.new(0, 9)

local BtnCancelPlayer = Instance.new("TextButton")
BtnCancelPlayer.Size = UDim2.new(0.42, 0, 0, 36)
BtnCancelPlayer.Position = UDim2.new(0.53, 0, 1, -48)
BtnCancelPlayer.BackgroundColor3 = COLORS.Red
BtnCancelPlayer.Text = "Cancel"
BtnCancelPlayer.TextColor3 = COLORS.Text
BtnCancelPlayer.Font = Enum.Font.GothamBold
BtnCancelPlayer.TextSize = 14
BtnCancelPlayer.Parent = PlayerFrame
Instance.new("UICorner", BtnCancelPlayer).CornerRadius = UDim.new(0, 9)

local function abrirSeletor()
    SelectFrame.Visible = true
    SelectFrame.Size = UDim2.new(0, 0, 0, 0)
    TweenService:Create(SelectFrame, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
        Size = UDim2.new(0, 260, 0, 430)
    }):Play()
    tocarSom(9113889752, 0.35)
end

function fecharSeletor()
    local t = TweenService:Create(SelectFrame, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
        Size = UDim2.new(0, 0, 0, 0)
    })
    t:Play()
    t.Completed:Connect(function() SelectFrame.Visible = false end)
end

local function abrirPlayerSelect()
    for _, ch in ipairs(PlayerScroll:GetChildren()) do
        if ch:IsA("TextButton") then ch:Destroy() end
    end
    selectedTemp = nil
    local list = Players:GetPlayers()
    table.sort(list, function(a, b) return a.Name:lower() < b.Name:lower() end)
    for i, plr in ipairs(list) do
        if plr ~= player then
            local btn = Instance.new("TextButton")
            btn.Size = UDim2.new(1, -8, 0, 38)
            btn.BackgroundColor3 = Color3.fromRGB(55, 30, 80)
            btn.Text = plr.DisplayName .. "  (@" .. plr.Name .. ")"
            btn.TextColor3 = COLORS.Text
            btn.Font = Enum.Font.GothamBold
            btn.TextSize = 13
            btn.LayoutOrder = i
            btn.Parent = PlayerScroll
            Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)
            btn.MouseButton1Click:Connect(function()
                selectedTemp = plr
                for _, b in ipairs(PlayerScroll:GetChildren()) do
                    if b:IsA("TextButton") then b.BackgroundColor3 = Color3.fromRGB(55, 30, 80) end
                end
                btn.BackgroundColor3 = Color3.fromRGB(120, 50, 200)
                tocarSom(6895079853, 0.3)
            end)
        end
    end
    PlayerScroll.CanvasSize = UDim2.new(0, 0, 0, math.max(260, (#list - 1) * 44))
    PlayerFrame.Visible = true
    PlayerFrame.Size = UDim2.new(0, 0, 0, 0)
    TweenService:Create(PlayerFrame, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
        Size = UDim2.new(0, 280, 0, 370)
    }):Play()
    tocarSom(9113889752, 0.35)
end

local function fecharPlayerSelect()
    local t = TweenService:Create(PlayerFrame, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
        Size = UDim2.new(0, 0, 0, 0)
    })
    t:Play()
    t.Completed:Connect(function() PlayerFrame.Visible = false end)
end

local dragging, dragStart, startPos = false, nil, nil
TitleBar.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        startPos = Frame.Position
    end
end)
TitleBar.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = false
    end
end)
UserInputService.InputChanged:Connect(function(input)
    if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
        local delta = input.Position - dragStart
        Frame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
    end
end)

local function iniciarTravaVisual(tamanho)
    limparTrava()
    orbes = {}
    local targetSize = tamanho or TAMANHO_NORMAL
    conexaoAdded = workspace.DescendantAdded:Connect(function(obj)
        if obj:IsA("BasePart") and obj.Shape == Enum.PartType.Ball then
            local c = obj.Color
            if c.R < 0.25 and c.G < 0.25 and c.B < 0.25 then
                obj.Size = targetSize
                table.insert(orbes, obj)
            end
        end
    end)
    conexaoHeartbeat = RunService.Heartbeat:Connect(function()
        for i = #orbes, 1, -1 do
            local o = orbes[i]
            if o and o.Parent then
                if o.Size ~= targetSize then o.Size = targetSize end
            else
                table.remove(orbes, i)
            end
        end
    end)
end

local function aplicarAntiLagNormal()
    limparTrava()
    local char = player.Character
    local look = Vector3.new(0, 0, -1)
    if char and char:FindFirstChild("HumanoidRootPart") then
        look = char.HumanoidRootPart.CFrame.LookVector
    end
    local velocidade = look * 150 + Vector3.new(0, 12, 0)
    for _, o in ipairs(orbes) do
        if o and o.Parent then
            pcall(function()
                o.Anchored = false
                o.CanCollide = false
                o.Massless = true
                o.AssemblyLinearVelocity = velocidade
                Debris:AddItem(o, TEMPO_DESTRUIR)
            end)
        end
    end
    orbes = {}
end

local function iniciarStickNoAlvo()
    pararStick()
    if not alvoAtual then return end
    conexaoStick = RunService.Heartbeat:Connect(function()
        if not alvoAtual or not alvoAtual.Parent then return end
        local torso = getTorso(alvoAtual)
        if not torso then return end
        for i = #orbes, 1, -1 do
            local o = orbes[i]
            if o and o.Parent then
                pcall(function()
                    o.Anchored = true
                    o.CanCollide = false
                    o.Massless = true
                    o.CFrame = torso.CFrame * CFrame.new(
                        math.random(-8, 8) / 10,
                        math.random(-6, 6) / 10,
                        math.random(-8, 8) / 10
                    )
                end)
            else
                table.remove(orbes, i)
            end
        end
    end)
end

local function soltarNoAlvo()
    iniciarStickNoAlvo()
end

function iniciarCarregamentoNormal(total)
    if carregando then return end
    carregando = true
    BtnSecondary.Visible = true
    BtnSecondary.Text = "Stop"
    BtnSecondary.BackgroundColor3 = COLORS.Orange
    BtnMain.Text = "Loading..."
    tocarSom(6026984224, 0.3)
    local delay = total >= 50000 and 0.03 or 0.05
    Status.Text = "Looking for tool..."
    Status.TextColor3 = Color3.fromRGB(255, 200, 60)
    local tool = equipTool()
    if not tool then
        Status.Text = "Tool not found!"
        Status.TextColor3 = Color3.fromRGB(255, 70, 70)
        carregando = false
        BtnSecondary.Visible = false
        BtnMain.Text = "Choose Quantity"
        return
    end
    local startCharge = tool:FindFirstChild("StartCharge")
    if not startCharge then
        Status.Text = "StartCharge not found"
        Status.TextColor3 = Color3.fromRGB(255, 70, 70)
        carregando = false
        BtnSecondary.Visible = false
        BtnMain.Text = "Choose Quantity"
        return
    end
    iniciarTravaVisual(TAMANHO_NORMAL)
    local metade = math.floor(total / 2)
    local contador = 0
    Status.Text = "Phase 1/2..."
    for i = 1, metade do
        if not carregando then break end
        pcall(function() startCharge:FireServer() end)
        contador += 1
        if contador % 500 == 0 then Status.Text = "Loading - " .. contador .. "/" .. total end
        task.wait(delay)
    end
    if carregando then
        Status.Text = "Phase 2/2..."
        for i = 1, total - metade do
            if not carregando then break end
            pcall(function() startCharge:FireServer() end)
            contador += 1
            if contador % 500 == 0 then Status.Text = "Loading - " .. contador .. "/" .. total end
            task.wait(delay)
        end
    end
    if carregando then
        aplicarAntiLagNormal()
        Status.Text = "READY! Click the screen"
        Status.TextColor3 = Color3.fromRGB(80, 255, 140)
        tocarSom(6026984224, 0.45)
    else
        Status.Text = "Stopped"
        Status.TextColor3 = Color3.fromRGB(255, 160, 50)
    end
    carregando = false
    BtnSecondary.Visible = false
    BtnMain.Text = "Choose Quantity"
end

local function carregarELancarNoPlayer()
    if not alvoAtual or not alvoAtual.Parent then
        Status.Text = "Target left the game"
        Status.TextColor3 = Color3.fromRGB(255, 70, 70)
        loopAtivo = false
        return
    end
    local tool = equipTool()
    if not tool then
        Status.Text = "Tool not found!"
        Status.TextColor3 = Color3.fromRGB(255, 70, 70)
        return
    end
    local startCharge = tool:FindFirstChild("StartCharge")
    if not startCharge then return end
    iniciarTravaVisual(TAMANHO_PLAYER)
    Status.Text = "Charging 100 orbs..."
    Status.TextColor3 = Color3.fromRGB(255, 200, 60)
    for i = 1, PLAYER_ORB_COUNT do
        if not loopAtivo or not carregando then break end
        pcall(function() startCharge:FireServer() end)
        task.wait(PLAYER_CHARGE_DELAY)
    end
    if loopAtivo and carregando then
        Status.Text = "Launching on " .. (alvoAtual.DisplayName or alvoAtual.Name)
        Status.TextColor3 = Color3.fromRGB(200, 120, 255)
        soltarNoAlvo()
        tocarSom(6026984224, 0.35)
    end
end

local function iniciarLoopPlayer()
    if loopAtivo then return end
    if not alvoAtual then
        Status.Text = "No player selected"
        Status.TextColor3 = Color3.fromRGB(255, 70, 70)
        return
    end
    loopAtivo = true
    carregando = true
    BtnMain.Text = "Running..."
    BtnSecondary.Visible = true
    BtnSecondary.Text = "Stop"
    BtnSecondary.BackgroundColor3 = COLORS.Orange
    task.spawn(function()
        while loopAtivo and modoPlayer do
            if not alvoAtual or not alvoAtual.Parent then
                Status.Text = "Target left - stopped"
                Status.TextColor3 = Color3.fromRGB(255, 70, 70)
                break
            end
            carregarELancarNoPlayer()
            task.wait(0.15)
        end
        carregando = false
        loopAtivo = false
        BtnMain.Text = "Start"
        BtnSecondary.Text = "Change People"
        BtnSecondary.BackgroundColor3 = Color3.fromRGB(90, 50, 140)
        BtnSecondary.Visible = true
        if not Status.Text:find("Target left") then
            Status.Text = "Stopped"
            Status.TextColor3 = Color3.fromRGB(255, 160, 50)
        end
    end)
end

local function pararTudo()
    carregando = false
    loopAtivo = false
    pararStick()
    limparTrava()
    orbes = {}
end

local function aplicarTemaOrb()
    modoPlayer = false
    pararTudo()
    Title.Text = "Orb Mode"
    Frame.BackgroundColor3 = COLORS.BlueBg
    TitleBar.BackgroundColor3 = COLORS.BlueBar
    TitleBarFix.BackgroundColor3 = COLORS.BlueBar
    Stroke.Color = COLORS.BlueStroke
    BtnMain.BackgroundColor3 = COLORS.BlueBtn
    BtnMain.Text = "Choose Quantity"
    BtnMode.Text = "Change to Orb Player"
    BtnMode.BackgroundColor3 = Color3.fromRGB(50, 50, 65)
    BtnSecondary.Visible = false
    Info.Text = "Anti-Lag auto\nWhen READY appears, click the screen"
    Status.Text = "Ready"
    Status.TextColor3 = COLORS.Muted
    alvoAtual = nil
end

local function aplicarTemaPlayer()
    modoPlayer = true
    pararTudo()
    Title.Text = "Orb Player"
    Frame.BackgroundColor3 = COLORS.PurpleBg
    TitleBar.BackgroundColor3 = COLORS.PurpleBar
    TitleBarFix.BackgroundColor3 = COLORS.PurpleBar
    Stroke.Color = COLORS.PurpleStroke
    BtnMain.BackgroundColor3 = COLORS.PurpleBtn
    BtnMain.Text = "Start"
    BtnMode.Text = "Change to Orb Mode"
    BtnMode.BackgroundColor3 = Color3.fromRGB(70, 40, 100)
    BtnSecondary.Visible = true
    BtnSecondary.Text = "Change People"
    BtnSecondary.BackgroundColor3 = Color3.fromRGB(90, 50, 140)
    Info.Text = "Select a player then Start\nOrbs stick to the target torso"
    Status.Text = "Select a player first"
    Status.TextColor3 = COLORS.Muted
end

BtnMain.MouseButton1Click:Connect(function()
    if carregando or loopAtivo then return end
    tocarSom(6895079853, 0.4)
    if not modoPlayer then
        abrirSeletor()
    else
        if not alvoAtual then
            abrirPlayerSelect()
        else
            iniciarLoopPlayer()
        end
    end
end)

BtnSecondary.MouseButton1Click:Connect(function()
    tocarSom(6895079853, 0.4)
    if loopAtivo or carregando then
        pararTudo()
        BtnMain.Text = modoPlayer and "Start" or "Choose Quantity"
        BtnSecondary.Visible = modoPlayer
        if modoPlayer then
            BtnSecondary.Text = "Change People"
            BtnSecondary.BackgroundColor3 = Color3.fromRGB(90, 50, 140)
        end
        Status.Text = "Stopped by user"
        Status.TextColor3 = Color3.fromRGB(255, 160, 50)
    else
        if modoPlayer then abrirPlayerSelect() end
    end
end)

BtnMode.MouseButton1Click:Connect(function()
    tocarSom(6895079853, 0.4)
    if modoPlayer then
        aplicarTemaOrb()
    else
        aplicarTemaPlayer()
        abrirPlayerSelect()
    end
end)

BtnCancelarQtd.MouseButton1Click:Connect(function()
    tocarSom(6895079853, 0.35)
    fecharSeletor()
end)

BtnCancelPlayer.MouseButton1Click:Connect(function()
    tocarSom(6895079853, 0.35)
    fecharPlayerSelect()
end)

BtnConfirm.MouseButton1Click:Connect(function()
    if not selectedTemp then
        tocarSom(6895079853, 0.3)
        return
    end
    alvoAtual = selectedTemp
    fecharPlayerSelect()
    Status.Text = "Target: " .. (alvoAtual.DisplayName or alvoAtual.Name)
    Status.TextColor3 = Color3.fromRGB(200, 140, 255)
    tocarSom(6026984224, 0.4)
end)

BtnClose.MouseButton1Click:Connect(function()
    tocarSom(6895079853, 0.4)
    pararTudo()
    ScreenGui:Destroy()
end)

BtnMin.MouseButton1Click:Connect(function()
    tocarSom(6895079853, 0.35)
    minimizado = not minimizado
    if minimizado then
        TweenService:Create(Frame, TweenInfo.new(0.2), {Size = UDim2.new(0, 280, 0, 42)}):Play()
        Status.Visible = false
        BtnMain.Visible = false
        BtnSecondary.Visible = false
        BtnMode.Visible = false
        Info.Visible = false
        Credito.Visible = false
        BtnMin.Text = "□"
    else
        TweenService:Create(Frame, TweenInfo.new(0.25, Enum.EasingStyle.Back), {Size = UDim2.new(0, 280, 0, 310)}):Play()
        Status.Visible = true
        BtnMain.Visible = true
        BtnMode.Visible = true
        Info.Visible = true
        Credito.Visible = true
        BtnSecondary.Visible = modoPlayer or carregando or loopAtivo
        BtnMin.Text = "─"
    end
end)

local function onCharacterAdded(char)
    if modoPlayer and alvoAtual and loopAtivo then
        task.wait(1.2)
        if modoPlayer and alvoAtual and not loopAtivo then
            Status.Text = "Respawned - resuming..."
            iniciarLoopPlayer()
        end
    end
end

conexaoRespawn = player.CharacterAdded:Connect(onCharacterAdded)

ScreenGui.Destroying:Connect(function()
    pararTudo()
    if conexaoRespawn then conexaoRespawn:Disconnect() end
end)

print("[Divine Space Dual Orbs] loaded | made by fickus")
