--[[ 
DRAGON FORM V1 — LocalScript
For your OWN Roblox experience / private Studio testing.
Place in StarterPlayer > StarterPlayerScripts.
This is a client-side visual + movement prototype. It does not damage other players
or replicate executor-only changes to the server.

Features:
- Dragon horns, tail, shoulder spikes (welded to character)
- Three orbiting fire orbs
- Procedural wing flap while flying
- Roar shockwave, ground slam burst, dash trail
- Breath particle stream + 3-second charge boost
- Live status panel
- Cooldowns: Roar 4s, Slam 3s, Dash 2s, Breath 1.2s
- Mobile hold controls: FLY, BREATH, LAND; action buttons
- Respawn/death cleanup and no per-frame descendant scans

Controls:
  F = toggle flight, hold Space = fly upward, Ctrl = descend
  B = breathe, R = roar, G = ground slam, Q = dash, E = charge breath
  Mobile: hold FLY / BREATH; tap ROAR / SLAM / DASH / CHARGE / LAND

NOTE:
This script is intentionally local-only. For a real multiplayer game, implement
server-authoritative damage, cooldown validation, and replication separately.
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local Lighting = game:GetService("Lighting")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local CONFIG = {
    FlySpeed = 58,
    DashSpeed = 105,
    DashTime = 0.22,
    FlyLift = 12,
    OrbRadius = 4.2,
    OrbHeight = 1.7,
    OrbSpeed = 1.8,
    WingFrequency = 8,
    WingAngle = math.rad(38),
    BreathRange = 75,
    BreathRate = 35,
    ChargedBreathRate = 70,
    RoarCooldown = 4,
    SlamCooldown = 3,
    DashCooldown = 2,
    BreathCooldown = 1.2,
    ChargeDuration = 3,
    MobileParticles = 10,
    DesktopParticles = 22,
}

local isMobile = UserInputService.TouchEnabled
local particleRate = isMobile and CONFIG.MobileParticles or CONFIG.DesktopParticles

local character, humanoid, root, head, torso
local dragonFolder
local parts = {}
local connections = {}
local effects = {}
local flying = false
local breathing = false
local charging = false
local alive = false
local lastRoar, lastSlam, lastDash, lastBreath = -math.huge, -math.huge, -math.huge, -math.huge
local status = "Idle"
local flightVelocity, flightGyro
local breathAttachment, breathEmitter
local wingMotors = {}
local mobileGui
local heldFly, heldBreath = false, false
local flightClock = 0
local orbitClock = 0

local function trackConnection(connection)
    table.insert(connections, connection)
    return connection
end

local function makePart(name, size, color, material, parent, shape)
    local p = Instance.new("Part")
    p.Name = name
    p.Size = size
    p.Color = color
    p.Material = material or Enum.Material.Neon
    p.Anchored = false
    p.CanCollide = false
    p.CanTouch = false
    p.CanQuery = false
    p.Massless = true
    p.TopSurface = Enum.SurfaceType.Smooth
    p.BottomSurface = Enum.SurfaceType.Smooth
    if shape then p.Shape = shape end
    p.Parent = parent
    return p
end

local function weldTo(part, target, c0)
    local weld = Instance.new("Weld")
    weld.Part0 = target
    weld.Part1 = part
    weld.C0 = c0 or CFrame.new()
    weld.Parent = part
    return weld
end

local function addMesh(part, meshType, scale)
    local mesh = Instance.new("SpecialMesh")
    mesh.MeshType = meshType
    mesh.Scale = scale
    mesh.Parent = part
    return mesh
end

local function setStatus(value)
    status = value
    if mobileGui then
        local label = mobileGui:FindFirstChild("StatusText", true)
        if label then label.Text = "DRAGON STATUS  •  " .. value end
    end
end

local function makeBurst(position, color, maxSize, duration, count)
    local ring = makePart("DragonShockwave", Vector3.new(1, 0.18, 1), color, Enum.Material.Neon, workspace)
    ring.Anchored = true
    ring.CFrame = CFrame.new(position) * CFrame.Angles(math.rad(90), 0, 0)
    ring.Transparency = 0.12
    local mesh = Instance.new("SpecialMesh")
    mesh.MeshType = Enum.MeshType.Cylinder
    mesh.Scale = Vector3.new(1, 1, 1)
    mesh.Parent = ring
    local tween = TweenService:Create(ring, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
        Size = Vector3.new(maxSize, 0.18, maxSize),
        Transparency = 1
    })
    tween:Play()
    Debris:AddItem(ring, duration + 0.15)

    local attachmentPart = makePart("BurstParticles", Vector3.new(0.2,0.2,0.2), color, Enum.Material.Neon, workspace)
    attachmentPart.Transparency = 1
    attachmentPart.Anchored = true
    attachmentPart.CFrame = CFrame.new(position)
    local attachment = Instance.new("Attachment", attachmentPart)
    local emitter = Instance.new("ParticleEmitter")
    emitter.Texture = "rbxasset://textures/particles/sparkles_main.dds"
    emitter.Color = ColorSequence.new(color)
    emitter.Lifetime = NumberRange.new(0.35, 0.8)
    emitter.Speed = NumberRange.new(12, 30)
    emitter.SpreadAngle = Vector2.new(180, 180)
    emitter.Rate = 0
    emitter.LightEmission = 0.8
    emitter.Parent = attachment
    emitter:Emit(math.min(count or particleRate, particleRate * 2))
    Debris:AddItem(attachmentPart, 1.2)
end

local function playLocalSound(soundId, volume, speed)
    if not root then return end
    local sound = Instance.new("Sound")
    sound.SoundId = soundId
    sound.Volume = volume or 0.8
    sound.PlaybackSpeed = speed or 1
    sound.RollOffMaxDistance = 90
    sound.Parent = root
    sound:Play()
    Debris:AddItem(sound, 5)
end

local function clearDragon()
    alive = false
    flying = false
    breathing = false
    charging = false
    heldFly = false
    heldBreath = false
    if flightVelocity then flightVelocity:Destroy(); flightVelocity = nil end
    if flightGyro then flightGyro:Destroy(); flightGyro = nil end
    for _, c in ipairs(connections) do
        pcall(function() c:Disconnect() end)
    end
    table.clear(connections)
    for _, obj in ipairs(effects) do
        pcall(function() obj:Destroy() end)
    end
    table.clear(effects)
    if dragonFolder then dragonFolder:Destroy(); dragonFolder = nil end
    if mobileGui then mobileGui:Destroy(); mobileGui = nil end
    table.clear(parts)
    table.clear(wingMotors)
end

local function createDragonParts()
    dragonFolder = Instance.new("Folder")
    dragonFolder.Name = "LocalDragonCosmetics"
    dragonFolder.Parent = character

    local hornColor = Color3.fromRGB(30, 28, 38)
    local scaleColor = Color3.fromRGB(28, 110, 92)
    local glowColor = Color3.fromRGB(255, 105, 28)

    -- Curved-looking paired horns, built from tapered cones.
    for side = -1, 1, 2 do
        local horn = makePart("DragonHorn", Vector3.new(0.42, 1.25, 0.42), hornColor, Enum.Material.Slate, dragonFolder)
        addMesh(horn, Enum.MeshType.FileMesh, Vector3.new(0.72, 1.55, 0.72))
        weldTo(horn, head, CFrame.new(side * 0.48, 0.58, 0.05) * CFrame.Angles(math.rad(-18), 0, math.rad(side * 18)))
        table.insert(parts, horn)
    end

    -- Tail segments welded in a chain to the torso/root.
    local tailBase = makePart("DragonTailBase", Vector3.new(0.8, 0.8, 1.3), scaleColor, Enum.Material.Slate, dragonFolder)
    tailBase.Shape = Enum.PartType.Ball
    weldTo(tailBase, torso, CFrame.new(0, -0.35, 0.75) * CFrame.Angles(math.rad(18), 0, 0))
    table.insert(parts, tailBase)

    local tailMid = makePart("DragonTailMid", Vector3.new(0.55, 0.55, 1.45), scaleColor, Enum.Material.Slate, dragonFolder)
    tailMid.Shape = Enum.PartType.Ball
    weldTo(tailMid, tailBase, CFrame.new(0, 0, 0.95) * CFrame.Angles(math.rad(-10), 0, 0))
    table.insert(parts, tailMid)

    local tailTip = makePart("DragonTailTip", Vector3.new(0.18, 0.18, 1.15), glowColor, Enum.Material.Neon, dragonFolder)
    tailTip.Shape = Enum.PartType.Ball
    weldTo(tailTip, tailMid, CFrame.new(0, 0, 0.85) * CFrame.Angles(math.rad(-18), 0, 0))
    table.insert(parts, tailTip)

    -- Shoulder spikes.
    for side = -1, 1, 2 do
        for i = 1, 3 do
            local spike = makePart("ShoulderSpike", Vector3.new(0.3, 0.8, 0.3), hornColor, Enum.Material.Slate, dragonFolder)
            addMesh(spike, Enum.MeshType.FileMesh, Vector3.new(0.55, 1.2, 0.55))
            weldTo(spike, torso, CFrame.new(side * (0.72 + (i-1)*0.08), 0.48, -0.28 + (i-1)*0.42) * CFrame.Angles(math.rad(-28), 0, math.rad(side * 24)))
            table.insert(parts, spike)
        end
    end

    -- Wings: two procedural panels with motor joints.
    for side = -1, 1, 2 do
        local wing = makePart("DragonWing", Vector3.new(0.22, 0.22, 3.8), Color3.fromRGB(22, 75, 70), Enum.Material.SmoothPlastic, dragonFolder)
        local mesh = Instance.new("SpecialMesh")
        mesh.MeshType = Enum.MeshType.Wedge
        mesh.Scale = Vector3.new(1.4, 0.35, 2.8)
        mesh.Parent = wing
        local motor = Instance.new("Motor6D")
        motor.Name = "WingMotor"
        motor.Part0 = torso
        motor.Part1 = wing
        motor.C0 = CFrame.new(side * 0.65, 0.45, 0.15) * CFrame.Angles(0, math.rad(side * 90), 0)
        motor.C1 = CFrame.new(0, 0, -1.55)
        motor.Parent = torso
        table.insert(wingMotors, {motor = motor, side = side})
        table.insert(parts, wing)
    end

    -- Three orbiting fire orbs.
    for i = 1, 3 do
        local orb = makePart("DragonFireOrb", Vector3.new(0.72, 0.72, 0.72), glowColor, Enum.Material.Neon, dragonFolder, Enum.PartType.Ball)
        orb.Anchored = true
        orb.Massless = true
        local light = Instance.new("PointLight")
        light.Color = glowColor
        light.Brightness = 1.2
        light.Range = 9
        light.Parent = orb
        local fire = Instance.new("ParticleEmitter")
        fire.Texture = "rbxasset://textures/particles/fire_main.dds"
        fire.Rate = particleRate
        fire.Lifetime = NumberRange.new(0.2, 0.45)
        fire.Speed = NumberRange.new(0.5, 2)
        fire.SpreadAngle = Vector2.new(180, 180)
        fire.Size = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0.45),
            NumberSequenceKeypoint.new(1, 0)
        })
        fire.Parent = orb
        table.insert(parts, orb)
    end

    -- Breath emitter is attached once; it is never rediscovered by scanning.
    breathAttachment = Instance.new("Attachment")
    breathAttachment.Position = Vector3.new(0, 0, -0.7)
    breathAttachment.Parent = head
    breathEmitter = Instance.new("ParticleEmitter")
    breathEmitter.Name = "DragonBreath"
    breathEmitter.Texture = "rbxasset://textures/particles/fire_main.dds"
    breathEmitter.Enabled = false
    breathEmitter.Rate = CONFIG.BreathRate
    breathEmitter.Lifetime = NumberRange.new(0.35, 0.65)
    breathEmitter.Speed = NumberRange.new(38, 58)
    breathEmitter.SpreadAngle = Vector2.new(10, 10)
    breathEmitter.EmissionDirection = Enum.NormalId.Front
    breathEmitter.LightEmission = 1
    breathEmitter.Size = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 1.15),
        NumberSequenceKeypoint.new(1, 0)
    })
    breathEmitter.Parent = breathAttachment
    table.insert(effects, breathAttachment)
end

local function makeButton(parent, name, text, position, size, color)
    local button = Instance.new("TextButton")
    button.Name = name
    button.Text = text
    button.Size = size
    button.Position = position
    button.BackgroundColor3 = color
    button.BackgroundTransparency = 0.12
    button.TextColor3 = Color3.new(1,1,1)
    button.TextScaled = true
    button.Font = Enum.Font.GothamBold
    button.BorderSizePixel = 0
    button.Parent = parent
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 12)
    corner.Parent = button
    local stroke = Instance.new("UIStroke")
    stroke.Color = Color3.fromRGB(255, 160, 70)
    stroke.Thickness = 1.3
    stroke.Parent = button
    return button
end

local function createUI()
    local gui = Instance.new("ScreenGui")
    gui.Name = "DragonControlUI"
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    gui.Parent = playerGui
    mobileGui = gui

    local panel = Instance.new("Frame")
    panel.Name = "Panel"
    panel.Size = UDim2.fromOffset(220, 48)
    panel.Position = UDim2.new(0, 14, 0, 70)
    panel.BackgroundColor3 = Color3.fromRGB(15, 20, 27)
    panel.BackgroundTransparency = 0.12
    panel.BorderSizePixel = 0
    panel.Parent = gui
    Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 12)

    local label = Instance.new("TextLabel")
    label.Name = "StatusText"
    label.Size = UDim2.fromScale(1,1)
    label.BackgroundTransparency = 1
    label.Text = "DRAGON STATUS  •  Idle"
    label.TextColor3 = Color3.fromRGB(255, 190, 110)
    label.Font = Enum.Font.GothamBold
    label.TextScaled = true
    label.Parent = panel

    local function actionButton(name, text, x, y, callback, hold)
        local button = makeButton(gui, name, text, UDim2.new(1, x, 1, y), UDim2.fromOffset(92, 42), Color3.fromRGB(28, 42, 54))
        if hold then
            button.InputBegan:Connect(function(input)
                if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
                    callback(true)
                end
            end)
            button.InputEnded:Connect(function(input)
                if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
                    callback(false)
                end
            end)
        else
            button.Activated:Connect(callback)
        end
        return button
    end

    if isMobile then
        actionButton("FlyHold", "HOLD FLY", -206, -220, function(down)
            heldFly = down
            if down then startFlying() end
        end, true)
        actionButton("BreathHold", "HOLD BREATH", -104, -220, function(down)
            heldBreath = down
            setBreathing(down)
        end, true)
        actionButton("RoarButton", "ROAR", -206, -170, roar, false)
        actionButton("SlamButton", "SLAM", -104, -170, groundSlam, false)
        actionButton("DashButton", "DASH", -206, -120, dash, false)
        actionButton("ChargeButton", "CHARGE", -104, -120, chargeBreath, false)
        actionButton("LandButton", "LAND", -206, -70, stopFlying, false)
    end
end

function startFlying()
    if not alive or flying or not root then return end
    flying = true
    setStatus("Flying")
    flightVelocity = Instance.new("BodyVelocity")
    flightVelocity.Name = "DragonFlightVelocity"
    flightVelocity.MaxForce = Vector3.new(1e6, 1e6, 1e6)
    flightVelocity.P = 25000
    flightVelocity.Velocity = Vector3.zero
    flightVelocity.Parent = root
    flightGyro = Instance.new("BodyGyro")
    flightGyro.Name = "DragonFlightGyro"
    flightGyro.MaxTorque = Vector3.new(1e6, 1e6, 1e6)
    flightGyro.P = 18000
    flightGyro.D = 700
    flightGyro.CFrame = root.CFrame
    flightGyro.Parent = root
    humanoid:ChangeState(Enum.HumanoidStateType.Physics)
end

function stopFlying()
    flying = false
    heldFly = false
    if flightVelocity then flightVelocity:Destroy(); flightVelocity = nil end
    if flightGyro then flightGyro:Destroy(); flightGyro = nil end
    if humanoid and humanoid.Health > 0 then
        humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
    end
    if alive then setStatus(breathing and "Breathing" or "Dragon") end
end

function setBreathing(on)
    if not alive or not breathEmitter then return end
    if on then
        local now = os.clock()
        if now - lastBreath < CONFIG.BreathCooldown then return end
        lastBreath = now
        breathing = true
        breathEmitter.Enabled = true
        breathEmitter.Rate = charging and CONFIG.ChargedBreathRate or CONFIG.BreathRate
        setStatus(charging and "Charging" or "Breathing")
    else
        breathing = false
        breathEmitter.Enabled = false
        if alive then setStatus(flying and "Flying" or "Dragon") end
    end
end

function roar()
    if not alive or os.clock() - lastRoar < CONFIG.RoarCooldown then return end
    lastRoar = os.clock()
    setStatus("Dragon")
    makeBurst(root.Position, Color3.fromRGB(255, 130, 40), 34, 0.55, particleRate * 2)
    playLocalSound("rbxasset://sounds/electronicpingshort.wav", 1, 0.55)
end

function groundSlam()
    if not alive or os.clock() - lastSlam < CONFIG.SlamCooldown then return end
    lastSlam = os.clock()
    makeBurst(root.Position - Vector3.new(0, 2.5, 0), Color3.fromRGB(255, 75, 24), 42, 0.48, particleRate * 2)
    local original = workspace.CurrentCamera.FieldOfView
    local camera = workspace.CurrentCamera
    if camera then
        TweenService:Create(camera, TweenInfo.new(0.08), {FieldOfView = original + 8}):Play()
        task.delay(0.1, function()
            if camera then TweenService:Create(camera, TweenInfo.new(0.22), {FieldOfView = original}):Play() end
        end)
    end
    playLocalSound("rbxasset://sounds/impact_water.mp3", 0.8, 0.8)
end

function dash()
    if not alive or os.clock() - lastDash < CONFIG.DashCooldown then return end
    lastDash = os.clock()
    local direction = humanoid.MoveDirection
    if direction.Magnitude < 0.1 then direction = root.CFrame.LookVector end
    local old = root.AssemblyLinearVelocity
    root.AssemblyLinearVelocity = direction.Unit * CONFIG.DashSpeed + Vector3.new(0, math.max(old.Y, 5), 0)
    local attachment = Instance.new("Attachment")
    attachment.Parent = root
    local trail = Instance.new("ParticleEmitter")
    trail.Texture = "rbxasset://textures/particles/sparkles_main.dds"
    trail.Rate = 0
    trail.Lifetime = NumberRange.new(0.2, 0.4)
    trail.Speed = NumberRange.new(2, 5)
    trail.SpreadAngle = Vector2.new(180,180)
    trail.Parent = attachment
    trail:Emit(particleRate * 2)
    Debris:AddItem(attachment, 0.7)
end

function chargeBreath()
    if not alive or charging then return end
    charging = true
    setStatus("Charging")
    if breathEmitter and breathing then breathEmitter.Rate = CONFIG.ChargedBreathRate end
    task.delay(CONFIG.ChargeDuration, function()
        charging = false
        if breathEmitter then
            breathEmitter.Rate = CONFIG.BreathRate
        end
        if alive then setStatus(breathing and "Breathing" or (flying and "Flying" or "Dragon")) end
    end)
end

local function updateFlight(dt)
    if not flying or not root or not humanoid then return end
    local camera = workspace.CurrentCamera
    local move = humanoid.MoveDirection
    local vertical = 0
    if UserInputService:IsKeyDown(Enum.KeyCode.Space) then vertical += 1 end
    if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then vertical -= 1 end
    if heldFly and isMobile then vertical = math.max(vertical, 0.18) end
    local cameraLook = camera and camera.CFrame.LookVector or root.CFrame.LookVector
    local planar = Vector3.new(move.X, 0, move.Z)
    local velocity = planar * CONFIG.FlySpeed + Vector3.new(0, vertical * CONFIG.FlySpeed * 0.72, 0)
    if velocity.Magnitude < 1 then velocity = Vector3.new(0, -2, 0) end
    if flightVelocity then flightVelocity.Velocity = velocity end
    if flightGyro then
        local face = Vector3.new(cameraLook.X, math.clamp(cameraLook.Y, -0.25, 0.45), cameraLook.Z)
        if face.Magnitude > 0.1 then flightGyro.CFrame = CFrame.lookAt(root.Position, root.Position + face.Unit) end
    end
    flightClock += dt
end

local function updateOrbs(dt)
    if not root then return end
    orbitClock += dt * CONFIG.OrbSpeed
    local orbIndex = 0
    for _, p in ipairs(parts) do
        if p.Name == "DragonFireOrb" then
            orbIndex += 1
            local angle = orbitClock + (orbIndex - 1) * (math.pi * 2 / 3)
            local offset = Vector3.new(math.cos(angle) * CONFIG.OrbRadius, CONFIG.OrbHeight + math.sin(angle * 1.7) * 0.45, math.sin(angle) * CONFIG.OrbRadius)
            p.CFrame = root.CFrame * CFrame.new(offset)
        end
    end
end

local function updateWings()
    if not flying then
        for _, data in ipairs(wingMotors) do
            data.motor.Transform = CFrame.Angles(0, 0, math.rad(data.side * 8))
        end
        return
    end
    local flap = math.sin(os.clock() * CONFIG.WingFrequency) * CONFIG.WingAngle
    for _, data in ipairs(wingMotors) do
        data.motor.Transform = CFrame.Angles(0, 0, data.side * flap)
    end
end

local function bindInputs()
    trackConnection(UserInputService.InputBegan:Connect(function(input, processed)
        if processed or isMobile then return end
        if input.KeyCode == Enum.KeyCode.F then
            if flying then stopFlying() else startFlying() end
        elseif input.KeyCode == Enum.KeyCode.B then
            setBreathing(true)
        elseif input.KeyCode == Enum.KeyCode.R then
            roar()
        elseif input.KeyCode == Enum.KeyCode.G then
            groundSlam()
        elseif input.KeyCode == Enum.KeyCode.Q then
            dash()
        elseif input.KeyCode == Enum.KeyCode.E then
            chargeBreath()
        end
    end))
    trackConnection(UserInputService.InputEnded:Connect(function(input)
        if input.KeyCode == Enum.KeyCode.B and not isMobile then setBreathing(false) end
    end))
end

local function setupCharacter(char)
    clearDragon()
    character = char
    humanoid = char:WaitForChild("Humanoid")
    root = char:WaitForChild("HumanoidRootPart")
    head = char:WaitForChild("Head")
    torso = char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso") or root
    alive = true
    setStatus("Dragon")
    createDragonParts()
    createUI()
    bindInputs()

    trackConnection(humanoid.Died:Connect(function()
        clearDragon()
        setStatus("Idle")
    end))

    trackConnection(RunService.RenderStepped:Connect(function(dt)
        if not alive or not character or not character.Parent then return end
        updateFlight(dt)
        updateOrbs(dt)
        updateWings()
    end))
end

player.CharacterAdded:Connect(setupCharacter)
if player.Character then
    task.spawn(setupCharacter, player.Character)
else
    setStatus("Idle")
end
