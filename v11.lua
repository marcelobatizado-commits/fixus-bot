-- FIXUS BOT v11 | kill aura real | move humano | resize | anti-laser
-- made by fickus

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local VirtualUser = game:GetService("VirtualUser")
local StatsSvc = game:GetService("Stats")
local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")

print("[FIXUS v11] starting...")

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
local AURA_RANGE = 22
local STATS = { WalkSpeed = 120, JumpPower = 50 }
local currentKillTarget, nextKillTarget = nil, nil

local function play(id, vol)
	pcall(function()
		local s = Instance.new("Sound")
		s.SoundId = "rbxassetid://" .. tostring(id)
		s.Volume = vol or 0.3
		s.Parent = SoundService
		s:Play()
		s.Ended:Connect(function() s:Destroy() end)
		task.delay(2.5, function() if s and s.Parent then s:Destroy() end end)
	end)
end

local function corner(o, r)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r or 12)
	c.Parent = o
end

local function stroke(o, col, th, tr)
	local s = Instance.new("UIStroke")
	s.Color = col or C.purple
	s.Thickness = th or 1.5
	s.Transparency = tr or 0.2
	s.Parent = o
	return s
end

local infJumpConn, antiAfkConn, speedLoop, voidConn, noclipConn, antiLaserConn
local lastSafePos = nil

local function applyStats()
	local char = player.Character
	if not char then return end
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum then return end
	hum.WalkSpeed = STATS.WalkSpeed
	hum.JumpPower = STATS.JumpPower
	pcall(function() hum.UseJumpPower = true end)
end

local function enableInfJump()
	if infJumpConn then return end
	infJumpConn = UIS.JumpRequest:Connect(function()
		if not running then return end
		local char = player.Character
		if not char then return end
		local hum = char:FindFirstChildOfClass("Humanoid")
		if hum and hum:GetState() ~= Enum.HumanoidStateType.Freefall then
			hum:ChangeState(Enum.HumanoidStateType.Jumping)
		end
	end)
end

local function disableInfJump()
	if infJumpConn then infJumpConn:Disconnect() infJumpConn = nil end
end

local function enableAntiAFK()
	if antiAfkConn then return end
	antiAfkConn = player.Idled:Connect(function()
		pcall(function()
			VirtualUser:CaptureController()
			VirtualUser:ClickButton2(Vector2.new())
		end)
	end)
end

local function startSpeedLoop()
	if speedLoop then return end
	speedLoop = task.spawn(function()
		while running do applyStats() task.wait(0.3) end
		speedLoop = nil
	end)
end

local function enableAntiVoid()
	if voidConn then return end
	voidConn = RunService.Heartbeat:Connect(function()
		local char = player.Character
		if not char then return end
		local root = char:FindFirstChild("HumanoidRootPart")
		if not root then return end
		if root.Position.Y > -40 then lastSafePos = root.CFrame
		elseif lastSafePos and root.Position.Y < -80 then
			root.CFrame = lastSafePos + Vector3.new(0, 6, 0)
			local hum = char:FindFirstChildOfClass("Humanoid")
			if hum then hum.Health = hum.MaxHealth end
		end
	end)
end

local function setNoclip(on)
	local char = player.Character
	if not char then return end
	for _, p in ipairs(char:GetDescendants()) do
		if p:IsA("BasePart") then p.CanCollide = not on end
	end
end

local function enableNoclip()
	if noclipConn then return end
	setNoclip(true)
	noclipConn = RunService.Stepped:Connect(function()
		if running then setNoclip(true) end
	end)
end

local function disableNoclip()
	if noclipConn then noclipConn:Disconnect() noclipConn = nil end
	setNoclip(false)
end

local function enableAntiLaser()
	if antiLaserConn then return end
	local char = player.Character
	if not char then return end
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum then return end
	antiLaserConn = hum.HealthChanged:Connect(function(hp)
		if not running then return end
		if hp < hum.MaxHealth * 0.95 then hum.Health = hum.MaxHealth end
	end)
	task.spawn(function()
		while running and char and char.Parent do
			local root = char:FindFirstChild("HumanoidRootPart")
			if root then
				for _, obj in ipairs(workspace:GetPartBoundsInRadius(root.Position, 30)) do
					if obj:IsA("BasePart") then
						local n = string.lower(obj.Name)
						if n:find("laser") or n:find("kill") or n:find("damage") or n:find("door") or n:find("beam") then
							pcall(function() obj.CanTouch = false obj.CanQuery = false end)
						end
					end
				end
			end
			task.wait(0.5)
		end
	end)
end

local function disableAntiLaser()
	if antiLaserConn then antiLaserConn:Disconnect() antiLaserConn = nil end
end

local function enableEffects()
	applyStats() enableInfJump() enableAntiAFK() startSpeedLoop()
	enableAntiVoid() enableNoclip() enableAntiLaser()
end

local function disableEffects()
	disableInfJump() running = false disableNoclip() disableAntiLaser()
	local char = player.Character
	if char then
		local hum = char:FindFirstChildOfClass("Humanoid")
		if hum then hum.WalkSpeed = 16 hum.JumpPower = 50 end
	end
end

local function equipKatana()
	local char = player.Character
	if not char then return nil end
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum then return nil end
	local tool = char:FindFirstChildOfClass("Tool")
	if tool then return tool end
	for _, name in ipairs({"KatanaGroup", "Katana", "SledgeHammer", "Sword", "Bat"}) do
		local t = player.Backpack:FindFirstChild(name) or char:FindFirstChild(name)
		if t and t:IsA("Tool") then hum:EquipTool(t) return t end
	end
	for _, t in ipairs(player.Backpack:GetChildren()) do
		if t:IsA("Tool") then hum:EquipTool(t) return t end
	end
	return nil
end

local function stopKill()
	if killLoop then task.cancel(killLoop) killLoop = nil end
	currentKillTarget = nil nextKillTarget = nil
end

local function getValidTargets()
	local list = {}
	for _, plr in ipairs(selectedTargets) do
		if plr and plr.Parent and plr ~= player then
			local char = plr.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			local root = char and char:FindFirstChild("HumanoidRootPart")
			if hum and root and hum.Health > 0 and hum:GetState() ~= Enum.HumanoidStateType.Dead then
				table.insert(list, plr)
			end
		end
	end
	return list
end

local function startKill()
	stopKill()
	killLoop = task.spawn(function()
		local lastAttack = 0
		while running do
			local targets = getValidTargets()
			if #targets == 0 then
				currentKillTarget = nil nextKillTarget = nil
				task.wait(0.25)
			else
				local myChar = player.Character
				local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
				local myHum = myChar and myChar:FindFirstChildOfClass("Humanoid")
				if myRoot and myHum then
					table.sort(targets, function(a, b)
						local ra = a.Character and a.Character:FindFirstChild("HumanoidRootPart")
						local rb = b.Character and b.Character:FindFirstChild("HumanoidRootPart")
						if not ra then return false end
						if not rb then return true end
						return (ra.Position - myRoot.Position).Magnitude < (rb.Position - myRoot.Position).Magnitude
					end)
					currentKillTarget = targets[1]
					nextKillTarget = targets[2]
					local tChar = currentKillTarget.Character
					local tRoot = tChar and tChar:FindFirstChild("HumanoidRootPart")
					local tHum = tChar and tChar:FindFirstChildOfClass("Humanoid")
					if tRoot and tHum and tHum.Health > 0 then
						local dist = (tRoot.Position - myRoot.Position).Magnitude
						local tool = equipKatana()
						if dist > 3.5 then
							myHum.WalkSpeed = 120
							myHum:MoveTo(tRoot.Position)
							local look = Vector3.new(tRoot.Position.X, myRoot.Position.Y, tRoot.Position.Z)
							myRoot.CFrame = CFrame.new(myRoot.Position, look)
						else
							myHum.WalkSpeed = 40
							myHum:MoveTo(tRoot.Position)
						end
						if dist <= AURA_RANGE then
							if tool then pcall(function() tool:Activate() end) end
							if tick() - lastAttack > 0.15 then
								lastAttack = tick()
								pcall(function()
									VirtualUser:CaptureController()
									VirtualUser:ClickButton1(Vector2.new())
								end)
							end
						end
					end
				end
				task.wait(0.05)
			end
		end
		killLoop = nil
		currentKillTarget = nil nextKillTarget = nil
	end)
end

local listGui = nil
local function closePlayerList()
	if listGui then listGui:Destroy() listGui = nil end
end

local function openPlayerList()
	closePlayerList()
	play(6895079853, 0.28)
	listGui = Instance.new("Frame")
	listGui.Size = UDim2.fromOffset(260, 350)
	listGui.Position = UDim2.new(0, 14, 0.5, -175)
	listGui.BackgroundColor3 = C.panel
	listGui.BorderSizePixel = 0
	listGui.Active = true
	listGui.ZIndex = 30
	listGui.Parent = gui
	corner(listGui, 14)
	stroke(listGui, C.neon, 1.7, 0.12)

	local listTop = Instance.new("Frame")
	listTop.Size = UDim2.new(1, 0, 0, 38)
	listTop.BackgroundColor3 = C.panel2
	listTop.BorderSizePixel = 0
	listTop.Active = true
	listTop.ZIndex = 31
	listTop.Parent = listGui

	local listTitle = Instance.new("TextLabel")
	listTitle.Size = UDim2.new(1, -40, 1, 0)
	listTitle.Position = UDim2.fromOffset(12, 0)
	listTitle.BackgroundTransparency = 1
	listTitle.Text = "Alvos (multi)"
	listTitle.Font = Enum.Font.GothamBold
	listTitle.TextSize = 13
	listTitle.TextColor3 = C.neon
	listTitle.TextXAlignment = Enum.TextXAlignment.Left
	listTitle.ZIndex = 32
	listTitle.Parent = listTop

	local closeList = Instance.new("TextButton")
	closeList.Size = UDim2.fromOffset(26, 26)
	closeList.Position = UDim2.new(1, -32, 0.5, -13)
	closeList.BackgroundColor3 = C.red
	closeList.Text = "X"
	closeList.Font = Enum.Font.GothamBold
	closeList.TextSize = 12
	closeList.TextColor3 = C.white
	closeList.BorderSizePixel = 0
	closeList.ZIndex = 32
	closeList.Parent = listTop
	corner(closeList, 7)
	closeList.MouseButton1Click:Connect(function() play(6895079853, 0.22) closePlayerList() end)

	do
		local dragging, start, origin
		listTop.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				dragging = true start = input.Position origin = listGui.Position
			end
		end)
		UIS.InputEnded:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then dragging = false end
		end)
		UIS.InputChanged:Connect(function(input)
			if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
				local d = input.Position - start
				listGui.Position = UDim2.new(origin.X.Scale, origin.X.Offset + d.X, origin.Y.Scale, origin.Y.Offset + d.Y)
			end
		end)
	end

	local scroll = Instance.new("ScrollingFrame")
	scroll.Size = UDim2.new(1, -14, 1, -120)
	scroll.Position = UDim2.fromOffset(7, 44)
	scroll.BackgroundColor3 = C.panel2
	scroll.BorderSizePixel = 0
	scroll.ScrollBarThickness = 4
	scroll.ScrollBarImageColor3 = C.neon
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	scroll.ZIndex = 31
	scroll.Parent = listGui
	corner(scroll, 9)

	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 5)
	layout.SortOrder = Enum.SortOrder.Name
	layout.Parent = scroll
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, 5)
	pad.PaddingLeft = UDim.new(0, 5)
	pad.PaddingRight = UDim.new(0, 5)
	pad.Parent = scroll

	local tempSelected = {}
	for _, p in ipairs(selectedTargets) do tempSelected[p] = true end

	local function refreshList()
		for _, c in ipairs(scroll:GetChildren()) do if c:IsA("TextButton") then c:Destroy() end end
		local allBtn = Instance.new("TextButton")
		allBtn.Size = UDim2.new(1, -4, 0, 30)
		allBtn.BackgroundColor3 = C.purple2
		allBtn.Text = "SELECIONAR TODOS"
		allBtn.Font = Enum.Font.GothamBold
		allBtn.TextSize = 11
		allBtn.TextColor3 = C.white
		allBtn.BorderSizePixel = 0
		allBtn.ZIndex = 32
		allBtn.Parent = scroll
		corner(allBtn, 7)
		allBtn.MouseButton1Click:Connect(function()
			play(6895079853, 0.2)
			local allOn = true
			for _, plr in ipairs(Players:GetPlayers()) do
				if plr ~= player and not tempSelected[plr] then allOn = false break end
			end
			if allOn then tempSelected = {} else
				for _, plr in ipairs(Players:GetPlayers()) do if plr ~= player then tempSelected[plr] = true end end
			end
			refreshList()
		end)
		for _, plr in ipairs(Players:GetPlayers()) do
			if plr ~= player then
				local sel = tempSelected[plr] == true
				local btn = Instance.new("TextButton")
				btn.Size = UDim2.new(1, -4, 0, 32)
				btn.BackgroundColor3 = sel and Color3.fromRGB(55, 28, 100) or C.panel
				btn.Text = (sel and "[x] " or "[ ] ") .. plr.Name
				btn.Font = Enum.Font.Gotham
				btn.TextSize = 12
				btn.TextColor3 = C.white
				btn.BorderSizePixel = 0
				btn.ZIndex = 32
				btn.Parent = scroll
				corner(btn, 7)
				stroke(btn, sel and C.neon or C.purple2, 1, sel and 0.1 or 0.5)
				btn.MouseButton1Click:Connect(function()
					play(6895079853, 0.18)
					if tempSelected[plr] then tempSelected[plr] = nil else tempSelected[plr] = true end
					refreshList()
				end)
			end
		end
	end
	refreshList()

	local confirmBtn = Instance.new("TextButton")
	confirmBtn.Size = UDim2.new(0.48, -6, 0, 36)
	confirmBtn.Position = UDim2.new(0, 8, 1, -46)
	confirmBtn.BackgroundColor3 = C.green
	confirmBtn.Text = "CONFIRMAR"
	confirmBtn.Font = Enum.Font.GothamBold
	confirmBtn.TextSize = 12
	confirmBtn.TextColor3 = C.white
	confirmBtn.BorderSizePixel = 0
	confirmBtn.ZIndex = 32
	confirmBtn.Parent = listGui
	corner(confirmBtn, 9)

	local cancelBtn = Instance.new("TextButton")
	cancelBtn.Size = UDim2.new(0.48, -6, 0, 36)
	cancelBtn.Position = UDim2.new(0.52, 0, 1, -46)
	cancelBtn.BackgroundColor3 = C.red
	cancelBtn.Text = "CANCELAR"
	cancelBtn.Font = Enum.Font.GothamBold
	cancelBtn.TextSize = 12
	cancelBtn.TextColor3 = C.white
	cancelBtn.BorderSizePixel = 0
	cancelBtn.ZIndex = 32
	cancelBtn.Parent = listGui
	corner(cancelBtn, 9)

	confirmBtn.MouseButton1Click:Connect(function()
		selectedTargets = {}
		for plr, _ in pairs(tempSelected) do table.insert(selectedTargets, plr) end
		if #selectedTargets == 0 then play(6026984220, 0.28) return end
		play(6026981690, 0.35)
		closePlayerList()
		if running then startKill() end
	end)
	cancelBtn.MouseButton1Click:Connect(function()
		play(6895079853, 0.22) closePlayerList()
	end)
end

local infoGui, infoLabels = nil, {}
local function closeInfoGui()
	if infoGui then infoGui:Destroy() infoGui = nil infoLabels = {} end
end

local function openInfoGui()
	closeInfoGui()
	infoGui = Instance.new("Frame")
	infoGui.Size = UDim2.fromOffset(190, 140)
	infoGui.Position = UDim2.new(1, -200, 0, 70)
	infoGui.BackgroundColor3 = C.panel
	infoGui.BackgroundTransparency = 0.12
	infoGui.BorderSizePixel = 0
	infoGui.ZIndex = 25
	infoGui.Parent = gui
	corner(infoGui, 11)
	stroke(infoGui, C.neon, 1.2, 0.25)
	local t = Instance.new("TextLabel")
	t.Size = UDim2.new(1, -8, 0, 20)
	t.Position = UDim2.fromOffset(6, 4)
	t.BackgroundTransparency = 1
	t.Text = "INFO"
	t.Font = Enum.Font.GothamBold
	t.TextSize = 11
	t.TextColor3 = C.neon
	t.TextXAlignment = Enum.TextXAlignment.Left
	t.ZIndex = 26
	t.Parent = infoGui
	for i, k in ipairs({"fps", "ping", "pos", "target", "next", "dist"}) do
		local lb = Instance.new("TextLabel")
		lb.Size = UDim2.new(1, -10, 0, 16)
		lb.Position = UDim2.fromOffset(6, 24 + (i-1)*18)
		lb.BackgroundTransparency = 1
		lb.Font = Enum.Font.Gotham
		lb.TextSize = 10
		lb.TextColor3 = C.white
		lb.TextXAlignment = Enum.TextXAlignment.Left
		lb.TextTruncate = Enum.TextTruncate.AtEnd
		lb.ZIndex = 26
		lb.Parent = infoGui
		infoLabels[k] = lb
	end
end

local fpsC, fpsL, fpsF = 60, tick(), 0
RunService.RenderStepped:Connect(function()
	fpsF = fpsF + 1
	if tick() - fpsL >= 1 then fpsC = fpsF fpsF = 0 fpsL = tick() end
end)

local function updateInfo()
	if not infoGui or not infoLabels.fps then return end
	infoLabels.fps.Text = "FPS: " .. fpsC
	local ping = 0
	pcall(function() ping = math.floor(StatsSvc.Network.ServerStatsItem["Data Ping"]:GetValue()) end)
	infoLabels.ping.Text = "Ping: " .. ping .. "ms"
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if root then
		local p = root.Position
		infoLabels.pos.Text = string.format("XYZ: %.0f %.0f %.0f", p.X, p.Y, p.Z)
	else infoLabels.pos.Text = "XYZ: -" end
	infoLabels.target.Text = "Alvo: " .. (currentKillTarget and currentKillTarget.Name or "-")
	infoLabels.next.Text = "Prox: " .. (nextKillTarget and nextKillTarget.Name or "-")
	local dist = "-"
	if currentKillTarget and root then
		local tr = currentKillTarget.Character and currentKillTarget.Character:FindFirstChild("HumanoidRootPart")
		if tr then dist = string.format("%.1f", (tr.Position - root.Position).Magnitude) end
	end
	infoLabels.dist.Text = "Dist: " .. dist
end

local BASE_W, BASE_H = 300, 300
local main = Instance.new("Frame")
main.Name = "Main"
main.AnchorPoint = Vector2.new(0.5, 0.5)
main.Position = UDim2.fromScale(0.5, 0.5)
main.Size = UDim2.fromOffset(BASE_W, BASE_H)
main.BackgroundColor3 = C.panel
main.BorderSizePixel = 0
main.ClipsDescendants = true
main.Active = true
main.Parent = gui
corner(main, 14)
stroke(main, C.neon, 1.6, 0.18)
main.Size = UDim2.fromOffset(10, 10)
main.BackgroundTransparency = 1
TweenService:Create(main, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
	Size = UDim2.fromOffset(BASE_W, BASE_H), BackgroundTransparency = 0
}):Play()
play(6026981690, 0.25)

local top = Instance.new("Frame")
top.Size = UDim2.new(1, 0, 0, 36)
top.BackgroundColor3 = C.panel2
top.BorderSizePixel = 0
top.Active = true
top.Parent = main

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -70, 1, 0)
title.Position = UDim2.fromOffset(12, 0)
title.BackgroundTransparency = 1
title.Text = "FIXUS BOT"
title.Font = Enum.Font.GothamBold
title.TextSize = 13
title.TextColor3 = C.white
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = top

local function winBtn(x, text, col, cb)
	local b = Instance.new("TextButton")
	b.Size = UDim2.fromOffset(22, 22)
	b.Position = UDim2.new(1, x, 0.5, -11)
	b.BackgroundColor3 = col
	b.Text = text
	b.Font = Enum.Font.GothamBold
	b.TextSize = 11
	b.TextColor3 = C.white
	b.BorderSizePixel = 0
	b.Parent = top
	corner(b, 6)
	b.MouseButton1Click:Connect(function() play(6895079853, 0.22) cb() end)
	return b
end

local minContainer = Instance.new("Frame")
minContainer.Size = UDim2.fromOffset(80, 44)
minContainer.AnchorPoint = Vector2.new(0.5, 0.5)
minContainer.Position = UDim2.fromScale(0.5, 0.5)
minContainer.BackgroundTransparency = 1
minContainer.Visible = false
minContainer.ZIndex = 40
minContainer.Parent = gui

local minBtn = Instance.new("TextButton")
minBtn.Size = UDim2.fromOffset(44, 44)
minBtn.BackgroundColor3 = C.panel
minBtn.Text = "F"
minBtn.Font = Enum.Font.GothamBlack
minBtn.TextSize = 20
minBtn.TextColor3 = C.neon
minBtn.BorderSizePixel = 0
minBtn.ZIndex = 41
minBtn.Parent = minContainer
corner(minBtn, 10)
stroke(minBtn, C.neon, 1.8, 0.1)

local dragHandle = Instance.new("TextButton")
dragHandle.Size = UDim2.fromOffset(26, 44)
dragHandle.Position = UDim2.fromOffset(50, 0)
dragHandle.BackgroundColor3 = C.panel2
dragHandle.Text = "|"
dragHandle.Font = Enum.Font.GothamBlack
dragHandle.TextSize = 16
dragHandle.TextColor3 = C.neon
dragHandle.BorderSizePixel = 0
dragHandle.ZIndex = 41
dragHandle.Parent = minContainer
corner(dragHandle, 8)

local minimized, savedSize, savedPos, lastMinPos = false, UDim2.fromOffset(BASE_W, BASE_H), main.Position, nil
do
	local dragging, start, origin
	dragHandle.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true start = input.Position origin = minContainer.Position
		end
	end)
	UIS.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			if dragging then dragging = false lastMinPos = minContainer.Position end
		end
	end)
	UIS.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local d = input.Position - start
			minContainer.Position = UDim2.new(origin.X.Scale, origin.X.Offset + d.X, origin.Y.Scale, origin.Y.Offset + d.Y)
		end
	end)
end

local function minimize()
	if minimized then return end
	minimized = true savedSize = main.Size savedPos = main.Position
	local ap, asz = main.AbsolutePosition, main.AbsoluteSize
	TweenService:Create(main, TweenInfo.new(0.18), { Size = UDim2.fromOffset(40, 40), BackgroundTransparency = 0.5 }):Play()
	task.wait(0.16) main.Visible = false
	minContainer.Position = lastMinPos or UDim2.fromOffset(ap.X + asz.X/2, ap.Y + asz.Y/2)
	minContainer.Visible = true minContainer.Size = UDim2.fromOffset(12, 12)
	TweenService:Create(minContainer, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = UDim2.fromOffset(80, 44) }):Play()
end

local function restore()
	if not minimized then return end
	minimized = false lastMinPos = minContainer.Position
	TweenService:Create(minContainer, TweenInfo.new(0.12), { Size = UDim2.fromOffset(10, 10) }):Play()
	task.wait(0.1) minContainer.Visible = false
	local bp = minContainer.AbsolutePosition
	main.Size = UDim2.fromOffset(40, 40)
	main.Position = UDim2.fromOffset(bp.X + 40, bp.Y + 22)
	main.Visible = true
	TweenService:Create(main, TweenInfo.new(0.26, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Size = savedSize, Position = savedPos, BackgroundTransparency = 0
	}):Play()
end

minBtn.MouseButton1Click:Connect(restore)
winBtn(-56, "-", Color3.fromRGB(55, 50, 80), minimize)
winBtn(-30, "X", C.red, function()
	stopKill() disableEffects() closePlayerList() closeInfoGui() gui:Destroy()
end)

do
	local dragging, start, origin
	top.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true start = input.Position origin = main.Position
		end
	end)
	UIS.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then dragging = false end
	end)
	UIS.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local d = input.Position - start
			main.Position = UDim2.new(origin.X.Scale, origin.X.Offset + d.X, origin.Y.Scale, origin.Y.Offset + d.Y)
		end
	end)
end

local body = Instance.new("Frame")
body.Name = "Body"
body.Size = UDim2.new(1, -16, 1, -46)
body.Position = UDim2.fromOffset(8, 40)
body.BackgroundTransparency = 1
body.Parent = main

local status = Instance.new("TextLabel")
status.Size = UDim2.new(1, 0, 0, 14)
status.BackgroundTransparency = 1
status.Text = "Desligado"
status.Font = Enum.Font.Gotham
status.TextSize = 11
status.TextColor3 = C.muted
status.TextXAlignment = Enum.TextXAlignment.Left
status.Parent = body

local track = Instance.new("Frame")
track.Size = UDim2.new(1, 0, 0, 44)
track.Position = UDim2.fromOffset(0, 18)
track.BackgroundColor3 = C.green
track.BorderSizePixel = 0
track.ClipsDescendants = true
track.Active = true
track.Parent = body
corner(track, 10)
stroke(track, C.neon, 1.1, 0.35)

local trackLabel = Instance.new("TextLabel")
trackLabel.Size = UDim2.new(1, -50, 1, 0)
trackLabel.Position = UDim2.fromOffset(46, 0)
trackLabel.BackgroundTransparency = 1
trackLabel.Text = "  COMECAR  >"
trackLabel.Font = Enum.Font.GothamBold
trackLabel.TextSize = 12
trackLabel.TextColor3 = C.white
trackLabel.Parent = track

local knob = Instance.new("Frame")
knob.Size = UDim2.fromOffset(36, 36)
knob.Position = UDim2.fromOffset(4, 4)
knob.BackgroundColor3 = C.white
knob.BorderSizePixel = 0
knob.ZIndex = 5
knob.Active = true
knob.Parent = track
corner(knob, 8)
stroke(knob, C.neon, 1.2, 0.2)

local knobIcon = Instance.new("TextLabel")
knobIcon.Size = UDim2.fromScale(1, 1)
knobIcon.BackgroundTransparency = 1
knobIcon.Text = ">"
knobIcon.Font = Enum.Font.GothamBlack
knobIcon.TextSize = 16
knobIcon.TextColor3 = C.purple2
knobIcon.ZIndex = 6
knobIcon.Parent = knob

local modeBtn = Instance.new("TextButton")
modeBtn.Size = UDim2.new(1, 0, 0, 32)
modeBtn.Position = UDim2.fromOffset(0, 72)
modeBtn.BackgroundColor3 = C.battle
modeBtn.Text = "Battle"
modeBtn.Font = Enum.Font.GothamBold
modeBtn.TextSize = 12
modeBtn.TextColor3 = C.white
modeBtn.BorderSizePixel = 0
modeBtn.Visible = false
modeBtn.Parent = body
corner(modeBtn, 8)
local modeStroke = stroke(modeBtn, C.neon, 1.1, 0.25)

local selectBtn = Instance.new("TextButton")
selectBtn.Size = UDim2.new(1, 0, 0, 32)
selectBtn.Position = UDim2.fromOffset(0, 110)
selectBtn.BackgroundColor3 = C.purple2
selectBtn.Text = "Selecionar Jogadores"
selectBtn.Font = Enum.Font.GothamBold
selectBtn.TextSize = 11
selectBtn.TextColor3 = C.white
selectBtn.BorderSizePixel = 0
selectBtn.Visible = false
selectBtn.Parent = body
corner(selectBtn, 8)
stroke(selectBtn, C.neon, 1.1, 0.3)
selectBtn.MouseButton1Click:Connect(function() play(6895079853, 0.25) openPlayerList() end)

local credit = Instance.new("TextLabel")
credit.Size = UDim2.new(1, 0, 0, 14)
credit.Position = UDim2.fromOffset(0, 150)
credit.BackgroundTransparency = 1
credit.Text = "made by fickus"
credit.Font = Enum.Font.GothamBold
credit.TextSize = 11
credit.TextColor3 = C.neon
credit.Parent = body

local billboardGui = nil
local function clearHeadTitle()
	if billboardGui then billboardGui:Destroy() billboardGui = nil end
end
local function updateHeadTitle()
	clearHeadTitle()
	if not running then return end
	local char = player.Character
	if not char then return end
	local head = char:FindFirstChild("Head")
	if not head then return end
	local mode = MODE_TITLES[currentMode]
	billboardGui = Instance.new("BillboardGui")
	billboardGui.Name = "FixusModeTitle"
	billboardGui.Adornee = head
	billboardGui.Size = UDim2.fromOffset(220, 48)
	billboardGui.StudsOffset = Vector3.new(0, 2.4, 0)
	billboardGui.AlwaysOnTop = true
	billboardGui.MaxDistance = 80
	billboardGui.Parent = head
	local tl = Instance.new("TextLabel")
	tl.Size = UDim2.fromScale(1, 1)
	tl.BackgroundTransparency = 1
	tl.Text = mode.name
	tl.Font = Enum.Font.GothamBlack
	tl.TextSize = 20
	tl.TextColor3 = mode.color
	tl.TextStrokeTransparency = 0.35
	tl.Parent = billboardGui
	local ts = Instance.new("UIStroke")
	ts.Color = mode.color ts.Thickness = 1.3 ts.Transparency = 0.2 ts.Parent = tl
end

local function setMode(idx)
	currentMode = idx
	local mode = MODE_TITLES[idx]
	modeBtn.Text = mode.name
	modeBtn.BackgroundColor3 = mode.color
	modeStroke.Color = mode.color
	play(6895079853, 0.22)
	if running then updateHeadTitle() applyStats() end
end
modeBtn.MouseButton1Click:Connect(function() setMode(currentMode % #MODE_TITLES + 1) end)

local function setState(on, animate)
	running = on
	local trackW = track.AbsoluteSize.X
	if trackW < 10 then trackW = 230 end
	local knobMax = math.max(trackW - 40, 10)
	if on then
		track.BackgroundColor3 = C.red
		trackLabel.Text = "<  PARAR"
		trackLabel.Position = UDim2.fromOffset(6, 0)
		knobIcon.Text = "<"
		status.Text = "Ligado · noclip · anti-laser"
		status.TextColor3 = C.neon
		play(6026981690, 0.32)
		modeBtn.Visible = true
		selectBtn.Visible = true
		enableEffects()
		updateHeadTitle()
		openInfoGui()
		openPlayerList()
		if animate then TweenService:Create(knob, TweenInfo.new(0.2), { Position = UDim2.fromOffset(knobMax, 4) }):Play()
		else knob.Position = UDim2.fromOffset(knobMax, 4) end
	else
		track.BackgroundColor3 = C.green
		trackLabel.Text = "  COMECAR  >"
		trackLabel.Position = UDim2.fromOffset(46, 0)
		knobIcon.Text = ">"
		status.Text = "Desligado"
		status.TextColor3 = C.muted
		play(6026984220, 0.25)
		modeBtn.Visible = false
		selectBtn.Visible = false
		clearHeadTitle()
		stopKill()
		closePlayerList()
		closeInfoGui()
		disableEffects()
		selectedTargets = {}
		if animate then TweenService:Create(knob, TweenInfo.new(0.2), { Position = UDim2.fromOffset(4, 4) }):Play()
		else knob.Position = UDim2.fromOffset(4, 4) end
	end
end

do
	local dragging, startX, startKnobX = false, 0, 0
	local function beginDrag(input)
		dragging = true startX = input.Position.X startKnobX = knob.Position.X.Offset
	end
	local function endDrag()
		if not dragging then return end
		dragging = false
		local trackW = track.AbsoluteSize.X
		local knobMax = math.max(trackW - 40, 10)
		if knob.Position.X.Offset >= knobMax * 0.45 then setState(true, true) else setState(false, true) end
	end
	knob.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then beginDrag(input) end
	end)
	track.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then beginDrag(input) end
	end)
	UIS.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then endDrag() end
	end)
	UIS.InputChanged:Connect(function(input)
		if not dragging then return end
		if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
			local trackW = track.AbsoluteSize.X
			local knobMax = math.max(trackW - 40, 10)
			local nx = math.clamp(startKnobX + (input.Position.X - startX), 4, knobMax)
			knob.Position = UDim2.fromOffset(nx, 4)
			track.BackgroundColor3 = C.green:Lerp(C.red, (nx - 4) / math.max(knobMax - 4, 1))
		end
	end)
end

local resize = Instance.new("TextButton")
resize.Name = "ResizeHandle"
resize.Size = UDim2.fromOffset(22, 22)
resize.Position = UDim2.new(1, -22, 1, -22)
resize.BackgroundColor3 = C.purple2
resize.BackgroundTransparency = 0.35
resize.Text = ""
resize.BorderSizePixel = 0
resize.ZIndex = 20
resize.Parent = main
corner(resize, 6)

local g1 = Instance.new("Frame")
g1.Size = UDim2.fromOffset(10, 2)
g1.Position = UDim2.fromOffset(7, 14)
g1.BackgroundColor3 = C.neon
g1.BorderSizePixel = 0
g1.Rotation = -40
g1.Parent = resize

local g2 = Instance.new("Frame")
g2.Size = UDim2.fromOffset(6, 2)
g2.Position = UDim2.fromOffset(11, 10)
g2.BackgroundColor3 = C.neon
g2.BorderSizePixel = 0
g2.Rotation = -40
g2.Parent = resize

do
	local resizing, startPos, startW
	local aspect = BASE_W / BASE_H
	resize.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			resizing = true startPos = input.Position startW = main.AbsoluteSize.X
		end
	end)
	UIS.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then resizing = false end
	end)
	UIS.InputChanged:Connect(function(input)
		if not resizing then return end
		if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
			local dx = input.Position.X - startPos.X
			local dy = input.Position.Y - startPos.Y
			local nw = math.max(startW + (dx + dy) * 0.5, 200)
			main.Size = UDim2.fromOffset(nw, nw / aspect)
		end
	end)
end

setMode(1)
enableAntiAFK()
enableAntiVoid()

task.spawn(function()
	while gui.Parent do
		if running then updateInfo() end
		task.wait(0.2)
	end
end)

player.CharacterAdded:Connect(function()
	task.wait(0.5)
	if running then applyStats() updateHeadTitle() enableNoclip() enableAntiLaser() end
end)

print("[FIXUS v11] ready - aura " .. AURA_RANGE .. " | move humano | resize | anti-laser")
