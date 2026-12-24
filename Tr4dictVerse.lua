--[[
    FishIt Blatant v1.0 — Custom Version
    Upload ke GitHub lu (public repo), jalanin via:
    loadstring(game:HttpGet("https://raw.githubusercontent.com/USERNAME/REPO/main/fishit_blatant.lua"))()
]]

local Players      = game:GetService("Players")
local RunService   = game:GetService("RunService")
local UserInput    = game:GetService("UserInputService")
local Workspace    = game:GetService("Workspace")
local Lighting     = game:GetService("Lighting")

local LP   = Players.LocalPlayer
local Char = LP.Character or LP.CharacterAdded:Wait()
local HRP  = Char:WaitForChild("HumanoidRootPart")
local Hum  = Char:WaitForChild("Humanoid")

local CFG = {
    AutoCast      = true,
    InstantReel   = true,
    AutoSell      = true,
    AutoBuyBait   = true,
    AutoQuest     = true,
    AutoCatchAura = true,
    CatchRadius   = 200,
    SpeedHack     = true,
    WalkSpeed     = 120,
    Fly           = true,
    InfJump       = true,
    ESP           = true,
    ESPRange      = 500,
    ESPFishColor  = Color3.fromRGB(0,255,120),
    ESPRareColor  = Color3.fromRGB(255,60,60),
    TeleportDelay = 0.2,
    CastDelay     = 0.6,
    SellDelay     = 2.5,
    FishKeywords  = {"fish","trash","common","uncommon","rare","epic","legendary","mythic","shark","whale","octopus","tuna","salmon","goldfish","angler","eel","crab","puffer","manta","squid"}
}

-- ============================================================
-- BYPASS ANTI-CHEAT
-- ============================================================
local function bypass()
    if getgenv then
        getgenv().Noclip      = true
        getgenv().AntiCheat   = false
        getgenv().AutoDetect  = false
        getgenv().BlatantMode = true
    end
    pcall(function()
        Hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
        Hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
        Hum:SetStateEnabled(Enum.HumanoidStateType.Dead, false)
    end)
    pcall(function()
        local mt = getrawmetatable(game)
        local old = mt.__namecall
        setreadonly(mt, false)
        mt.__namecall = newcclosure(function(self, ...)
            if getnamecallmethod() == "TakeDamage" and self == Hum then return end
            return old(self, ...)
        end)
        setreadonly(mt, true)
    end)
end

-- ============================================================
-- REMOTE FINDER
-- ============================================================
local function findRemote(kw)
    for _, o in next, game:GetDescendants() do
        if (o:IsA("RemoteEvent") or o:IsA("RemoteFunction")) and o.Name:lower():find(kw:lower(), 1, true) then
            return o
        end
    end
end

local CastRemote  = findRemote("Cast")  or findRemote("Fish") or findRemote("Reel") or findRemote("CastLine")
local SellRemote  = findRemote("Sell")  or findRemote("Jual") or findRemote("SellFish")
local BuyRemote   = findRemote("Buy")   or findRemote("Purchase")
local QuestRemote = findRemote("Quest") or findRemote("Claim")

-- ============================================================
-- MOVE / FLY / INF JUMP
-- ============================================================
local function applyMove()
    if not Hum then return end
    if CFG.SpeedHack then Hum.WalkSpeed = CFG.WalkSpeed end
    Hum.JumpPower = 100
    Hum.UseJumpPower = true
end

local flyBV, flyBG
local function enableFly()
    if flyBV then return end
    flyBV = Instance.new("BodyVelocity")
    flyBV.MaxForce = Vector3.new(1e5,1e5,1e5)
    flyBV.Velocity = Vector3.zero
    flyBV.Parent = HRP
    flyBG = Instance.new("BodyGyro")
    flyBG.MaxTorque = Vector3.new(1e5,1e5,1e5)
    flyBG.P = 1e4
    flyBG.Parent = HRP
    RunService.RenderStepped:Connect(function()
        if not CFG.Fly then return end
        local cam = Workspace.CurrentCamera
        local mv = Hum.MoveDirection
        flyBV.Velocity = (cam.CFrame.LookVector * mv.Z + cam.CFrame.RightVector * mv.X) * 90
        flyBG.CFrame = cam.CFrame
    end)
end

local function disableFly()
    if flyBV then flyBV:Destroy() flyBV = nil end
    if flyBG then flyBG:Destroy() flyBG = nil end
end

UserInput.JumpRequest:Connect(function()
    if CFG.InfJump then Hum:ChangeState(Enum.HumanoidStateType.Jumping) end
end)

-- ============================================================
-- ESP
-- ============================================================
local espFolder = Instance.new("Folder", game:GetService("CoreGui"))
espFolder.Name = "BlatantFishESP"

local function isFish(o)
    if not o or not o.Parent then return false end
    local n = o.Name:lower()
    for _, k in next, CFG.FishKeywords do
        if n:find(k, 1, true) then return true end
    end
    return false
end

local function addESP(obj)
    local bb = Instance.new("BillboardGui")
    bb.Size = UDim2.new(0, 120, 0, 32)
    bb.AlwaysOnTop = true
    bb.Adornee = obj
    local lbl = Instance.new("TextLabel", bb)
    lbl.Size = UDim2.new(1,0,1,0)
    lbl.BackgroundTransparency = 1
    lbl.Text = obj.Name
    lbl.TextColor3 = isFish(obj) and CFG.ESPFishColor or CFG.ESPRareColor
    lbl.TextStrokeTransparency = 0
    lbl.Font = Enum.Font.GothamBold
    lbl.TextScaled = true
    bb.Parent = espFolder
    return bb
end

task.spawn(function()
    local tracked = {}
    while CFG.ESP do
        pcall(function()
            if not HRP or not HRP.Parent then
                Char = LP.Character or LP.CharacterAdded:Wait()
                HRP = Char:WaitForChild("HumanoidRootPart")
                Hum = Char:WaitForChild("Humanoid")
            end
            for _, o in next, Workspace:GetDescendants() do
                if o:IsA("Model") and isFish(o) and not tracked[o] then
                    local d = (HRP.Position - o:GetPivot().Position).Magnitude
                    if d <= CFG.ESPRange then tracked[o] = addESP(o) end
                end
            end
        end)
        task.wait(0.4)
    end
    espFolder:ClearAllChildren()
end)

-- ============================================================
-- AUTO CATCH AURA
-- ============================================================
task.spawn(function()
    while CFG.AutoCatchAura do
        pcall(function()
            if not HRP or not HRP.Parent then return end
            for _, o in next, Workspace:GetDescendants() do
                if o:IsA("Model") and isFish(o) then
                    local pos = o:GetPivot().Position
                    if (HRP.Position - pos).Magnitude <= CFG.CatchRadius then
                        HRP.CFrame = CFrame.new(pos + Vector3.new(0, 4, 0))
                        if CastRemote then
                            pcall(function()
                                CastRemote:FireServer(o)
                                CastRemote:FireServer("Catch", o)
                            end)
                        end
                    end
                end
            end
        end)
        task.wait(CFG.TeleportDelay)
    end
end)

-- ============================================================
-- AUTO CAST + INSTANT REEL
-- ============================================================
task.spawn(function()
    while CFG.AutoCast do
        pcall(function()
            if CastRemote then
                CastRemote:FireServer()
                if CFG.InstantReel then
                    CastRemote:FireServer("Reel")
                    CastRemote:FireServer("Instant")
                end
            else
                for _, t in next, Char:GetChildren() do
                    if t:IsA("Tool") then t:Activate() break end
                end
            end
        end)
        task.wait(CFG.CastDelay)
    end
end)

-- ============================================================
-- AUTO SELL
-- ============================================================
task.spawn(function()
    while CFG.AutoSell do
        task.wait(CFG.SellDelay)
        pcall(function()
            if SellRemote then
                SellRemote:FireServer()
                if SellRemote:IsA("RemoteFunction") then SellRemote:InvokeServer() end
            end
        end)
    end
end)

-- ============================================================
-- AUTO BUY
-- ============================================================
task.spawn(function()
    while CFG.AutoBuyBait do
        task.wait(5)
        pcall(function()
            if BuyRemote then
                for _, item in next, {"Bait","Rod","Umpan","Joran","Lucky"} do
                    BuyRemote:FireServer(item)
                end
            end
        end)
    end
end)

-- ============================================================
-- AUTO QUEST
-- ============================================================
task.spawn(function()
    while CFG.AutoQuest do
        task.wait(4)
        pcall(function()
            if QuestRemote then
                QuestRemote:FireServer("Claim")
                QuestRemote:FireServer("Complete")
            end
        end)
    end
end)

-- ============================================================
-- COMMAND TAMBAHAN
-- ============================================================
getgenv().TPToRarestFish = function()
    local best, bestScore = nil, 0
    for _, o in next, Workspace:GetDescendants() do
        if o:IsA("Model") and isFish(o) then
            local n = o.Name:lower()
            local score = 1
            if n:find("mythic") or n:find("legendary") or n:find("shark") or n:find("whale") then score = 10 end
            if n:find("epic") or n:find("rare") then score = 5 end
            if score > bestScore then best, bestScore = o, score end
        end
    end
    if best then
        HRP.CFrame = CFrame.new(best:GetPivot().Position + Vector3.new(0,5,0))
        print("[Blatant] TP ke: " .. best.Name)
    end
end

getgenv().TPToNPC = function()
    for _, o in next, Workspace:GetDescendants() do
        if o:IsA("Model") and (o.Name:lower():find("sell") or o.Name:lower():find("npc") or o.Name:lower():find("shop")) then
            HRP.CFrame = CFrame.new(o:GetPivot().Position + Vector3.new(0,5,0))
            print("[Blatant] TP ke NPC: " .. o.Name)
            return
        end
    end
end

-- ============================================================
-- FULL BRIGHT
-- ============================================================
task.spawn(function()
    while CFG.ESP do
        pcall(function()
            Lighting.Brightness = 3
            Lighting.Ambient = Color3.fromRGB(180,180,200)
            Lighting.OutdoorAmbient = Color3.fromRGB(180,180,200)
            Lighting.FogEnd = 10000
        end)
        task.wait(1)
    end
end)

-- ============================================================
-- HOOK RESPAWN
-- ============================================================
LP.CharacterAdded:Connect(function(c)
    Char, HRP, Hum = c, c:WaitForChild("HumanoidRootPart"), c:WaitForChild("Humanoid")
    task.wait(1)
    bypass()
    applyMove()
    if CFG.Fly then enableFly() end
end)

-- ============================================================
-- INIT
-- ============================================================
bypass()
applyMove()
if CFG.Fly then enableFly() end

print("[FishIt Blatant v1.0] Loaded! Fitur aktif:")
print("AutoCast="..tostring(CFG.AutoCast).." | InstantReel="..tostring(CFG.InstantReel))
print("AutoSell="..tostring(CFG.AutoSell).." | AutoCatchAura="..tostring(CFG.AutoCatchAura))
print("Fly="..tostring(CFG.Fly).." | Speed="..CFG.WalkSpeed.." | ESP="..tostring(CFG.ESP))
print("Command: TPToRarestFish() | TPToNPC()")