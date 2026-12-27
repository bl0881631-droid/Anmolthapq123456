--[[
DRAGON FORM V2 — DELTA CLIENT VISUAL EDITION
R6 + R15 | Mobile + PC | Local-only cosmetic transformation

Paste into Delta as a client-side script.
All body parts, particles, animations and controls are local to your client.
No remotes, server damage, hitbox changes, or other-player manipulation.

PC:
  T = transform / untransform
  F = toggle flight
  Hold B = dragon breath
  R = roar | G = ground slam | Q = dash | E = charge breath
  Space = rise while flying | LeftControl = descend

Mobile:
  TRANSFORM, HOLD FLY, HOLD BREATH, ROAR, SLAM, DASH, CHARGE, LAND

Compatibility:
  R6 and R15 character part names are detected automatically.
  Rebuilds after respawn. Use the TRANSFORM button/key to remove the form.
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local Lighting = game:GetService("Lighting")

local Player = Players.LocalPlayer
local PlayerGui = Player:WaitForChild("PlayerGui")

local CFG = {
    FlySpeed = 54,
    DashSpeed = 92,
    DashDuration = 0.24,
    OrbRadius = 4.1,
    OrbHeight = 1.8,
    OrbSpeed = 1.65,
    WingRate = 7.5,
    WingAngle = math.rad(43),
    BreathRate = 28,
    ChargedBreathRate = 58,
    ChargeSeconds = 3,
    RoarCooldown = 4,
    SlamCooldown = 3,
    DashCooldown = 2,
    BreathCooldown = 1.2,
    MobileParticleRate = 8,
    DesktopParticleRate = 18,
}

local MOBILE = UserInputService.TouchEnabled
local PARTICLE_RATE = MOBILE and CFG.MobileParticleRate or CFG.DesktopParticleRate

local Character, Humanoid, Root, Head, Torso
local transform
local FormFolder, Gui
local Active = false
local Flying = false
local Breathing = false
local Charging = false
local HeldFly = false
local HeldBreath = false
local Dead = false
local Status = "Idle"
local FlightVelocity, FlightGyro
local BreathEmitter
local BreathAttachment
local WingJoints = {}
local OrbParts = {}
local BodyParts = {}
local Connections = {}
local GlobalConnections = {}
local CleanupObjects = {}
local Clock = 0
local Last = {Roar=-100, Slam=-100, Dash=-100, Breath=-100}
local CameraFov = nil

local function connect(signal, callback)
    local c = signal:Connect(callback)
    table.insert(Connections, c)
    return c
end

local function globalConnect(signal, callback)
    local c = signal:Connect(callback)
    table.insert(GlobalConnections, c)
    return c
end

local function cleanupObject(obj)
    if obj then
        pcall(function() obj:Destroy() end)
    end
end

local function setStatus(s)
    Status = s
    if Gui then
        local label = Gui:FindFirstChild("StatusLabel", true)
        if label then label.Text = "DRAGON  •  " .. string.upper(s) end
    end
end

local function newPart(name, size, color, material, parent, shape)
    local p = Instance.new("Part")
    p.Name = name
    p.Size = size
    p.Color = color
    p.Material = material or Enum.Material.Slate
    p.Anchored = false
    p.CanCollide = false
    p.CanTouch = false
    p.CanQuery = false
    p.Massless = true
    p.CastShadow = false
    p.TopSurface = Enum.SurfaceType.Smooth
    p.BottomSurface = Enum.SurfaceType.Smooth
    if shape then p.Shape = shape end
    p.Parent = parent
    return p
end

local function weld(part0, part1, c0, c1)
    local w = Instance.new("Weld")
    w.Part0 = part0
    w.Part1 = part1
    w.C0 = c0 or CFrame.new()
    w.C1 = c1 or CFrame.new()
    w.Parent = part1
    return w
end

local function addSpecialMesh(part, meshType, scale)
    local m = Instance.new("SpecialMesh")
    m.MeshType = meshType
    m.Scale = scale
    m.Parent = part
    return m
end

local function particle(parent, texture, color, rate, lifetime, speed, sizeStart, sizeEnd)
    local e = Instance.new("ParticleEmitter")
    e.Texture = texture
    e.Color = ColorSequence.new(color)
    e.Rate = rate
    e.Lifetime = NumberRange.new(lifetime * 0.75, lifetime)
    e.Speed = NumberRange.new(speed * 0.65, speed)
    e.SpreadAngle = Vector2.new(18, 18)
    e.LightEmission = 0.85
    e.Size = NumberSequence.new({
        NumberSequenceKeypoint.new(0, sizeStart),
        NumberSequenceKeypoint.new(1, sizeEnd)
    })
    e.Parent = parent
    return e
end

local function sound(id, volume, speed)
    if not Root then return end
    local s = Instance.new("Sound")
    s.SoundId = id
    s.Volume = volume or 0.7
    s.PlaybackSpeed = speed or 1
    s.RollOffMaxDistance = 85
    s.Parent = Root
    s:Play()
    Debris:AddItem(s, 5)
end

local function burst(position, color, diameter, duration, amount)
    local ring = newPart("DragonWaveRing", Vector3.new(0.25, 0.2, 0.25), color, Enum.Material.Neon, workspace)
    ring.Anchored = true
    ring.CFrame = CFrame.new(position) * CFrame.Angles(0, 0, math.rad(90))
    ring.Transparency = 0.08
    local mesh = Instance.new("SpecialMesh")
    mesh.MeshType = Enum.MeshType.Cylinder
    mesh.Scale = Vector3.new(1, 1, 1)
    mesh.Parent = ring
    TweenService:Create(ring, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
        Size = Vector3.new(diameter, 0.2, diameter),
        Transparency = 1
    }):Play()
    Debris:AddItem(ring, duration + 0.2)

    local holder = newPart("DragonBurstParticles", Vector3.new(0.2,0.2,0.2), color, Enum.Material.Neon, workspace)
    holder.Anchored = true
    holder.Transparency = 1
    holder.CFrame = CFrame.new(position)
    local a = Instance.new("Attachment", holder)
    local em = particle(a, "rbxasset://textures/particles/sparkles_main.dds", color, 0, 0.65, 20, 0.55, 0)
    em.SpreadAngle = Vector2.new(180,180)
    em:Emit(math.min(amount or PARTICLE_RATE * 2, PARTICLE_RATE * 3))
    Debris:AddItem(holder, 1.1)
end

local function clearForm()
    Active = false
    Flying = false
    Breathing = false
    Charging = false
    HeldFly = false
    HeldBreath = false
    if FlightVelocity then cleanupObject(FlightVelocity); FlightVelocity = nil end
    if FlightGyro then cleanupObject(FlightGyro); FlightGyro = nil end
    for _, c in ipairs(Connections) do pcall(function() c:Disconnect() end) end
    table.clear(Connections)
    for _, obj in ipairs(CleanupObjects) do cleanupObject(obj) end
    table.clear(CleanupObjects)
    cleanupObject(FormFolder)
    FormFolder = nil
    cleanupObject(Gui)
    Gui = nil
    table.clear(WingJoints)
    table.clear(OrbParts)
    table.clear(BodyParts)
    BreathEmitter = nil
    BreathAttachment = nil
    setStatus("Idle")
    if MOBILE and Player.Character and Player.Character.Parent then
        task.defer(showMobileTransformButton)
    end
end

local function addWeldedPiece(name, size, color, material, target, offset, shape)
    local p = newPart(name, size, color, material, FormFolder, shape)
    weld(target, p, offset)
    table.insert(BodyParts, p)
    return p
end


local function showMobileTransformButton()
    if not MOBILE or not PlayerGui then return end
    if PlayerGui:FindFirstChild("DragonFormToggleUI") then return end
    local ui = Instance.new("ScreenGui")
    ui.Name = "DragonFormToggleUI"
    ui.ResetOnSpawn = false
    ui.IgnoreGuiInset = true
    ui.DisplayOrder = 79
    ui.Parent = PlayerGui
    local b = Instance.new("TextButton")
    b.Name = "TransformToggle"
    b.Text = "🐉  TRANSFORM"
    b.Size = UDim2.fromOffset(132,44)
    b.Position = UDim2.new(1,-145,1,-255)
    b.BackgroundColor3 = Color3.fromRGB(25,39,52)
    b.TextColor3 = Color3.fromRGB(255,240,220)
    b.TextScaled = true
    b.Font = Enum.Font.GothamBold
    b.BorderSizePixel = 0
    b.Parent = ui
    Instance.new("UICorner",b).CornerRadius = UDim.new(0,11)
    local stroke = Instance.new("UIStroke")
    stroke.Color = Color3.fromRGB(255,132,48)
    stroke.Thickness = 1.25
    stroke.Parent = b
    b.Activated:Connect(function()
        cleanupObject(ui)
        if Player.Character then transform(Player.Character) end
    end)
end
\nlocal function buildBody()
    local dark = Color3.fromRGB(25, 31, 39)
    local scales = Color3.fromRGB(30, 105, 91)
    local belly = Color3.fromRGB(78, 139, 115)
    local fire = Color3.fromRGB(255, 105, 25)
    local gold = Color3.fromRGB(255, 183, 54)

    -- Chest armor and belly plates create a larger dragon-like silhouette.
    local chest = addWeldedPiece("DragonChestArmor", Vector3.new(2.15, 1.45, 0.7), scales,
        Enum.Material.Slate, Torso, CFrame.new(0, 0.05, -0.42))
    chest.Transparency = 0.08
    local bellyPlate = addWeldedPiece("DragonBellyPlate", Vector3.new(1.25, 1.25, 0.22), belly,
        Enum.Material.SmoothPlastic, Torso, CFrame.new(0, -0.05, -0.83))
    bellyPlate.Transparency = 0.06

    -- Head crest, horns, cheek guards and muzzle.
    local crest = addWeldedPiece("DragonCrest", Vector3.new(0.55, 0.7, 1.05), scales,
        Enum.Material.Slate, Head, CFrame.new(0, 0.45, 0.1))
    for side = -1, 1, 2 do
        local horn = addWeldedPiece("DragonHorn", Vector3.new(0.36, 1.25, 0.36), dark,
            Enum.Material.Slate, Head,
            CFrame.new(side * 0.48, 0.48, 0.12) * CFrame.Angles(math.rad(-15), 0, math.rad(side * 22)))
        addSpecialMesh(horn, Enum.MeshType.FileMesh, Vector3.new(0.65, 1.65, 0.65))
        local cheek = addWeldedPiece("DragonCheekGuard", Vector3.new(0.42, 0.55, 0.6), scales,
            Enum.Material.Slate, Head, CFrame.new(side * 0.48, -0.18, -0.3))
        local eye = addWeldedPiece("DragonEyeGlow", Vector3.new(0.13, 0.13, 0.13), gold,
            Enum.Material.Neon, Head, CFrame.new(side * 0.22, 0.08, -0.51), Enum.PartType.Ball)
        local light = Instance.new("PointLight")
        light.Color = fire
        light.Brightness = 0.65
        light.Range = 5
        light.Parent = eye
    end
    local muzzle = addWeldedPiece("DragonMuzzle", Vector3.new(0.78, 0.42, 0.62), dark,
        Enum.Material.Slate, Head, CFrame.new(0, -0.2, -0.58))

    -- Tail: three overlapping segments with a spade tip.
    local tail1 = addWeldedPiece("DragonTailBase", Vector3.new(0.75,0.75,1.25), scales,
        Enum.Material.Slate, Torso, CFrame.new(0,-0.45,0.65), Enum.PartType.Ball)
    local tail2 = newPart("DragonTailMiddle", Vector3.new(0.55,0.55,1.35), scales, Enum.Material.Slate, FormFolder, Enum.PartType.Ball)
    weld(tail1, tail2, CFrame.new(0,0,0.85) * CFrame.Angles(math.rad(-8),0,0))
    table.insert(BodyParts, tail2)
    local tail3 = newPart("DragonTailTip", Vector3.new(0.32,0.32,1.1), fire, Enum.Material.Neon, FormFolder, Enum.PartType.Ball)
    weld(tail2, tail3, CFrame.new(0,0,0.85) * CFrame.Angles(math.rad(-14),0,0))
    table.insert(BodyParts, tail3)
    local tipFin = newPart("DragonTailFin", Vector3.new(0.75,0.15,0.55), dark, Enum.Material.Slate, FormFolder)
    weld(tail3, tipFin, CFrame.new(0,0,0.52) * CFrame.Angles(0,0,math.rad(90)))
    table.insert(BodyParts, tipFin)

    -- Shoulder spikes and forearm claws, supports R6/R15 through torso/root references.
    for side = -1, 1, 2 do
        for i = 1, 3 do
            local spike = addWeldedPiece("DragonShoulderSpike", Vector3.new(0.28,0.8,0.28), dark,
                Enum.Material.Slate, Torso,
                CFrame.new(side * (0.68 + i*0.07), 0.42, -0.35 + i*0.34) *
                CFrame.Angles(math.rad(-25),0,math.rad(side*22)))
            addSpecialMesh(spike, Enum.MeshType.FileMesh, Vector3.new(0.6,1.25,0.6))
        end
    end

    local leftArm = Character:FindFirstChild("LeftHand") or Character:FindFirstChild("Left Arm") or Character:FindFirstChild("LeftLowerArm")
    local rightArm = Character:FindFirstChild("RightHand") or Character:FindFirstChild("Right Arm") or Character:FindFirstChild("RightLowerArm")
    if leftArm then
        for i=1,3 do
            addWeldedPiece("DragonClaw", Vector3.new(0.16,0.42,0.16), gold, Enum.Material.Neon,
                leftArm, CFrame.new(-0.15 + i*0.14,-0.22,-0.22) * CFrame.Angles(math.rad(-35),0,0))
        end
    end
    if rightArm then
        for i=1,3 do
            addWeldedPiece("DragonClaw", Vector3.new(0.16,0.42,0.16), gold, Enum.Material.Neon,
                rightArm, CFrame.new(-0.15 + i*0.14,-0.22,-0.22) * CFrame.Angles(math.rad(-35),0,0))
        end
    end

    -- Animated wings with Motor6D. R6 Torso and R15 UpperTorso are both valid.
    for side = -1, 1, 2 do
        local wing = newPart("DragonWing", Vector3.new(0.22,0.2,3.6), Color3.fromRGB(23,76,69), Enum.Material.SmoothPlastic, FormFolder)
        local mesh = Instance.new("SpecialMesh")
        mesh.MeshType = Enum.MeshType.Wedge
        mesh.Scale = Vector3.new(1.55,0.35,2.8)
        mesh.Parent = wing
        local membrane = newPart("DragonWingMembrane", Vector3.new(0.12,1.5,2.9), Color3.fromRGB(26,112,91), Enum.Material.SmoothPlastic, FormFolder)
        membrane.Transparency = 0.18
        local joint = Instance.new("Motor6D")
        joint.Name = "DragonWingJoint"
        joint.Part0 = Torso
        joint.Part1 = wing
        joint.C0 = CFrame.new(side*0.62,0.38,0.15) * CFrame.Angles(0,math.rad(side*90),0)
        joint.C1 = CFrame.new(0,0,-1.25)
        joint.Parent = Torso
        weld(wing, membrane, CFrame.new(0,0.25,-0.45))
        table.insert(WingJoints, {Motor=joint, Side=side})
        table.insert(BodyParts, wing)
        table.insert(BodyParts, membrane)
    end

    -- Orbiting fireballs.
    for i=1,3 do
        local orb = newPart("DragonOrbitFireball", Vector3.new(0.7,0.7,0.7), fire, Enum.Material.Neon, FormFolder, Enum.PartType.Ball)
        orb.Anchored = true
        local a = Instance.new("Attachment", orb)
        particle(a, "rbxasset://textures/particles/fire_main.dds", fire, PARTICLE_RATE, 0.4, 2, 0.45, 0)
        local light = Instance.new("PointLight")
        light.Color = fire
        light.Brightness = 1.1
        light.Range = 8
        light.Parent = orb
        table.insert(OrbParts, orb)
    end

    -- Breath particle attachment is created once, not found by repeated scans.
    BreathAttachment = Instance.new("Attachment")
    BreathAttachment.Name = "DragonBreathAttachment"
    BreathAttachment.Position = Vector3.new(0, -0.05, -0.62)
    BreathAttachment.Parent = Head
    table.insert(CleanupObjects, BreathAttachment)
    BreathEmitter = particle(BreathAttachment, "rbxasset://textures/particles/fire_main.dds",
        fire, 0, 0.55, 42, 1.15, 0)
    BreathEmitter.Name = "DragonBreathEmitter"
    BreathEmitter.Enabled = false
    BreathEmitter.Rate = CFG.BreathRate
    BreathEmitter.EmissionDirection = Enum.NormalId.Front
    BreathEmitter.SpreadAngle = Vector2.new(9,9)
end

local function stopFlight()
    Flying = false
    HeldFly = false
    cleanupObject(FlightVelocity)
    cleanupObject(FlightGyro)
    FlightVelocity, FlightGyro = nil, nil
    if Humanoid and Humanoid.Health > 0 then
        Humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
    end
    if Active then setStatus(Breathing and "Breathing" or "Dragon") end
end

local function startFlight()
    if not Active or Flying or not Root or not Humanoid then return end
    Flying = true
    setStatus("Flying")
    FlightVelocity = Instance.new("BodyVelocity")
    FlightVelocity.Name = "DragonFlightVelocity"
    FlightVelocity.MaxForce = Vector3.new(1e6,1e6,1e6)
    FlightVelocity.P = 22000
    FlightVelocity.Velocity = Vector3.new(0,2,0)
    FlightVelocity.Parent = Root
    FlightGyro = Instance.new("BodyGyro")
    FlightGyro.Name = "DragonFlightGyro"
    FlightGyro.MaxTorque = Vector3.new(1e6,1e6,1e6)
    FlightGyro.P = 16000
    FlightGyro.D = 650
    FlightGyro.CFrame = Root.CFrame
    FlightGyro.Parent = Root
    Humanoid:ChangeState(Enum.HumanoidStateType.Physics)
end

local function setBreath(on)
    if not Active or not BreathEmitter then return end
    if on then
        if os.clock() - Last.Breath < CFG.BreathCooldown then return end
        Last.Breath = os.clock()
        Breathing = true
        BreathEmitter.Enabled = true
        BreathEmitter.Rate = Charging and CFG.ChargedBreathRate or CFG.BreathRate
        setStatus(Charging and "Charging" or "Breathing")
    else
        Breathing = false
        BreathEmitter.Enabled = false
        if Active then setStatus(Flying and "Flying" or "Dragon") end
    end
end

local function doRoar()
    if not Active or os.clock()-Last.Roar < CFG.RoarCooldown then return end
    Last.Roar = os.clock()
    burst(Root.Position, Color3.fromRGB(255,137,42), 35, 0.58, PARTICLE_RATE*3)
    sound("rbxasset://sounds/electronicpingshort.wav",0.85,0.55)
end

local function doSlam()
    if not Active or os.clock()-Last.Slam < CFG.SlamCooldown then return end
    Last.Slam = os.clock()
    burst(Root.Position-Vector3.new(0,2.5,0), Color3.fromRGB(255,76,24), 43, 0.5, PARTICLE_RATE*3)
    local camera = workspace.CurrentCamera
    if camera then
        local original = camera.FieldOfView
        TweenService:Create(camera,TweenInfo.new(0.07),{FieldOfView=original+7}):Play()
        task.delay(0.1,function()
            if camera and camera.Parent then
                TweenService:Create(camera,TweenInfo.new(0.2),{FieldOfView=original}):Play()
            end
        end)
    end
    sound("rbxasset://sounds/impact_water.mp3",0.75,0.8)
end

local function doDash()
    if not Active or os.clock()-Last.Dash < CFG.DashCooldown then return end
    Last.Dash = os.clock()
    local direction = Humanoid.MoveDirection
    if direction.Magnitude < 0.1 then direction = Root.CFrame.LookVector end
    Root.AssemblyLinearVelocity = direction.Unit*CFG.DashSpeed + Vector3.new(0,math.max(Root.AssemblyLinearVelocity.Y,4),0)
    local a = Instance.new("Attachment")
    a.Parent = Root
    local trail = particle(a,"rbxasset://textures/particles/sparkles_main.dds",Color3.fromRGB(255,130,40),0,0.38,7,0.5,0)
    trail.SpreadAngle = Vector2.new(180,180)
    trail:Emit(PARTICLE_RATE*2)
    Debris:AddItem(a,0.65)
end

local function doCharge()
    if not Active or Charging then return end
    Charging = true
    setStatus("Charging")
    if BreathEmitter and Breathing then BreathEmitter.Rate = CFG.ChargedBreathRate end
    task.delay(CFG.ChargeSeconds,function()
        Charging = false
        if BreathEmitter then BreathEmitter.Rate = CFG.BreathRate end
        if Active then setStatus(Breathing and "Breathing" or (Flying and "Flying" or "Dragon")) end
    end)
end

local function updateFlight()
    if not Flying or not FlightVelocity or not Root then return end
    local camera = workspace.CurrentCamera
    local move = Humanoid.MoveDirection
    local vertical = 0
    if UserInputService:IsKeyDown(Enum.KeyCode.Space) then vertical = vertical + 1 end
    if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then vertical = vertical - 1 end
    if HeldFly and MOBILE then vertical = math.max(vertical,0.15) end
    local v = Vector3.new(move.X,0,move.Z)*CFG.FlySpeed + Vector3.new(0,vertical*CFG.FlySpeed*0.7,0)
    if v.Magnitude < 1 then v = Vector3.new(0,-1.5,0) end
    FlightVelocity.Velocity = v
    if camera and FlightGyro then
        local look = camera.CFrame.LookVector
        local flat = Vector3.new(look.X,math.clamp(look.Y,-0.2,0.35),look.Z)
        if flat.Magnitude > 0.1 then
            FlightGyro.CFrame = CFrame.lookAt(Root.Position,Root.Position+flat.Unit)
        end
    end
end

local function updateVisuals(dt)
    if not Active or not Root then return end
    Clock = Clock + dt
    for i,orb in ipairs(OrbParts) do
        local angle = Clock*CFG.OrbSpeed + (i-1)*(math.pi*2/3)
        local offset = Vector3.new(math.cos(angle)*CFG.OrbRadius,
            CFG.OrbHeight+math.sin(angle*1.6)*0.45,
            math.sin(angle)*CFG.OrbRadius)
        orb.CFrame = Root.CFrame*CFrame.new(offset)
    end
    local flap = Flying and math.sin(Clock*CFG.WingRate)*CFG.WingAngle or math.rad(7)
    for _,data in ipairs(WingJoints) do
        data.Motor.Transform = CFrame.Angles(0,0,data.Side*flap)
    end
end

local function makeButton(parent,name,label,pos,size)
    local b = Instance.new("TextButton")
    b.Name = name
    b.Text = label
    b.Position = pos
    b.Size = size
    b.BackgroundColor3 = Color3.fromRGB(25,39,52)
    b.BackgroundTransparency = 0.08
    b.TextColor3 = Color3.fromRGB(255,240,220)
    b.TextScaled = true
    b.Font = Enum.Font.GothamBold
    b.BorderSizePixel = 0
    b.AutoButtonColor = true
    b.Parent = parent
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0,11)
    corner.Parent = b
    local stroke = Instance.new("UIStroke")
    stroke.Color = Color3.fromRGB(255,132,48)
    stroke.Thickness = 1.25
    stroke.Parent = b
    return b
end

local function buildUI()
    local gui = Instance.new("ScreenGui")
    gui.Name = "DragonFormV2UI"
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    gui.DisplayOrder = 80
    gui.Parent = PlayerGui
    Gui = gui

    local panel = Instance.new("Frame")
    panel.Name = "StatusPanel"
    panel.Size = UDim2.fromOffset(205,39)
    panel.Position = UDim2.new(0,12,0,70)
    panel.BackgroundColor3 = Color3.fromRGB(12,18,25)
    panel.BackgroundTransparency = 0.12
    panel.BorderSizePixel = 0
    panel.Parent = gui
    Instance.new("UICorner",panel).CornerRadius = UDim.new(0,10)
    local label = Instance.new("TextLabel")
    label.Name = "StatusLabel"
    label.Size = UDim2.fromScale(1,1)
    label.BackgroundTransparency = 1
    label.Text = "DRAGON  •  TRANSFORMED"
    label.TextColor3 = Color3.fromRGB(255,180,105)
    label.TextScaled = true
    label.Font = Enum.Font.GothamBold
    label.Parent = panel

    if MOBILE then
        local right = -12
        local baseY = -60
        local function tap(name,text,x,y,fn)
            local b = makeButton(gui,name,text,UDim2.new(1,x,1,y),UDim2.fromOffset(88,40))
            b.Activated:Connect(fn)
            return b
        end
        local function hold(name,text,x,y,onDown,onUp)
            local b = makeButton(gui,name,text,UDim2.new(1,x,1,y),UDim2.fromOffset(88,42))
            b.InputBegan:Connect(function(input)
                if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then onDown() end
            end)
            b.InputEnded:Connect(function(input)
                if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then onUp() end
            end)
            return b
        end

        tap("TransformButton","FORM",right-96,baseY-205,function()
            -- Wired once after UI creation below.
        end)
        hold("FlyButton","HOLD FLY",right-96,baseY-157,function()
            HeldFly = true
            startFlight()
        end,function() HeldFly = false end)
        hold("BreathButton","HOLD FIRE",right-96,baseY-108,function()
            HeldBreath = true
            setBreath(true)
        end,function()
            HeldBreath = false
            setBreath(false)
        end)
        tap("RoarButton","ROAR",right-96,baseY-59,doRoar)
        tap("SlamButton","SLAM",right-96,baseY-10,doSlam)
        tap("DashButton","DASH",right-192,baseY-59,doDash)
        tap("ChargeButton","CHARGE",right-192,baseY-10,doCharge)
        tap("LandButton","LAND",right-192,baseY-108,stopFlight)
    else
        local hint = Instance.new("TextLabel")
        hint.Name = "KeyHints"
        hint.Size = UDim2.fromOffset(285,26)
        hint.Position = UDim2.new(0,12,0,114)
        hint.BackgroundTransparency = 1
        hint.Text = "T FORM  •  F FLY  •  B FIRE  •  R ROAR  •  G SLAM  •  Q DASH  •  E CHARGE"
        hint.TextColor3 = Color3.fromRGB(220,220,220)
        hint.TextScaled = true
        hint.Font = Enum.Font.Gotham
        hint.Parent = gui
    end

    if MOBILE then
        local transformButton = gui:FindFirstChild("TransformButton")
        if transformButton then
            transformButton.Activated:Connect(function()
                if Active then
                    clearForm()
                elseif Player.Character then
                    transform(Player.Character)
                end
            end)
        end
    end
end

local function bindControls()
    connect(UserInputService.InputBegan,function(input,processed)
        if processed or MOBILE or not Active then return end
        if input.KeyCode == Enum.KeyCode.F then
            if Flying then stopFlight() else startFlight() end
        elseif input.KeyCode == Enum.KeyCode.B then
            setBreath(true)
        elseif input.KeyCode == Enum.KeyCode.R then
            doRoar()
        elseif input.KeyCode == Enum.KeyCode.G then
            doSlam()
        elseif input.KeyCode == Enum.KeyCode.Q then
            doDash()
        elseif input.KeyCode == Enum.KeyCode.E then
            doCharge()
        end
    end)
    connect(UserInputService.InputEnded,function(input)
        if input.KeyCode == Enum.KeyCode.B and not MOBILE then setBreath(false) end
    end)
end

transform = function(char)
    clearForm()
    Character = char
    Humanoid = char:WaitForChild("Humanoid",10)
    Root = char:WaitForChild("HumanoidRootPart",10)
    Head = char:WaitForChild("Head",10)
    Torso = char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso") or Root
    if not Humanoid or not Root or not Head or not Torso then
        setStatus("Unsupported rig")
        return
    end
    Dead = false
    Active = true
    cleanupObject(PlayerGui:FindFirstChild("DragonFormToggleUI"))
    FormFolder = Instance.new("Folder")
    FormFolder.Name = "DragonFormV2_Local"
    FormFolder.Parent = char
    buildBody()
    buildUI()
    bindControls()
    setStatus("Dragon")

    connect(Humanoid.Died,function()
        Dead = true
        clearForm()
    end)
    connect(RunService.RenderStepped,function(dt)
        if not Active or Dead or not Character or not Character.Parent then return end
        updateFlight()
        updateVisuals(dt)
    end)
end

local function toggleTransform()
    if Active then
        clearForm()
    elseif Player.Character then
        transform(Player.Character)
    end
end

-- Initial form + respawn recovery.
if Player.Character then
    task.spawn(transform,Player.Character)
end
globalConnect(Player.CharacterAdded,function(char)
    task.wait(1)
    transform(char)
end)

-- T toggles the form even while transformed.
globalConnect(UserInputService.InputBegan,function(input,processed)
    if processed or MOBILE then return end
    if input.KeyCode == Enum.KeyCode.T then
        toggleTransform()
    end
end)

print("[Dragon Form V2] Loaded — local visual edition. Press T to transform.")
