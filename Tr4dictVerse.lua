--[[
    FishIt Blatant v3.0 — FINAL ALL-IN-ONE
    Fitur: GUI panel, AutoCast, InstantReel (Cast+Catch fix), AutoSell,
           AutoCatchAura, Speed, Fly, InfJump, ESP, FullBright, Remote Spy
    Upload ke GitHub lu, loader:
    loadstring(game:HttpGet("https://raw.githubusercontent.com/USERNAME/REPO/main/fishit_blatant.lua"))()
]]

local Players    = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInput  = game:GetService("UserInputService")
local Workspace  = game:GetService("Workspace")
local Lighting   = game:GetService("Lighting")
local CoreGui    = game:GetService("CoreGui")

local LP   = Players.LocalPlayer
local Char = LP.Character or LP.CharacterAdded:Wait()
local HRP  = Char:WaitForChild("HumanoidRootPart")
local Hum  = Char:WaitForChild("Humanoid")

-- ============================================================
-- CONFIG
-- ============================================================
local CFG = {
    AutoCast      = false,
    InstantReel   = false,
    AutoSell      = false,
    AutoCatchAura = false,
    CatchRadius   = 150,
    SpeedHack     = false,
    WalkSpeed     = 80,
    Fly           = false,
    InfJump       = false,
    ESP           = false,
    ESPRange      = 300,
    TeleportDelay = 0.8,
    CastDelay     = 0.8,
    SellDelay     = 3.0,
    FishKeywords  = {"fish","trash","common","uncommon","rare","epic","legendary","mythic","shark","whale","octopus","tuna","salmon","goldfish","angler","eel","crab","puffer","manta","squid"}
}

-- ============================================================
-- BYPASS ANTI-CHEAT
-- ============================================================
local function bypass()
    if getgenv then
        getgenv().Noclip     = true
        getgenv().AntiCheat  = false
        getgenv().AutoDetect = false
    end
    pcall(function()
        Hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
        Hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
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
local function findAllRemotes(keyword)
    local list = {}
    for _, o in next, game:GetDescendants() do
        if (o:IsA("RemoteEvent") or o:IsA("RemoteFunction")) and o.Name:lower():find(keyword:lower(), 1, true) then
            table.insert(list, o)
        end
    end
    return list
end

local castRemotes  = findAllRemotes("cast")
local catchRemotes = findAllRemotes("catch")
local reelRemotes  = findAllRemotes("reel")
local sellRemotes  = findAllRemotes("sell")
local buyRemotes   = findAllRemotes("buy")

-- gabung catch + reel biar cover dua-duanya
local catchAll = {}
for _, r in next, catchRemotes do table.insert(catchAll, r) end
for _, r in next, reelRemotes  do table.insert(catchAll, r) end

print(string.format("[FishIt] Cast:%d Catch:%d Reel:%d Sell:%d Buy:%d",
    #castRemotes, #catchRemotes, #reelRemotes, #sellRemotes, #buyRemotes))

local function fire(remote, ...)
    pcall(function()
        if remote:IsA("RemoteEvent") then
            remote:FireServer(...)
        else
            remote:InvokeServer(...)
        end
    end)
end

-- ============================================================
-- MOVE / FLY
-- ============================================================
local function applyMove()
    if Hum then
        Hum.WalkSpeed = CFG.SpeedHack and CFG.WalkSpeed or 16
        Hum.JumpPower = CFG.InfJump and 100 or 50
        Hum.UseJumpPower = true
    end
end

local flyBV, flyBG, flyConn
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
    flyConn = RunService.RenderStepped:Connect(function()
        if not CFG.Fly or not HRP or not HRP.Parent then return end
        local cam = Workspace.CurrentCamera
        local mv = Hum.MoveDirection
        flyBV.Velocity = (cam.CFrame.LookVector * mv.Z + cam.CFrame.RightVector * mv.X) * 80
        flyBG.CFrame = cam.CFrame
    end)
end

local function disableFly()
    if flyConn then flyConn:Disconnect() flyConn = nil end
    if flyBV then flyBV:Destroy() flyBV = nil end
    if flyBG then flyBG:Destroy() flyBG = nil end
end

UserInput.JumpRequest:Connect(function()
    if CFG.InfJump and Hum then Hum:ChangeState(Enum.HumanoidStateType.Jumping) end
end)

-- ============================================================
-- ESP
-- ============================================================
local espFolder = Instance.new("Folder", CoreGui)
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
    bb.Size = UDim2.new(0, 100, 0, 28)
    bb.AlwaysOnTop = true
    bb.Adornee = obj
    local lbl = Instance.new("TextLabel", bb)
    lbl.Size = UDim2.new(1,0,1,0)
    lbl.BackgroundTransparency = 1
    lbl.Text = obj.Name
    lbl.TextColor3 = Color3.fromRGB(0,255,120)
    lbl.TextStrokeTransparency = 0
    lbl.Font = Enum.Font.GothamBold
    lbl.TextScaled = true
    bb.Parent = espFolder
    return bb
end

task.spawn(function()
    local tracked = {}
    while true do
        if CFG.ESP then
            pcall(function()
                if not HRP or not HRP.Parent then
                    Char = LP.Character or LP.CharacterAdded:Wait()
                    HRP = Char:WaitForChild("HumanoidRootPart")
                    Hum = Char:WaitForChild("Humanoid")
                end
                for _, obj in next, Workspace:GetChildren() do
                    if obj:IsA("Model") and isFish(obj) and not tracked[obj] then
                        local d = (HRP.Position - obj:GetPivot().Position).Magnitude
                        if d <= CFG.ESPRange then tracked[obj] = addESP(obj) end
                    end
                end
            end)
        end
        task.wait(1.0)
    end
end)

-- ============================================================
-- AUTO CATCH AURA
-- ============================================================
task.spawn(function()
    while true do
        if CFG.AutoCatchAura then
            pcall(function()
                if not HRP or not HRP.Parent then return end
                for _, o in next, Workspace:GetChildren() do
                    if o:IsA("Model") and isFish(o) then
                        local pos = o:GetPivot().Position
                        if (HRP.Position - pos).Magnitude <= CFG.CatchRadius then
                            HRP.CFrame = CFrame.new(pos + Vector3.new(0, 4, 0))
                            for _, r in next, catchAll do
                                fire(r)
                                fire(r, true)
                                fire(r, o)
                            end
                            break
                        end
                    end
                end
            end)
        end
        task.wait(CFG.TeleportDelay)
    end
end)

-- ============================================================
-- AUTO CAST + INSTANT REEL (FIX Cast + Catch)
-- ============================================================
task.spawn(function()
    while true do
        if CFG.AutoCast then
            pcall(function()
                -- CAST
                for _, r in next, castRemotes do
                    fire(r)
                    fire(r, true)
                    fire(r, "Cast")
                end
                if #castRemotes == 0 then
                    for _, t in next, Char:GetChildren() do
                        if t:IsA("Tool") then t:Activate() break end
                    end
                end
            end)

            task.wait(CFG.CastDelay)

            -- CATCH / INSTANT REEL
            if CFG.InstantReel then
                pcall(function()
                    for _, r in next, catchAll do
                        fire(r)
                        fire(r, true)
                        fire(r, "Catch")
                        fire(r, "Instant")
                        fire(r, 1)
                    end
                    -- fallback tool deactivate
                    for _, t in next, Char:GetChildren() do
                        if t:IsA("Tool") then pcall(function() t:Deactivate() end) end
                    end
                end)
            end
        end
        task.wait(0.3)
    end
end)

-- ============================================================
-- AUTO SELL
-- ============================================================
task.spawn(function()
    while true do
        if CFG.AutoSell then
            pcall(function()
                for _, r in next, sellRemotes do
                    fire(r)
                    if r:IsA("RemoteFunction") then pcall(function() r:InvokeServer() end) end
                end
            end)
        end
        task.wait(CFG.SellDelay)
    end
end)

-- ============================================================
-- REMOTE SPY MINI (toggle)
-- ============================================================
local spyActive = false
local function toggleSpy(state)
    spyActive = state
    if not state then return end
    for _, o in next, game:GetDescendants() do
        if o:IsA("RemoteEvent") or o:IsA("RemoteFunction") then
            local mt = getrawmetatable(o)
            if mt and not mt.__spyHooked then
                local old = mt.__namecall
                setreadonly(mt, false)
                mt.__namecall = newcclosure(function(self, ...)
                    local method = getnamecallmethod()
                    if spyActive and (method == "FireServer" or method == "InvokeServer") then
                        local args = {...}
                        local argStr = ""
                        for i, v in next, args do
                            argStr = argStr .. "[" .. i .. "]=" .. tostring(v) .. " "
                        end
                        print(string.format("[SPY] %s | %s | %s", self:GetFullName(), method, argStr))
                    end
                    return old(self, ...)
                end)
                mt.__spyHooked = true
                setreadonly(mt, true)
            end
        end
    end
    print("[SPY] Aktif! Mancing manual 1x, lihat output remote-nya.")
end

-- ============================================================
-- GUI PANEL
-- ============================================================
local function makeGUI()
    local gui = Instance.new("ScreenGui")
    gui.Name = "FishItBlatantGUI"
    gui.ResetOnSpawn = false
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    gui.Parent = CoreGui

    local frame = Instance.new("Frame")
    frame.Name = "MainPanel"
    frame.Size = UDim2.new(0, 270, 0, 480)
    frame.Position = UDim2.new(0, 20, 0.5, -240)
    frame.BackgroundColor3 = Color3.fromRGB(18, 18, 24)
    frame.BackgroundTransparency = 0.1
    frame.BorderSizePixel = 0
    frame.Active = true
    frame.Draggable = true
    frame.Parent = gui

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 12)
    corner.Parent = frame

    local header = Instance.new("Frame")
    header.Size = UDim2.new(1, 0, 0, 40)
    header.BackgroundColor3 = Color3.fromRGB(30, 30, 40)
    header.BorderSizePixel = 0
    header.Parent = frame
    local hCorner = Instance.new("UICorner")
    hCorner.CornerRadius = UDim.new(0, 12)
    hCorner.Parent = header

    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, -40, 1, 0)
    title.Position = UDim2.new(0, 12, 0, 0)
    title.BackgroundTransparency = 1
    title.Text = "🐟 FishIt Blatant v3.0"
    title.TextColor3 = Color3.fromRGB(255, 255, 255)
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.Font = Enum.Font.GothamBold
    title.TextSize = 15
    title.Parent = header

    local minBtn = Instance.new("TextButton")
    minBtn.Size = UDim2.new(0, 28, 0, 28)
    minBtn.Position = UDim2.new(1, -34, 0, 6)
    minBtn.BackgroundColor3 = Color3.fromRGB(255, 80, 80)
    minBtn.BorderSizePixel = 0
    minBtn.Text = "−"
    minBtn.TextColor3 = Color3.fromRGB(255,255,255)
    minBtn.Font = Enum.Font.GothamBold
    minBtn.TextSize = 18
    minBtn.Parent = header
    local mCorner = Instance.new("UICorner")
    mCorner.CornerRadius = UDim.new(0, 8)
    mCorner.Parent = minBtn

    local content = Instance.new("ScrollingFrame")
    content.Size = UDim2.new(1, -16, 1, -52)
    content.Position = UDim2.new(0, 8, 0, 44)
    content.BackgroundTransparency = 1
    content.BorderSizePixel = 0
    content.ScrollBarThickness = 4
    content.CanvasSize = UDim2.new(0, 0, 0, 0)
    content.AutomaticCanvasSize = Enum.AutomaticSize.Y
    content.Parent = frame

    local layout = Instance.new("UIListLayout")
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Padding = UDim.new(0, 6)
    layout.Parent = content

    local function addToggle(name, key, callback)
        local row = Instance.new("Frame")
        row.Size = UDim2.new(1, 0, 0, 44)
        row.BackgroundColor3 = Color3.fromRGB(30, 30, 42)
        row.BorderSizePixel = 0
        row.Parent = content
        local rCorner = Instance.new("UICorner")
        rCorner.CornerRadius = UDim.new(0, 8)
        rCorner.Parent = row

        local lbl = Instance.new("TextLabel")
        lbl.Size = UDim2.new(1, -90, 1, 0)
        lbl.Position = UDim2.new(0, 14, 0, 0)
        lbl.BackgroundTransparency = 1
        lbl.Text = name
        lbl.TextColor3 = Color3.fromRGB(230, 230, 240)
        lbl.TextXAlignment = Enum.TextXAlignment.Left
        lbl.Font = Enum.Font.Gotham
        lbl.TextSize = 13
        lbl.Parent = row

        local btn = Instance.new("TextButton")
        btn.Size = UDim2.new(0, 60, 0, 26)
        btn.Position = UDim2.new(1, -74, 0.5, -13)
        btn.BackgroundColor3 = CFG[key] and Color3.fromRGB(0, 200, 100) or Color3.fromRGB(70, 70, 90)
        btn.BorderSizePixel = 0
        btn.Text = CFG[key] and "ON" or "OFF"
        btn.TextColor3 = Color3.fromRGB(255,255,255)
        btn.Font = Enum.Font.GothamBold
        btn.TextSize = 12
        btn.Parent = row
        local bCorner = Instance.new("UICorner")
        bCorner.CornerRadius = UDim.new(0, 8)
        bCorner.Parent = btn

        btn.MouseButton1Click:Connect(function()
            CFG[key] = not CFG[key]
            btn.Text = CFG[key] and "ON" or "OFF"
            btn.BackgroundColor3 = CFG[key] and Color3.fromRGB(0, 200, 100) or Color3.fromRGB(70, 70, 90)
            if callback then callback(CFG[key]) end
        end)
    end

    addToggle("Auto Cast", "AutoCast")
    addToggle("Instant Reel (Catch)", "InstantReel")
    addToggle("Auto Sell", "AutoSell")
    addToggle("Auto Catch Aura", "AutoCatchAura")
    addToggle("Speed Hack (80)", "SpeedHack", function(v)
        CFG.SpeedHack = v
        applyMove()
    end)
    addToggle("Fly", "Fly", function(v)
        CFG.Fly = v
        if v then enableFly() else disableFly() end
    end)
    addToggle("Infinite Jump", "InfJump", function(v)
        CFG.InfJump = v
        applyMove()
    end)
    addToggle("ESP Ikan", "ESP")
    addToggle("Remote Spy", "Spy", function(v) toggleSpy(v) end)

    local minimized = false
    minBtn.MouseButton1Click:Connect(function()
        minimized = not minimized
        content.Visible = not minimized
        frame.Size = minimized and UDim2.new(0, 270, 0, 40) or UDim2.new(0, 270, 0, 480)
        minBtn.Text = minimized and "+" or "−"
    end)

    return gui
end

-- ============================================================
-- RESPAWN HOOK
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
makeGUI()
print("[FishIt Blatant v3.0] Loaded! GUI + Cast/Catch fix + Remote Spy aktif.")