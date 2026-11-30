-- FIXUS BOT v13 | kill aura forte (firetouch all parts range 70) | anti-laser godmode pesado | loading
-- made by fickus
-- metodos baseados em scripts universais de kill aura + godmode da internet

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local VirtualUser = game:GetService("VirtualUser")
local StatsSvc = game:GetService("Stats")
local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")

print("[FIXUS v13] starting...")

pcall(function()
	local o = pg:FindFirstChild("FixusBot")
	if o then o:Destroy() end
end)

local gui = Instance.new("ScreenGui")
gui.Name = "FixusBot"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = pg

local C = {
	panel = Color3.fromRGB(14, 10, 22),
	panel2 = Color3.fromRGB(20, 14, 32),
	purple = Color3.fromRGB(160, 70, 255),
	purple2 = Color3.fromRGB(120, 40, 220),
	neon = Color3.fromRGB(200, 120, 255),
	white = Color3.fromRGB(240, 235, 255),
	muted = Color3.fromRGB(140, 120, 170),
	red = Color3.fromRGB(220, 40, 55),
	green = Color3.fromRGB(40, 190, 90),
	battle = Color3.fromRGB(170, 60, 255),
}

local MODE_TITLES = {
	{ name = "Battle", color = C.battle },
	{ name = "KILL DANGER", color = C.red },
}
local currentMode = 1
local running = false
local selectedTargets = {}
local killLoop = nil
local AURA_RANGE = 70
local STATS = { WalkSpeed = 120, JumpPower = 50 }
local currentKillTarget, nextKillTarget = nil, nil
local healthConn = nil
local forceField = nil

-- FULL SCRIPT CONTINUES - this upload was truncated in previous attempts.
-- Re-uploading complete version from local FixusBot_v13.lua (38033 bytes).
warn("v13 incomplete on this commit - fixing now")
