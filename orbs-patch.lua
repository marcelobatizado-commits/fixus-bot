--[[
  Patch for orbs-dual-v1
  made by fickus

  Fixes:
  - Auto-equip tool every wave
  - Charge exactly 100, hold stick ~3s, then next wave (no infinite spam)
  - R6 Torso first
  - Harder stick (RenderStepped + Anchored)
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")

local player = Players.LocalPlayer
if not player then return end

task.wait(0.3)

local gui = player.PlayerGui:FindFirstChild("OrbesGui")
if not gui then
	warn("[orbs patch] OrbesGui not found - run the main loadstring first")
	return
end

local PLAYER_ORB_COUNT = 100
local PLAYER_CHARGE_DELAY = 0.04

local function getTool()
	local function check(container)
		if not container then return nil end
		for _, v in ipairs(container:GetChildren()) do
			if v:IsA("Tool") and (v.Name == "Espa\u00e7o Divino" or v:FindFirstChild("StartCharge")) then
				return v
			end
		end
	end
	return check(player.Character) or check(player.Backpack)
end

local function equipTool()
	local tool = getTool()
	if not tool then return nil end
	if tool.Parent == player.Backpack then
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if hum then
			pcall(function() hum:EquipTool(tool) end)
			task.wait(0.35)
		end
	end
	tool = getTool()
	if tool and tool.Parent == player.Backpack then
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if hum then
			pcall(function() hum:EquipTool(tool) end)
			task.wait(0.25)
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

local frame = gui:FindFirstChildOfClass("Frame")
if not frame then
	warn("[orbs patch] Frame not found")
	return
end

local statusLabel = nil
local btnMain = nil
local btnSecondary = nil
local titleLabel = nil
for _, d in ipairs(frame:GetDescendants()) do
	if d:IsA("TextLabel") and (d.Text == "Orb Player" or d.Text == "Orb Mode") then
		titleLabel = d
	end
end
for _, d in ipairs(frame:GetChildren()) do
	if d:IsA("TextLabel") and d.Position.Y.Offset >= 45 and d.Position.Y.Offset <= 55 then
		statusLabel = d
	end
	if d:IsA("TextButton") and (d.Text == "Start" or d.Text == "Choose Quantity" or d.Text == "Running...") then
		btnMain = d
	end
	if d:IsA("TextButton") and (d.Text == "Stop" or d.Text == "Change People") then
		btnSecondary = d
	end
end

local orbes = {}
local stickConn = nil
local addedConn = nil
local sizeConn = nil
local loopAtivo = false
local alvoAtual = nil

local function setStatus(text, color)
	if statusLabel then
		statusLabel.Text = text
		if color then statusLabel.TextColor3 = color end
	end
end

local function limparTrava()
	if addedConn then addedConn:Disconnect() addedConn = nil end
	if sizeConn then sizeConn:Disconnect() sizeConn = nil end
end

local function pararStick()
	if stickConn then stickConn:Disconnect() stickConn = nil end
end

local function iniciarTrava(tamanho)
	limparTrava()
	orbes = {}
	local targetSize = tamanho or Vector3.new(0.6, 0.6, 0.6)
	addedConn = workspace.DescendantAdded:Connect(function(obj)
		if obj:IsA("BasePart") and obj.Shape == Enum.PartType.Ball then
			local c = obj.Color
			if c.R < 0.25 and c.G < 0.25 and c.B < 0.25 then
				pcall(function()
					obj.Size = targetSize
					obj.CanCollide = false
					obj.Massless = true
				end)
				table.insert(orbes, obj)
			end
		end
	end)
	sizeConn = RunService.Heartbeat:Connect(function()
		for i = #orbes, 1, -1 do
			local o = orbes[i]
			if o and o.Parent then
				if o.Size ~= targetSize then pcall(function() o.Size = targetSize end) end
			else
				table.remove(orbes, i)
			end
		end
	end)
end

local function iniciarStick(target)
	pararStick()
	if not target then return end
	stickConn = RunService.RenderStepped:Connect(function()
		if not target or not target.Parent then return end
		local torso = getTorso(target)
		if not torso then return end
		local pos = torso.Position
		for i = #orbes, 1, -1 do
			local o = orbes[i]
			if o and o.Parent then
				pcall(function()
					o.Anchored = true
					o.CanCollide = false
					o.Massless = true
					o.AssemblyLinearVelocity = Vector3.zero
					o.AssemblyAngularVelocity = Vector3.zero
					local ox = (math.random() - 0.5) * 1.2
					local oy = (math.random() - 0.5) * 1.0
					local oz = (math.random() - 0.5) * 1.2
					o.CFrame = CFrame.new(pos + Vector3.new(ox, oy, oz))
				end)
			else
				table.remove(orbes, i)
			end
		end
	end)
end

local function umaOnda(target)
	if not target or not target.Parent then return false end
	local tool = equipTool()
	if not tool then
		setStatus("Tool not found!", Color3.fromRGB(255, 70, 70))
		return false
	end
	local startCharge = tool:FindFirstChild("StartCharge")
	if not startCharge then
		setStatus("StartCharge missing", Color3.fromRGB(255, 70, 70))
		return false
	end

	iniciarTrava(Vector3.new(0.6, 0.6, 0.6))
	setStatus("Charging 100...", Color3.fromRGB(255, 200, 60))

	for i = 1, PLAYER_ORB_COUNT do
		if not loopAtivo then return false end
		pcall(function() startCharge:FireServer() end)
		if i % 20 == 0 then
			setStatus("Charging " .. i .. "/100", Color3.fromRGB(255, 200, 60))
		end
		task.wait(PLAYER_CHARGE_DELAY)
	end

	if not loopAtivo then return false end
	setStatus("Waiting orbs...", Color3.fromRGB(255, 200, 60))
	task.wait(0.5)

	if not loopAtivo then return false end
	setStatus("Sticking to " .. (target.DisplayName or target.Name), Color3.fromRGB(200, 120, 255))
	iniciarStick(target)

	local hold = 0
	while loopAtivo and hold < 3.0 do
		task.wait(0.1)
		hold += 0.1
	end

	pararStick()
	for _, o in ipairs(orbes) do
		if o and o.Parent then
			pcall(function()
				o.Anchored = false
				Debris:AddItem(o, 4)
			end)
		end
	end
	orbes = {}
	limparTrava()
	return true
end

local function startLoop(target)
	if loopAtivo then return end
	if not target then
		setStatus("No player selected", Color3.fromRGB(255, 70, 70))
		return
	end
	alvoAtual = target
	loopAtivo = true
	if btnMain then btnMain.Text = "Running..." end
	if btnSecondary then
		btnSecondary.Visible = true
		btnSecondary.Text = "Stop"
		btnSecondary.BackgroundColor3 = Color3.fromRGB(200, 85, 20)
	end

	task.spawn(function()
		while loopAtivo do
			if not alvoAtual or not alvoAtual.Parent then
				setStatus("Target left - stopped", Color3.fromRGB(255, 70, 70))
				break
			end
			local ok = umaOnda(alvoAtual)
			if not ok or not loopAtivo then break end
			setStatus("Next wave soon...", Color3.fromRGB(160, 160, 175))
			task.wait(0.8)
		end
		loopAtivo = false
		pararStick()
		limparTrava()
		if btnMain then btnMain.Text = "Start" end
		if btnSecondary then
			btnSecondary.Text = "Change People"
			btnSecondary.BackgroundColor3 = Color3.fromRGB(90, 50, 140)
			btnSecondary.Visible = true
		end
		if statusLabel and not tostring(statusLabel.Text):find("Target left") then
			setStatus("Stopped", Color3.fromRGB(255, 160, 50))
		end
	end)
end

local function stopLoop()
	loopAtivo = false
	pararStick()
	limparTrava()
	orbes = {}
	setStatus("Stopped by user", Color3.fromRGB(255, 160, 50))
	if btnMain then btnMain.Text = "Start" end
	if btnSecondary then
		btnSecondary.Text = "Change People"
		btnSecondary.BackgroundColor3 = Color3.fromRGB(90, 50, 140)
	end
end

local function getTargetFromStatus()
	if not statusLabel then return nil end
	local t = statusLabel.Text
	if t:find("Target:") then
		local name = t:gsub("Target:%s*", ""):gsub("%s+$", "")
		for _, plr in ipairs(Players:GetPlayers()) do
			if plr.DisplayName == name or plr.Name == name then
				return plr
			end
		end
	end
	return alvoAtual
end

if btnMain then
	btnMain.MouseButton1Click:Connect(function()
		task.wait(0.05)
		local isPlayer = titleLabel and titleLabel.Text == "Orb Player"
		if not isPlayer then return end
		if loopAtivo then return end
		local target = getTargetFromStatus()
		if target then
			startLoop(target)
		end
	end)
end

if btnSecondary then
	btnSecondary.MouseButton1Click:Connect(function()
		if loopAtivo then
			stopLoop()
		end
	end)
end

print("[orbs patch v3] applied | auto-equip + calm 100 waves + hard Torso stick | made by fickus")
