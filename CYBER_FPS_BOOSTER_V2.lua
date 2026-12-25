--========================================================
-- CYBER FPS BOOSTER V2 ULTIMATE
-- Delta / Roblox Client
-- Mobile + PC | Local graphics optimization only
--========================================================

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local Player = Players.LocalPlayer
local PlayerGui = Player:WaitForChild("PlayerGui")

local CONFIG = {
    Background = Color3.fromRGB(9, 11, 20),
    Panel = Color3.fromRGB(15, 19, 32),
    Secondary = Color3.fromRGB(22, 29, 45),
    Cyan = Color3.fromRGB(0, 230, 255),
    Purple = Color3.fromRGB(160, 70, 255),
    Green = Color3.fromRGB(0, 255, 145),
    Red = Color3.fromRGB(255, 65, 85),
    White = Color3.fromRGB(240, 245, 255)
}

local CurrentMode = "NORMAL"
local IsRunning = true
local IsMinimized = false
local OriginalProperties = setmetatable({}, {__mode = "k"})
local Connections = {}
local FPS = 0
local FrameCount = 0
local FrameTime = 0
local ProcessedObjects = 0

local function Track(connection)
    table.insert(Connections, connection)
    return connection
end

-- Save original property values once so they can be restored.
local function SaveProperty(object, property)
    if not object then return end
    local success, value = pcall(function()
        return object[property]
    end)
    if not success then return end
    if not OriginalProperties[object] then
        OriginalProperties[object] = {}
    end
    if OriginalProperties[object][property] == nil then
        OriginalProperties[object][property] = value
    end
end

local function SetProperty(object, property, value)
    if not object then return end
    SaveProperty(object, property)
    pcall(function()
        object[property] = value
    end)
end

local function RestoreProperties()
    for object, properties in pairs(OriginalProperties) do
        if object then
            for property, value in pairs(properties) do
                pcall(function()
                    object[property] = value
                end)
            end
        end
    end
end

local function IsPlayerCharacter(object)
    for _, player in ipairs(Players:GetPlayers()) do
        local character = player.Character
        if character and object:IsDescendantOf(character) then
            return true
        end
    end
    return false
end

-- Local visual changes only. Character models are excluded.
local function OptimizeObject(object, mode)
    if not object or not object.Parent then return end
    if IsPlayerCharacter(object) then return end

    local ultra = mode == "ULTRA"

    if object:IsA("BasePart") then
        SetProperty(object, "Material", Enum.Material.SmoothPlastic)
        SetProperty(object, "Reflectance", 0)
        SetProperty(object, "CastShadow", false)

        if object:IsA("MeshPart") then
            pcall(function()
                SetProperty(object, "RenderFidelity", Enum.RenderFidelity.Performance)
            end)
        end
    end

    if ultra and (object:IsA("Decal") or object:IsA("Texture")) then
        SetProperty(object, "Transparency", 1)
    end

    if object:IsA("ParticleEmitter")
        or object:IsA("Trail")
        or object:IsA("Beam")
        or object:IsA("Fire")
        or object:IsA("Smoke")
        or object:IsA("Sparkles")
        or object:IsA("Highlight") then
        SetProperty(object, "Enabled", false)
    end

    if object:IsA("PointLight")
        or object:IsA("SpotLight")
        or object:IsA("SurfaceLight")
        or object:IsA("PostEffect") then
        SetProperty(object, "Enabled", false)
    end

    ProcessedObjects += 1
end

local function OptimizeWorld(mode)
    local terrain = Workspace:FindFirstChildOfClass("Terrain")
    if terrain then
        SetProperty(terrain, "Decoration", false)
        SetProperty(terrain, "WaterWaveSize", 0)
        SetProperty(terrain, "WaterWaveSpeed", 0)
        SetProperty(terrain, "WaterReflectance", 0)
    end

    SetProperty(Lighting, "GlobalShadows", false)
    SetProperty(Lighting, "EnvironmentDiffuseScale", 0)
    SetProperty(Lighting, "EnvironmentSpecularScale", 0)

    for index, object in ipairs(Workspace:GetDescendants()) do
        if not IsRunning then break end
        OptimizeObject(object, mode)
        if index % 250 == 0 then task.wait() end
    end

    for index, object in ipairs(Lighting:GetDescendants()) do
        if not IsRunning then break end
        OptimizeObject(object, mode)
        if index % 250 == 0 then task.wait() end
    end
end

local function SetQuality()
    pcall(function()
        local renderSettings = settings().Rendering
        SaveProperty(renderSettings, "QualityLevel")
        renderSettings.QualityLevel = Enum.QualityLevel.Level01
    end)
end

local OldGui = PlayerGui:FindFirstChild("CyberFPSBoosterV2")
if OldGui then OldGui:Destroy() end

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "CyberFPSBoosterV2"
ScreenGui.ResetOnSpawn = false
ScreenGui.IgnoreGuiInset = true
ScreenGui.DisplayOrder = 999
ScreenGui.Parent = PlayerGui

local Main = Instance.new("Frame")
Main.Name = "Main"
Main.Size = UDim2.fromOffset(310, 420)
Main.Position = UDim2.new(0.5, -155, 0.5, -210)
Main.BackgroundColor3 = CONFIG.Background
Main.BorderSizePixel = 0
Main.Active = true
Main.Parent = ScreenGui

local MainCorner = Instance.new("UICorner")
MainCorner.CornerRadius = UDim.new(0, 14)
MainCorner.Parent = Main

local MainStroke = Instance.new("UIStroke")
MainStroke.Color = CONFIG.Cyan
MainStroke.Thickness = 1.5
MainStroke.Transparency = 0.1
MainStroke.Parent = Main

local Header = Instance.new("Frame")
Header.Size = UDim2.new(1, 0, 0, 65)
Header.BackgroundColor3 = CONFIG.Panel
Header.BorderSizePixel = 0
Header.Parent = Main

local HeaderCorner = Instance.new("UICorner")
HeaderCorner.CornerRadius = UDim.new(0, 14)
HeaderCorner.Parent = Header

local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(1, -80, 0, 27)
Title.Position = UDim2.fromOffset(14, 8)
Title.BackgroundTransparency = 1
Title.Text = "CYBER FPS BOOSTER"
Title.TextColor3 = CONFIG.Cyan
Title.Font = Enum.Font.GothamBlack
Title.TextSize = 17
Title.TextXAlignment = Enum.TextXAlignment.Left
Title.Parent = Header

local Version = Instance.new("TextLabel")
Version.Size = UDim2.new(1, -80, 0, 18)
Version.Position = UDim2.fromOffset(15, 35)
Version.BackgroundTransparency = 1
Version.Text = "V2 ULTIMATE  //  PERFORMANCE"
Version.TextColor3 = Color3.fromRGB(130, 150, 180)
Version.Font = Enum.Font.Code
Version.TextSize = 10
Version.TextXAlignment = Enum.TextXAlignment.Left
Version.Parent = Header

-- Drag support for touch and mouse.
local dragging = false
local dragStart
local startPosition

Track(Header.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        startPosition = Main.Position
    end
end))

Track(UserInputService.InputChanged:Connect(function(input)
    if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
        or input.UserInputType == Enum.UserInputType.Touch) then
        local delta = input.Position - dragStart
        Main.Position = UDim2.new(
            startPosition.X.Scale, startPosition.X.Offset + delta.X,
            startPosition.Y.Scale, startPosition.Y.Offset + delta.Y
        )
    end
end))

Track(UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
        dragging = false
    end
end))

local Content = Instance.new("ScrollingFrame")
Content.Name = "Content"
Content.Size = UDim2.new(1, -20, 1, -78)
Content.Position = UDim2.fromOffset(10, 72)
Content.BackgroundTransparency = 1
Content.BorderSizePixel = 0
Content.ScrollBarThickness = 3
Content.ScrollBarImageColor3 = CONFIG.Cyan
Content.AutomaticCanvasSize = Enum.AutomaticSize.Y
Content.CanvasSize = UDim2.new(0, 0, 0, 0)
Content.Parent = Main

local Layout = Instance.new("UIListLayout")
Layout.Padding = UDim.new(0, 9)
Layout.SortOrder = Enum.SortOrder.LayoutOrder
Layout.Parent = Content

local function CreateLabel(name, text, height, color)
    local label = Instance.new("TextLabel")
    label.Name = name
    label.Size = UDim2.new(1, 0, 0, height)
    label.BackgroundTransparency = 1
    label.Text = text
    label.TextColor3 = color or CONFIG.White
    label.Font = Enum.Font.GothamBold
    label.TextSize = 13
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.Parent = Content
    return label
end

local function CreateButton(name, text, color, callback)
    local button = Instance.new("TextButton")
    button.Name = name
    button.Size = UDim2.new(1, 0, 0, 43)
    button.BackgroundColor3 = CONFIG.Secondary
    button.BorderSizePixel = 0
    button.Text = text
    button.TextColor3 = color
    button.Font = Enum.Font.GothamBold
    button.TextSize = 13
    button.AutoButtonColor = false
    button.Parent = Content

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 8)
    corner.Parent = button

    local stroke = Instance.new("UIStroke")
    stroke.Color = color
    stroke.Transparency = 0.55
    stroke.Thickness = 1
    stroke.Parent = button

    button.MouseEnter:Connect(function()
        TweenService:Create(button, TweenInfo.new(0.15), {
            BackgroundColor3 = Color3.fromRGB(34, 43, 65)
        }):Play()
    end)

    button.MouseLeave:Connect(function()
        TweenService:Create(button, TweenInfo.new(0.15), {
            BackgroundColor3 = CONFIG.Secondary
        }):Play()
    end)

    button.Activated:Connect(callback)
    return button
end

local FPSCard = Instance.new("Frame")
FPSCard.Name = "FPSCard"
FPSCard.Size = UDim2.new(1, 0, 0, 76)
FPSCard.BackgroundColor3 = CONFIG.Panel
FPSCard.BorderSizePixel = 0
FPSCard.Parent = Content

local FPSCorner = Instance.new("UICorner")
FPSCorner.CornerRadius = UDim.new(0, 9)
FPSCorner.Parent = FPSCard

local FPSTitle = Instance.new("TextLabel")
FPSTitle.Size = UDim2.new(1, -20, 0, 20)
FPSTitle.Position = UDim2.fromOffset(12, 8)
FPSTitle.BackgroundTransparency = 1
FPSTitle.Text = "LIVE PERFORMANCE"
FPSTitle.TextColor3 = CONFIG.Cyan
FPSTitle.TextSize = 10
FPSTitle.Font = Enum.Font.GothamBold
FPSTitle.TextXAlignment = Enum.TextXAlignment.Left
FPSTitle.Parent = FPSCard

local FPSValue = Instance.new("TextLabel")
FPSValue.Size = UDim2.new(0.6, 0, 0, 37)
FPSValue.Position = UDim2.fromOffset(12, 29)
FPSValue.BackgroundTransparency = 1
FPSValue.Text = "0 FPS"
FPSValue.TextColor3 = CONFIG.Green
FPSValue.TextSize = 25
FPSValue.Font = Enum.Font.GothamBlack
FPSValue.TextXAlignment = Enum.TextXAlignment.Left
FPSValue.Parent = FPSCard

local ModeValue = Instance.new("TextLabel")
ModeValue.Size = UDim2.new(0.4, -12, 0, 30)
ModeValue.Position = UDim2.new(0.6, 0, 0, 32)
ModeValue.BackgroundTransparency = 1
ModeValue.Text = "NORMAL"
ModeValue.TextColor3 = CONFIG.White
ModeValue.TextSize = 11
ModeValue.Font = Enum.Font.GothamBold
ModeValue.TextXAlignment = Enum.TextXAlignment.Right
ModeValue.Parent = FPSCard

local Status = CreateLabel("Status", "● SYSTEM READY", 22, CONFIG.Green)

local function UpdateStatus(message, color)
    Status.Text = "● " .. message
    Status.TextColor3 = color or CONFIG.Green
end

local function SetMode(mode)
    if not IsRunning then return end

    if mode == "NORMAL" then
        CurrentMode = "NORMAL"
        RestoreProperties()
        ModeValue.Text = "NORMAL"
        ModeValue.TextColor3 = CONFIG.White
        UpdateStatus("ORIGINAL GRAPHICS RESTORED")
        return
    end

    CurrentMode = mode
    ProcessedObjects = 0
    ModeValue.Text = mode
    ModeValue.TextColor3 = mode == "ULTRA" and CONFIG.Red or CONFIG.Green
    UpdateStatus("OPTIMIZING GRAPHICS...", CONFIG.Cyan)

    task.spawn(function()
        if not IsRunning then return end
        RestoreProperties()
        if not IsRunning then return end
        SetQuality()
        OptimizeWorld(mode)
        if not IsRunning then return end
        UpdateStatus("OPTIMIZATION COMPLETE: " .. ProcessedObjects, CONFIG.Green)
    end)
end

CreateLabel("GraphicsHeader", "GRAPHICS PRESETS", 22, CONFIG.Cyan)

CreateButton("LowGFX", "LOW GRAPHICS", CONFIG.Green, function()
    SetMode("LOW")
end)

CreateButton("UltraLowGFX", "ULTRA LOW GFX", CONFIG.Red, function()
    SetMode("ULTRA")
end)

CreateButton("NormalGraphics", "RESTORE NORMAL GRAPHICS", CONFIG.White, function()
    SetMode("NORMAL")
end)

CreateLabel("MonitorHeader", "PERFORMANCE MONITOR", 22, CONFIG.Cyan)

local ObjectCounter = CreateLabel("ObjectCounter", "PROCESSED OBJECTS: 0", 22, CONFIG.White)
local CurrentModeLabel = CreateLabel("CurrentMode", "ACTIVE PROFILE: NORMAL", 22, CONFIG.White)

CreateLabel("SystemHeader", "SYSTEM CONTROLS", 22, CONFIG.Cyan)

CreateButton("ReOptimize", "REAPPLY CURRENT PROFILE", CONFIG.Purple, function()
    local selected = CurrentMode
    if selected == "NORMAL" then
        UpdateStatus("ALREADY IN NORMAL MODE")
    else
        SetMode(selected)
    end
end)

local Minimize = Instance.new("TextButton")
Minimize.Name = "Minimize"
Minimize.Size = UDim2.fromOffset(28, 28)
Minimize.Position = UDim2.new(1, -65, 0, 17)
Minimize.BackgroundColor3 = CONFIG.Secondary
Minimize.Text = "-"
Minimize.TextColor3 = CONFIG.Cyan
Minimize.Font = Enum.Font.GothamBlack
Minimize.TextSize = 20
Minimize.Parent = Header

local MinCorner = Instance.new("UICorner")
MinCorner.CornerRadius = UDim.new(0, 6)
MinCorner.Parent = Minimize

Minimize.Activated:Connect(function()
    IsMinimized = not IsMinimized
    Content.Visible = not IsMinimized
    Main.Size = IsMinimized and UDim2.fromOffset(310, 65)
        or UDim2.fromOffset(310, 420)
    Minimize.Text = IsMinimized and "+" or "-"
end)

local Close = Instance.new("TextButton")
Close.Name = "Close"
Close.Size = UDim2.fromOffset(28, 28)
Close.Position = UDim2.new(1, -32, 0, 17)
Close.BackgroundColor3 = Color3.fromRGB(65, 22, 35)
Close.Text = "X"
Close.TextColor3 = CONFIG.Red
Close.Font = Enum.Font.GothamBlack
Close.TextSize = 12
Close.Parent = Header

local CloseCorner = Instance.new("UICorner")
CloseCorner.CornerRadius = UDim.new(0, 6)
CloseCorner.Parent = Close

Track(RunService.RenderStepped:Connect(function(deltaTime)
    if not IsRunning then return end
    FrameCount += 1
    FrameTime += deltaTime

    if FrameTime >= 0.5 then
        FPS = math.floor(FrameCount / FrameTime + 0.5)
        FPSValue.Text = tostring(FPS) .. " FPS"

        if FPS >= 60 then
            FPSValue.TextColor3 = CONFIG.Green
        elseif FPS >= 30 then
            FPSValue.TextColor3 = Color3.fromRGB(255, 210, 70)
        else
            FPSValue.TextColor3 = CONFIG.Red
        end

        ObjectCounter.Text = "PROCESSED OBJECTS: " .. ProcessedObjects
        CurrentModeLabel.Text = "ACTIVE PROFILE: " .. CurrentMode
        FrameCount = 0
        FrameTime = 0
    end
end))

Track(Workspace.DescendantAdded:Connect(function(object)
    if not IsRunning or CurrentMode == "NORMAL" then return end
    task.defer(function()
        if IsRunning and object.Parent then
            OptimizeObject(object, CurrentMode)
        end
    end)
end))

Track(Lighting.DescendantAdded:Connect(function(object)
    if not IsRunning or CurrentMode == "NORMAL" then return end
    task.defer(function()
        if IsRunning and object.Parent then
            OptimizeObject(object, CurrentMode)
        end
    end)
end))

Track(Player.CharacterAdded:Connect(function(character)
    task.wait(1)
    -- Player characters are intentionally excluded.
end))

local function Shutdown()
    if not IsRunning then return end
    IsRunning = false
    RestoreProperties()

    for _, connection in ipairs(Connections) do
        pcall(function()
            connection:Disconnect()
        end)
    end

    table.clear(Connections)
    pcall(function()
        ScreenGui:Destroy()
    end)
end

Close.Activated:Connect(Shutdown)

UpdateStatus("CYBER SYSTEM ONLINE", CONFIG.Green)

print("====================================")
print(" CYBER FPS BOOSTER V2 ULTIMATE")
print(" CLIENT INITIALIZED")
print(" MOBILE SUPPORT ENABLED")
print(" GRAPHICS SYSTEM READY")
print("====================================")
