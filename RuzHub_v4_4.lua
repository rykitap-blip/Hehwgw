-- ================================================================
--  Ruz Ultimate Hub — v4.4
--  • Gold Jump 4s | Normal Jump 21s
--  • Silent Aim: Bullet Travel Time Prediction
--  • Duel Mode: Closest Sheriff | Killer priority
--  • Grab Gun — Marker Part on detect → teleport → 0.3s → return
--  • DroppedGun ESP + Billboard
--  • Role ESP (ON/OFF toggle, properly stops)
-- ================================================================

local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace         = game:GetService("Workspace")
local UserInputService  = game:GetService("UserInputService")
local RunService        = game:GetService("RunService")

local player     = Players.LocalPlayer
local goldCD, normalCD, grabCD = false, false, false
local CURSOR_TEXTURE = "rbxassetid://5159914132"
local BULLET_SPEED   = 250

-- ==========================================
-- PREDICTION PART
-- ==========================================
local predPart = Instance.new("Part")
predPart.Name         = "RuzPredictionPart"
predPart.Size         = Vector3.new(0.5, 0.5, 0.5)
predPart.Anchored     = true
predPart.CanCollide   = false
predPart.Transparency = 1
predPart.Material     = Enum.Material.Neon
predPart.Parent       = Workspace

-- ==========================================
-- GUN MARKER PART
-- Placed exactly on the GunDrop when detected.
-- Grab teleports to this part → no path confusion.
-- ==========================================
local gunMarker = nil

local function ClearGunMarker()
    if gunMarker then
        gunMarker:Destroy()
        gunMarker = nil
    end
end

local function PlaceGunMarker(position)
    ClearGunMarker()

    local p = Instance.new("Part")
    p.Name         = "RuzGunMarker"
    p.Size         = Vector3.new(1.5, 0.15, 1.5)
    p.Anchored     = true
    p.CanCollide   = false
    p.CastShadow   = false
    p.Material     = Enum.Material.Neon
    p.Color        = Color3.fromRGB(50, 255, 80)
    p.Transparency = 0.25
    p.CFrame       = CFrame.new(position)
    p.Parent       = Workspace

    -- Pulsing effect
    task.spawn(function()
        while p and p.Parent do
            for t = 0, 1, 0.05 do
                if not p or not p.Parent then break end
                p.Transparency = 0.25 + 0.5 * math.sin(t * math.pi)
                task.wait(0.03)
            end
        end
    end)

    gunMarker = p
end

-- ==========================================
-- NOTIFICATION
-- ==========================================
local function ShowRuzNotify(msg, color)
    local sg = player.PlayerGui:FindFirstChild("RuzNotifGui")
        or Instance.new("ScreenGui", player.PlayerGui)
    sg.Name = "RuzNotifGui"

    local frame = Instance.new("Frame", sg)
    frame.Size                   = UDim2.new(0, 270, 0, 44)
    frame.Position               = UDim2.new(0.5, -135, 0, -60)
    frame.BackgroundColor3       = Color3.fromRGB(10, 10, 10)
    frame.BackgroundTransparency = 0.15
    frame.BorderSizePixel        = 0
    Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 10)

    local stroke = Instance.new("UIStroke", frame)
    stroke.Color        = color or Color3.fromRGB(255, 50, 50)
    stroke.Thickness    = 1.2
    stroke.Transparency = 0.3

    local txt = Instance.new("TextLabel", frame)
    txt.Size                   = UDim2.new(1, 0, 1, 0)
    txt.BackgroundTransparency = 1
    txt.Text                   = msg
    txt.TextColor3             = Color3.fromRGB(255, 255, 255)
    txt.Font                   = Enum.Font.GothamBold
    txt.TextSize               = 13
    txt.TextStrokeTransparency = 1

    frame:TweenPosition(UDim2.new(0.5, -135, 0, 18), "Out", "Quart", 0.45, true)
    task.delay(2.5, function()
        frame:TweenPosition(UDim2.new(0.5, -135, 0, -70), "In", "Quart", 0.45, true)
        task.wait(0.5)
        frame:Destroy()
    end)
end

-- ==========================================
-- GUN DROP FINDER (recursive, works for
-- Workspace.MilBase.GunDrop etc.)
-- ==========================================
local function FindGunDrop()
    return Workspace:FindFirstChild("GunDrop", true)
end

-- ==========================================
-- DROPPED GUN HIGHLIGHT + BILLBOARD
-- ==========================================
local activeHighlight = nil
local activeBillboard = nil

local function ClearGunESP()
    if activeHighlight then activeHighlight:Destroy(); activeHighlight = nil end
    if activeBillboard then activeBillboard:Destroy(); activeBillboard = nil end
end

local function ApplyGunHighlight(gunDrop)
    ClearGunESP()

    local hl = Instance.new("Highlight")
    hl.Adornee             = gunDrop
    hl.FillColor           = Color3.fromRGB(255, 215, 0)
    hl.OutlineColor        = Color3.fromRGB(255, 255, 255)
    hl.FillTransparency    = 0.4
    hl.OutlineTransparency = 0
    hl.DepthMode           = Enum.HighlightDepthMode.AlwaysOnTop
    hl.Parent              = gunDrop
    activeHighlight        = hl

    local handle = gunDrop:FindFirstChild("Handle")
             or gunDrop.PrimaryPart
             or gunDrop:FindFirstChildWhichIsA("BasePart")

    if handle then
        -- Place glowing marker on the ground at gun position
        PlaceGunMarker(handle.Position + Vector3.new(0, 0.1, 0))

        local bb = Instance.new("BillboardGui")
        bb.Name        = "RuzGunLabel"
        bb.Adornee     = handle
        bb.Size        = UDim2.new(0, 120, 0, 38)
        bb.StudsOffset = Vector3.new(0, 4, 0)
        bb.AlwaysOnTop = true
        bb.MaxDistance = 300
        bb.Parent      = handle

        local bg = Instance.new("Frame", bb)
        bg.Size                   = UDim2.new(1, 0, 1, 0)
        bg.BackgroundColor3       = Color3.fromRGB(0, 0, 0)
        bg.BackgroundTransparency = 0.35
        bg.BorderSizePixel        = 0
        Instance.new("UICorner", bg).CornerRadius = UDim.new(0, 6)
        local bgStroke = Instance.new("UIStroke", bg)
        bgStroke.Color        = Color3.fromRGB(255, 215, 0)
        bgStroke.Thickness    = 1.5
        bgStroke.Transparency = 0.1

        local lbl = Instance.new("TextLabel", bg)
        lbl.Size                   = UDim2.new(1, 0, 1, 0)
        lbl.BackgroundTransparency = 1
        lbl.Text                   = "⬇ GRAB GUN"
        lbl.TextColor3             = Color3.fromRGB(255, 215, 0)
        lbl.Font                   = Enum.Font.GothamBlack
        lbl.TextSize               = 14
        lbl.TextStrokeTransparency = 0.4
        lbl.TextStrokeColor3       = Color3.fromRGB(0, 0, 0)

        activeBillboard = bb
    else
        -- Fallback: marker at model origin
        local cf = gunDrop:IsA("Model") and gunDrop:GetModelCFrame()
            or CFrame.new(gunDrop.Position)
        PlaceGunMarker(cf.Position + Vector3.new(0, 0.1, 0))
    end
end

-- Called when a gun drop is newly detected
local function OnGunDropFound(gunDrop)
    ApplyGunHighlight(gunDrop)
    ShowRuzNotify("⚠ Gun dropped! Press GRAB GUN.", Color3.fromRGB(255, 215, 0))
end

-- Called when the gun drop is gone
local function OnGunDropRemoved()
    ClearGunESP()
    ClearGunMarker()
end

-- ==========================================
-- GUN DROP WATCHER
-- Watches every folder/model in Workspace
-- recursively so MilBase.GunDrop is caught.
-- ==========================================
local watchedFolders = {}

local function WatchFolder(folder)
    if watchedFolders[folder] then return end
    watchedFolders[folder] = true

    folder.ChildAdded:Connect(function(obj)
        if obj.Name == "GunDrop" then
            task.wait(0.1)
            OnGunDropFound(obj)
        end
        -- Watch newly added sub-folders too
        if obj:IsA("Model") or obj:IsA("Folder") then
            WatchFolder(obj)
        end
    end)

    folder.ChildRemoved:Connect(function(obj)
        if obj.Name == "GunDrop" then
            OnGunDropRemoved()
        end
    end)

    -- Also watch existing sub-folders
    for _, child in ipairs(folder:GetChildren()) do
        if child:IsA("Model") or child:IsA("Folder") then
            WatchFolder(child)
        end
    end
end

-- Start watching Workspace and all its children
WatchFolder(Workspace)
Workspace.ChildAdded:Connect(function(obj)
    if obj:IsA("Model") or obj:IsA("Folder") then
        WatchFolder(obj)
    end
    if obj.Name == "GunDrop" then
        task.wait(0.1)
        OnGunDropFound(obj)
    end
end)

-- *** CRITICAL FIX: scan existing GunDrop on startup ***
-- If the gun was already on the map before the script ran,
-- ChildAdded will never fire — so we check right now.
task.spawn(function()
    task.wait(1.5) -- let game fully load
    local existing = FindGunDrop()
    if existing then
        OnGunDropFound(existing)
    end
end)

-- ==========================================
-- WATCH SHERIFFS (for death → gun drop)
-- ==========================================
local function WatchSheriff(p)
    local function hook(char)
        if not char then return end
        local hum = char:WaitForChild("Humanoid", 5)
        if not hum then return end
        hum.Died:Connect(function()
            if p.Backpack:FindFirstChild("Gun") or char:FindFirstChild("Gun") then
                -- Slight delay — GunDrop spawns shortly after death
                task.delay(0.8, function()
                    local gd = FindGunDrop()
                    if gd then OnGunDropFound(gd) end
                end)
            end
        end)
    end
    if p.Character then hook(p.Character) end
    p.CharacterAdded:Connect(hook)
end

for _, p in ipairs(Players:GetPlayers()) do
    if p ~= player then task.spawn(WatchSheriff, p) end
end
Players.PlayerAdded:Connect(function(p)
    if p ~= player then WatchSheriff(p) end
end)

-- ==========================================
-- GRAB GUN — v4.4 FINAL
--
-- Infinite Yield "to" çalışıyor = hrp.CFrame çalışıyor.
-- Sorun: firetouchinterest pcall'da hata vermeden
--        "başarılı" sayılıyordu, teleport hiç çalışmıyordu.
--
-- Çözüm: Önce ışınlan (kanıtlı çalışıyor), sonra
--        firetouchinterest ile pickup'ı da dene.
-- ==========================================
local function GrabDroppedGun()
    if grabCD then
        ShowRuzNotify("⏳ Cooldown! Wait 5s.", Color3.fromRGB(255, 180, 0))
        return
    end

    local gd = FindGunDrop()
    if not gd then
        ShowRuzNotify("❌ No gun on map!", Color3.fromRGB(255, 50, 50))
        return
    end

    local handle = gd:FindFirstChild("Handle")
        or gd.PrimaryPart
        or gd:FindFirstChildWhichIsA("BasePart")

    if not handle then
        ShowRuzNotify("❌ Can't find gun handle!", Color3.fromRGB(255, 50, 50))
        return
    end

    local char = player.Character
    local hrp  = char and char:FindFirstChild("HumanoidRootPart")
    if not hrp then return end

    grabCD = true
    local returnCFrame = hrp.CFrame

    ShowRuzNotify("🔫 Grabbing gun...", Color3.fromRGB(50, 255, 120))

    -- STEP 1: Teleport to gun
    -- (proven to work — same as IY "to" command)
    hrp.CFrame = CFrame.new(handle.Position + Vector3.new(0, 3, 0))

    -- STEP 2: Also fire touch so server registers pickup
    pcall(function()
        firetouchinterest(hrp, handle, 0)
        task.wait(0.03)
        firetouchinterest(hrp, handle, 1)
    end)

    -- STEP 3: Wait then return
    task.wait(0.3)
    hrp.CFrame = returnCFrame

    ClearGunESP()
    ClearGunMarker()

    ShowRuzNotify("✅ Done! 5s cooldown.", Color3.fromRGB(50, 255, 120))
    task.delay(5, function()
        grabCD = false
        ShowRuzNotify("✅ Grab Gun ready!", Color3.fromRGB(50, 255, 120))
    end)
end

-- ==========================================
-- ROLE ESP — ON/OFF (Fixed: espEnabled guard
-- inside heartbeat prevents "stays on" bug)
-- ==========================================
local espEnabled = false
local espConn    = nil
local rolesData  = {}
local lastEspTick = 0

local ESP_COLORS = {
    Murderer = Color3.fromRGB(255,  40,  40),
    Sheriff  = Color3.fromRGB( 40, 130, 255),
    Hero     = Color3.fromRGB(255, 215,   0),
    Innocent = Color3.fromRGB(  0, 220,   0),
}

local function ApplyRoleHighlight(char, color)
    local hl = char:FindFirstChild("RuzHub_RoleESP") or Instance.new("Highlight")
    hl.Name                = "RuzHub_RoleESP"
    hl.Parent              = char
    hl.FillColor           = color
    hl.FillTransparency    = 0.45
    hl.OutlineColor        = Color3.fromRGB(255, 255, 255)
    hl.OutlineTransparency = 0
    hl.DepthMode           = Enum.HighlightDepthMode.AlwaysOnTop
end

local function ClearAllRoleESP()
    for _, p in ipairs(Players:GetPlayers()) do
        if p.Character then
            local hl = p.Character:FindFirstChild("RuzHub_RoleESP")
            if hl then hl:Destroy() end
        end
    end
    rolesData  = {}
    lastEspTick = 0
end

local function StartRoleESP()
    local remote = ReplicatedStorage:FindFirstChild("GetCurrentPlayerData", true)
    if not remote or not remote:IsA("RemoteFunction") then
        ShowRuzNotify("❌ ESP remote not found!", Color3.fromRGB(255, 50, 50))
        espEnabled = false
        return
    end

    espConn = RunService.Heartbeat:Connect(function()
        -- *** FIX: guard so one extra tick after OFF doesn't re-apply ***
        if not espEnabled then return end

        if tick() - lastEspTick > 0.5 then
            local ok, data = pcall(function() return remote:InvokeServer() end)
            if ok and type(data) == "table" then rolesData = data end
            lastEspTick = tick()
        end

        for _, p in ipairs(Players:GetPlayers()) do
            if p.Character then
                local role  = "Innocent"
                local pData = rolesData[p.Name]
                if pData then
                    local r = tostring(pData.Role or pData.role or pData.Team or ""):lower()
                    if     r:find("murd")                    then role = "Murderer"
                    elseif r:find("sheriff") or r:find("gun") then role = "Sheriff"
                    elseif r:find("hero")                    then role = "Hero"
                    end
                end
                ApplyRoleHighlight(p.Character, ESP_COLORS[role])
            end
        end
    end)
end

local function StopRoleESP()
    if espConn then espConn:Disconnect(); espConn = nil end
    -- Small delay so the guard above has time to block the last tick
    task.delay(0.1, ClearAllRoleESP)
end

-- ==========================================
-- TARGET FINDER (Duel Mode)
-- ==========================================
local currentKillerChar = nil

local function FindBestTarget()
    local myChar = player.Character
    local myHRP  = myChar and myChar:FindFirstChild("HumanoidRootPart")
    if not myHRP then return nil end

    local killerChar, sheriffList = nil, {}

    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= player and p.Character then
            local char     = p.Character
            local hum      = char:FindFirstChildOfClass("Humanoid")
            local hasKnife = p.Backpack:FindFirstChild("Knife") or char:FindFirstChild("Knife")
            local hasGun   = p.Backpack:FindFirstChild("Gun")   or char:FindFirstChild("Gun")
            if hum and hum.Health > 0 then
                if hasKnife       then killerChar = char
                elseif hasGun     then table.insert(sheriffList, char) end
            end
        end
    end

    if killerChar then return killerChar end

    if #sheriffList >= 1 then
        local best, bestDist = nil, math.huge
        for _, char in ipairs(sheriffList) do
            local hrp = char:FindFirstChild("HumanoidRootPart")
            if hrp then
                local d = (hrp.Position - myHRP.Position).Magnitude
                if d < bestDist then bestDist = d; best = char end
            end
        end
        return best
    end

    return nil
end

-- ==========================================
-- PREDICTION LOOP
-- ==========================================
RunService.RenderStepped:Connect(function()
    local targetChar = FindBestTarget()
    currentKillerChar = targetChar
    if not targetChar then return end

    local myChar = player.Character
    local myHRP  = myChar and myChar:FindFirstChild("HumanoidRootPart")
    if not myHRP then return end

    local head  = targetChar:FindFirstChild("Head")
    local torso = targetChar:FindFirstChild("UpperTorso")
             or  targetChar:FindFirstChild("HumanoidRootPart")
    local hum   = targetChar:FindFirstChildOfClass("Humanoid")
    if not torso then return end

    local basePos    = head and head.Position or (torso.Position + Vector3.new(0, 0.5, 0))
    local dist       = (basePos - myHRP.Position).Magnitude
    local travelTime = dist / BULLET_SPEED
    local vel        = torso.AssemblyLinearVelocity

    if hum and (
        hum:GetState() == Enum.HumanoidStateType.Freefall or
        hum:GetState() == Enum.HumanoidStateType.Jumping
    ) then
        vel = Vector3.new(vel.X, 0, vel.Z)
    end

    predPart.CFrame = CFrame.new(basePos + vel * travelTime)
end)

-- ==========================================
-- AUTO KILL
-- ==========================================
local function AutoKill()
    local char = player.Character
    if not char then return end
    local myHRP = char:FindFirstChild("HumanoidRootPart")
    if not myHRP then return end

    local gun = player.Backpack:FindFirstChild("Gun") or char:FindFirstChild("Gun")
    if not gun then
        ShowRuzNotify("❌ You don't have a Gun!", Color3.fromRGB(255, 50, 50))
        return
    end

    local targetChar = currentKillerChar
    if not targetChar then
        ShowRuzNotify("No target found.", Color3.fromRGB(200, 200, 200))
        return
    end

    local hasKnife = false
    for _, p in ipairs(Players:GetPlayers()) do
        if p.Character == targetChar then
            hasKnife = p.Backpack:FindFirstChild("Knife") ~= nil
                or p.Character:FindFirstChild("Knife") ~= nil
            break
        end
    end
    if not hasKnife then
        ShowRuzNotify("🔫 DUEL MODE — Closest Sheriff!", Color3.fromRGB(255, 165, 0))
    end

    if gun.Parent ~= char then
        char.Humanoid:EquipTool(gun)
        task.wait(0.05)
    end

    local targetPos = predPart.CFrame.Position
    pcall(function()
        gun:WaitForChild("Shoot"):FireServer(
            CFrame.new(myHRP.Position, targetPos),
            CFrame.new(targetPos)
        )
    end)
end

-- ==========================================
-- BOMB RETRIEVER
-- ==========================================
task.spawn(function()
    while true do
        task.wait(2)
        pcall(function()
            ReplicatedStorage.Remotes.Extras.ReplicateToy:InvokeServer("FakeBomb")
            ReplicatedStorage.Remotes.Extras.ReplicateToy:InvokeServer("GoldBomb")
        end)
    end
end)

-- ==========================================
-- JUMP ENGINE
-- ==========================================
local function ExecuteJump(bombName, isGold)
    local char = player.Character
    if not char then return end
    local bomb = player.Backpack:FindFirstChild(bombName) or char:FindFirstChild(bombName)
    if not bomb then
        ShowRuzNotify("❌ You don't have it.", Color3.fromRGB(255, 100, 50))
        return
    end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    if not hrp then return end
    if bomb.Parent ~= char then char.Humanoid:EquipTool(bomb); task.wait() end
    pcall(function()
        bomb.Remote:FireServer(
            CFrame.new(hrp.Position + hrp.CFrame.LookVector * 1.5 + Vector3.new(0, -3, 0)),
            50
        )
    end)
    char.Humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
    hrp.AssemblyLinearVelocity = Vector3.new(
        hrp.AssemblyLinearVelocity.X, 62, hrp.AssemblyLinearVelocity.Z
    )
    if isGold then
        task.spawn(function() goldCD = true;   task.wait(4);  goldCD   = false end)
    else
        task.spawn(function() normalCD = true; task.wait(21); normalCD = false end)
    end
end

-- ==========================================
-- UI
-- ==========================================
local oldGui = game.CoreGui:FindFirstChild("RuzHub_v44")
if oldGui then oldGui:Destroy() end
local gui = Instance.new("ScreenGui", game.CoreGui)
gui.Name = "RuzHub_v44"

local function CreateCleanBtn(name, pos, size, color, text)
    local btn = Instance.new("TextButton", gui)
    btn.Name                   = name
    btn.Size                   = size
    btn.Position               = pos
    btn.BackgroundColor3       = Color3.fromRGB(0, 0, 0)
    btn.BackgroundTransparency = 0.6
    btn.Text                   = text
    btn.TextColor3             = color
    btn.Font                   = Enum.Font.GothamBold
    btn.TextSize               = math.max(11, size.Y.Offset * 0.13)
    btn.TextStrokeTransparency = 1
    btn.AutoButtonColor        = false
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, size.Y.Offset * 0.18)

    local stroke = Instance.new("UIStroke", btn)
    stroke.Color           = color
    stroke.Thickness       = 1.2
    stroke.Transparency    = 0.6
    stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border

    local dragging, dragStart, startPos
    btn.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1
        or i.UserInputType == Enum.UserInputType.Touch then
            dragging = true; dragStart = i.Position; startPos = btn.Position
        end
    end)
    btn.InputChanged:Connect(function(i)
        if dragging and (
            i.UserInputType == Enum.UserInputType.MouseMovement or
            i.UserInputType == Enum.UserInputType.Touch
        ) then
            local d = i.Position - dragStart
            btn.Position = UDim2.new(
                startPos.X.Scale, startPos.X.Offset + d.X,
                startPos.Y.Scale, startPos.Y.Offset + d.Y
            )
        end
    end)
    UserInputService.InputEnded:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1
        or i.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end)

    return btn, stroke
end

local gSize   = UDim2.new(0, 88, 0, 88)
local smSize  = UDim2.new(0, 56, 0, 56)

local goldBtn, _       = CreateCleanBtn("GoldJump", UDim2.new(0.5,-140,0.75,  0), gSize,  Color3.fromRGB(255,215,  0), "GOLD\nJUMP")
local normBtn, _       = CreateCleanBtn("NormJump", UDim2.new(0.5, -40,0.75,  0), gSize,  Color3.fromRGB(  0,170,255), "NORMAL\nJUMP")
local killBtn, _       = CreateCleanBtn("KillBtn",  UDim2.new(0.5,  60,0.75,  0), gSize,  Color3.fromRGB(255,255,255), "")
local grabBtn, grabStr = CreateCleanBtn("GrabBtn",  UDim2.new(0.5, 160,0.75, 16), smSize, Color3.fromRGB( 50,255, 50), "GRAB\nGUN")
local espBtn,  espStr  = CreateCleanBtn("EspBtn",   UDim2.new(0.5, 220,0.75, 16), smSize, Color3.fromRGB(120,120,120), "ESP\nOFF")

-- Kill button spinning icon
local cursorImg = Instance.new("ImageLabel", killBtn)
cursorImg.Size                   = UDim2.new(0.6, 0, 0.6, 0)
cursorImg.Position               = UDim2.new(0.2, 0, 0.2, 0)
cursorImg.BackgroundTransparency = 1
cursorImg.Image                  = CURSOR_TEXTURE
task.spawn(function()
    while true do
        cursorImg.Rotation += 4
        RunService.RenderStepped:Wait()
    end
end)

-- ==========================================
-- BUTTON EVENTS
-- ==========================================
goldBtn.MouseButton1Click:Connect(function()
    if not goldCD then ExecuteJump("GoldBomb", true) end
end)
normBtn.MouseButton1Click:Connect(function()
    if not normalCD then ExecuteJump("FakeBomb", false) end
end)
killBtn.MouseButton1Click:Connect(AutoKill)
grabBtn.MouseButton1Click:Connect(function()
    task.spawn(GrabDroppedGun)
end)

espBtn.MouseButton1Click:Connect(function()
    espEnabled = not espEnabled
    if espEnabled then
        espBtn.Text       = "ESP\nON"
        espBtn.TextColor3 = Color3.fromRGB( 50,255,100)
        espStr.Color      = Color3.fromRGB( 50,255,100)
        StartRoleESP()
        ShowRuzNotify("✅ ESP Enabled", Color3.fromRGB(50,255,100))
    else
        espBtn.Text       = "ESP\nOFF"
        espBtn.TextColor3 = Color3.fromRGB(120,120,120)
        espStr.Color      = Color3.fromRGB(120,120,120)
        StopRoleESP()
        ShowRuzNotify("⛔ ESP Disabled", Color3.fromRGB(200,80,80))
    end
end)

-- ==========================================
-- UI HEARTBEAT
-- ==========================================
RunService.Heartbeat:Connect(function()
    goldBtn.Text = goldCD   and "WAIT" or "GOLD\nJUMP"
    normBtn.Text = normalCD and "WAIT" or "NORMAL\nJUMP"
    grabBtn.Text = grabCD   and "5s..." or "GRAB\nGUN"

    local gunExists = (gunMarker and gunMarker.Parent) or FindGunDrop() ~= nil
    grabStr.Color = gunExists
        and Color3.fromRGB(50, 255, 50)
        or  Color3.fromRGB(100, 100, 100)
end)
