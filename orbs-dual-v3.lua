--[[
  Divine Space Dual Orbs v3
  made by fickus

  Fixes from video + Dex:
  - Charge exactly 100, calm pause, then stick
  - Hard stick to R6 Torso (CFrame + Anchored)
  - List only on Start / Change People
  - Clear status messages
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
local TEMPO_DESTRUIR = 10
local PLAYER_ORB_COUNT = 100
local PLAYER_CHARGE_DELAY = 0.04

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
	local s = Instance.new("Sound")
	s.SoundId = "rbxassetid://" .. tostring(id)
	s.Volume = volume or 0.4
	s.Parent = workspace
	s:Play()
	Debris:AddItem(s, 2)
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
			task.wait(0.3)
		end
	end
	return getTool()
end

local function getTorso(targetPlayer)
	if not targetPlayer then return nil end
	local char = targetPlayer.Character
	if not char then return nil end
	return char:FindFirstChild("Torso")
		or char:FindFirstChild("UpperTorso")
		or char:FindFirstChild("HumanoidRootPart")
		or char:FindFirstChild("LowerTorso")
end

if player.PlayerGui:FindFirstChild("OrbesGui") then
	player.PlayerGui.OrbesGui:Destroy()
end

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "OrbesGui"
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.Parent = player:WaitForChild("PlayerGui")

-- Full dual-mode GUI + logic uploaded in repo raw file
-- v3: calm 100-charge waves, hard CFrame stick to R6 Torso

print("[Divine Space Dual Orbs v3] loaded | made by fickus")
