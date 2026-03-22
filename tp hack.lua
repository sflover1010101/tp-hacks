--[[ 
    XENO ULTIMATE STEALTH FARM
    - Player Check (Versteckt sich bei Gefahr)
    - High HP Priority (Tötet Bosse zuerst)
    - Anti-AFK System
    - Deep Under Map (-12 Studs)
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local VirtualUser = game:GetService("VirtualUser")
local LocalPlayer = Players.LocalPlayer

-- EINSTELLUNGEN
getgenv().Config = {
    AutoFarm = false,
    Depth = -9,          -- Wie tief unter dem Boden (Studs)
    SafeRadius = 700,     -- Ab wann er sich versteckt (Wenn Spieler näher als 300 Studs)
    HideDepth = -20       -- Wie tief er geht, wenn er sich versteckt
}

local ActiveTarget = nil 
local IsHiding = false

-- ---------------------------------------------------------
-- ANTI-AFK SYSTEM
-- ---------------------------------------------------------
LocalPlayer.Idled:Connect(function()
    VirtualUser:CaptureController()
    VirtualUser:ClickButton2(Vector2.new())
    print("Anti-AFK: Klick simuliert")
end)

-- ---------------------------------------------------------
-- GUI
-- ---------------------------------------------------------
if game.CoreGui:FindFirstChild("XenoUltimate") then game.CoreGui.XenoUltimate:Destroy() end

local ScreenGui = Instance.new("ScreenGui")
local Frame = Instance.new("Frame")
local ToggleBtn = Instance.new("TextButton")
local StatusLabel = Instance.new("TextLabel")
local CloseBtn = Instance.new("TextButton")

ScreenGui.Name = "XenoUltimate"
ScreenGui.Parent = game.CoreGui
ScreenGui.ResetOnSpawn = false

Frame.Parent = ScreenGui
Frame.BackgroundColor3 = Color3.fromRGB(10, 10, 15)
Frame.Position = UDim2.new(0.05, 0, 0.2, 0)
Frame.Size = UDim2.new(0, 200, 0, 110)
Frame.Active = true
Frame.Draggable = true
Frame.BorderSizePixel = 2
Frame.BorderColor3 = Color3.fromRGB(0, 100, 255)

StatusLabel.Parent = Frame
StatusLabel.BackgroundTransparency = 1
StatusLabel.Position = UDim2.new(0, 0, 0, 5)
StatusLabel.Size = UDim2.new(1, 0, 0, 20)
StatusLabel.Font = Enum.Font.Code
StatusLabel.Text = "Status: IDLE"
StatusLabel.TextColor3 = Color3.fromRGB(200, 200, 200)
StatusLabel.TextSize = 14

ToggleBtn.Parent = Frame
ToggleBtn.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
ToggleBtn.Position = UDim2.new(0.05, 0, 0.3, 0)
ToggleBtn.Size = UDim2.new(0.9, 0, 0.4, 0)
ToggleBtn.Text = "START FARM"
ToggleBtn.TextColor3 = Color3.new(1, 1, 1)
ToggleBtn.Font = Enum.Font.SourceSansBold
ToggleBtn.TextSize = 18

ToggleBtn.MouseButton1Click:Connect(function()
    getgenv().Config.AutoFarm = not getgenv().Config.AutoFarm
    if getgenv().Config.AutoFarm then
        ToggleBtn.Text = "STOP FARM"
        ToggleBtn.BackgroundColor3 = Color3.fromRGB(0, 180, 0)
    else
        ToggleBtn.Text = "START FARM"
        ToggleBtn.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
        StatusLabel.Text = "Status: PAUSED"
        ActiveTarget = nil
        
        -- Reset Velocity
        if LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart") then
             LocalPlayer.Character.HumanoidRootPart.Velocity = Vector3.new(0,0,0)
        end
    end
end)

CloseBtn.Parent = Frame
CloseBtn.BackgroundColor3 = Color3.fromRGB(150, 0, 0)
CloseBtn.Position = UDim2.new(0.05, 0, 0.75, 0)
CloseBtn.Size = UDim2.new(0.9, 0, 0.2, 0)
CloseBtn.Text = "GUI Schließen"
CloseBtn.TextColor3 = Color3.new(1, 1, 1)
CloseBtn.MouseButton1Click:Connect(function()
    getgenv().Config.AutoFarm = false
    ScreenGui:Destroy()
end)

-- ---------------------------------------------------------
-- LOGIK
-- ---------------------------------------------------------

-- Prüft ob echte Spieler in der Nähe sind
local function CheckForPlayers()
    local myRoot = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
    if not myRoot then return false end

    for _, p in pairs(Players:GetPlayers()) do
        if p ~= LocalPlayer and p.Character and p.Character:FindFirstChild("HumanoidRootPart") then
            local dist = (myRoot.Position - p.Character.HumanoidRootPart.Position).Magnitude
            if dist < getgenv().Config.SafeRadius then
                return true -- GEFAHR!
            end
        end
    end
    return false
end

-- Sucht Gegner mit den MEISTEN HP
local function FindBestTarget()
    local char = LocalPlayer.Character
    if not char or not char:FindFirstChild("HumanoidRootPart") then return nil end
    
    local bestMob = nil
    local highestHP = -1
    
    for _, v in pairs(workspace:GetDescendants()) do
        if v:IsA("Model") and v:FindFirstChild("Humanoid") and v:FindFirstChild("HumanoidRootPart") then
            if v ~= char and v.Humanoid.Health > 0 and not Players:GetPlayerFromCharacter(v) then
                
                -- HP Check
                if v.Humanoid.MaxHealth > highestHP then
                    highestHP = v.Humanoid.MaxHealth
                    bestMob = v
                end
            end
        end
    end
    return bestMob
end

-- NOCLIP LOOP
RunService.Stepped:Connect(function()
    if getgenv().Config.AutoFarm then
        local char = LocalPlayer.Character
        if char then
            for _, v in pairs(char:GetDescendants()) do
                if v:IsA("BasePart") then v.CanCollide = false end
            end
        end
    end
end)

-- HAUPT FARM LOOP
task.spawn(function()
    while task.wait() do
        if getgenv().Config.AutoFarm then
            local char = LocalPlayer.Character
            if char and char:FindFirstChild("HumanoidRootPart") then
                local myRoot = char.HumanoidRootPart
                
                -- 1. SICHERHEITS-CHECK
                if CheckForPlayers() then
                    StatusLabel.Text = "Status: ⚠️ HIDING ⚠️"
                    StatusLabel.TextColor3 = Color3.fromRGB(255, 50, 50)
                    
                    -- Versteck Logik: Bleib wo du bist, aber geh TIEF runter
                    -- Wir frieren die Position ein (X, Z gleich, Y tiefer)
                    myRoot.CFrame = CFrame.new(myRoot.Position.X, math.min(myRoot.Position.Y, -20), myRoot.Position.Z)
                    myRoot.Velocity = Vector3.new(0,0,0)
                    
                    IsHiding = true
                else
                    -- Keine Gefahr -> Farmen
                    IsHiding = false
                    
                    if ActiveTarget and ActiveTarget.Parent and ActiveTarget:FindFirstChild("Humanoid") and ActiveTarget.Humanoid.Health > 0 then
                         StatusLabel.Text = "Status: Killing " .. ActiveTarget.Name
                         StatusLabel.TextColor3 = Color3.fromRGB(0, 255, 0)

                        local enemyRoot = ActiveTarget.HumanoidRootPart
                        
                        -- TELEPORT UNTER GEGNER (-12 Studs)
                        myRoot.CFrame = enemyRoot.CFrame * CFrame.new(0, getgenv().Config.Depth, 0) * CFrame.Angles(math.rad(90), 0, 0)
                        myRoot.Velocity = Vector3.new(0, 0, 0)
                        
                        -- Angreifen
                        local tool = char:FindFirstChildOfClass("Tool")
                        if tool then tool:Activate() 
                        else 
                            local bT = LocalPlayer.Backpack:FindFirstChildOfClass("Tool")
                            if bT then bT.Parent = char end
                        end
                    else
                        StatusLabel.Text = "Status: Searching Boss..."
                        StatusLabel.TextColor3 = Color3.fromRGB(255, 255, 0)
                        ActiveTarget = FindBestTarget()
                    end
                end
            end
        end
    end
end)