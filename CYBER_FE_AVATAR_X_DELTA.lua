--[[
CYBER FE AVATAR X — DELTA CLIENT VISUAL EDITION
Version: 1.0
Purpose: Local cosmetic avatar effects for Roblox experiences.
Compatibility: Attempts to support R6 and R15 characters.
Controls: Mobile-friendly on-screen buttons.
IMPORTANT:
- This is a client-side visual script. It does NOT make effects replicate to other players.
- It does not call RemoteEvents, exploit server remotes, or modify server-owned game state.
- Run again after respawning if your executor does not preserve scripts.
]]

if _G.CYBER_FE_AVATAR_X then
    pcall(function() _G.CYBER_FE_AVATAR_X:Destroy() end)
end

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

local CONFIG = {
    MainColor = Color3.fromRGB(0, 170, 255),
    AccentColor = Color3.fromRGB(80, 235, 255),
    DarkColor = Color3.fromRGB(8, 14, 28),
    WingTransparency = 0.12,
    FireballCount = 3,
    OrbitRadius = 4.2,
    OrbitHeight = 2.1,
    OrbitSpeed = 1.6,
    WingSpeed = 5,
    AuraEnabled = true,
    WingsEnabled = true,
    TailEnabled = true,
    FireballsEnabled = true,
    LightningEnabled = true,
}

local State = {
    Enabled = true,
    Destroyed = false,
    Connections = {},
    Effects = {},
    Character = nil,
    Root = nil,
    Humanoid = nil,
    Gui = nil,
    Mode = "CYBER",
    StartedAt = os.clock(),
}

local function trackConnection(connection)
    table.insert(State.Connections, connection)
    return connection
end

local function make(className, properties, parent)
    local object = Instance.new(className)
    for key, value in pairs(properties or {}) do
        object[key] = value
    end
    object.Parent = parent
    return object
end

local function addEffect(object)
    table.insert(State.Effects, object)
    return object
end

local function cleanupEffects()
    for _, object in ipairs(State.Effects) do
        pcall(function() object:Destroy() end)
    end
    table.clear(State.Effects)
end

local function getCharacter()
    local character = LocalPlayer.Character or LocalPlayer.CharacterAdded:Wait()
    local humanoid = character:FindFirstChildOfClass("Humanoid")
    local root = character:FindFirstChild("HumanoidRootPart")
    if not humanoid or not root then
        return nil
    end
    return character, humanoid, root
end

local function makePart(name, size, color, material, transparency)
    local part = Instance.new("Part")
    part.Name = name
    part.Size = size
    part.Color = color
    part.Material = material or Enum.Material.Neon
    part.Transparency = transparency or 0
    part.Anchored = true
    part.CanCollide = false
    part.CanTouch = false
    part.CanQuery = false
    part.CastShadow = false
    part.TopSurface = Enum.SurfaceType.Smooth
    part.BottomSurface = Enum.SurfaceType.Smooth
    return addEffect(part)
end

local function makeMeshPart(name, size, color, meshType)
    local part = makePart(name, size, color, Enum.Material.Neon, 0.08)
    local mesh = Instance.new("SpecialMesh")
    mesh.MeshType = meshType or Enum.MeshType.Sphere
    mesh.Parent = part
    return part
end

local function makeBeam(parent, color, width0, width1)
    local a0 = make(parent, {Name = "CyberAttachment0"}, parent)
    local a1 = make(parent, {Name = "CyberAttachment1"}, parent)
    local beam = make("Beam", {
        Attachment0 = a0,
        Attachment1 = a1,
        Color = ColorSequence.new(color),
        Width0 = width0 or 0.12,
        Width1 = width1 or 0.02,
        LightEmission = 1,
        FaceCamera = true,
        Segments = 12,
        Transparency = NumberSequence.new(0.12),
    }, parent)
    return a0, a1, beam
end

local function findTorso(character)
    return character:FindFirstChild("UpperTorso")
        or character:FindFirstChild("Torso")
        or character:FindFirstChild("HumanoidRootPart")
end

local function findHead(character)
    return character:FindFirstChild("Head")
end

local function createWings(character)
    local torso = findTorso(character)
    if not torso then return end

    local wingParts = {}
    local wingRootOffsets = {
        Vector3.new(-0.65, 0.25, 0.55),
        Vector3.new(0.65, 0.25, 0.55),
    }

    for side = 1, 2 do
        local sign = side == 1 and -1 or 1
        local rootOffset = wingRootOffsets[side]
        local rootPart = makePart("CyberWingRoot", Vector3.new(0.22, 0.22, 0.22),
            CONFIG.AccentColor, Enum.Material.Neon, 0.05)
        local segments = {}

        for index = 1, 4 do
            local segment = makePart("CyberWingSegment", Vector3.new(0.42, 0.12, 1.35 - index * 0.12),
                index % 2 == 0 and CONFIG.MainColor or CONFIG.AccentColor,
                Enum.Material.Neon, CONFIG.WingTransparency)
            table.insert(segments, segment)
        end

        local featherTips = {}
        for index = 1, 3 do
            local tip = makePart("CyberWingFeather", Vector3.new(0.16, 0.09, 0.9),
                Color3.fromRGB(20, 90, 255), Enum.Material.Neon, 0.08)
            table.insert(featherTips, tip)
        end

        table.insert(wingParts, {
            side = sign,
            root = rootPart,
            segments = segments,
            tips = featherTips,
            offset = rootOffset,
        })
    end

    return wingParts, torso
end

local function createHorns(character)
    local head = findHead(character)
    if not head then return {} end
    local horns = {}

    for side = -1, 1, 2 do
        local horn = makePart("CyberDragonHorn", Vector3.new(0.32, 1.05, 0.32),
            CONFIG.AccentColor, Enum.Material.Neon, 0.04)
        table.insert(horns, {part = horn, side = side})
    end

    local foreheadGem = makeMeshPart("CyberForeheadCore", Vector3.new(0.28, 0.28, 0.16),
        Color3.fromRGB(0, 255, 255), Enum.MeshType.Sphere)
    return horns, head, foreheadGem
end

local function createTail(character)
    local torso = findTorso(character)
    if not torso then return end
    local tail = {}
    for index = 1, 6 do
        local segment = makePart("CyberDragonTail", Vector3.new(
            0.48 - index * 0.045, 0.42 - index * 0.035, 0.58),
            index % 2 == 0 and CONFIG.MainColor or CONFIG.AccentColor,
            Enum.Material.Neon, 0.08)
        table.insert(tail, segment)
    end
    local tip = makePart("CyberTailBlade", Vector3.new(0.22, 0.22, 0.8),
        Color3.fromRGB(0, 90, 255), Enum.Material.Neon, 0.04)
    return tail, tip, torso
end

local function createShoulderSpikes(character)
    local parts = {}
    local torso = findTorso(character)
    if not torso then return parts end

    for side = -1, 1, 2 do
        for index = 1, 2 do
            local spike = makePart("CyberShoulderSpike", Vector3.new(0.22, 0.75, 0.22),
                CONFIG.AccentColor, Enum.Material.Neon, 0.08)
            table.insert(parts, {part = spike, side = side, index = index})
        end
    end
    return parts, torso
end

local function createFireballs()
    local balls = {}
    for index = 1, CONFIG.FireballCount do
        local ball = makeMeshPart("CyberOrbitFireball", Vector3.new(0.62, 0.62, 0.62),
            Color3.fromRGB(0, 190, 255), Enum.MeshType.Sphere)
        local light = make("PointLight", {
            Color = CONFIG.AccentColor,
            Brightness = 1.8,
            Range = 9,
        }, ball)
        local attachment = make("Attachment", {}, ball)
        local particles = make("ParticleEmitter", {
            Texture = "rbxasset://textures/particles/sparkles_main.dds",
            Rate = 14,
            Lifetime = NumberRange.new(0.25, 0.55),
            Speed = NumberRange.new(0.4, 1.5),
            SpreadAngle = Vector2.new(180, 180),
            LightEmission = 1,
            Size = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 0.18),
                NumberSequenceKeypoint.new(1, 0),
            }),
            Color = ColorSequence.new(CONFIG.AccentColor, CONFIG.MainColor),
        }, attachment)
        table.insert(balls, {part = ball, light = light, emitter = particles, phase = index * 2.1})
    end
    return balls
end

local function createAura(character)
    local root = character:FindFirstChild("HumanoidRootPart")
    if not root then return end

    local aura = makePart("CyberAuraRing", Vector3.new(0.18, 5.5, 5.5),
        CONFIG.MainColor, Enum.Material.Neon, 0.35)
    aura.Shape = Enum.PartType.Cylinder

    local groundRing = makePart("CyberGroundRing", Vector3.new(0.12, 6.2, 6.2),
        CONFIG.AccentColor, Enum.Material.Neon, 0.48)
    groundRing.Shape = Enum.PartType.Cylinder

    local highlight = make("Highlight", {
        Name = "CyberCharacterHighlight",
        FillColor = CONFIG.MainColor,
        OutlineColor = CONFIG.AccentColor,
        FillTransparency = 0.83,
        OutlineTransparency = 0.18,
        DepthMode = Enum.HighlightDepthMode.Occluded,
        Adornee = character,
    }, character)
    addEffect(highlight)

    return aura, groundRing, root
end

local function createChestCore(character)
    local torso = findTorso(character)
    if not torso then return end
    local core = makeMeshPart("CyberChestCore", Vector3.new(0.62, 0.62, 0.22),
        Color3.fromRGB(0, 255, 255), Enum.MeshType.Sphere)
    local light = make("PointLight", {
        Color = CONFIG.AccentColor,
        Brightness = 2,
        Range = 12,
    }, core)
    return core, torso, light
end

local function setAllVisible(visible)
    for _, object in ipairs(State.Effects) do
        if object:IsA("BasePart") then
            object.Transparency = visible and 0.08 or 1
        elseif object:IsA("Highlight") then
            object.Enabled = visible
        end
    end
end

local function buildAvatar()
    cleanupEffects()
    local character, humanoid, root = getCharacter()
    if not character then return end

    State.Character = character
    State.Humanoid = humanoid
    State.Root = root

    local wings, wingTorso = createWings(character)
    local horns, head, gem = createHorns(character)
    local tail, tailTip, tailTorso = createTail(character)
    local spikes, spikeTorso = createShoulderSpikes(character)
    local fireballs = createFireballs()
    local aura, groundRing, auraRoot = createAura(character)
    local chestCore, chestTorso, chestLight = createChestCore(character)

    State.Avatar = {
        wings = wings or {},
        wingTorso = wingTorso,
        horns = horns or {},
        head = head,
        gem = gem,
        tail = tail or {},
        tailTip = tailTip,
        tailTorso = tailTorso,
        spikes = spikes or {},
        spikeTorso = spikeTorso,
        fireballs = fireballs,
        aura = aura,
        groundRing = groundRing,
        auraRoot = auraRoot,
        chestCore = chestCore,
        chestTorso = chestTorso,
        chestLight = chestLight,
    }
end

local function makeButton(parent, text, position, size, callback)
    local button = make("TextButton", {
        Name = text:gsub("%W", "") .. "Button",
        Size = size,
        Position = position,
        BackgroundColor3 = Color3.fromRGB(10, 32, 58),
        BackgroundTransparency = 0.08,
        Text = text,
        TextColor3 = Color3.fromRGB(220, 250, 255),
        TextSize = 13,
        Font = Enum.Font.GothamBold,
        AutoButtonColor = true,
    }, parent)
    make("UICorner", {CornerRadius = UDim.new(0, 9)}, button)
    make("UIStroke", {
        Color = CONFIG.MainColor,
        Thickness = 1.3,
        Transparency = 0.15,
    }, button)
    button.Activated:Connect(callback)
    return button
end

local function createGui()
    if State.Gui then pcall(function() State.Gui:Destroy() end) end

    local gui = make("ScreenGui", {
        Name = "CYBER_AVATAR_X",
        ResetOnSpawn = false,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
    }, PlayerGui)
    State.Gui = gui
    addEffect(gui)

    local panel = make("Frame", {
        Name = "MainPanel",
        Size = UDim2.fromOffset(270, 320),
        Position = UDim2.new(0, 18, 0.35, 0),
        BackgroundColor3 = CONFIG.DarkColor,
        BackgroundTransparency = 0.06,
        BorderSizePixel = 0,
    }, gui)
    make("UICorner", {CornerRadius = UDim.new(0, 14)}, panel)
    make("UIStroke", {Color = CONFIG.MainColor, Thickness = 1.6}, panel)

    local header = make("TextLabel", {
        Size = UDim2.new(1, -48, 0, 38),
        Position = UDim2.fromOffset(12, 4),
        BackgroundTransparency = 1,
        Text = "CYBER AVATAR X",
        TextColor3 = CONFIG.AccentColor,
        TextSize = 17,
        Font = Enum.Font.GothamBlack,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, panel)

    local close = make("TextButton", {
        Size = UDim2.fromOffset(32, 30),
        Position = UDim2.new(1, -40, 0, 7),
        BackgroundColor3 = Color3.fromRGB(70, 20, 40),
        Text = "×",
        TextColor3 = Color3.new(1, 1, 1),
        TextSize = 22,
        Font = Enum.Font.GothamBold,
    }, panel)
    make("UICorner", {CornerRadius = UDim.new(0, 8)}, close)

    local status = make("TextLabel", {
        Size = UDim2.new(1, -24, 0, 24),
        Position = UDim2.fromOffset(12, 42),
        BackgroundTransparency = 1,
        Text = "LOCAL VISUAL MODE  •  " .. State.Mode,
        TextColor3 = Color3.fromRGB(140, 210, 235),
        TextSize = 10,
        Font = Enum.Font.Gotham,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, panel)

    local buttons = make("Frame", {
        Size = UDim2.new(1, -20, 1, -82),
        Position = UDim2.fromOffset(10, 72),
        BackgroundTransparency = 1,
    }, panel)

    local grid = make("UIGridLayout", {
        CellSize = UDim2.new(0.5, -5, 0, 42),
        CellPadding = UDim2.fromOffset(8, 8),
        SortOrder = Enum.SortOrder.LayoutOrder,
    }, buttons)

    local function toggleFeature(key, label)
        CONFIG[key] = not CONFIG[key]
        status.Text = label .. (CONFIG[key] and "  •  ON" or "  •  OFF")
    end

    makeButton(buttons, "WINGS  ON/OFF", UDim2.new(), UDim2.new(), function()
        toggleFeature("WingsEnabled", "WINGS")
    end)
    makeButton(buttons, "TAIL  ON/OFF", UDim2.new(), UDim2.new(), function()
        toggleFeature("TailEnabled", "TAIL")
    end)
    makeButton(buttons, "FIRE ORBS", UDim2.new(), UDim2.new(), function()
        toggleFeature("FireballsEnabled", "FIRE ORBS")
    end)
    makeButton(buttons, "AURA", UDim2.new(), UDim2.new(), function()
        toggleFeature("AuraEnabled", "AURA")
    end)
    makeButton(buttons, "LIGHTNING", UDim2.new(), UDim2.new(), function()
        toggleFeature("LightningEnabled", "LIGHTNING")
    end)
    makeButton(buttons, "HIDE / SHOW", UDim2.new(), UDim2.new(), function()
        State.Enabled = not State.Enabled
        setAllVisible(State.Enabled)
        status.Text = State.Enabled and "EFFECTS ENABLED" or "EFFECTS HIDDEN"
    end)
    makeButton(buttons, "REBUILD", UDim2.new(), UDim2.new(), function()
        buildAvatar()
        status.Text = "AVATAR REBUILT"
    end)
    makeButton(buttons, "MODE: " .. State.Mode, UDim2.new(), UDim2.new(), function()
        State.Mode = State.Mode == "CYBER" and "FROST" or (State.Mode == "FROST" and "PLASMA" or "CYBER")
        if State.Mode == "FROST" then
            CONFIG.MainColor = Color3.fromRGB(120, 220, 255)
            CONFIG.AccentColor = Color3.fromRGB(220, 250, 255)
        elseif State.Mode == "PLASMA" then
            CONFIG.MainColor = Color3.fromRGB(170, 70, 255)
            CONFIG.AccentColor = Color3.fromRGB(255, 90, 220)
        else
            CONFIG.MainColor = Color3.fromRGB(0, 170, 255)
            CONFIG.AccentColor = Color3.fromRGB(80, 235, 255)
        end
        buildAvatar()
        status.Text = "MODE: " .. State.Mode
    end)

    close.Activated:Connect(function()
        gui:Destroy()
        State.Gui = nil
    end)

    -- Drag panel using touch or mouse.
    local dragging, dragInput, dragStart, startPosition
    header.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = input.Position
            startPosition = panel.Position
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    dragging = false
                end
            end)
        end
    end)
    header.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement
            or input.UserInputType == Enum.UserInputType.Touch then
            dragInput = input
        end
    end)
    trackConnection(UserInputService.InputChanged:Connect(function(input)
        if dragging and input == dragInput then
            local delta = input.Position - dragStart
            panel.Position = UDim2.new(
                startPosition.X.Scale, startPosition.X.Offset + delta.X,
                startPosition.Y.Scale, startPosition.Y.Offset + delta.Y
            )
        end
    end))
end

local function updateAvatar(now)
    local avatar = State.Avatar
    if not avatar or not State.Root or not State.Root.Parent then return end
    local root = State.Root
    local rootCF = root.CFrame
    local bob = math.sin(now * 2.2) * 0.12
    local wingWave = math.sin(now * CONFIG.WingSpeed) * 0.42

    if avatar.wings and avatar.wingTorso then
        for _, wing in ipairs(avatar.wings) do
            local side = wing.side
            local base = rootCF * CFrame.new(side * 0.58, 1.05, 0.55)
            local flap = CFrame.Angles(0, side * -0.25, side * wingWave)
            wing.root.CFrame = base * flap
            wing.root.Transparency = CONFIG.WingsEnabled and 0.05 or 1

            for index, segment in ipairs(wing.segments) do
                local spread = index * 0.58
                local angle = side * (0.18 + index * 0.13) + wingWave * side
                segment.CFrame = base
                    * CFrame.new(side * spread, 0.05 + index * 0.12, -index * 0.52)
                    * CFrame.Angles(0, side * -0.18, angle)
                segment.Transparency = CONFIG.WingsEnabled and CONFIG.WingTransparency or 1
            end

            for index, tip in ipairs(wing.tips) do
                tip.CFrame = base
                    * CFrame.new(side * (2.0 + index * 0.12), 0.1, -1.8 - index * 0.35)
                    * CFrame.Angles(0, side * -0.2, side * (wingWave + index * 0.08))
                tip.Transparency = CONFIG.WingsEnabled and 0.08 or 1
            end
        end
    end

    if avatar.head then
        for _, hornData in ipairs(avatar.horns) do
            local horn = hornData.part
            horn.CFrame = avatar.head.CFrame
                * CFrame.new(hornData.side * 0.48, 0.62, 0.05)
                * CFrame.Angles(0, 0, -hornData.side * 0.32)
            horn.Transparency = 0.04
        end
        if avatar.gem then
            avatar.gem.CFrame = avatar.head.CFrame * CFrame.new(0, 0.12, -0.53)
        end
    end

    if avatar.tail and avatar.tailTorso then
        for index, segment in ipairs(avatar.tail) do
            local sway = math.sin(now * 2.4 - index * 0.48) * 0.18
            segment.CFrame = rootCF
                * CFrame.new(sway, -0.55 - index * 0.34, 0.8 + index * 0.34)
                * CFrame.Angles(0.12, sway * 1.6, sway)
            segment.Transparency = CONFIG.TailEnabled and 0.08 or 1
        end
        if avatar.tailTip then
            avatar.tailTip.CFrame = rootCF
                * CFrame.new(math.sin(now * 2) * 0.7, -2.7, 3.2)
                * CFrame.Angles(0.4, math.sin(now) * 0.3, 0.2)
            avatar.tailTip.Transparency = CONFIG.TailEnabled and 0.04 or 1
        end
    end

    if avatar.spikes and avatar.spikeTorso then
        for _, spikeData in ipairs(avatar.spikes) do
            local side = spikeData.side
            local index = spikeData.index
            spikeData.part.CFrame = rootCF
                * CFrame.new(side * (0.75 + index * 0.08), 0.78, -0.12 + index * 0.38)
                * CFrame.Angles(0, 0, -side * 0.8)
        end
    end

    if avatar.fireballs then
        for index, ballData in ipairs(avatar.fireballs) do
            local angle = now * CONFIG.OrbitSpeed + ballData.phase
            local radius = CONFIG.OrbitRadius + math.sin(now * 1.8 + index) * 0.25
            local position = root.Position + Vector3.new(
                math.cos(angle) * radius,
                CONFIG.OrbitHeight + math.sin(now * 2 + index) * 0.65,
                math.sin(angle) * radius
            )
            ballData.part.CFrame = CFrame.new(position) * CFrame.Angles(now, now * 0.7, 0)
            ballData.part.Transparency = CONFIG.FireballsEnabled and 0.05 or 1
            ballData.emitter.Enabled = CONFIG.FireballsEnabled
            ballData.light.Enabled = CONFIG.FireballsEnabled
        end
    end

    if avatar.aura and avatar.auraRoot then
        avatar.aura.CFrame = rootCF * CFrame.new(0, 0.2 + bob, 0) * CFrame.Angles(0, 0, math.rad(90))
        avatar.groundRing.CFrame = rootCF * CFrame.new(0, -2.75, 0) * CFrame.Angles(0, 0, math.rad(90))
        avatar.aura.Transparency = CONFIG.AuraEnabled and 0.35 or 1
        avatar.groundRing.Transparency = CONFIG.AuraEnabled and 0.48 or 1
    end

    if avatar.chestCore and avatar.chestTorso then
        avatar.chestCore.CFrame = avatar.chestTorso.CFrame * CFrame.new(0, 0, -0.58)
        avatar.chestCore.Transparency = 0.06
        if avatar.chestLight then
            avatar.chestLight.Brightness = 1.5 + math.abs(math.sin(now * 3)) * 2
        end
    end
end

local function destroy()
    if State.Destroyed then return end
    State.Destroyed = true
    for _, connection in ipairs(State.Connections) do
        pcall(function() connection:Disconnect() end)
    end
    cleanupEffects()
    if State.Gui then pcall(function() State.Gui:Destroy() end) end
    _G.CYBER_FE_AVATAR_X = nil
end

State.Destroy = destroy
_G.CYBER_FE_AVATAR_X = State

buildAvatar()
createGui()

trackConnection(RunService.RenderStepped:Connect(function()
    if State.Destroyed then return end
    if State.Enabled then
        updateAvatar(os.clock() - State.StartedAt)
    end
end))

trackConnection(LocalPlayer.CharacterAdded:Connect(function()
    task.wait(1.2)
    if not State.Destroyed then
        buildAvatar()
    end
end))

print("[CYBER AVATAR X] Loaded. Local visual effects only; not replicated to other players.")
