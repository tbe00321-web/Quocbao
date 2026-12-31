-- RegvingPvP_Delta.lua
if getgenv().Regving_Unload then
    pcall(getgenv().Regving_Unload)
end
if getgenv().Regving_Loaded then
    return
end
getgenv().Regving_Loaded = true

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")
local UserInputService = game:GetService("UserInputService")
local VirtualInputManager = game:GetService("VirtualInputManager")

local Config = {
    Build = "unverified_current_build",
    Enabled = {
        SilentAim = true,
        SkillHitAssist = true,
        Aimbot = false,
        CameraLock = false,
        Tai = false,
        Prediction = true,
        WalkOnWater = true,
        NoAutoFly = true,
        FlyToTarget = false,
        FlyToSelectedPlayer = false,
        ProximityDamage = false,
        MapLocator = true,
        AutoSkills = false,
        AutoHaki = false,
        AutoKen = false,
        AutoV4 = false,
        AutoV3 = false,
        SpeedBoost = false,
        JumpBoost = false,
        AmiBuddy = true, -- 100% ưu tiên Buddy Sword, CHỈ Player địch
        AutoCombo = false,
        AutoM1 = false,
        AutoBounty = false,
        ESP = true,
        FOVCircle = true,
        Tracers = true,
        FPSBooster = false,
    },
    WeaponAim = {
        Melee = true,
        Fruit = true,
        Sword = true,
        Gun = true,
        BuddyPriority100 = true,
    },
    Movement = {
        WalkSpeed = 400,
        JumpPower = 400,
        FlySpeed = 120,
        WaterSize = Vector3.new(24, 1, 24),
    },
    Proximity = {
        ApproachRange = 120,
        HitRange = 28,
        HitInterval = 0.14,
        StickOffset = CFrame.new(0, 0, -4.5),
    },
    RaceSkills = {
        V3Key = Enum.KeyCode.T,
        V4Key = Enum.KeyCode.Y,
        KenKey = Enum.KeyCode.E,
        AngelHPThreshold = 0.50,
        CyborgEngageDistance = 60,
        V3Cooldown = 26,
        V4Cooldown = 12,
        HakiCheckInterval = 2.0,
        KenCheckInterval = 4.0,
    },
    Aim = {
        Priority = "Closest",
        FOV = 220,
        MaxFOV = 360,
        PredictionFactor = 0.14,
        BuddyPredictionFactor = 0.18,
        GunPredictionFactor = 0.16,
        CameraSmoothness = 0.25,
        AimbotSmoothness = 0.45,
        AimbotPart = "Head",
    },
    Tai = {
        StickyTarget = true,
        SnapStrength = 0.35,
        MaxDistance = 550,
        AutoFaceRoot = false,
    },
    Visuals = {
        LogoAssetId = "", -- dán "rbxassetid://..." nếu có logo riêng
        LogoText = "REG",
        FOVColor = Color3.fromRGB(255, 215, 0),
        FOVThickness = 1.6,
        FOVNumSides = 64,
        TracerColor = Color3.fromRGB(255, 80, 80),
        TracerThickness = 1.5,
        TracerOrigin = "Bottom",
        MapRadiusStuds = 6000,
    },
    SilentAim = {
        Mode = "SmartArgs",
        MaxRange = 2500,
        RemoteFilterMode = "All",
        AllowedRemoteNames = {},
        ReplaceVectors = true,
        ReplaceCFrames = true,
        ReplaceTables = true,
        FaceTargetOnSkill = true,
    },
    Buddy = {
        ToolName = "Buddy Sword",
        AutoEquip = true,
        EngageDistance = 55,
        StickOffset = CFrame.new(0, 0, -4.5),
        SkillDelay = 0.20,
        M1Interval = 0.11,
        Skills = { "Z", "X" },
        FaceTarget = true,
        ArcMode = 360, -- 180 | 360
        AllowSkyTargets = true,
        PlayersOnly = true,
    },
    Combat = {
        ComboDelay = 0.35,
        M1Delay = 0.18,
        SkillDelay = 0.35,
        ComboOrder = { "Z", "X", "C", "V" },
    },
}

local State = {
    CurrentTarget = nil,
    LockedTaiTarget = nil,
    SelectedServerPlayer = nil,
    RunningCombo = false,
    RunningBuddy = false,
    RunningSkills = false,
    LastM1 = 0,
    LastBuddyM1 = 0,
    LastProxHit = 0,
    LastHaki = 0,
    LastKen = 0,
    LastV3 = -999,
    LastV4 = -999,
    FPSApplied = false,
    HookInstalled = false,
    WaterPart = nil,
    FOVCircle = nil,
    Drawings = {},
    Tracers = {},
    MapDots = {},
    Connections = {},
    ToggleUpdaters = {},
    Gui = nil,
    ToggleLogoBtn = nil,
    MapFrame = nil,
    SelectedPlayerLabel = nil,
    PlayerPickerList = nil,
}

local localPlayer = Players.LocalPlayer
local camera = Workspace.CurrentCamera

local function resolveGuiParent()
    local candidates = {}
    if type(gethui) == "function" then
        local ok, h = pcall(gethui)
        if ok and typeof(h) == "Instance" then table.insert(candidates, h) end
    end
    local pg = localPlayer and localPlayer:FindFirstChildOfClass("PlayerGui")
    if pg then table.insert(candidates, pg) end
    local okCore, coreGui = pcall(function() return game:GetService("CoreGui") end)
    if okCore and coreGui then table.insert(candidates, coreGui) end
    for _, container in ipairs(candidates) do
        local probe = Instance.new("ScreenGui")
        probe.Name = "Regving_Probe"
        probe.Enabled = true; probe.DisplayOrder = 999999; probe.ResetOnSpawn = false
        local ok = pcall(function() probe.Parent = container end)
        if ok and probe.Parent == container then
            probe:Destroy()
            return container
        end
        pcall(function() probe:Destroy() end)
    end
    return localPlayer:WaitForChild("PlayerGui")
end

local function getFaction(player)
    local team = player and player.Team
    if team then
        local name = string.lower(team.Name)
        if string.find(name, "marine", 1, true) or string.find(name, "navy", 1, true) or string.find(name, "hai quan", 1, true) then
            return "Marines"
        end
        if string.find(name, "pirate", 1, true) then return "Pirates" end
        return team.Name
    end
    local attr = player and player:GetAttribute("Team")
    return attr and tostring(attr) or nil
end

local function isAllyOrSameMarine(player)
    if not player or player == localPlayer then return true end
    if localPlayer.Team and player.Team and localPlayer.Team == player.Team then return true end
    local myFaction = getFaction(localPlayer)
    local theirFaction = getFaction(player)
    if myFaction and theirFaction and myFaction == theirFaction then return true end
    return false
end

local function isValidCharacter(character)
    if not character then return false end
    local humanoid = character:FindFirstChildOfClass("Humanoid")
    local root = character:FindFirstChild("HumanoidRootPart")
    if not humanoid or not root or not root.Parent then return false end
    return humanoid.Health > 0
end

local function classifyEquippedTool()
    local char = localPlayer.Character
    local tool = char and char:FindFirstChildOfClass("Tool")
    if not tool then return "None", nil end

    local n = string.lower(tool.Name)
    if string.find(n, "buddy", 1, true) then return "Buddy", tool end
    local tip = string.lower(tostring(tool.ToolTip or ""))
    if string.find(tip, "gun", 1, true) or string.find(n, "gun", 1, true) or string.find(n, "pistol", 1, true) or string.find(n, "rifle", 1, true) or string.find(n, "bow", 1, true) or string.find(n, "kabucha", 1, true) or string.find(n, "musket", 1, true) or string.find(n, "slingshot", 1, true) or string.find(n, "guitar", 1, true) then
        return "Gun", tool
    end
    if string.find(tip, "sword", 1, true) or string.find(n, "sword", 1, true) or string.find(n, "katana", 1, true) or string.find(n, "blade", 1, true) or string.find(n, "cutlass", 1, true) or string.find(n, "anchor", 1, true) or string.find(n, "ttk", 1, true) or string.find(n, "cdk", 1, true) then
        return "Sword", tool
    end
    if string.find(tip, "fruit", 1, true) or string.find(tip, "blox fruit", 1, true) or string.find(n, "fruit", 1, true) or string.find(n, "nomi", 1, true) then
        return "Fruit", tool
    end
    if string.find(tip, "melee", 1, true) or string.find(tip, "fighting", 1, true) or string.find(n, "combat", 1, true) or string.find(n, "style", 1, true) or string.find(n, "karate", 1, true) or string.find(n, "dragon", 1, true) or string.find(n, "sanguine", 1, true) or string.find(n, "godhuman", 1, true) or string.find(n, "electric", 1, true) then
        return "Melee", tool
    end
    return "Melee", tool
end

local function isWeaponAimEnabledForCurrentTool()
    local kind = classifyEquippedTool()
    if kind == "Buddy" then return Config.Enabled.AmiBuddy or Config.WeaponAim.Sword
    elseif kind == "Melee" then return Config.WeaponAim.Melee
    elseif kind == "Fruit" then return Config.WeaponAim.Fruit
    elseif kind == "Sword" then return Config.WeaponAim.Sword
    elseif kind == "Gun" then return Config.WeaponAim.Gun end
    return true
end

local function isWithinArc(player, arcDeg)
    if arcDeg >= 360 or not camera then return true end
    local char = player and player.Character
    local root = char and char:FindFirstChild("HumanoidRootPart")
    if not root then return false end
    local camLook = Vector3.new(camera.CFrame.LookVector.X, 0, camera.CFrame.LookVector.Z)
    local toTarget = Vector3.new(root.Position.X - camera.CFrame.Position.X, 0, root.Position.Z - camera.CFrame.Position.Z)
    if camLook.Magnitude < 1e-4 or toTarget.Magnitude < 1e-4 then return true end
    local dot = math.clamp(camLook.Unit:Dot(toTarget.Unit), -1, 1)
    return math.deg(math.acos(dot)) <= (arcDeg * 0.5)
end

local function getRaceName()
    local race = localPlayer:GetAttribute("Race")
    if race then return string.lower(tostring(race)) end
    local data = localPlayer:FindFirstChild("Data")
    local raceVal = data and data:FindFirstChild("Race")
    return raceVal and string.lower(tostring(raceVal.Value)) or "unknown"
end

local function isV4Ready()
    local char = localPlayer.Character
    if char and (char:GetAttribute("Awakening") == true or char:GetAttribute("V4Ready") == true) then return true end
    local energy = localPlayer:GetAttribute("RaceEnergy") or localPlayer:GetAttribute("V4Meter")
    if type(energy) == "number" and energy >= 100 then return true end
    return (os.clock() - State.LastV4) >= Config.RaceSkills.V4Cooldown
end

local function tapKey(keyCode)
    if not keyCode or not VirtualInputManager then return end
    pcall(function()
        VirtualInputManager:SendKeyEvent(true, keyCode, false, game)
        task.wait(0.03)
        VirtualInputManager:SendKeyEvent(false, keyCode, false, game)
    end)
end

local function getBestPlayerTarget(arcOverride, allowSky)
    if not camera then return nil end
    local bestPlayer, bestScore = nil, math.huge
    local center = Vector2.new(camera.ViewportSize.X * 0.5, camera.ViewportSize.Y * 0.5)
    local myRoot = localPlayer.Character and localPlayer.Character:FindFirstChild("HumanoidRootPart")
    local fovClamp = math.clamp(Config.Aim.FOV, 20, Config.Aim.MaxFOV)

    for _, player in ipairs(Players:GetPlayers()) do
        if isAllyOrSameMarine(player) then continue end
        if isValidCharacter(player.Character) then
            local char = player.Character
            local root = char.HumanoidRootPart
            local humanoid = char:FindFirstChildOfClass("Humanoid")
            if myRoot and (root.Position - myRoot.Position).Magnitude > Config.SilentAim.MaxRange then continue end
            if arcOverride and not isWithinArc(player, arcOverride) then continue end

            -- Khong gioi han muc tieu boi vong FOV; van giu gioi han khoang cach MaxRange.
            local screenPos, onScreen = camera:WorldToViewportPoint(root.Position)
            local dist2D = (onScreen and screenPos.Z > 0)
                and (Vector2.new(screenPos.X, screenPos.Y) - center).Magnitude
                or fovClamp

            do
                local score = (Config.Aim.Priority == "LowestHP") and humanoid.Health or dist2D
                if score < bestScore then bestScore = score; bestPlayer = player end
            end
        end
    end
    return bestPlayer
end

local function getNearestEnemyRoot(includeEnemiesFolder)
    local myRoot = localPlayer.Character and localPlayer.Character:FindFirstChild("HumanoidRootPart")
    if not myRoot then return nil, math.huge end
    local bestRoot, bestDist = nil, math.huge
    for _, player in ipairs(Players:GetPlayers()) do
        if not isAllyOrSameMarine(player) and isValidCharacter(player.Character) then
            local root = player.Character.HumanoidRootPart
            local d = (root.Position - myRoot.Position).Magnitude
            if d < bestDist then bestDist = d; bestRoot = root end
        end
    end
    if includeEnemiesFolder then
        local enemiesFolder = Workspace:FindFirstChild("Enemies")
        if enemiesFolder then
            for _, mob in ipairs(enemiesFolder:GetChildren()) do
                if isValidCharacter(mob) then
                    local root = mob.HumanoidRootPart
                    local d = (root.Position - myRoot.Position).Magnitude
                    if d < bestDist then bestDist = d; bestRoot = root end
                end
            end
        end
    end
    return bestRoot, bestDist
end

local function predictPosition(targetPlayer, toolKind)
    local char = targetPlayer and targetPlayer.Character
    if not isValidCharacter(char) then return nil end
    local part = char:FindFirstChild(Config.Aim.AimbotPart) or char:FindFirstChild("HumanoidRootPart")
    if not part then return nil end
    local pos = part.Position
    if not Config.Enabled.Prediction then return pos end
    local vel = part.AssemblyLinearVelocity
    if vel.Magnitude > 650 then return pos end
    local factor = Config.Aim.PredictionFactor
    if toolKind == "Buddy" then factor = Config.Aim.BuddyPredictionFactor
    elseif toolKind == "Gun" then factor = Config.Aim.GunPredictionFactor end
    return pos + (vel * factor)
end

local function isRemoteAllowed(remoteObj)
    if Config.SilentAim.RemoteFilterMode == "All" then return true end
    return Config.SilentAim.AllowedRemoteNames[tostring(remoteObj)] == true
end

local function rewriteValue(val, predicted, origin, depth)
    if depth > 3 then return val end
    local t = typeof(val)
    if t == "Vector3" and Config.SilentAim.ReplaceVectors then
        if Config.SilentAim.Mode == "OriginToTarget" and val.Magnitude <= 1.5 then return (predicted - origin).Unit end
        return predicted
    elseif t == "CFrame" and Config.SilentAim.ReplaceCFrames then
        return CFrame.lookAt(val.Position, predicted)
    elseif t == "table" and Config.SilentAim.ReplaceTables then
        local out = table.clone(val)
        for k, v in pairs(out) do out[k] = rewriteValue(v, predicted, origin, depth + 1) end
        return out
    end
    return val
end

local function rewriteSilentArgs(args, predicted)
    local origin = (camera and camera.CFrame.Position) or predicted
    local myRoot = localPlayer.Character and localPlayer.Character:FindFirstChild("HumanoidRootPart")
    if myRoot then origin = myRoot.Position end
    for i, v in ipairs(args) do args[i] = rewriteValue(v, predicted, origin, 1) end
    return args
end

local function applySkillHitAssist(targetPlayer, predicted)
    if not Config.Enabled.SkillHitAssist or not Config.SilentAim.FaceTargetOnSkill then return end
    if not targetPlayer or isAllyOrSameMarine(targetPlayer) or not isValidCharacter(targetPlayer.Character) then return end
    local myRoot = localPlayer.Character and localPlayer.Character:FindFirstChild("HumanoidRootPart")
    if not myRoot or not predicted then return end
    local flat = Vector3.new(predicted.X, myRoot.Position.Y, predicted.Z)
    if (flat - myRoot.Position).Magnitude > 1e-3 then myRoot.CFrame = CFrame.lookAt(myRoot.Position, flat) end
end

local function installSilentAimHook()
    if State.HookInstalled or type(hookmetamethod) ~= "function" or type(getnamecallmethod) ~= "function" then return false end
    local oldNamecall
    oldNamecall = hookmetamethod(game, "__namecall", function(self, ...)
        local method = getnamecallmethod()
        if (Config.Enabled.SilentAim or Config.Enabled.SkillHitAssist) and (method == "FireServer" or method == "InvokeServer") then
            if isRemoteAllowed(self) and isWeaponAimEnabledForCurrentTool() then
                local toolKind = classifyEquippedTool()
                local arc = (toolKind == "Buddy" and Config.Enabled.AmiBuddy) and Config.Buddy.ArcMode or 360
                local allowSky = (toolKind == "Buddy") and Config.Buddy.AllowSkyTargets or true
                local target = State.SelectedServerPlayer or State.LockedTaiTarget or getBestPlayerTarget(arc, allowSky)
                if target and target.Parent == Players and not isAllyOrSameMarine(target) then
                    State.CurrentTarget = target
                    local predicted = predictPosition(target, toolKind)
                    if predicted then
                        applySkillHitAssist(target, predicted)
                        if Config.Enabled.SilentAim then
                            local args = rewriteSilentArgs({ ... }, predicted)
                            return oldNamecall(self, table.unpack(args))
                        end
                    end
                end
            end
        end
        return oldNamecall(self, ...)
    end)
    State.HookInstalled = true
    return true
end

local function stepProximityDamage()
    if not Config.Enabled.ProximityDamage then return end
    local myChar = localPlayer.Character
    local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
    if not myRoot then return end
    local root, dist = getNearestEnemyRoot(true)
    if not root or dist > Config.Proximity.ApproachRange then return end
    if not Config.Enabled.NoAutoFly and dist > Config.Proximity.HitRange then
        pcall(function() myChar:PivotTo(CFrame.lookAt((root.CFrame * Config.Proximity.StickOffset).Position, root.Position)) end)
    end
    local now = os.clock()
    if dist <= Config.Proximity.HitRange and (now - State.LastProxHit) >= Config.Proximity.HitInterval then
        State.LastProxHit = now
        local tool = myChar:FindFirstChildOfClass("Tool")
        if tool then pcall(function() tool:Activate() end) end
    end
end

local function updateAimbot()
    if not Config.Enabled.Aimbot or not camera then return end
    if not isWeaponAimEnabledForCurrentTool() then return end
    local toolKind = classifyEquippedTool()
    local target = State.SelectedServerPlayer or State.LockedTaiTarget or getBestPlayerTarget(360, true)
    if not target or isAllyOrSameMarine(target) or not isValidCharacter(target.Character) then return end
    State.CurrentTarget = target
    local predicted = predictPosition(target, toolKind)
    if not predicted then return end
    camera.CFrame = camera.CFrame:Lerp(CFrame.lookAt(camera.CFrame.Position, predicted), math.clamp(Config.Aim.AimbotSmoothness, 0.05, 1))
end

local function updateWalkOnWater()
    local myChar = localPlayer.Character
    local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
    if not Config.Enabled.WalkOnWater or not myRoot then
        if State.WaterPart then State.WaterPart.Transparency = 1; State.WaterPart.CanCollide = false end
        return
    end
    if not State.WaterPart or not State.WaterPart.Parent then
        local p = Instance.new("Part")
        p.Name = "Regving_WaterWalk"; p.Anchored = true; p.CanCollide = true; p.Transparency = 1
        p.Size = Config.Movement.WaterSize; p.Parent = Workspace
        State.WaterPart = p
    end
    State.WaterPart.CanCollide = true
    State.WaterPart.Position = Vector3.new(myRoot.Position.X, -0.5, myRoot.Position.Z)
end

local function applySpeedAndJump()
    local char = localPlayer.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not hum then return end
    if Config.Enabled.SpeedBoost then hum.WalkSpeed = math.clamp(Config.Movement.WalkSpeed, 16, 400) end
    if Config.Enabled.JumpBoost then hum.UseJumpPower = true; hum.JumpPower = math.clamp(Config.Movement.JumpPower, 50, 400) end
end

local function teleportToTarget(targetPlayer, offset)
    if isAllyOrSameMarine(targetPlayer) then return false end
    local myChar = localPlayer.Character
    local targetChar = targetPlayer and targetPlayer.Character
    if not isValidCharacter(myChar) or not isValidCharacter(targetChar) then return false end
    myChar:PivotTo(targetChar:GetPivot() * (offset or CFrame.new(0, 0, -4)))
    return true
end

local function stepFlyToSelectedOrTarget()
    if Config.Enabled.NoAutoFly then return end
    local target = nil
    if Config.Enabled.FlyToSelectedPlayer and State.SelectedServerPlayer and not isAllyOrSameMarine(State.SelectedServerPlayer) then
        target = State.SelectedServerPlayer
    elseif Config.Enabled.FlyToTarget then
        target = State.LockedTaiTarget or State.CurrentTarget or getBestPlayerTarget(360, true)
    end
    if not target or not isValidCharacter(target.Character) then return end
    local myChar = localPlayer.Character
    local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
    local targetRoot = target.Character.HumanoidRootPart
    if not myRoot or not targetRoot then return end
    local goal = targetRoot.Position + Vector3.new(0, 2, -4)
    local delta = goal - myRoot.Position
    if delta.Magnitude > 5 then
        local step = math.min(delta.Magnitude, Config.Movement.FlySpeed * RunService.RenderStepped:Wait())
        myChar:PivotTo(CFrame.lookAt(myRoot.Position + delta.Unit * step, targetRoot.Position))
    end
end

local function updateTai()
    if not Config.Enabled.Tai or not camera then State.LockedTaiTarget = nil; return end
    local myRoot = localPlayer.Character and localPlayer.Character:FindFirstChild("HumanoidRootPart")
    local locked = State.LockedTaiTarget
    local validLocked = locked and locked.Parent == Players and not isAllyOrSameMarine(locked) and isValidCharacter(locked.Character)
    if validLocked and myRoot and (locked.Character.HumanoidRootPart.Position - myRoot.Position).Magnitude > Config.Tai.MaxDistance then
        validLocked = false
    end
    if not Config.Tai.StickyTarget or not validLocked then
        locked = State.SelectedServerPlayer or getBestPlayerTarget(360, true)
        State.LockedTaiTarget = locked
    end
    if not locked or isAllyOrSameMarine(locked) or not isValidCharacter(locked.Character) then State.LockedTaiTarget = nil; return end
    State.CurrentTarget = locked
    local predicted = predictPosition(locked, classifyEquippedTool())
    if predicted then camera.CFrame = camera.CFrame:Lerp(CFrame.lookAt(camera.CFrame.Position, predicted), math.clamp(Config.Tai.SnapStrength, 0.05, 1)) end
end

local function updateCameraLock()
    if not Config.Enabled.CameraLock or not camera then
        if not Config.Enabled.Tai and not Config.Enabled.Aimbot then State.CurrentTarget = nil end
        return
    end
    local target = State.SelectedServerPlayer or State.LockedTaiTarget or getBestPlayerTarget(360, true)
    State.CurrentTarget = target
    if not target or isAllyOrSameMarine(target) then return end
    local predicted = predictPosition(target, classifyEquippedTool())
    if not predicted then return end
    camera.CFrame = camera.CFrame:Lerp(CFrame.lookAt(camera.CFrame.Position, predicted), math.clamp(Config.Aim.CameraSmoothness, 0.05, 1))
end

local function stepAutoHakiAndKen()
    local now = os.clock()
    local char = localPlayer.Character
    if not char then return end
    if Config.Enabled.AutoHaki and (now - State.LastHaki) >= Config.RaceSkills.HakiCheckInterval then
        State.LastHaki = now
        if not char:FindFirstChild("HasBuso") then
            local remotes = game:GetService("ReplicatedStorage"):FindFirstChild("Remotes")
            local commF = remotes and remotes:FindFirstChild("CommF_")
            if commF and commF:IsA("RemoteFunction") then pcall(function() commF:InvokeServer("Buso") end) end
        end
    end
    if Config.Enabled.AutoKen and (now - State.LastKen) >= Config.RaceSkills.KenCheckInterval then
        State.LastKen = now
        if localPlayer:GetAttribute("KenActive") ~= true then tapKey(Config.RaceSkills.KenKey) end
    end
end

local function stepRaceV3V4()
    local char = localPlayer.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    local myRoot = char and char:FindFirstChild("HumanoidRootPart")
    if not char or not hum or hum.Health <= 0 then return end
    local now = os.clock()
    if Config.Enabled.AutoV4 and isV4Ready() and (now - State.LastV4) >= Config.RaceSkills.V4Cooldown then
        State.LastV4 = now; tapKey(Config.RaceSkills.V4Key)
    end
    if not Config.Enabled.AutoV3 or (now - State.LastV3) < Config.RaceSkills.V3Cooldown then return end
    local race = getRaceName()
    local shouldTrigger = false
    if string.find(race, "cyborg", 1, true) or string.find(race, "robot", 1, true) or string.find(race, "nguoi may", 1, true) then
        local target = State.LockedTaiTarget or State.CurrentTarget or getBestPlayerTarget(360, true)
        local tRoot = target and target.Character and target.Character:FindFirstChild("HumanoidRootPart")
        if myRoot and tRoot and (tRoot.Position - myRoot.Position).Magnitude <= Config.RaceSkills.CyborgEngageDistance then shouldTrigger = true end
    elseif string.find(race, "angel", 1, true) or string.find(race, "sky", 1, true) or string.find(race, "thien than", 1, true) then
        if (hum.Health / math.max(hum.MaxHealth, 1)) <= Config.RaceSkills.AngelHPThreshold then shouldTrigger = true end
    else
        shouldTrigger = true
    end
    if shouldTrigger then State.LastV3 = now; tapKey(Config.RaceSkills.V3Key) end
end

local KeyMap = { Z = Enum.KeyCode.Z, X = Enum.KeyCode.X, C = Enum.KeyCode.C, V = Enum.KeyCode.V }

local function equipToolByName(toolName)
    local char = localPlayer.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    local backpack = localPlayer:FindFirstChildOfClass("Backpack")
    if not char or not hum then return nil end
    local equipped = char:FindFirstChildOfClass("Tool")
    if equipped and equipped.Name == toolName then return equipped end
    if backpack then
        local tool = backpack:FindFirstChild(toolName)
        if tool and tool:IsA("Tool") then hum:EquipTool(tool); return tool end
    end
    return equipped
end

local function stepAmiBuddy()
    if not Config.Enabled.AmiBuddy then return end
    local arc = Config.Buddy.ArcMode == 180 and 180 or 360
    local target = State.SelectedServerPlayer or State.LockedTaiTarget or getBestPlayerTarget(arc, Config.Buddy.AllowSkyTargets)
    if not target or target.Parent ~= Players or isAllyOrSameMarine(target) or not isValidCharacter(target.Character) then return end
    if not isWithinArc(target, arc) and target ~= State.SelectedServerPlayer then return end
    State.CurrentTarget = target

    local myRoot = localPlayer.Character and localPlayer.Character:FindFirstChild("HumanoidRootPart")
    local targetRoot = target.Character.HumanoidRootPart
    if not myRoot or not targetRoot then return end

    local predicted = predictPosition(target, "Buddy") or targetRoot.Position
    if Config.Buddy.FaceTarget then
        local flat = Vector3.new(predicted.X, myRoot.Position.Y, predicted.Z)
        if (flat - myRoot.Position).Magnitude > 1e-3 then myRoot.CFrame = CFrame.lookAt(myRoot.Position, flat) end
    end
    if not Config.Enabled.NoAutoFly and (targetRoot.Position - myRoot.Position).Magnitude > Config.Buddy.EngageDistance then
        teleportToTarget(target, Config.Buddy.StickOffset)
    end

    local tool = Config.Buddy.AutoEquip and equipToolByName(Config.Buddy.ToolName) or localPlayer.Character:FindFirstChildOfClass("Tool")
    local now = os.clock()
    if tool and (now - State.LastBuddyM1) >= Config.Buddy.M1Interval then
        State.LastBuddyM1 = now
        pcall(function() tool:Activate() end)
    end

    -- Khong tu dong bam skill Z/X; nguoi choi tu bam bang tay.
end

local function runCombo()
    if State.RunningCombo then return end
    State.RunningCombo = true
    task.spawn(function()
        for _, keyName in ipairs(Config.Combat.ComboOrder) do
            if not Config.Enabled.AutoCombo then break end
            tapKey(KeyMap[keyName]); task.wait(Config.Combat.ComboDelay)
        end
        State.RunningCombo = false
    end)
end

local function tickM1()
    if not Config.Enabled.AutoM1 then return end
    local now = os.clock()
    if now - State.LastM1 < Config.Combat.M1Delay then return end
    local tool = localPlayer.Character and localPlayer.Character:FindFirstChildOfClass("Tool")
    if tool then tool:Activate(); State.LastM1 = now end
end

local function stepAutoBounty()
    if not Config.Enabled.AutoBounty then return end
    local target = State.SelectedServerPlayer or State.LockedTaiTarget or getBestPlayerTarget(360, true)
    if target and not isAllyOrSameMarine(target) then
        if not Config.Enabled.NoAutoFly then teleportToTarget(target) end
        tickM1(); runCombo()
    end
end

local function getPlayerInfo(player)
    local char = player.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    local tool = char and char:FindFirstChildOfClass("Tool")
    local raceAttr = player:GetAttribute("Race") or "unknown"
    return {
        Name = player.Name, Health = hum and math.floor(hum.Health) or 0,
        MaxHealth = hum and math.floor(hum.MaxHealth) or 0, Race = tostring(raceAttr),
        Equipped = tool and tool.Name or "None",
    }
end

local function getOrCreateLabel(player)
    if State.Drawings[player] then return State.Drawings[player] end
    if type(Drawing) ~= "table" or type(Drawing.new) ~= "function" then return nil end
    local ok, label = pcall(function()
        local t = Drawing.new("Text")
        t.Size = 14; t.Center = true; t.Outline = true; t.Color = Color3.fromRGB(255, 255, 255); t.Visible = false
        return t
    end)
    return ok and label or nil
end

local function getOrCreateTracer(player)
    if State.Tracers[player] then return State.Tracers[player] end
    if type(Drawing) ~= "table" or type(Drawing.new) ~= "function" then return nil end
    local ok, line = pcall(function()
        local l = Drawing.new("Line")
        l.Thickness = Config.Visuals.TracerThickness; l.Color = Config.Visuals.TracerColor; l.Visible = false
        return l
    end)
    return ok and line or nil
end

local function updateFOVCircle()
    Config.Aim.FOV = math.clamp(Config.Aim.FOV, 20, Config.Aim.MaxFOV)
    if type(Drawing) ~= "table" or type(Drawing.new) ~= "function" or not camera then return end
    if not State.FOVCircle then
        local ok, circle = pcall(function()
            local c = Drawing.new("Circle")
            c.Filled = false; c.Visible = false
            return c
        end)
        if ok then State.FOVCircle = circle end
    end
    if not State.FOVCircle then return end
    State.FOVCircle.Visible = Config.Enabled.FOVCircle == true
    if State.FOVCircle.Visible then
        State.FOVCircle.Position = Vector2.new(camera.ViewportSize.X * 0.5, camera.ViewportSize.Y * 0.5)
        State.FOVCircle.Radius = Config.Aim.FOV; State.FOVCircle.Color = Config.Visuals.FOVColor
        State.FOVCircle.Thickness = Config.Visuals.FOVThickness; State.FOVCircle.NumSides = Config.Visuals.FOVNumSides
    end
end

local function updateTracers()
    if type(Drawing) ~= "table" or not camera then return end
    for player, line in pairs(State.Tracers) do
        if player.Parent ~= Players or isAllyOrSameMarine(player) then
            pcall(function() line:Remove() end); State.Tracers[player] = nil
        end
    end
    if not Config.Enabled.Tracers then for _, line in pairs(State.Tracers) do line.Visible = false end; return end
    local vp = camera.ViewportSize
    local origin = (Config.Visuals.TracerOrigin == "Center") and Vector2.new(vp.X * 0.5, vp.Y * 0.5) or Vector2.new(vp.X * 0.5, vp.Y)
    local activeTarget = State.SelectedServerPlayer or State.LockedTaiTarget or State.CurrentTarget
    for _, player in ipairs(Players:GetPlayers()) do
        if not isAllyOrSameMarine(player) and isValidCharacter(player.Character) then
            local line = State.Tracers[player] or getOrCreateTracer(player); State.Tracers[player] = line
            local root = player.Character.HumanoidRootPart
            if line then
                local pos, onScreen = camera:WorldToViewportPoint(root.Position)
                if onScreen and pos.Z > 0 then
                    line.From = origin; line.To = Vector2.new(pos.X, pos.Y)
                    line.Color = (player == activeTarget) and Color3.fromRGB(255, 220, 60) or Config.Visuals.TracerColor
                    line.Visible = true
                else line.Visible = false end
            end
        elseif State.Tracers[player] then State.Tracers[player].Visible = false end
    end
end

local function updateESP()
    if type(Drawing) ~= "table" or not camera then return end
    for player, label in pairs(State.Drawings) do
        if player.Parent ~= Players or isAllyOrSameMarine(player) then
            pcall(function() label:Remove() end); State.Drawings[player] = nil
        end
    end
    if not Config.Enabled.ESP then for _, label in pairs(State.Drawings) do label.Visible = false end; return end
    local myRoot = localPlayer.Character and localPlayer.Character:FindFirstChild("HumanoidRootPart")
    for _, player in ipairs(Players:GetPlayers()) do
        if not isAllyOrSameMarine(player) then
            local label = State.Drawings[player] or getOrCreateLabel(player); State.Drawings[player] = label
            local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
            if label and root and myRoot then
                local pos, onScreen = camera:WorldToViewportPoint(root.Position)
                if onScreen and pos.Z > 0 then
                    local info = getPlayerInfo(player)
                    local dist = math.floor((root.Position - myRoot.Position).Magnitude)
                    label.Position = Vector2.new(pos.X, pos.Y - 24)
                    label.Text = string.format("%s [%d/%d] %dm | %s", info.Name, info.Health, info.MaxHealth, dist, info.Equipped)
                    label.Visible = true
                else label.Visible = false end
            elseif label then label.Visible = false end
        end
    end
end

local function updateMapLocator()
    local mapFrame = State.MapFrame
    if not mapFrame then return end
    mapFrame.Visible = Config.Enabled.MapLocator == true
    if not Config.Enabled.MapLocator then return end
    local myRoot = localPlayer.Character and localPlayer.Character:FindFirstChild("HumanoidRootPart")
    for player, dot in pairs(State.MapDots) do
        if player.Parent ~= Players or isAllyOrSameMarine(player) then
            pcall(function() dot:Destroy() end); State.MapDots[player] = nil
        end
    end
    if not myRoot then return end
    local radiusStuds = Config.Visuals.MapRadiusStuds
    local halfPx = (mapFrame.AbsoluteSize.X * 0.5) - 6
    if halfPx <= 4 then halfPx = 54 end
    for _, player in ipairs(Players:GetPlayers()) do
        if not isAllyOrSameMarine(player) and isValidCharacter(player.Character) then
            local dot = State.MapDots[player]
            if not dot then
                dot = Instance.new("Frame")
                dot.Size = UDim2.fromOffset(7, 7); dot.AnchorPoint = Vector2.new(0.5, 0.5); dot.BorderSizePixel = 0
                dot.Parent = mapFrame; Instance.new("UICorner", dot).CornerRadius = UDim.new(1, 0)
                State.MapDots[player] = dot
            end
            local delta = player.Character.HumanoidRootPart.Position - myRoot.Position
            dot.Position = UDim2.new(0.5, math.clamp(delta.X / radiusStuds, -1, 1) * halfPx, 0.5, math.clamp(delta.Z / radiusStuds, -1, 1) * halfPx)
            dot.BackgroundColor3 = (player == State.SelectedServerPlayer) and Color3.fromRGB(255, 220, 60) or Color3.fromRGB(255, 70, 70)
            dot.Visible = true
        elseif State.MapDots[player] then State.MapDots[player].Visible = false end
    end
end

local function applyFPSBooster()
    if not Config.Enabled.FPSBooster or State.FPSApplied then return end
    pcall(function()
        Lighting.GlobalShadows = false
        for _, obj in ipairs(Lighting:GetChildren()) do
            if obj:IsA("PostEffect") then obj.Enabled = false end
        end
    end)
    State.FPSApplied = true
end

local function rebuildPlayerPicker()
    local picker = State.PlayerPickerList
    if not picker then return end
    for _, child in ipairs(picker:GetChildren()) do
        if child:IsA("TextButton") then child:Destroy() end
    end
    for _, player in ipairs(Players:GetPlayers()) do
        if not isAllyOrSameMarine(player) then
            local btn = Instance.new("TextButton", picker)
            btn.Size = UDim2.new(1, -4, 0, 24)
            btn.BackgroundColor3 = (player == State.SelectedServerPlayer) and Color3.fromRGB(220, 175, 15) or Color3.fromRGB(38, 38, 46)
            btn.TextColor3 = (player == State.SelectedServerPlayer) and Color3.fromRGB(18, 18, 20) or Color3.fromRGB(235, 235, 240)
            btn.Font = Enum.Font.GothamBold; btn.TextSize = 11; btn.Text = player.Name; btn.BorderSizePixel = 0
            Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 4)
            btn.MouseButton1Click:Connect(function()
                State.SelectedServerPlayer = (State.SelectedServerPlayer == player) and nil or player
                if State.SelectedPlayerLabel then
                    State.SelectedPlayerLabel.Text = "Muc tieu: " .. (State.SelectedServerPlayer and State.SelectedServerPlayer.Name or "None")
                end
                rebuildPlayerPicker()
            end)
        end
    end
end

local function buildToggleLogo(gui, main)
    local oldLogo = gui:FindFirstChild("Regving_Toggle_Logo")
    if oldLogo then oldLogo:Destroy() end

    local hasAsset = type(Config.Visuals.LogoAssetId) == "string" and Config.Visuals.LogoAssetId ~= ""
    local logoBtn = Instance.new("ImageButton")
    logoBtn.Name = "Regving_Toggle_Logo"
    logoBtn.Size = UDim2.fromOffset(52, 52)
    logoBtn.Position = UDim2.fromOffset(24, 14)
    logoBtn.BackgroundColor3 = Color3.fromRGB(235, 185, 20)
    logoBtn.BorderSizePixel = 0
    logoBtn.Active = true
    logoBtn.ZIndex = 20
    logoBtn.Image = hasAsset and Config.Visuals.LogoAssetId or ""
    logoBtn.ScaleType = Enum.ScaleType.Crop
    logoBtn.Parent = gui
    Instance.new("UICorner", logoBtn).CornerRadius = UDim.new(1, 0)

    local logoStroke = Instance.new("UIStroke", logoBtn)
    logoStroke.Color = Color3.fromRGB(255, 240, 160)
    logoStroke.Thickness = 1.6

    local fallbackLbl = Instance.new("TextLabel", logoBtn)
    fallbackLbl.Size = UDim2.fromScale(1, 1)
    fallbackLbl.BackgroundTransparency = 1
    fallbackLbl.Text = Config.Visuals.LogoText
    fallbackLbl.TextColor3 = Color3.fromRGB(18, 18, 22)
    fallbackLbl.Font = Enum.Font.GothamBlack
    fallbackLbl.TextSize = 13
    fallbackLbl.Visible = not hasAsset

    local dragging, dragInput, dragStart, startPos, moved = false, nil, nil, nil, false
    logoBtn.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true; moved = false; dragStart = input.Position; startPos = logoBtn.Position
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    dragging = false
                    if not moved then main.Visible = not main.Visible end
                end
            end)
        end
    end)
    logoBtn.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then dragInput = input end
    end)
    table.insert(State.Connections, UserInputService.InputChanged:Connect(function(input)
        if dragging and input == dragInput then
            local delta = input.Position - dragStart
            if delta.Magnitude > 6 then moved = true end
            logoBtn.Position = UDim2.fromOffset(startPos.X.Offset + delta.X, startPos.Y.Offset + delta.Y)
        end
    end))

    State.ToggleLogoBtn = logoBtn
end

local function buildBananaMenu()
    local parentGui = resolveGuiParent()
    local old = parentGui:FindFirstChild("Regving_Banana_GUI")
    if old then old:Destroy() end

    local gui = Instance.new("ScreenGui")
    gui.Name = "Regving_Banana_GUI"; gui.Enabled = true; gui.DisplayOrder = 999999; gui.ResetOnSpawn = false
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling; gui.Parent = parentGui
    State.Gui = gui

    local mapFrame = Instance.new("Frame", gui)
    mapFrame.Name = "MapLocator"; mapFrame.Size = UDim2.fromOffset(124, 124); mapFrame.Position = UDim2.new(1, -142, 0, 20)
    mapFrame.BackgroundColor3 = Color3.fromRGB(16, 18, 24); mapFrame.BackgroundTransparency = 0.15; mapFrame.BorderSizePixel = 0
    Instance.new("UICorner", mapFrame).CornerRadius = UDim.new(1, 0)
    local mapStroke = Instance.new("UIStroke", mapFrame); mapStroke.Color = Color3.fromRGB(255, 215, 0); mapStroke.Thickness = 1.4
    local selfDot = Instance.new("Frame", mapFrame)
    selfDot.Size = UDim2.fromOffset(8, 8); selfDot.Position = UDim2.fromScale(0.5, 0.5); selfDot.AnchorPoint = Vector2.new(0.5, 0.5)
    selfDot.BackgroundColor3 = Color3.fromRGB(0, 220, 255); selfDot.BorderSizePixel = 0; Instance.new("UICorner", selfDot).CornerRadius = UDim.new(1, 0)
    State.MapFrame = mapFrame

    local main = Instance.new("Frame", gui)
    main.Size = UDim2.fromOffset(368, 440); main.Position = UDim2.fromOffset(24, 74)
    main.BackgroundColor3 = Color3.fromRGB(18, 18, 22); main.BorderSizePixel = 0; main.Active = true
    Instance.new("UICorner", main).CornerRadius = UDim.new(0, 8)
    local stroke = Instance.new("UIStroke", main); stroke.Color = Color3.fromRGB(255, 215, 0); stroke.Thickness = 1.2

    buildToggleLogo(gui, main)

    local header = Instance.new("Frame", main)
    header.Size = UDim2.new(1, 0, 0, 42); header.BackgroundColor3 = Color3.fromRGB(28, 26, 16); header.BorderSizePixel = 0
    Instance.new("UICorner", header).CornerRadius = UDim.new(0, 8)

    local badge = Instance.new("Frame", header)
    badge.Size = UDim2.fromOffset(32, 32); badge.Position = UDim2.fromOffset(8, 5); badge.BackgroundColor3 = Color3.fromRGB(235, 185, 20); badge.BorderSizePixel = 0
    Instance.new("UICorner", badge).CornerRadius = UDim.new(0, 7)
    local badgeLbl = Instance.new("TextLabel", badge)
    badgeLbl.Size = UDim2.fromScale(1, 1); badgeLbl.BackgroundTransparency = 1; badgeLbl.Text = Config.Visuals.LogoText
    badgeLbl.TextColor3 = Color3.fromRGB(18, 18, 22); badgeLbl.Font = Enum.Font.GothamBlack; badgeLbl.TextSize = 11

    local title = Instance.new("TextLabel", header)
    title.Size = UDim2.new(1, -130, 1, 0); title.Position = UDim2.fromOffset(48, 0); title.BackgroundTransparency = 1
    title.Text = "REGVING  |  BANANA PVP"; title.TextColor3 = Color3.fromRGB(255, 225, 65); title.Font = Enum.Font.GothamBold; title.TextSize = 13; title.TextXAlignment = Enum.TextXAlignment.Left

    local minBtn = Instance.new("TextButton", header)
    minBtn.Size = UDim2.fromOffset(34, 24); minBtn.Position = UDim2.new(1, -76, 0.5, -12); minBtn.BackgroundColor3 = Color3.fromRGB(50, 48, 36); minBtn.Text = "-"; minBtn.TextColor3 = Color3.fromRGB(255, 255, 255); minBtn.Font = Enum.Font.GothamBold
    local closeBtn = Instance.new("TextButton", header)
    closeBtn.Size = UDim2.fromOffset(34, 24); closeBtn.Position = UDim2.new(1, -38, 0.5, -12); closeBtn.BackgroundColor3 = Color3.fromRGB(120, 35, 35); closeBtn.Text = "X"; closeBtn.TextColor3 = Color3.fromRGB(255, 255, 255); closeBtn.Font = Enum.Font.GothamBold

    local list = Instance.new("ScrollingFrame", main)
    list.Size = UDim2.new(1, -16, 1, -54); list.Position = UDim2.fromOffset(8, 48); list.BackgroundTransparency = 1; list.ScrollBarThickness = 4; list.CanvasSize = UDim2.new(0, 0, 0, 0)
    local layout = Instance.new("UIListLayout", list); layout.Padding = UDim.new(0, 6)
    layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
        list.CanvasSize = UDim2.new(0, 0, 0, layout.AbsoluteContentSize.Y + 8)
    end)

    local function addSection(name)
        local s = Instance.new("TextLabel", list)
        s.Size = UDim2.new(1, -6, 0, 20); s.BackgroundTransparency = 1; s.Text = "-- " .. name .. " --"
        s.TextColor3 = Color3.fromRGB(255, 210, 50); s.Font = Enum.Font.GothamBold; s.TextSize = 11; s.TextXAlignment = Enum.TextXAlignment.Left
    end

    local function addToggleTable(labelText, tbl, key)
        local row = Instance.new("Frame", list)
        row.Size = UDim2.new(1, -6, 0, 30); row.BackgroundColor3 = Color3.fromRGB(28, 28, 34); row.BorderSizePixel = 0
        Instance.new("UICorner", row).CornerRadius = UDim.new(0, 6)
        local lbl = Instance.new("TextLabel", row)
        lbl.Size = UDim2.new(1, -86, 1, 0); lbl.Position = UDim2.fromOffset(10, 0); lbl.BackgroundTransparency = 1
        lbl.Text = labelText; lbl.TextColor3 = Color3.fromRGB(240, 240, 245); lbl.Font = Enum.Font.GothamMedium; lbl.TextSize = 12; lbl.TextXAlignment = Enum.TextXAlignment.Left
        local btn = Instance.new("TextButton", row)
        btn.Size = UDim2.fromOffset(66, 22); btn.Position = UDim2.new(1, -74, 0.5, -11); btn.Font = Enum.Font.GothamBold; btn.TextSize = 11; btn.BorderSizePixel = 0
        Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 5)
        local function refresh()
            local on = tbl[key] == true
            btn.Text = on and "ON" or "OFF"
            btn.BackgroundColor3 = on and Color3.fromRGB(220, 175, 15) or Color3.fromRGB(62, 62, 72)
            btn.TextColor3 = on and Color3.fromRGB(18, 18, 20) or Color3.fromRGB(215, 215, 220)
        end
        btn.MouseButton1Click:Connect(function()
            tbl[key] = not tbl[key]
            if tbl == Config.Enabled then
                if key == "NoAutoFly" and Config.Enabled.NoAutoFly then
                    Config.Enabled.FlyToTarget = false; Config.Enabled.FlyToSelectedPlayer = false
                elseif (key == "FlyToTarget" or key == "FlyToSelectedPlayer") and Config.Enabled[key] then
                    Config.Enabled.NoAutoFly = false
                elseif key == "Tai" and not Config.Enabled.Tai then
                    State.LockedTaiTarget = nil
                end
            end
            for _, fn in ipairs(State.ToggleUpdaters) do fn() end
        end)
        table.insert(State.ToggleUpdaters, refresh); refresh()
    end

    local function addToggle(labelText, key) addToggleTable(labelText, Config.Enabled, key) end

    local function addStepRow(labelText, minV, maxV, stepV, getVal, setVal)
        local row = Instance.new("Frame", list)
        row.Size = UDim2.new(1, -6, 0, 34); row.BackgroundColor3 = Color3.fromRGB(28, 28, 34); row.BorderSizePixel = 0
        Instance.new("UICorner", row).CornerRadius = UDim.new(0, 6)
        local lbl = Instance.new("TextLabel", row)
        lbl.Size = UDim2.new(0.54, -8, 1, 0); lbl.Position = UDim2.fromOffset(10, 0); lbl.BackgroundTransparency = 1
        lbl.Text = string.format("%s: %d", labelText, getVal()); lbl.TextColor3 = Color3.fromRGB(235, 235, 240); lbl.Font = Enum.Font.GothamMedium; lbl.TextSize = 11; lbl.TextXAlignment = Enum.TextXAlignment.Left
        local function sync() lbl.Text = string.format("%s: %d", labelText, getVal()) end
        local minusBtn = Instance.new("TextButton", row); minusBtn.Size = UDim2.fromOffset(34, 22); minusBtn.Position = UDim2.new(1, -118, 0.5, -11); minusBtn.BackgroundColor3 = Color3.fromRGB(55, 55, 65); minusBtn.Text = "-" .. stepV; minusBtn.TextColor3 = Color3.fromRGB(255, 255, 255); minusBtn.Font = Enum.Font.GothamBold; minusBtn.TextSize = 10
        local plusBtn = Instance.new("TextButton", row); plusBtn.Size = UDim2.fromOffset(34, 22); plusBtn.Position = UDim2.new(1, -80, 0.5, -11); plusBtn.BackgroundColor3 = Color3.fromRGB(220, 175, 15); plusBtn.Text = "+" .. stepV; plusBtn.TextColor3 = Color3.fromRGB(18, 18, 20); plusBtn.Font = Enum.Font.GothamBold; plusBtn.TextSize = 10
        local maxBtn = Instance.new("TextButton", row); maxBtn.Size = UDim2.fromOffset(38, 22); maxBtn.Position = UDim2.new(1, -42, 0.5, -11); maxBtn.BackgroundColor3 = Color3.fromRGB(90, 75, 20); maxBtn.Text = tostring(maxV); maxBtn.TextColor3 = Color3.fromRGB(255, 230, 120); maxBtn.Font = Enum.Font.GothamBold; maxBtn.TextSize = 10
        minusBtn.MouseButton1Click:Connect(function() setVal(math.clamp(getVal() - stepV, minV, maxV)); sync() end)
        plusBtn.MouseButton1Click:Connect(function() setVal(math.clamp(getVal() + stepV, minV, maxV)); sync() end)
        maxBtn.MouseButton1Click:Connect(function() setVal(maxV); sync() end)
    end

    local arcRow = Instance.new("Frame", list)
    arcRow.Size = UDim2.new(1, -6, 0, 32); arcRow.BackgroundColor3 = Color3.fromRGB(28, 28, 34); arcRow.BorderSizePixel = 0
    Instance.new("UICorner", arcRow).CornerRadius = UDim.new(0, 6)
    local arcLbl = Instance.new("TextLabel", arcRow); arcLbl.Size = UDim2.new(0.5, 0, 1, 0); arcLbl.Position = UDim2.fromOffset(10, 0); arcLbl.BackgroundTransparency = 1; arcLbl.Text = "Goc Ami Buddy"; arcLbl.TextColor3 = Color3.fromRGB(240, 240, 245); arcLbl.Font = Enum.Font.GothamMedium; arcLbl.TextSize = 12; arcLbl.TextXAlignment = Enum.TextXAlignment.Left
    local btn180 = Instance.new("TextButton", arcRow); btn180.Size = UDim2.fromOffset(56, 22); btn180.Position = UDim2.new(1, -122, 0.5, -11); btn180.Font = Enum.Font.GothamBold; btn180.TextSize = 11; btn180.Text = "180°"; Instance.new("UICorner", btn180).CornerRadius = UDim.new(0, 5)
    local btn360 = Instance.new("TextButton", arcRow); btn360.Size = UDim2.fromOffset(56, 22); btn360.Position = UDim2.new(1, -62, 0.5, -11); btn360.Font = Enum.Font.GothamBold; btn360.TextSize = 11; btn360.Text = "360°"; Instance.new("UICorner", btn360).CornerRadius = UDim.new(0, 5)
    local function refreshArc()
        local is360 = Config.Buddy.ArcMode == 360
        btn180.BackgroundColor3 = (not is360) and Color3.fromRGB(220, 175, 15) or Color3.fromRGB(62, 62, 72); btn180.TextColor3 = (not is360) and Color3.fromRGB(18, 18, 20) or Color3.fromRGB(220, 220, 225)
        btn360.BackgroundColor3 = is360 and Color3.fromRGB(220, 175, 15) or Color3.fromRGB(62, 62, 72); btn360.TextColor3 = is360 and Color3.fromRGB(18, 18, 20) or Color3.fromRGB(220, 220, 225)
    end
    btn180.MouseButton1Click:Connect(function() Config.Buddy.ArcMode = 180; refreshArc() end)
    btn360.MouseButton1Click:Connect(function() Config.Buddy.ArcMode = 360; refreshArc() end)
    refreshArc()

    addSection("AIM TAT CA VU KHI")
    addToggleTable("Ami Vo (Melee)", Config.WeaponAim, "Melee")
    addToggleTable("Ami Trai (Fruit)", Config.WeaponAim, "Fruit")
    addToggleTable("Ami Kiem (Sword)", Config.WeaponAim, "Sword")
    addToggleTable("Ami Sung (Gun)", Config.WeaponAim, "Gun")
    addToggle("Ami Buddy 100% (Chi Player)", "AmiBuddy")

    addSection("DI CHUYEN & CAM")
    addToggle("Walk on Water", "WalkOnWater")
    addToggle("No Auto-Fly", "NoAutoFly")
    addToggle("Fly to Selected Player", "FlyToSelectedPlayer")
    addToggle("Fly to Target", "FlyToTarget")
    addToggle("Aimbot", "Aimbot")
    addToggle("Cam Lock", "CameraLock")
    addToggle("Tai Lock", "Tai")
    addToggle("Speed Boost", "SpeedBoost")
    addStepRow("WalkSpeed (max 400)", 16, 400, 40, function() return Config.Movement.WalkSpeed end, function(v) Config.Movement.WalkSpeed = v end)
    addToggle("Jump Boost", "JumpBoost")
    addStepRow("JumpPower (max 400)", 50, 400, 40, function() return Config.Movement.JumpPower end, function(v) Config.Movement.JumpPower = v end)

    addSection("CHIEN DAU & TOC")
    addToggle("Silent Aim", "SilentAim")
    addToggle("Skill Hit Assist", "SkillHitAssist")
    addToggle("Proximity Damage", "ProximityDamage")
    addToggle("Prediction", "Prediction")
    addStepRow("FOV Circle (max 360)", 20, 360, 30, function() return Config.Aim.FOV end, function(v) Config.Aim.FOV = v end)
    addToggle("Auto Haki", "AutoHaki")
    addToggle("Auto Ken", "AutoKen")
    addToggle("Auto V3", "AutoV3")
    addToggle("Auto V4", "AutoV4")
    addToggle("Auto Combo", "AutoCombo")
    addToggle("Auto M1", "AutoM1")
    addToggle("Auto Bounty", "AutoBounty")

    addSection("HIEN THI (ENEMY ONLY)")
    addToggle("Map Locator", "MapLocator")
    addToggle("ESP", "ESP")
    addToggle("FOV Circle", "FOVCircle")
    addToggle("Tracers", "Tracers")
    addToggle("FPS Booster", "FPSBooster")

    local selLbl = Instance.new("TextLabel", list)
    selLbl.Size = UDim2.new(1, -6, 0, 20); selLbl.BackgroundTransparency = 1; selLbl.Text = "Muc tieu: None"; selLbl.TextColor3 = Color3.fromRGB(255, 225, 65); selLbl.Font = Enum.Font.GothamBold; selLbl.TextSize = 11; selLbl.TextXAlignment = Enum.TextXAlignment.Left
    State.SelectedPlayerLabel = selLbl

    local picker = Instance.new("ScrollingFrame", list)
    picker.Size = UDim2.new(1, -6, 0, 96); picker.BackgroundColor3 = Color3.fromRGB(24, 24, 30); picker.BorderSizePixel = 0; picker.ScrollBarThickness = 3; picker.CanvasSize = UDim2.new(0, 0, 0, 0)
    Instance.new("UICorner", picker).CornerRadius = UDim.new(0, 6)
    local pLayout = Instance.new("UIListLayout", picker); pLayout.Padding = UDim.new(0, 4)
    pLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function() picker.CanvasSize = UDim2.new(0, 0, 0, pLayout.AbsoluteContentSize.Y + 6) end)
    State.PlayerPickerList = picker; rebuildPlayerPicker()

    local collapsed = false
    minBtn.MouseButton1Click:Connect(function()
        collapsed = not collapsed; list.Visible = not collapsed
        main.Size = collapsed and UDim2.fromOffset(368, 42) or UDim2.fromOffset(368, 440)
        minBtn.Text = collapsed and "+" or "-"
    end)
    closeBtn.MouseButton1Click:Connect(function() if getgenv().Regving_Unload then getgenv().Regving_Unload() end end)

    local dragging, dragInput, dragStart, startPos
    header.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true; dragStart = input.Position; startPos = main.Position
            input.Changed:Connect(function() if input.UserInputState == Enum.UserInputState.End then dragging = false end end)
        end
    end)
    header.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then dragInput = input end
    end)
    table.insert(State.Connections, UserInputService.InputChanged:Connect(function(input)
        if dragging and input == dragInput then
            local delta = input.Position - dragStart
            main.Position = UDim2.fromOffset(startPos.X.Offset + delta.X, startPos.Y.Offset + delta.Y)
        end
    end))
end

local function cleanup()
    for _, conn in ipairs(State.Connections) do pcall(function() conn:Disconnect() end) end
    table.clear(State.Connections)
    if State.WaterPart then pcall(function() State.WaterPart:Destroy() end); State.WaterPart = nil end
    if State.FOVCircle then pcall(function() State.FOVCircle:Remove() end); State.FOVCircle = nil end
    for _, label in pairs(State.Drawings) do pcall(function() label:Remove() end) end; table.clear(State.Drawings)
    for _, line in pairs(State.Tracers) do pcall(function() line:Remove() end) end; table.clear(State.Tracers)
    for _, dot in pairs(State.MapDots) do pcall(function() dot:Destroy() end) end; table.clear(State.MapDots)
    if State.Gui then pcall(function() State.Gui:Destroy() end); State.Gui = nil end
    State.ToggleLogoBtn = nil
    State.LockedTaiTarget = nil; State.SelectedServerPlayer = nil; getgenv().Regving_Loaded = false
end

getgenv().Regving_Unload = cleanup

installSilentAimHook()
local guiOk, guiErr = pcall(buildBananaMenu)
if not guiOk then warn("[Regving] GUI build failed: " .. tostring(guiErr)) end

table.insert(State.Connections, Players.PlayerAdded:Connect(rebuildPlayerPicker))
table.insert(State.Connections, Players.PlayerRemoving:Connect(function(player)
    if State.LockedTaiTarget == player then State.LockedTaiTarget = nil end
    if State.SelectedServerPlayer == player then State.SelectedServerPlayer = nil end
    local label = State.Drawings[player]; if label then pcall(function() label:Remove() end); State.Drawings[player] = nil end
    local line = State.Tracers[player]; if line then pcall(function() line:Remove() end); State.Tracers[player] = nil end
    local dot = State.MapDots[player]; if dot then pcall(function() dot:Destroy() end); State.MapDots[player] = nil end
    rebuildPlayerPicker()
end))

local renderConn = RunService.RenderStepped:Connect(function()
    camera = Workspace.CurrentCamera or camera
    applyFPSBooster(); updateWalkOnWater(); applySpeedAndJump(); updateTai(); updateAimbot(); updateCameraLock()
    stepFlyToSelectedOrTarget(); stepProximityDamage(); stepAutoHakiAndKen(); stepRaceV3V4()
    stepAmiBuddy(); tickM1(); stepAutoBounty(); updateFOVCircle(); updateTracers(); updateESP(); updateMapLocator()
end)
table.insert(State.Connections, renderConn)