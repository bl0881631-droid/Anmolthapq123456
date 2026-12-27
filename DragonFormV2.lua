-- DRAGON FORM V2 | R6 + R15 | LocalScript / Delta
-- Visual on your screen. Real flight/dash movement only in a game you own.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local player = Players.LocalPlayer
local myGame = RunService:IsStudio() or game.CreatorId == player.UserId

local env = getgenv and getgenv() or _G
if env.DragonV2Cleanup then env.DragonV2Cleanup() end

local ROAR_ID = "" -- optional: your own audio, "rbxassetid://..."
local DARK, RED = Color3.fromRGB(35, 10, 20), Color3.fromRGB(255, 45, 45)
local GOLD, ORANGE = Color3.fromRGB(255, 200, 40), Color3.fromRGB(255, 110, 0)
local FIRE = ColorSequence.new(GOLD, Color3.fromRGB(255, 30, 0))
local NEON, METAL = Enum.Material.Neon, Enum.Material.Metal

local folder = Instance.new("Folder", workspace)
folder.Name = "DragonV2FX"
local connections = {}
local char, root, hum, torso
local active, flying, holdFly, holdBreath = false, false, false, false
local parts, wings, tail, orbs, motors = {}, {}, {}, {}, {}
local breathEmitter, mouth, charging, breathUntil = nil, nil, 0, 0
local action, actionStart, lift = nil, 0, 0
local cooldowns = {}

local function track(c) table.insert(connections, c) end

local function newPart(size, color, material, shape)
	local p = Instance.new("Part")
	p.Size, p.Color, p.Material = size, color, material or NEON
	p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow, p.Massless = false, false, false, false, true
	if shape == "ball" then p.Shape = Enum.PartType.Ball end
	return p
end

-- weld a body part to a limb; returns the weld so it can be animated
local function attach(limb, size, offset, color, material, shape)
	local p
	if shape == "wedge" then
		p = Instance.new("WedgePart")
		p.Size, p.Color, p.Material = size, color, material or METAL
		p.CanCollide, p.CanTouch, p.CanQuery, p.Massless = false, false, false, true
	else
		p = newPart(size, color, material, shape)
	end
	local w = Instance.new("Weld")
	w.Part0, w.Part1, w.C0 = limb, p, offset
	w.Parent = p
	p.Parent = folder
	table.insert(parts, p)
	return w
end

local function emitter(parent, color, rate, size, speed)
	local e = Instance.new("ParticleEmitter")
	e.Color = typeof(color) == "ColorSequence" and color or ColorSequence.new(color)
	e.Rate, e.LightEmission = rate, 1
	e.Size = NumberSequence.new(size, 0)
	e.Speed = NumberRange.new(speed * 0.6, speed)
	e.Lifetime = NumberRange.new(0.3, 0.7)
	e.SpreadAngle = Vector2.new(15, 15)
	e.Parent = parent
	return e
end

local function effect(size, color, cf, seconds, goal, shape)
	local p = newPart(size, color, NEON, shape)
	p.Anchored, p.CFrame = true, cf
	p.Parent = folder
	goal.Transparency = 1
	TweenService:Create(p, TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), goal):Play()
	Debris:AddItem(p, seconds)
	return p
end

local function ring(position, color, size)
	local p = effect(Vector3.new(0.3, 2, 2), color, CFrame.new(position) * CFrame.Angles(0, 0, math.pi / 2),
		0.6, { Size = Vector3.new(0.1, size, size) })
	p.Shape = Enum.PartType.Cylinder
end

local function shake(power)
	local h = hum
	task.spawn(function()
		for i = 12, 1, -1 do
			h.CameraOffset = Vector3.new(math.random() - 0.5, math.random() - 0.5, 0) * power * i / 12
			task.wait(0.03)
		end
		h.CameraOffset = Vector3.zero
	end)
end

local function build()
	local head = char:FindFirstChild("Head")
	torso = char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso")
	if not head or not torso then return false end
	local V, C, A = Vector3.new, CFrame.new, CFrame.Angles

	for _, s in ipairs({ -1, 1 }) do
		-- curved horns and glowing eyes
		attach(head, V(0.3, 0.9, 0.35), C(s * 0.45, 0.8, 0.1) * A(0.4, 0, -s * 0.45), DARK, METAL)
		attach(head, V(0.18, 0.7, 0.22), C(s * 0.7, 1.4, 0.5) * A(0.9, 0, -s * 0.3), RED)
		attach(head, V(0.22, 0.1, 0.08), C(s * 0.22, 0.18, -0.62) * A(0, 0, s * 0.3), GOLD)
		-- shoulder spikes
		for i = 0, 2 do
			attach(torso, V(0.25, 0.9 - i * 0.2, 0.25), C(s * (0.9 + i * 0.3), 0.9, 0) * A(0, 0, -s * (0.3 + i * 0.3)), i == 0 and RED or DARK, i == 0 and NEON or METAL)
		end
		-- wings: 3 bones and 4 membranes each
		local wing = { side = s, list = {} }
		for i = 1, 3 do
			local bone = attach(torso, V(2.2, 0.25, 0.25), C(), DARK, METAL)
			table.insert(wing.list, { weld = bone, index = i, bone = true })
		end
		for i = 1, 4 do
			local skin = attach(torso, V(1.5, 3.4 - i * 0.45, 0.08), C(), RED)
			skin.Part1.Transparency = 0.3
			table.insert(wing.list, { weld = skin, index = i })
		end
		table.insert(wings, wing)
		-- claws
		local hand = char:FindFirstChild(s == 1 and "RightHand" or "LeftHand") or char:FindFirstChild(s == 1 and "Right Arm" or "Left Arm")
		if hand then
			for i = -1, 1 do
				attach(hand, V(0.12, 0.6, 0.15), C(i * 0.25, -hand.Size.Y / 2 - 0.2, -0.3) * A(0.6, 0, 0), GOLD)
			end
		end
	end
	for i = 0, 3 do -- back spikes
		attach(torso, V(0.18, 0.55, 0.6), C(0, 0.7 - i * 0.45, 0.7) * A(0, math.pi, 0), RED, NEON, "wedge")
	end
	for i = 1, 9 do -- tail
		local size = 1.1 - i * 0.09
		local seg = attach(torso, V(size, size, 0.85), C(), i % 3 == 0 and RED or DARK, i % 3 == 0 and NEON or METAL)
		table.insert(tail, seg)
	end
	emitter(tail[9].Part1, FIRE, 20, 0.7, 2)

	for i = 1, 3 do
		local orb = newPart(V(1.1, 1.1, 1.1), ORANGE, NEON, "ball")
		orb.Anchored = true
		orb.Parent = folder
		emitter(orb, FIRE, 18, 1.1, 1)
		local light = Instance.new("PointLight", orb)
		light.Color, light.Range = ORANGE, 9
		table.insert(orbs, orb)
		table.insert(parts, orb)
	end

	mouth = newPart(Vector3.one, ORANGE)
	mouth.Anchored, mouth.Transparency = true, 1
	mouth.Parent = folder
	table.insert(parts, mouth)
	breathEmitter = emitter(mouth, FIRE, 90, 2.6, 45)
	breathEmitter.EmissionDirection = Enum.NormalId.Front
	breathEmitter.Enabled = false

	-- cache joints once (no per-frame scanning)
	for _, m in ipairs(char:GetDescendants()) do
		if m:IsA("Motor6D") then motors[m.Name:gsub(" ", "")] = m end
	end
	return true
end

local function untransform()
	active, flying, holdFly, holdBreath = false, false, false, false
	action, lift, charging, breathUntil = nil, 0, 0, 0
	for _, p in ipairs(parts) do p:Destroy() end
	for _, m in pairs(motors) do
		if m.Parent then m.Transform = CFrame.identity end
	end
	if hum then hum.CameraOffset = Vector3.zero end
	table.clear(parts)
	table.clear(wings)
	table.clear(tail)
	table.clear(orbs)
	table.clear(motors)
end

local function transform()
	char = player.Character
	root = char and char:FindFirstChild("HumanoidRootPart")
	hum = char and char:FindFirstChildOfClass("Humanoid")
	if not root or not hum or hum.Health <= 0 or not build() then return end
	active = true
	ring(root.Position, RED, 30)
	effect(Vector3.one * 2, GOLD, root.CFrame, 0.7, { Size = Vector3.one * 14 }, "ball")
	shake(0.8)
end

local function pose(name, x, y, z, offset)
	local m = motors[name]
	if not m then return end
	local c = m.C0.Rotation
	local goal = c:Inverse() * CFrame.Angles(math.rad(x), math.rad(y or 0), math.rad(z or 0)) * c
	if offset then goal = CFrame.new(c:Inverse() * offset) * goal end
	m.Transform = goal
end

track(RunService.PreSimulation:Connect(function(dt)
	if not active or not root.Parent then return end
	local t = os.clock()
	local airborne = flying or holdFly
	lift += ((airborne and not myGame and 4 or 0) - lift) * math.min(dt * 4, 1)
	local move = root.CFrame:VectorToObjectSpace(hum.MoveDirection)
	local age = t - actionStart
	if action and age > 0.9 then action = nil end

	if airborne or lift > 0.1 then
		local bob = math.sin(t * 3) * 0.25
		pose("Root", move.Z * 30, 0, -move.X * 25, Vector3.new(0, lift + bob, 0))
		pose("RootJoint", move.Z * 30, 0, -move.X * 25, Vector3.new(0, lift + bob, 0))
		pose("RightHip", -15) pose("LeftHip", 15)
		pose("RightKnee", -40) pose("LeftKnee", -20)
		pose("RightShoulder", -20, 0, 35) pose("LeftShoulder", -20, 0, -35)
	elseif motors.Root then
		motors.Root.Transform = CFrame.identity
	elseif motors.RootJoint then
		motors.RootJoint.Transform = CFrame.identity
	end
	if action == "roar" then
		pose("RightShoulder", 20, 0, 80) pose("LeftShoulder", 20, 0, -80)
		pose("Neck", 30)
	elseif action == "slam" then
		local arm = age < 0.35 and 170 or 30
		pose("RightShoulder", arm) pose("LeftShoulder", arm)
		pose("Waist", age < 0.35 and 20 or -40)
	elseif action == "dash" then
		pose("RightShoulder", -70) pose("LeftShoulder", -70)
		pose("Waist", -35)
	elseif holdBreath or t < breathUntil then
		pose("Neck", -10 + math.sin(t * 30) * 3)
		pose("RightShoulder", -25, 0, 30) pose("LeftShoulder", -25, 0, -30)
	end
end))

track(RunService.RenderStepped:Connect(function()
	if not active or not root.Parent then return end
	local t = os.clock()
	local airborne = flying or holdFly
	local speed = action == "roar" and 14 or airborne and 9 or 2.5
	local flap = math.sin(t * speed) * (airborne and 0.7 or 0.25)
	for _, wing in ipairs(wings) do
		local s = wing.side
		local base = CFrame.new(s * 0.5, 0.5, 0.6) * CFrame.Angles(0, -s * (0.35 + flap), s * (0.35 + flap * 0.5))
		for _, piece in ipairs(wing.list) do
			local i = piece.index
			if piece.bone then
				piece.weld.C0 = base * CFrame.new(s * (i * 2 - 0.9), math.sin(i) * 0.5, 0)
			else
				piece.weld.C0 = base * CFrame.new(s * (i * 1.4 - 0.5), -1.5 + i * 0.25, 0.05) * CFrame.Angles(0, 0, s * i * 0.07)
			end
		end
	end
	for i, seg in ipairs(tail) do
		local sway = math.sin(t * 3 - i * 0.5) * i * 0.12
		seg.C0 = CFrame.new(sway, -1 - i * 0.22 + i * i * 0.022, 0.4 + i * 0.6) * CFrame.Angles(0.3 - i * 0.05, sway * 0.4, 0)
	end
	for i, orb in ipairs(orbs) do
		local a = t * 2.5 + i * math.pi * 2 / 3
		orb.CFrame = torso.CFrame * CFrame.new(math.cos(a) * 4.5, math.sin(t * 3 + i) * 0.8, math.sin(a) * 4.5)
	end
	local head = char:FindFirstChild("Head")
	if head then
		mouth.CFrame = root.CFrame.Rotation + head.Position + root.CFrame.LookVector
		breathEmitter.Enabled = holdBreath or t < breathUntil
		breathEmitter.Rate = t < charging and 180 or 90
	end
	if myGame and airborne then
		root.AssemblyLinearVelocity = hum.MoveDirection * 50 + Vector3.new(0, holdFly and 28 or 1.5, 0)
	end
end))

-- ===== UI =====
local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn = "DragonV2Gui", false
gui.Parent = player:WaitForChild("PlayerGui")

local panel = Instance.new("Frame", gui)
panel.AnchorPoint, panel.Position = Vector2.new(1, 0.5), UDim2.new(1, -8, 0.45, 0)
panel.Size, panel.BackgroundTransparency = UDim2.fromOffset(204, 230), 1
local grid = Instance.new("UIGridLayout", panel)
grid.CellSize, grid.CellPadding = UDim2.fromOffset(100, 40), UDim2.fromOffset(4, 6)
grid.SortOrder = Enum.SortOrder.LayoutOrder

local function button(text, parent, order, color)
	local b = Instance.new("TextButton")
	b.Text, b.LayoutOrder, b.BackgroundColor3 = text, order, color or Color3.fromRGB(50, 15, 30)
	b.TextColor3, b.Font, b.TextSize = Color3.new(1, 1, 1), Enum.Font.GothamBold, 13
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 12)
	local stroke = Instance.new("UIStroke", b)
	stroke.ApplyStrokeMode, stroke.Color, stroke.Thickness = Enum.ApplyStrokeMode.Border, ORANGE, 1.5
	local scale = Instance.new("UIScale", b)
	b.InputBegan:Connect(function() TweenService:Create(scale, TweenInfo.new(0.08), { Scale = 0.9 }):Play() end)
	b.InputEnded:Connect(function() TweenService:Create(scale, TweenInfo.new(0.2, Enum.EasingStyle.Back), { Scale = 1 }):Play() end)
	b.Parent = parent
	return b
end

local status = button("Idle", gui, 0, Color3.fromRGB(20, 10, 15))
status.Size, status.AnchorPoint = UDim2.fromOffset(204, 30), Vector2.new(1, 0)
status.Position = UDim2.new(1, -8, 0.45, -150)

local function ready(b, name, seconds)
	if not active or (cooldowns[name] or 0) > os.clock() then return false end
	cooldowns[name] = os.clock() + seconds
	local text = b.Text
	task.spawn(function()
		while cooldowns[name] > os.clock() do
			b.Text = string.format("%.1fs", cooldowns[name] - os.clock())
			task.wait(0.1)
		end
		b.Text = text
	end)
	return true
end

local function play(name)
	action, actionStart = name, os.clock()
end

local form = button("🐲 DRAGON", panel, 1, Color3.fromRGB(140, 25, 25))
form.Activated:Connect(function()
	if active then untransform() else transform() end
end)

local roar = button("🗣️ ROAR", panel, 2)
roar.Activated:Connect(function()
	if not ready(roar, "roar", 4) then return end
	play("roar")
	local sound = Instance.new("Sound", root)
	sound.SoundId = ROAR_ID ~= "" and ROAR_ID or "rbxasset://sounds/action_falling.mp3"
	sound.PlaybackSpeed, sound.Volume = ROAR_ID ~= "" and 1 or 0.35, 3
	sound:Play()
	Debris:AddItem(sound, 1.5)
	shake(0.9)
	for _ = 1, 3 do
		if not active then break end
		ring(root.Position, RED, 40)
		task.wait(0.2)
	end
end)

local slam = button("🌋 SLAM", panel, 3)
slam.Activated:Connect(function()
	if not ready(slam, "slam", 3) then return end
	play("slam")
	task.wait(0.35)
	if not active then return end
	local feet = root.Position - Vector3.new(0, 2.8, 0)
	ring(feet, ORANGE, 45)
	effect(Vector3.one * 3, ORANGE, CFrame.new(feet), 0.5, { Size = Vector3.one * 18 }, "ball")
	shake(1.8)
	for i = 1, 16 do
		local a = i / 16 * math.pi * 2
		local spot = feet + Vector3.new(math.cos(a), 0, math.sin(a)) * 8
		effect(Vector3.new(1.4, 0.3, 1.4), RED, CFrame.new(spot) * CFrame.Angles(a, a, 0), 0.8, { Size = Vector3.new(1, 6, 1) })
	end
end)

local dash = button("💨 DASH", panel, 4)
dash.Activated:Connect(function()
	if not ready(dash, "dash", 2) then return end
	play("dash")
	local velocity
	if myGame then
		velocity = Instance.new("BodyVelocity")
		velocity.MaxForce = Vector3.new(1e5, 0, 1e5)
		velocity.Velocity = root.CFrame.LookVector * 100
		velocity.Parent = root
		Debris:AddItem(velocity, 0.25)
	end
	for i = 1, 8 do
		if not active then break end
		local back = myGame and 0 or i * 1.3
		effect(Vector3.new(2, 4.5, 0.3), i % 2 == 0 and RED or ORANGE, root.CFrame * CFrame.new(0, 0, back), 0.35, {})
		task.wait(0.03)
	end
end)

local function hold(b, onChange)
	b.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			if not active then return end
			onChange(true)
			local changed
			changed = input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					changed:Disconnect()
					onChange(false)
				end
			end)
		end
	end)
end

hold(button("🔥 HOLD FIRE", panel, 5), function(down)
	if down and (cooldowns.breath or 0) > os.clock() then return end
	if not down and holdBreath then cooldowns.breath = os.clock() + 1.2 end
	holdBreath = down
end)

local charge = button("⚡ CHARGE", panel, 6)
charge.Activated:Connect(function()
	if not ready(charge, "charge", 5) then return end
	charging, breathUntil = os.clock() + 3, os.clock() + 3
	effect(Vector3.one * 7, GOLD, mouth.CFrame, 0.5, { Size = Vector3.one }, "ball")
end)

hold(button("🚀 HOLD FLY", panel, 7), function(down)
	holdFly = down
	if down then flying = true end
end)

local land = button("🛬 LAND", panel, 8)
land.Activated:Connect(function()
	if not active or not flying then return end
	flying, holdFly = false, false
	ring(root.Position - Vector3.new(0, 2.8, 0), GOLD, 20)
end)

local menu = button("MENU", panel, 9)
menu.Parent = gui
menu.Size, menu.AnchorPoint = UDim2.fromOffset(70, 30), Vector2.new(1, 0)
menu.Position = UDim2.new(1, -216, 0.45, -150)
menu.Activated:Connect(function() panel.Visible = not panel.Visible end)

track(RunService.Heartbeat:Connect(function()
	if active and (not hum.Parent or hum.Health <= 0 or player.Character ~= char) then untransform() end
	local t = os.clock()
	status.Text = not active and "Idle" or t < charging and "⚡ Charging" or (holdBreath or t < breathUntil) and "🔥 Breathing"
		or (flying or holdFly) and "🚀 Flying" or "🐲 Dragon"
	form.Text = active and "❌ REVERT" or "🐲 DRAGON"
end))

env.DragonV2Cleanup = function()
	untransform()
	for _, c in ipairs(connections) do c:Disconnect() end
	gui:Destroy()
	folder:Destroy()
end
