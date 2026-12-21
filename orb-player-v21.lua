--[[ Orb Player Only v21 | made by fickus
  FIXED full rewrite based on working chase (v5.1-click video behavior)
  - orbs FLY toward target then swarm/stick and fling/kill
  - CanCollide true, size 0.80 locked
  - stop = unequip tool + destroy all (no giant orb / no mass release)
  - works with speed/fly (snap + velocity + RenderStepped)
  - player list draggable
  - GUI + charge + stop bugs cleaned
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local VirtualInputManager = game:GetService("VirtualInputManager")

local player = Players.LocalPlayer
if not player then
	warn("[OrbPlayer] no LocalPlayer")
	return
end

local COUNT = 1000
local SIZE = Vector3.new(0.80, 0.80, 0.80)
local STICK_TIME = 4.0
local CHASE_SPEED = 600

local orbes = {}
local stickConn = nil
local stickRender = nil
local addedConn = nil
local sizeConn = nil
local loopAtivo = false
local charging = false
local alvo = nil

local dragging = false
local dragStart = nil
local startPos = nil
local listDragging = false
local listDragStart = nil
local listStartPos = nil

local function sound(id, vol)
	local s = Instance.new("Sound")
	s.SoundId = "rbxassetid://" .. tostring(id)
	s.Volume = vol or 0.4
	s.Parent = workspace
	s:Play()
	Debris:AddItem(s, 2)
end

local function getTool()
	local function check(container)
		if not container then return nil end
		for _, v in ipairs(container:GetChildren()) do
			if v:IsA("Tool") and v:FindFirstChild("StartCharge") then
				return v
			end
		end
		return nil
	end
	return check(player.Character) or check(player.Backpack)
end

local function equipTool()
	local tool = getTool()
	if not tool then return nil end
	for _ = 1, 4 do
		if tool and tool.Parent == player.Backpack then
			local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
			if hum then
				pcall(function()
					hum:EquipTool(tool)
				end)
				task.wait(0.15)
			end
		end
		tool = getTool()
		if tool and tool.Parent ~= player.Backpack then
			return tool
		end
	end
	return getTool()
end

local function unequipTool()
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if hum then
		pcall(function()
			hum:UnequipTools()
		end)
	end
	local tool = getTool()
	if tool then
		pcall(function()
			tool:Deactivate()
		end)
	end
end

local function getTorso(plr)
	if not plr then return nil end
	local char = plr.Character
	if not char then return nil end
	return char:FindFirstChild("HumanoidRootPart")
		or char:FindFirstChild("Torso")
		or char:FindFirstChild("UpperTorso")
		or char:FindFirstChild("LowerTorso")
end

local function clearTrack()
	if addedConn then
		addedConn:Disconnect()
		addedConn = nil
	end
	if sizeConn then
		sizeConn:Disconnect()
		sizeConn = nil
	end
end

local function stopStick()
	if stickConn then
		stickConn:Disconnect()
		stickConn = nil
	end
	if stickRender then
		pcall(function()
			RunService:UnbindFromRenderStep("OrbPlayerStick")
		end)
		stickRender = nil
	end
end

local function isOrbPart(obj)
	if not obj or not obj:IsA("BasePart") then return false end
	if obj.Shape ~= Enum.PartType.Ball then return false end
	local c = obj.Color
	return c.R < 0.30 and c.G < 0.30 and c.B < 0.30
end

local function claimOrb(obj)
	pcall(function()
		obj.Size = SIZE
		obj.CanCollide = true
		obj.Massless = true
		obj.Anchored = false
		obj.CustomPhysicalProperties = PhysicalProperties.new(0.7, 0.5, 0, 1, 1)
	end)
	pcall(function()
		obj:SetNetworkOwner(player)
	end)
	pcall(function()
		if sethiddenproperty then
			sethiddenproperty(obj, "NetworkIsSleeping", false)
		end
	end)
end

local function destroyAllOrbs()
	for i = #orbes, 1, -1 do
		local o = orbes[i]
		if o then
			pcall(function()
				o.Anchored = true
				o.CanCollide = false
				o.AssemblyLinearVelocity = Vector3.zero
				o:Destroy()
			end)
		end
	end
	orbes = {}
	pcall(function()
		for _, obj in ipairs(workspace:GetDescendants()) do
			if isOrbPart(obj) then
				pcall(function()
					obj.Anchored = true
					obj.CanCollide = false
					obj:Destroy()
				end)
			end
		end
	end)
end

local function startTrack()
	clearTrack()
	orbes = {}
	addedConn = workspace.DescendantAdded:Connect(function(obj)
		if isOrbPart(obj) then
			claimOrb(obj)
			table.insert(orbes, obj)
		end
	end)
	sizeConn = RunService.Heartbeat:Connect(function()
		for i = #orbes, 1, -1 do
			local o = orbes[i]
			if o and o.Parent then
				pcall(function()
					if (o.Size - SIZE).Magnitude > 0.05 then
						o.Size = SIZE
					end
					o.CanCollide = true
					o.Massless = true
					o:SetNetworkOwner(player)
				end)
			else
				table.remove(orbes, i)
			end
		end
	end)
end

local function autoRelease(tool)
	if not tool then return end
	for _ = 1, 5 do
		pcall(function()
			tool:Activate()
		end)
		task.wait(0.025)
	end
	pcall(function()
		tool:Deactivate()
	end)
	task.wait(0.02)
	pcall(function()
		tool:Activate()
	end)
	pcall(function()
		local cam = workspace.CurrentCamera
		local vp = cam and cam.ViewportSize or Vector2.new(500, 500)
		local x = vp.X / 2
		local y = vp.Y / 2
		VirtualInputManager:SendMouseButtonEvent(x, y, 0, true, game, 1)
		task.wait(0.035)
		VirtualInputManager:SendMouseButtonEvent(x, y, 0, false, game, 1)
	end)
	pcall(function()
		local cam = workspace.CurrentCamera
		local vp = cam and cam.ViewportSize or Vector2.new(500, 500)
		local x = vp.X / 2
		local y = vp.Y / 2
		VirtualInputManager:SendTouchEvent(0, true, x, y, game)
		task.wait(0.035)
		VirtualInputManager:SendTouchEvent(0, false, x, y, game)
	end)
end

local function chaseStep(target)
	if not target or not target.Parent then return end
	local torso = getTorso(target)
	if not torso then return end
	local pos = torso.Position
	local tVel = Vector3.zero
	pcall(function()
		tVel = torso.AssemblyLinearVelocity
	end)
	pcall(function()
		local hum = target.Character and target.Character:FindFirstChildOfClass("Humanoid")
		if hum then
			local extra = hum.MoveDirection * math.max(hum.WalkSpeed, 16)
			if extra.Magnitude > tVel.Magnitude * 0.8 then
				tVel = tVel:Lerp(extra, 0.5)
			end
		end
	end)

	for i = #orbes, 1, -1 do
		local o = orbes[i]
		if o and o.Parent then
			pcall(function()
				o:SetNetworkOwner(player)
				o.Anchored = false
				o.CanCollide = true
				o.Massless = true
				if (o.Size - SIZE).Magnitude > 0.05 then
					o.Size = SIZE
				end

				local op = o.Position
				local delta = pos - op
				local dist = delta.Magnitude

				local ox = (math.random() - 0.5) * 1.1
				local oy = (math.random() - 0.5) * 0.9
				local oz = (math.random() - 0.5) * 1.1
				local goal = pos + Vector3.new(ox, oy, oz)

				if dist > 50 then
					o.CFrame = CFrame.new(goal)
					o.AssemblyLinearVelocity = tVel
					o.AssemblyAngularVelocity = Vector3.zero
				elseif dist > 12 then
					local lead = tVel * math.clamp(dist / CHASE_SPEED, 0, 0.4)
					local dir = (goal + lead - op)
					if dir.Magnitude > 0.05 then
						o.AssemblyLinearVelocity = dir.Unit * CHASE_SPEED + tVel
					end
					o.CFrame = CFrame.new(op:Lerp(goal, 0.22))
				elseif dist > 2.5 then
					if delta.Magnitude > 0.05 then
						o.AssemblyLinearVelocity = delta.Unit * (CHASE_SPEED * 1.35) + tVel
					end
					o.CFrame = CFrame.new(op:Lerp(goal, 0.4))
				else
					o.CFrame = CFrame.new(goal)
					local shove = (pos - o.Position)
					if shove.Magnitude > 0.01 then
						o.AssemblyLinearVelocity = tVel + shove.Unit * 40 + Vector3.new(
						(math.random() - 0.5) * 25,
						(math.random() - 0.5) * 15,
						(math.random() - 0.5) * 25
					)
					else
						o.AssemblyLinearVelocity = tVel + Vector3.new(
						(math.random() - 0.5) * 30,
						(math.random() - 0.5) * 20,
						(math.random() - 0.5) * 30
					)
					end
					o.AssemblyAngularVelocity = Vector3.zero
				end
			end)
		else
			table.remove(orbes, i)
		end
	end
end

local function startStick(target)
	stopStick()
	stickConn = RunService.Heartbeat:Connect(function()
		chaseStep(target)
	end)
	pcall(function()
		RunService:BindToRenderStep("OrbPlayerStick", Enum.RenderPriority.Last.Value, function()
			chaseStep(target)
		end)
		stickRender = true
	end)
end

local old = player.PlayerGui:FindFirstChild("OrbPlayerOnly")
if old then
	old:Destroy()
end

local sg = Instance.new("ScreenGui")
sg.Name = "OrbPlayerOnly"
sg.ResetOnSpawn = false
sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
sg.DisplayOrder = 999
sg.Parent = player:WaitForChild("PlayerGui")

local frame = Instance.new("Frame")
frame.Name = "Main"
frame.Size = UDim2.new(0, 260, 0, 200)
frame.Position = UDim2.new(0.5, -130, 0.4, 0)
frame.BackgroundColor3 = Color3.fromRGB(22, 12, 32)
frame.BorderSizePixel = 0
frame.Active = true
frame.Parent = sg

local corner1 = Instance.new("UICorner")
corner1.CornerRadius = UDim.new(0, 14)
corner1.Parent = frame

local stroke = Instance.new("UIStroke")
stroke.Color = Color3.fromRGB(90, 40, 140)
stroke.Thickness = 1.5
stroke.Parent = frame

local bar = Instance.new("Frame")
bar.Name = "TitleBar"
bar.Size = UDim2.new(1, 0, 0, 36)
bar.BackgroundColor3 = Color3.fromRGB(42, 22, 58)
bar.BorderSizePixel = 0
bar.Parent = frame

local corner2 = Instance.new("UICorner")
corner2.CornerRadius = UDim.new(0, 14)
corner2.Parent = bar

local barFix = Instance.new("Frame")
barFix.Size = UDim2.new(1, 0, 0, 12)
barFix.Position = UDim2.new(0, 0, 1, -12)
barFix.BackgroundColor3 = Color3.fromRGB(42, 22, 58)
barFix.BorderSizePixel = 0
barFix.Parent = bar

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -44, 1, 0)
title.Position = UDim2.new(0, 12, 0, 0)
title.BackgroundTransparency = 1
title.Text = "Orb Player v21"
title.TextColor3 = Color3.fromRGB(255, 255, 255)
title.Font = Enum.Font.GothamBold
title.TextSize = 15
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = bar

local btnClose = Instance.new("TextButton")
btnClose.Size = UDim2.new(0, 28, 0, 28)
btnClose.Position = UDim2.new(1, -32, 0.5, -14)
btnClose.BackgroundColor3 = Color3.fromRGB(210, 45, 45)
btnClose.Text = "X"
btnClose.TextColor3 = Color3.fromRGB(255, 255, 255)
btnClose.Font = Enum.Font.GothamBold
btnClose.TextSize = 13
btnClose.Parent = bar

local corner3 = Instance.new("UICorner")
corner3.CornerRadius = UDim.new(0, 7)
corner3.Parent = btnClose

local status = Instance.new("TextLabel")
status.Name = "Status"
status.Size = UDim2.new(1, -20, 0, 20)
status.Position = UDim2.new(0, 10, 0, 44)
status.BackgroundTransparency = 1
status.Text = "Select a player"
status.TextColor3 = Color3.fromRGB(160, 160, 175)
status.Font = Enum.Font.Gotham
status.TextSize = 13
status.Parent = frame

local btnPick = Instance.new("TextButton")
btnPick.Name = "BtnPick"
btnPick.Size = UDim2.new(0.9, 0, 0, 36)
btnPick.Position = UDim2.new(0.05, 0, 0, 72)
btnPick.BackgroundColor3 = Color3.fromRGB(90, 50, 140)
btnPick.Text = "Choose Player"
btnPick.TextColor3 = Color3.fromRGB(255, 255, 255)
btnPick.Font = Enum.Font.GothamBold
btnPick.TextSize = 14
btnPick.Parent = frame

local corner4 = Instance.new("UICorner")
corner4.CornerRadius = UDim.new(0, 9)
corner4.Parent = btnPick

local btnStart = Instance.new("TextButton")
btnStart.Name = "BtnStart"
btnStart.Size = UDim2.new(0.9, 0, 0, 40)
btnStart.Position = UDim2.new(0.05, 0, 0, 118)
btnStart.BackgroundColor3 = Color3.fromRGB(143, 43, 238)
btnStart.Text = "Start"
btnStart.TextColor3 = Color3.fromRGB(255, 255, 255)
btnStart.Font = Enum.Font.GothamBold
btnStart.TextSize = 15
btnStart.Parent = frame

local corner5 = Instance.new("UICorner")
corner5.CornerRadius = UDim.new(0, 9)
corner5.Parent = btnStart

local credit = Instance.new("TextLabel")
credit.Size = UDim2.new(1, 0, 0, 16)
credit.Position = UDim2.new(0, 0, 1, -20)
credit.BackgroundTransparency = 1
credit.Text = "made by fickus | v21"
credit.TextColor3 = Color3.fromRGB(90, 90, 110)
credit.Font = Enum.Font.Gotham
credit.TextSize = 11
credit.Parent = frame

local listF = Instance.new("Frame")
listF.Name = "PlayerList"
listF.Size = UDim2.new(0, 0, 0, 0)
listF.Position = UDim2.new(0.5, 0, 0.5, 0)
listF.AnchorPoint = Vector2.new(0.5, 0.5)
listF.BackgroundColor3 = Color3.fromRGB(28, 16, 40)
listF.BorderSizePixel = 0
listF.Visible = false
listF.Active = true
listF.Parent = sg

local corner6 = Instance.new("UICorner")
corner6.CornerRadius = UDim.new(0, 14)
corner6.Parent = listF

local listStroke = Instance.new("UIStroke")
listStroke.Color = Color3.fromRGB(110, 50, 170)
listStroke.Thickness = 1.5
listStroke.Parent = listF

local listBar = Instance.new("Frame")
listBar.Name = "ListTitleBar"
listBar.Size = UDim2.new(1, 0, 0, 36)
listBar.BackgroundColor3 = Color3.fromRGB(42, 22, 58)
listBar.BorderSizePixel = 0
listBar.Parent = listF

local listBarCorner = Instance.new("UICorner")
listBarCorner.CornerRadius = UDim.new(0, 14)
listBarCorner.Parent = listBar

local listBarFix = Instance.new("Frame")
listBarFix.Size = UDim2.new(1, 0, 0, 12)
listBarFix.Position = UDim2.new(0, 0, 1, -12)
listBarFix.BackgroundColor3 = Color3.fromRGB(42, 22, 58)
listBarFix.BorderSizePixel = 0
listBarFix.Parent = listBar

local listTitle = Instance.new("TextLabel")
listTitle.Size = UDim2.new(1, -16, 1, 0)
listTitle.Position = UDim2.new(0, 8, 0, 0)
listTitle.BackgroundTransparency = 1
listTitle.Text = "Select Player  (drag)"
listTitle.TextColor3 = Color3.fromRGB(255, 255, 255)
listTitle.Font = Enum.Font.GothamBold
listTitle.TextSize = 15
listTitle.TextXAlignment = Enum.TextXAlignment.Left
listTitle.Parent = listBar

local scroll = Instance.new("ScrollingFrame")
scroll.Size = UDim2.new(1, -16, 0, 220)
scroll.Position = UDim2.new(0, 8, 0, 44)
scroll.BackgroundTransparency = 1
scroll.BorderSizePixel = 0
scroll.ScrollBarThickness = 4
scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
scroll.Parent = listF

local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 5)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = scroll

local btnConfirm = Instance.new("TextButton")
btnConfirm.Size = UDim2.new(0.42, 0, 0, 32)
btnConfirm.Position = UDim2.new(0.05, 0, 1, -42)
btnConfirm.BackgroundColor3 = Color3.fromRGB(40, 180, 90)
btnConfirm.Text = "Confirm"
btnConfirm.TextColor3 = Color3.fromRGB(255, 255, 255)
btnConfirm.Font = Enum.Font.GothamBold
btnConfirm.TextSize = 13
btnConfirm.Parent = listF

local corner7 = Instance.new("UICorner")
corner7.CornerRadius = UDim.new(0, 8)
corner7.Parent = btnConfirm

local btnCancel = Instance.new("TextButton")
btnCancel.Size = UDim2.new(0.42, 0, 0, 32)
btnCancel.Position = UDim2.new(0.53, 0, 1, -42)
btnCancel.BackgroundColor3 = Color3.fromRGB(210, 45, 45)
btnCancel.Text = "Cancel"
btnCancel.TextColor3 = Color3.fromRGB(255, 255, 255)
btnCancel.Font = Enum.Font.GothamBold
btnCancel.TextSize = 13
btnCancel.Parent = listF

local corner8 = Instance.new("UICorner")
corner8.CornerRadius = UDim.new(0, 8)
corner8.Parent = btnCancel

local tempPick = nil

local function rebuildList()
	for _, ch in ipairs(scroll:GetChildren()) do
		if ch:IsA("TextButton") then
			ch:Destroy()
		end
	end
	local list = Players:GetPlayers()
	table.sort(list, function(a, b)
		return a.Name:lower() < b.Name:lower()
	end)
	local n = 0
	for i, plr in ipairs(list) do
		if plr ~= player then
			n = n + 1
			local b = Instance.new("TextButton")
			b.Size = UDim2.new(1, -6, 0, 34)
			b.BackgroundColor3 = (tempPick == plr) and Color3.fromRGB(120, 50, 200) or Color3.fromRGB(55, 30, 80)
			b.Text = plr.DisplayName .. " (@" .. plr.Name .. ")"
			b.TextColor3 = Color3.fromRGB(255, 255, 255)
			b.Font = Enum.Font.GothamBold
			b.TextSize = 12
			b.LayoutOrder = i
			b.Parent = scroll
			local bc = Instance.new("UICorner")
			bc.CornerRadius = UDim.new(0, 7)
			bc.Parent = b
			b.MouseButton1Click:Connect(function()
				tempPick = plr
				for _, x in ipairs(scroll:GetChildren()) do
					if x:IsA("TextButton") then
						x.BackgroundColor3 = Color3.fromRGB(55, 30, 80)
					end
				end
				b.BackgroundColor3 = Color3.fromRGB(120, 50, 200)
			end)
		end
	end
	scroll.CanvasSize = UDim2.new(0, 0, 0, n * 39)
end

local function openList()
	rebuildList()
	listF.Visible = true
	listF.Size = UDim2.new(0, 0, 0, 0)
	local goalsOpen = { Size = UDim2.new(0, 280, 0, 320) }
	local tw = TweenService:Create(listF, TweenInfo.new(0.18), goalsOpen)
	tw:Play()
end

local function closeList()
	local goalsClose = { Size = UDim2.new(0, 0, 0, 0) }
	local tw = TweenService:Create(listF, TweenInfo.new(0.15), goalsClose)
	tw:Play()
	tw.Completed:Connect(function()
		listF.Visible = false
	end)
end

local function cancelCharge(tool)
	charging = false
	unequipTool()
	destroyAllOrbs()
	clearTrack()
	stopStick()
end

local function oneWave(target)
	local tool = equipTool()
	if not tool then
		status.Text = "Tool not found!"
		status.TextColor3 = Color3.fromRGB(255, 70, 70)
		return false
	end
	local sc = tool:FindFirstChild("StartCharge")
	if not sc then
		status.Text = "StartCharge missing"
		status.TextColor3 = Color3.fromRGB(255, 70, 70)
		return false
	end

	startTrack()
	charging = true
	status.Text = "Charging " .. tostring(COUNT) .. "..."
	status.TextColor3 = Color3.fromRGB(255, 200, 60)

	for i = 1, COUNT do
		if not loopAtivo then
			cancelCharge(tool)
			return false
		end
		pcall(function()
			sc:FireServer()
		end)
		if i % 50 == 0 then
			status.Text = "Charging " .. tostring(i) .. "/" .. tostring(COUNT)
			task.wait()
		end
	end

	charging = false

	if not loopAtivo then
		cancelCharge(tool)
		return false
	end

	status.Text = "Auto releasing..."
	status.TextColor3 = Color3.fromRGB(255, 200, 60)
	task.wait(0.06)
	if not loopAtivo then
		cancelCharge(tool)
		return false
	end
	autoRelease(tool)
	task.wait(0.1)
	if not loopAtivo then
		cancelCharge(tool)
		return false
	end
	autoRelease(tool)
	task.wait(0.08)

	if not loopAtivo then
		cancelCharge(tool)
		return false
	end

	pcall(function()
		for _, obj in ipairs(workspace:GetDescendants()) do
			if isOrbPart(obj) then
				local found = false
				for _, o in ipairs(orbes) do
					if o == obj then found = true break end
				end
				if not found then
					claimOrb(obj)
					table.insert(orbes, obj)
				end
			end
		end
	end)

	status.Text = "Chasing " .. (target.DisplayName or target.Name)
	status.TextColor3 = Color3.fromRGB(200, 120, 255)
	startStick(target)

	local hold = 0
	while loopAtivo and hold < STICK_TIME do
		task.wait(0.1)
		hold = hold + 0.1
	end

	stopStick()
	destroyAllOrbs()
	clearTrack()
	return true
end

local function stopLoop()
	loopAtivo = false
	charging = false
	stopStick()
	unequipTool()
	destroyAllOrbs()
	clearTrack()
	status.Text = "Stopped"
	status.TextColor3 = Color3.fromRGB(255, 160, 50)
	btnStart.Text = "Start"
	btnPick.Text = "Choose Player"
	btnPick.BackgroundColor3 = Color3.fromRGB(90, 50, 140)
end

local function startLoop()
	if not alvo or not alvo.Parent then
		status.Text = "Select a player first"
		status.TextColor3 = Color3.fromRGB(255, 160, 50)
		return
	end
	if loopAtivo then
		return
	end
	loopAtivo = true
	btnStart.Text = "Running..."
	btnPick.Text = "Stop"
	btnPick.BackgroundColor3 = Color3.fromRGB(210, 45, 45)
	task.spawn(function()
		while loopAtivo do
			if not alvo or not alvo.Parent then
				status.Text = "Target left"
				status.TextColor3 = Color3.fromRGB(255, 70, 70)
				break
			end
			if not oneWave(alvo) or not loopAtivo then
				break
			end
			status.Text = "Next wave..."
			status.TextColor3 = Color3.fromRGB(160, 160, 175)
			task.wait(0.3)
		end
		loopAtivo = false
		charging = false
		stopStick()
		unequipTool()
		destroyAllOrbs()
		clearTrack()
		btnStart.Text = "Start"
		btnPick.Text = "Choose Player"
		btnPick.BackgroundColor3 = Color3.fromRGB(90, 50, 140)
		local t = tostring(status.Text)
		if not string.find(t, "Target left") and not string.find(t, "Stopped") then
			status.Text = "Stopped"
			status.TextColor3 = Color3.fromRGB(255, 160, 50)
		end
	end)
end

btnPick.MouseButton1Click:Connect(function()
	sound(6895079853, 0.35)
	if loopAtivo then
		stopLoop()
	else
		openList()
	end
end)

btnStart.MouseButton1Click:Connect(function()
	sound(6895079853, 0.35)
	if loopAtivo then
		return
	end
	startLoop()
end)

btnConfirm.MouseButton1Click:Connect(function()
	if not tempPick then
		return
	end
	alvo = tempPick
	closeList()
	status.Text = "Target: " .. (alvo.DisplayName or alvo.Name)
	status.TextColor3 = Color3.fromRGB(200, 140, 255)
	sound(6026984224, 0.4)
end)

btnCancel.MouseButton1Click:Connect(function()
	sound(6895079853, 0.3)
	closeList()
end)

btnClose.MouseButton1Click:Connect(function()
	stopLoop()
	sg:Destroy()
end)

bar.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		dragging = true
		dragStart = input.Position
		startPos = frame.Position
	end
end)

bar.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		dragging = false
	end
end)

listBar.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		listDragging = true
		listDragStart = input.Position
		listStartPos = listF.Position
	end
end)

listBar.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		listDragging = false
	end
end)

UserInputService.InputChanged:Connect(function(input)
	if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
		local d = input.Position - dragStart
		frame.Position = UDim2.new(
			startPos.X.Scale,
			startPos.X.Offset + d.X,
			startPos.Y.Scale,
			startPos.Y.Offset + d.Y
		)
	end
	if listDragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
		local d = input.Position - listDragStart
		listF.Position = UDim2.new(
			listStartPos.X.Scale,
			listStartPos.X.Offset + d.X,
			listStartPos.Y.Scale,
			listStartPos.Y.Offset + d.Y
		)
	end
end)

print("[Orb Player Only v21] loaded | chase+swarm+fling | size 0.80 | stop unequips | made by fickus")
