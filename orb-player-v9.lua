--[[ Orb Player Only v9 | made by fickus
  - 1000 orbs, all launched at target
  - fling: orbs inside HRP/Torso + high velocity
  - STOP kills loop + destroys every tracked orb immediately
  - soft anti-lag (no map color kill)
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local VIM = game:GetService("VirtualInputManager")

local player = Players.LocalPlayer
if not player then return end

pcall(function()
	local gs = UserSettings():GetService("UserGameSettings")
end)

local COUNT = 1000
local SIZE = Vector3.new(0.8, 0.8, 0.8)
local STICK_TIME = 4.5
local BATCH = 150

local orbes = {}
local stickConn = nil
local addedConn = nil
local sizeConn = nil
local loopAtivo = false
local charging = false
local alvo = nil
local dragging = false
local dragStart = nil
local startPos = nil
local charConn = nil
local updateCursor = 1
local batchCursor = 1

local function sound(id, vol)
	local s = Instance.new("Sound")
	s.SoundId = "rbxassetid://" .. tostring(id)
	s.Volume = vol or 0.3
	s.Parent = workspace
	s:Play()
	Debris:AddItem(s, 2)
end

local function getTool()
	local function check(c)
		if not c then return nil end
		for _, v in ipairs(c:GetChildren()) do
			if v:IsA("Tool") and v:FindFirstChild("StartCharge") then return v end
		end
		return nil
	end
	return check(player.Character) or check(player.Backpack)
end

local function equipTool()
	local tool = getTool()
	if not tool then return nil end
	for _ = 1, 5 do
		if tool and tool.Parent == player.Backpack then
			local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
			if hum then
				pcall(function() hum:EquipTool(tool) end)
				task.wait(0.1)
			end
		end
		tool = getTool()
		if tool and tool.Parent ~= player.Backpack then return tool end
		task.wait(0.06)
	end
	return getTool()
end

local function getFlingPart(plr)
	if not plr then return nil end
	local char = plr.Character
	if not char then return nil end
	return char:FindFirstChild("HumanoidRootPart")
		or char:FindFirstChild("Torso")
		or char:FindFirstChild("UpperTorso")
		or char:FindFirstChild("LowerTorso")
end

local function destroyAllOrbs()
	for _, o in ipairs(orbes) do
		if o then
			pcall(function()
				o.CanCollide = false
				o.AssemblyLinearVelocity = Vector3.zero
				o.AssemblyAngularVelocity = Vector3.zero
				o:Destroy()
			end)
		end
	end
	orbes = {}
	pcall(function()
		for _, obj in ipairs(workspace:GetDescendants()) do
			if obj:IsA("BasePart") and obj.Shape == Enum.PartType.Ball then
				local c = obj.Color
				if c.R < 0.28 and c.G < 0.28 and c.B < 0.28 then
					pcall(function() obj:Destroy() end)
				end
			end
		end
	end)
end

local function clearTrack()
	if addedConn then addedConn:Disconnect() addedConn = nil end
	if sizeConn then sizeConn:Disconnect() sizeConn = nil end
end

local function stopStick()
	if stickConn then stickConn:Disconnect() stickConn = nil end
end

local function setupOrb(obj)
	pcall(function()
		obj.Size = SIZE
		obj.Anchored = false
		obj.CastShadow = false
		obj.CanQuery = false
		obj.Material = Enum.Material.SmoothPlastic
		obj.CanCollide = true
		obj.CanTouch = true
		obj.Massless = false
		obj.CustomPhysicalProperties = PhysicalProperties.new(6, 0.5, 0.15, 1, 1)
	end)
	pcall(function() obj:SetNetworkOwner(player) end)
	pcall(function()
		if sethiddenproperty then sethiddenproperty(obj, "NetworkIsSleeping", false) end
	end)
end

local function claimOrb(obj)
	if not obj or not obj.Parent then return end
	setupOrb(obj)
	table.insert(orbes, obj)
end

local function startTrack()
	clearTrack()
	orbes = {}
	updateCursor = 1
	batchCursor = 1
	addedConn = workspace.DescendantAdded:Connect(function(obj)
		if not loopAtivo then return end
		if obj:IsA("BasePart") and obj.Shape == Enum.PartType.Ball then
			local c = obj.Color
			if c.R < 0.28 and c.G < 0.28 and c.B < 0.28 then claimOrb(obj) end
		end
	end)
	task.spawn(function()
		for _, obj in ipairs(workspace:GetDescendants()) do
			if not loopAtivo then break end
			if obj:IsA("BasePart") and obj.Shape == Enum.PartType.Ball then
				local c = obj.Color
				if c.R < 0.28 and c.G < 0.28 and c.B < 0.28 then
					local ok = true
					for _, e in ipairs(orbes) do if e == obj then ok = false break end end
					if ok then claimOrb(obj) end
				end
			end
		end
	end)
	sizeConn = RunService.Heartbeat:Connect(function()
		if not loopAtivo then return end
		local n = #orbes
		if n == 0 then return end
		local s = updateCursor
		local fin = math.min(s + 40, n)
		for i = s, fin do
			local o = orbes[i]
			if o and o.Parent and o.Size ~= SIZE then pcall(function() o.Size = SIZE end) end
		end
		updateCursor = fin >= n and 1 or (fin + 1)
	end)
end

local function autoRelease(tool)
	if not tool then return end
	pcall(function() tool:Activate() end)
	task.wait(0.03)
	local cam = workspace.CurrentCamera
	local vx, vy = 0, 0
	if cam then vx = cam.ViewportSize.X * 0.5 vy = cam.ViewportSize.Y * 0.5 end
	pcall(function() VIM:SendMouseButtonEvent(vx, vy, 0, true, game, 1) end)
	task.wait(0.04)
	pcall(function() VIM:SendMouseButtonEvent(vx, vy, 0, false, game, 1) end)
	task.wait(0.03)
	pcall(function() tool:Activate() end)
	pcall(function() if mouse1click then mouse1click() end end)
end

local function startStick(target)
	stopStick()
	local t = 0
	batchCursor = 1
	stickConn = RunService.Heartbeat:Connect(function(dt)
		if not loopAtivo then return end
		t = t + dt
		if not target or not target.Parent then return end
		local root = getFlingPart(target)
		if not root then return end
		local center = root.Position
		local tVel = Vector3.zero
		pcall(function() tVel = root.AssemblyLinearVelocity end)
		local n = #orbes
		if n == 0 then return end
		local i = batchCursor
		local count = 0
		while count < BATCH and count < n do
			if i > n then i = 1 end
			local o = orbes[i]
			if o and o.Parent then
				pcall(function()
					setupOrb(o)
					local dist = (center - o.Position).Magnitude
					if dist > 25 then
						o.CFrame = CFrame.new(center)
						o.AssemblyLinearVelocity = tVel
					elseif dist > 2 then
						local dir = center - o.Position
						if dir.Magnitude > 0.05 then
							o.AssemblyLinearVelocity = dir.Unit * 700 + tVel
						end
						o.CFrame = CFrame.new(o.Position:Lerp(center, 0.65))
					else
						local jitter = Vector3.new((math.random() - 0.5) * 0.35, (math.random() - 0.5) * 0.35, (math.random() - 0.5) * 0.35)
						o.CFrame = CFrame.new(center + jitter)
						o.CanCollide = true
						o.Massless = false
						local spin = 10000 + math.random(0, 5000)
						o.AssemblyAngularVelocity = Vector3.new(spin, spin, spin)
						o.AssemblyLinearVelocity = Vector3.new((math.random() - 0.5) * 12000, math.random() * 6000 + 2500, (math.random() - 0.5) * 12000)
					end
				end)
			end
			count = count + 1
			i = i + 1
		end
		batchCursor = i > n and 1 or i
		if t % 1 < dt then
			for j = n, 1, -1 do
				if not orbes[j] or not orbes[j].Parent then table.remove(orbes, j) end
			end
		end
	end)
end

local old = player.PlayerGui:FindFirstChild("OrbPlayerOnly")
if old then old:Destroy() end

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
Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 14)
local stroke = Instance.new("UIStroke", frame)
stroke.Color = Color3.fromRGB(90, 40, 140)
stroke.Thickness = 1.5

local bar = Instance.new("Frame")
bar.Name = "TitleBar"
bar.Size = UDim2.new(1, 0, 0, 36)
bar.BackgroundColor3 = Color3.fromRGB(42, 22, 58)
bar.BorderSizePixel = 0
bar.Parent = frame
Instance.new("UICorner", bar).CornerRadius = UDim.new(0, 14)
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
title.Text = "Orb Player"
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
Instance.new("UICorner", btnClose).CornerRadius = UDim.new(0, 7)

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
Instance.new("UICorner", btnPick).CornerRadius = UDim.new(0, 9)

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
Instance.new("UICorner", btnStart).CornerRadius = UDim.new(0, 9)

local credit = Instance.new("TextLabel")
credit.Size = UDim2.new(1, 0, 0, 16)
credit.Position = UDim2.new(0, 0, 1, -20)
credit.BackgroundTransparency = 1
credit.Text = "made by fickus"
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
listF.Parent = sg
Instance.new("UICorner", listF).CornerRadius = UDim.new(0, 14)
local listStroke = Instance.new("UIStroke", listF)
listStroke.Color = Color3.fromRGB(110, 50, 170)
listStroke.Thickness = 1.5

local listTitle = Instance.new("TextLabel")
listTitle.Size = UDim2.new(1, -16, 0, 32)
listTitle.Position = UDim2.new(0, 8, 0, 8)
listTitle.BackgroundTransparency = 1
listTitle.Text = "Select Player"
listTitle.TextColor3 = Color3.fromRGB(255, 255, 255)
listTitle.Font = Enum.Font.GothamBold
listTitle.TextSize = 15
listTitle.Parent = listF

local scroll = Instance.new("ScrollingFrame")
scroll.Size = UDim2.new(1, -16, 0, 220)
scroll.Position = UDim2.new(0, 8, 0, 44)
scroll.BackgroundTransparency = 1
scroll.BorderSizePixel = 0
scroll.ScrollBarThickness = 4
scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
scroll.Parent = listF
local layout = Instance.new("UIListLayout", scroll)
layout.Padding = UDim.new(0, 5)
layout.SortOrder = Enum.SortOrder.LayoutOrder

local btnConfirm = Instance.new("TextButton")
btnConfirm.Size = UDim2.new(0.42, 0, 0, 32)
btnConfirm.Position = UDim2.new(0.05, 0, 1, -42)
btnConfirm.BackgroundColor3 = Color3.fromRGB(40, 180, 90)
btnConfirm.Text = "Confirm"
btnConfirm.TextColor3 = Color3.fromRGB(255, 255, 255)
btnConfirm.Font = Enum.Font.GothamBold
btnConfirm.TextSize = 13
btnConfirm.Parent = listF
Instance.new("UICorner", btnConfirm).CornerRadius = UDim.new(0, 8)

local btnCancel = Instance.new("TextButton")
btnCancel.Size = UDim2.new(0.42, 0, 0, 32)
btnCancel.Position = UDim2.new(0.53, 0, 1, -42)
btnCancel.BackgroundColor3 = Color3.fromRGB(210, 45, 45)
btnCancel.Text = "Cancel"
btnCancel.TextColor3 = Color3.fromRGB(255, 255, 255)
btnCancel.Font = Enum.Font.GothamBold
btnCancel.TextSize = 13
btnCancel.Parent = listF
Instance.new("UICorner", btnCancel).CornerRadius = UDim.new(0, 8)

local tempPick = nil

local function rebuildList()
	for _, ch in ipairs(scroll:GetChildren()) do if ch:IsA("TextButton") then ch:Destroy() end end
	local list = Players:GetPlayers()
	table.sort(list, function(a, b) return a.Name:lower() < b.Name:lower() end)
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
			Instance.new("UICorner", b).CornerRadius = UDim.new(0, 7)
			b.MouseButton1Click:Connect(function()
				tempPick = plr
				for _, x in ipairs(scroll:GetChildren()) do if x:IsA("TextButton") then x.BackgroundColor3 = Color3.fromRGB(55, 30, 80) end end
				b.BackgroundColor3 = Color3.fromRGB(120, 50, 200)
				sound(6895079853, 0.25)
			end)
		end
	end
	scroll.CanvasSize = UDim2.new(0, 0, 0, math.max(220, n * 40))
end

local function openList()
	tempPick = alvo
	rebuildList()
	listF.Visible = true
	listF.Size = UDim2.new(0, 0, 0, 0)
	TweenService:Create(listF, TweenInfo.new(0.22, Enum.EasingStyle.Back), { Size = UDim2.new(0, 260, 0, 320) }):Play()
	task.spawn(function()
		while listF.Visible do task.wait(1) if listF.Visible then rebuildList() end end
	end)
end

local function closeList()
	local tw = TweenService:Create(listF, TweenInfo.new(0.15), { Size = UDim2.new(0, 0, 0, 0) })
	tw:Play()
	tw.Completed:Connect(function() listF.Visible = false end)
end

local function stopLoop()
	loopAtivo = false
	charging = false
	stopStick()
	clearTrack()
	destroyAllOrbs()
	status.Text = "Stopped — orbs cleared"
	status.TextColor3 = Color3.fromRGB(255, 160, 50)
	btnStart.Text = "Start"
	btnPick.Text = "Choose Player"
	btnPick.BackgroundColor3 = Color3.fromRGB(90, 50, 140)
end

local function oneWave(target)
	if not loopAtivo then return false end
	local tool = equipTool()
	if not tool then status.Text = "Tool not found!" status.TextColor3 = Color3.fromRGB(255, 70, 70) return false end
	local sc = tool:FindFirstChild("StartCharge")
	if not sc then status.Text = "StartCharge missing" status.TextColor3 = Color3.fromRGB(255, 70, 70) return false end
	startTrack()
	charging = true
	status.Text = "Charging " .. tostring(COUNT) .. "..."
	status.TextColor3 = Color3.fromRGB(255, 200, 60)
	local t0 = os.clock()
	for i = 1, COUNT do
		if not loopAtivo then charging = false destroyAllOrbs() clearTrack() return false end
		pcall(function() sc:FireServer() end)
		if i % 40 == 0 then status.Text = "Charging " .. tostring(i) .. "/" .. tostring(COUNT) task.wait() end
	end
	charging = false
	local elapsed = os.clock() - t0
	if elapsed < 0.65 then task.wait(0.65 - elapsed) end
	if not loopAtivo then destroyAllOrbs() clearTrack() return false end
	task.wait(0.08)
	status.Text = "Launching " .. tostring(#orbes) .. " orbs..."
	status.TextColor3 = Color3.fromRGB(255, 200, 60)
	autoRelease(tool)
	task.wait(0.15)
	if not loopAtivo then destroyAllOrbs() clearTrack() return false end
	for _, obj in ipairs(workspace:GetDescendants()) do
		if obj:IsA("BasePart") and obj.Shape == Enum.PartType.Ball then
			local c = obj.Color
			if c.R < 0.28 and c.G < 0.28 and c.B < 0.28 then
				local ok = true
				for _, e in ipairs(orbes) do if e == obj then ok = false break end end
				if ok then claimOrb(obj) end
			end
		end
	end
	status.Text = "Flinging " .. (target.DisplayName or target.Name) .. " (" .. tostring(#orbes) .. ")"
	status.TextColor3 = Color3.fromRGB(255, 100, 100)
	startStick(target)
	local hold = 0
	while loopAtivo and hold < STICK_TIME do task.wait(0.1) hold = hold + 0.1 end
	stopStick()
	destroyAllOrbs()
	clearTrack()
	return loopAtivo
end

local function startLoop()
	if loopAtivo then return end
	if not alvo then status.Text = "Select a player first" status.TextColor3 = Color3.fromRGB(255, 70, 70) return end
	loopAtivo = true
	btnStart.Text = "Running..."
	btnPick.Text = "Stop"
	btnPick.BackgroundColor3 = Color3.fromRGB(200, 85, 20)
	task.spawn(function()
		while loopAtivo do
			if not alvo or not alvo.Parent then status.Text = "Target left" status.TextColor3 = Color3.fromRGB(255, 70, 70) break end
			if not oneWave(alvo) or not loopAtivo then break end
			if not loopAtivo then break end
			status.Text = "Next wave..."
			status.TextColor3 = Color3.fromRGB(160, 160, 175)
			task.wait(0.25)
		end
		loopAtivo = false
		charging = false
		stopStick()
		clearTrack()
		destroyAllOrbs()
		btnStart.Text = "Start"
		btnPick.Text = "Choose Player"
		btnPick.BackgroundColor3 = Color3.fromRGB(90, 50, 140)
		if not string.find(tostring(status.Text), "Target left") and not string.find(tostring(status.Text), "Stopped") then
			status.Text = "Stopped"
			status.TextColor3 = Color3.fromRGB(255, 160, 50)
		end
	end)
end

if charConn then charConn:Disconnect() end
charConn = player.CharacterAdded:Connect(function()
	task.wait(0.8)
	if loopAtivo then status.Text = "Respawned — re-equipping..." status.TextColor3 = Color3.fromRGB(255, 200, 60) equipTool() end
end)

btnPick.MouseButton1Click:Connect(function()
	sound(6895079853, 0.3)
	if loopAtivo then stopLoop() else openList() end
end)
btnStart.MouseButton1Click:Connect(function()
	sound(6895079853, 0.3)
	if loopAtivo then return end
	startLoop()
end)
btnConfirm.MouseButton1Click:Connect(function()
	if not tempPick then return end
	alvo = tempPick
	closeList()
	status.Text = "Target: " .. (alvo.DisplayName or alvo.Name)
	status.TextColor3 = Color3.fromRGB(200, 140, 255)
	sound(6026984224, 0.35)
end)
btnCancel.MouseButton1Click:Connect(function()
	sound(6895079853, 0.25)
	closeList()
end)
btnClose.MouseButton1Click:Connect(function()
	stopLoop()
	if charConn then charConn:Disconnect() charConn = nil end
	sg:Destroy()
end)

bar.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		dragging = true dragStart = input.Position startPos = frame.Position
	end
end)
bar.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then dragging = false end
end)
UserInputService.InputChanged:Connect(function(input)
	if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
		local d = input.Position - dragStart
		frame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
	end
end)

print("[Orb Player Only v9] 1000 orbs | stop clears all | soft anti-lag | made by fickus")
