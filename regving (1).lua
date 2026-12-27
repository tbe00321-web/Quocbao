--=========================================================================================================================--
--          REGVING | BLOX FRUITS AUTO FARM & FAST ATTACK (KEY SYSTEM)
--          UI: custom hub (built in, no external library)
--=========================================================================================================================--

local genv = (typeof(getgenv) == "function" and getgenv()) or _G

if genv.Regving_Cleanup then
    pcall(genv.Regving_Cleanup)
end

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local HttpService = game:GetService("HttpService")
local TeleportService = game:GetService("TeleportService")

local Plr = Players.LocalPlayer
local playerGui = Plr:WaitForChild("PlayerGui")

-- [1] CONFIG & STATE (ĐẶT LÊN TRƯỚC UI ĐỂ TRÁNH LỖI NIL)
local Settings = {
    AutoFarm = false,
    AutoHaki = false,
    AttackModes = { Slow = false, Normal = false, Fast = true },
    AutoKen = false,
    FarmDistance = 13,
    TweenSpeed = 200,
    Hover = false,
    Raid = false,
    Seek = false,
    BringMobs = true,
    BringMobsDistance = 400,
    Skills = {},
    AutoAttack = false,
    AttackRange = 8,
    DetectRange = 100,
    AirAttack = false,
    AirHeight = 18,
    ReturnHome = false,
    Highlight = true,
    Noclip = true,
    WeaponType = "Đang cầm",
    AutoM1 = false,
    AutoSkill = false,
    FlyHeight = 40,
    WaterWalk = false,
}

local MAX_LEVEL = 3000 -- level cap theo nguon cong khai (12/2026)
local xmasActive = false -- true khi dang giao qua Giang sinh (tam dung farm)
local waterPart, waterOriginalSize = nil, nil

local function restoreWater()
    if waterPart and waterPart.Parent and waterOriginalSize then
        waterPart.Size = waterOriginalSize
    end
    waterPart, waterOriginalSize = nil, nil
end

-- [2] CLEANUP & IDEMPOTENT UNLOAD
local connections = {}
local running = true
local holdCFrame = nil
local window = nil
local targetHighlight = nil
local espLabels = {} -- [Instance] = BillboardGui
local noclipParts = {} -- [BasePart] = true, cac part da bi tat va cham

local function restoreCollision()
    for part in pairs(noclipParts) do
        if part.Parent then part.CanCollide = true end
    end
    table.clear(noclipParts)
end

local function track(conn)
    table.insert(connections, conn)
    return conn
end

local function Cleanup()
    running = false
    holdCFrame = nil
    Settings.AutoFarm = false
    Settings.AutoAttack = false
    Settings.AutoM1 = false
    Settings.WaterWalk = false
    xmasActive = false
    restoreWater()

    if targetHighlight then
        targetHighlight:Destroy()
        targetHighlight = nil
    end

    for _, gui in pairs(espLabels) do
        gui:Destroy()
    end
    table.clear(espLabels)
    restoreCollision()

    for _, conn in ipairs(connections) do
        if typeof(conn) == "RBXScriptConnection" then
            conn:Disconnect()
        end
    end
    table.clear(connections)

    if window then
        pcall(function() window:Unload() end)
        window = nil
    end

    for _, name in ipairs({"regving_key", "regving_gui", "regving_logo"}) do
        local old = playerGui:FindFirstChild(name)
        if old then old:Destroy() end
    end
end
genv.Regving_Cleanup = Cleanup

-- [3] KEY GATE SYSTEM ("regving")
local KeyConfig = {
    Enabled = true,
    ValidKey = "regving",
    SaveFileName = "regving_key.txt",
    LifetimeSeconds = 24 * 60 * 60, -- het han thi phai nhap lai key
}
local keyUnlockedAt = 0 -- os.time() luc nhap key

local function trim(s)
    return (tostring(s or ""):match("^%s*(.-)%s*$"))
end

-- file luu dang "key|thoi_diem_nhap"
local function loadSavedKey()
    local okFile, content = pcall(function()
        if type(readfile) == "function" and type(isfile) == "function" and isfile(KeyConfig.SaveFileName) then
            return readfile(KeyConfig.SaveFileName)
        end
    end)
    if okFile and type(content) == "string" then
        local key, savedAt = trim(content):match("^(.-)|(%d+)$")
        savedAt = tonumber(savedAt)
        if key and savedAt then
            local age = os.time() - savedAt
            if age >= 0 and age < KeyConfig.LifetimeSeconds then
                return key, savedAt
            end
        end
    end
    return "", 0 -- chua co, het han, hoac file kieu cu khong co thoi diem
end

local function saveKey(key)
    keyUnlockedAt = os.time()
    pcall(function()
        if type(writefile) == "function" then
            writefile(KeyConfig.SaveFileName, trim(key) .. "|" .. keyUnlockedAt)
        end
    end)
end

local function promptKeyGate()
    if not KeyConfig.Enabled then return true end
    local saved, savedAt = loadSavedKey()
    if saved == KeyConfig.ValidKey then
        keyUnlockedAt = savedAt
        return true
    end

    local unlocked = false
    local doneEvent = Instance.new("BindableEvent")

    local keyGui = Instance.new("ScreenGui")
    keyGui.Name = "regving_key"
    keyGui.ResetOnSpawn = false
    keyGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    keyGui.Parent = playerGui

    local boxFrame = Instance.new("Frame")
    boxFrame.AnchorPoint = Vector2.new(0.5, 0.5)
    boxFrame.Position = UDim2.fromScale(0.5, 0.5)
    boxFrame.Size = UDim2.fromOffset(360, 210)
    boxFrame.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    boxFrame.BorderSizePixel = 0
    boxFrame.Parent = keyGui

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 10)
    corner.Parent = boxFrame

    local stroke = Instance.new("UIStroke")
    stroke.Color = Color3.fromRGB(60, 60, 60)
    stroke.Thickness = 2
    stroke.Parent = boxFrame

    local title = Instance.new("TextLabel")
    title.Position = UDim2.fromOffset(20, 16)
    title.Size = UDim2.new(1, -40, 0, 30)
    title.BackgroundTransparency = 1
    title.Text = "Regving — Key System"
    title.TextColor3 = Color3.fromRGB(255, 255, 255)
    title.Font = Enum.Font.GothamBold
    title.TextSize = 18
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.Parent = boxFrame

    local keyInput = Instance.new("TextBox")
    keyInput.Position = UDim2.fromOffset(20, 56)
    keyInput.Size = UDim2.new(1, -40, 0, 40)
    keyInput.BackgroundColor3 = Color3.fromRGB(18, 18, 18)
    keyInput.TextColor3 = Color3.new(1, 1, 1)
    keyInput.PlaceholderText = "Nhập key..."
    keyInput.Text = ""
    keyInput.Font = Enum.Font.GothamMedium
    keyInput.TextSize = 14
    keyInput.Parent = boxFrame

    local inputCorner = Instance.new("UICorner")
    inputCorner.CornerRadius = UDim.new(0, 6)
    inputCorner.Parent = keyInput

    local statusLabel = Instance.new("TextLabel")
    statusLabel.Position = UDim2.fromOffset(20, 104)
    statusLabel.Size = UDim2.new(1, -40, 0, 30)
    statusLabel.BackgroundTransparency = 1
    statusLabel.Text = "Nhập key để tiếp tục"
    statusLabel.TextColor3 = Color3.fromRGB(180, 190, 200)
    statusLabel.Font = Enum.Font.Gotham
    statusLabel.TextSize = 12
    statusLabel.TextXAlignment = Enum.TextXAlignment.Left
    statusLabel.Parent = boxFrame

    local submitBtn = Instance.new("TextButton")
    submitBtn.Position = UDim2.fromOffset(20, 148)
    submitBtn.Size = UDim2.fromOffset(320, 42)
    submitBtn.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
    submitBtn.TextColor3 = Color3.new(1, 1, 1)
    submitBtn.Text = "Xác nhận Key"
    submitBtn.Font = Enum.Font.GothamBold
    submitBtn.TextSize = 15
    submitBtn.Parent = boxFrame

    local btnCorner = Instance.new("UICorner")
    btnCorner.CornerRadius = UDim.new(0, 6)
    btnCorner.Parent = submitBtn

    -- neu script duoc chay lai khi bang key con mo, giai phong thread cu
    keyGui.Destroying:Connect(function()
        if not unlocked then doneEvent:Fire() end
    end)

    local function verify()
        if trim(keyInput.Text) == KeyConfig.ValidKey then
            saveKey(keyInput.Text)
            unlocked = true
            keyGui:Destroy()
            doneEvent:Fire()
        else
            statusLabel.TextColor3 = Color3.fromRGB(239, 68, 68)
            statusLabel.Text = "Sai key! Vui lòng nhập lại."
            keyInput.Text = ""
        end
    end

    submitBtn.Activated:Connect(verify)
    keyInput.FocusLost:Connect(function(enter)
        if enter then verify() end
    end)

    doneEvent.Event:Wait()
    doneEvent:Destroy()
    return unlocked
end

if not promptKeyGate() or not running then return end

-- dang chay ma key het han: tat hub, chay lai script se phai nhap key
task.spawn(function()
    while running and KeyConfig.Enabled do
        if os.time() - keyUnlockedAt >= KeyConfig.LifetimeSeconds then
            Cleanup()
            warn("[Regving] Key đã hết hạn 24 giờ, hãy chạy lại script để nhập key")
            pcall(function()
                game:GetService("StarterGui"):SetCore("SendNotification", {
                    Title = "Regving",
                    Text = "Key hết hạn. Chạy lại script để nhập key.",
                    Duration = 15,
                })
            end)
            break
        end
        task.wait(30)
    end
end)

-- chong bi kick khi treo may: Roblox ngat nguoi choi dung yen khoang 20 phut
track(Plr.Idled:Connect(function()
    local ok, err = pcall(function()
        local virtualUser = game:GetService("VirtualUser")
        virtualUser:CaptureController()
        virtualUser:ClickButton2(Vector2.new(0, 0))
    end)
    if not ok then warn("[Regving] Chống AFK: " .. tostring(err)) end
end))

-- [4] WORLD & TEAM SETUP
local World1, World2, World3 = false, false, false
if game.PlaceId == 2753915549 or game.PlaceId == 85211729168715 then
    World1 = true
elseif game.PlaceId == 4442272183 or game.PlaceId == 79091703265657 then
    World2 = true
elseif game.PlaceId == 7449423635 or game.PlaceId == 100117331123089 then
    World3 = true
end

local function invokeCommF(...)
    local remotes = ReplicatedStorage:WaitForChild("Remotes", 5)
    local commF = remotes and remotes:WaitForChild("CommF_", 5)
    if not commF then
        error("Không tìm thấy Remotes.CommF_")
    end
    return commF:InvokeServer(...)
end

pcall(function()
    if not Plr.Team or (Plr.Team.Name ~= "Marines" and Plr.Team.Name ~= "Pirates") then
        invokeCommF("SetTeam", "Pirates")
    end
end)

-- [5] QUEST & MONSTER LOGIC (UP TO LEVEL 3000)
local Mon, LevelQuest, NameQuest, NameMon, CFrameQuest, CFrameMon = "", 1, "", "", CFrame.new(), CFrame.new()

local currentLevel = nil
local questAmount = nil -- so quai cua quest (chi co khi doc duoc tu game)
local farmPhase = "" -- buoc farm hien tai, hien o dong Trang thai
local questSource = "" -- "game" hoac "bang cu"
local dynamicWarned = false

-- Gia dinh (theo cac script cong khai, CHUA kiem chung trong game):
--   ReplicatedStorage.Quests[ten][i] = { LevelReq = so, Task = { [ten quai] = so luong } }
--   ReplicatedStorage.GuideModule.Data.NPCList[npc] = { Levels = {..}, Position = .. }
local SKIP_QUESTS = { BartiloQuest = true, CitizenQuest = true, MarineQuest = true }

local function toCFrame(value)
    if typeof(value) == "CFrame" then return value end
    if typeof(value) == "Vector3" then return CFrame.new(value) end
    if typeof(value) == "Instance" then
        if value:IsA("BasePart") then return value.CFrame end
        if value:IsA("Model") then return value:GetPivot() end
    end
    return nil
end

local function levelInSea(level)
    if World1 then return level < 700 end
    if World2 then return level >= 700 and level < 1500 end
    if World3 then return level >= 1500 end
    return false
end

local function findMobSpawn(mobName)
    local origin = Workspace:FindFirstChild("_WorldOrigin")
    local folder = origin and origin:FindFirstChild("EnemySpawns")
    if not folder then return nil end
    local spawns = {}
    local wanted = string.lower(mobName)
    for _, spawnPart in ipairs(folder:GetDescendants()) do
        local name = string.lower((spawnPart.Name:gsub("%s*%[.*$", "")))
        if name == wanted then
            local cf = toCFrame(spawnPart)
            if cf then table.insert(spawns, cf) end
        end
    end
    if #spawns == 0 then return nil end
    -- doi diem spawn moi 6 giay neu co nhieu diem
    return spawns[math.floor(os.clock() / 6) % #spawns + 1]
end

local function questFromGame(myLevel)
    local quests = require(ReplicatedStorage:WaitForChild("Quests", 5))
    local guide = require(ReplicatedStorage:WaitForChild("GuideModule", 5))

    local givers = {} -- [LevelReq] = CFrame cua NPC giao quest (chi sea hien tai)
    for npc, info in pairs(guide.Data.NPCList) do
        local cf = toCFrame(info.Position) or toCFrame(npc)
        if cf and type(info.Levels) == "table" then
            for _, levelReq in pairs(info.Levels) do
                givers[levelReq] = cf
            end
        end
    end

    local best = nil
    for questName, list in pairs(quests) do
        if not SKIP_QUESTS[questName] and type(list) == "table" then
            for index, quest in pairs(list) do
                local levelReq = type(quest) == "table" and quest.LevelReq
                if type(levelReq) == "number" and levelReq <= myLevel and levelInSea(levelReq)
                    and givers[levelReq] and type(quest.Task) == "table" then
                    local mob, amount = next(quest.Task)
                    -- amount == 1 la quest boss, bo qua
                    if type(mob) == "string" and type(amount) == "number" and amount > 1
                        and (not best or levelReq > best.levelReq) then
                        best = { levelReq = levelReq, mob = mob, index = index, amount = amount,
                            name = questName, giver = givers[levelReq] }
                    end
                end
            end
        end
    end
    return best
end

local lastQuestCheck = 0
local function CheckQuest()
    -- Quest data khong can quet moi 0.1 giay; cache ngan de giam lag.
    if os.clock() - lastQuestCheck < 2 then return end
    lastQuestCheck = os.clock()

    Mon = "" -- rong = khong co du lieu quest, farm se dung lai
    questAmount = nil
    local success, myLevel = pcall(function() return Plr.Data.Level.Value end)
    if not success or not myLevel then return end
    currentLevel = myLevel

    local ok, found = pcall(questFromGame, math.min(myLevel, MAX_LEVEL))
    if ok and found then
        questSource = "game"
        Mon, LevelQuest, NameQuest, NameMon = found.mob, found.index, found.name, found.mob
        CFrameQuest = found.giver
        CFrameMon = findMobSpawn(found.mob) -- nil = chua biet bai quai, KHONG lay vi tri NPC
        questAmount = found.amount
        return
    end
    if not dynamicWarned then
        dynamicWarned = true
        warn("[Regving] Không đọc được quest từ game, dùng bảng cũ: " .. tostring(found))
    end
    questSource = "bảng cũ"

    if World1 then
        if myLevel >= 1 and myLevel <= 9 then
            Mon, LevelQuest, NameQuest, NameMon = "Bandit", 1, "BanditQuest1", "Bandit"
            CFrameQuest = CFrame.new(1059.37, 15.45, 1550.42)
            CFrameMon = CFrame.new(1045.96, 27.00, 1560.82)
        elseif myLevel >= 10 and myLevel <= 14 then
            Mon, LevelQuest, NameQuest, NameMon = "Monkey", 1, "JungleQuest", "Monkey"
            CFrameQuest = CFrame.new(-1598.08, 36.85, 153.37)
            CFrameMon = CFrame.new(-1600.0, 36.0, 120.0)
        elseif myLevel >= 15 and myLevel <= 29 then
            Mon, LevelQuest, NameQuest, NameMon = "Gorilla", 2, "JungleQuest", "Gorilla"
            CFrameQuest = CFrame.new(-1598.08, 36.85, 153.37)
            CFrameMon = CFrame.new(-1240.0, 6.0, -500.0)
        elseif myLevel >= 30 and myLevel <= 39 then
            Mon, LevelQuest, NameQuest, NameMon = "Pirate", 1, "BuggyQuest1", "Pirate"
            CFrameQuest = CFrame.new(-1140.1, 4.75, 3827.18)
            CFrameMon = CFrame.new(-1200.0, 10.0, 3900.0)
        elseif myLevel >= 40 and myLevel <= 59 then
            Mon, LevelQuest, NameQuest, NameMon = "Brute", 2, "BuggyQuest1", "Brute"
            CFrameQuest = CFrame.new(-1140.1, 4.75, 3827.18)
            CFrameMon = CFrame.new(-1350.0, 12.0, 4300.0)
        elseif myLevel >= 60 and myLevel <= 74 then
            Mon, LevelQuest, NameQuest, NameMon = "Desert Bandit", 1, "DesertQuest", "Desert Bandit"
            CFrameQuest = CFrame.new(894.48, 5.14, 4392.43)
            CFrameMon = CFrame.new(924.79, 6.44, 4481.58)
        elseif myLevel >= 75 and myLevel <= 89 then
            Mon, LevelQuest, NameQuest, NameMon = "Desert Officer", 2, "DesertQuest", "Desert Officer"
            CFrameQuest = CFrame.new(894.48, 5.14, 4392.43)
            CFrameMon = CFrame.new(1400.0, 10.0, 4350.0)
        elseif myLevel >= 90 and myLevel <= 99 then
            Mon, LevelQuest, NameQuest, NameMon = "Snow Bandit", 1, "SnowQuest", "Snow Bandit"
            CFrameQuest = CFrame.new(1389.74, 88.15, -1298.90)
            CFrameMon = CFrame.new(1300.0, 105.0, -1450.0)
        elseif myLevel >= 100 and myLevel <= 119 then
            Mon, LevelQuest, NameQuest, NameMon = "Snowman", 2, "SnowQuest", "Snowman"
            CFrameQuest = CFrame.new(1389.74, 88.15, -1298.90)
            CFrameMon = CFrame.new(1201.64, 144.57, -1550.06)
        elseif myLevel >= 120 and myLevel <= 149 then
            Mon, LevelQuest, NameQuest, NameMon = "Chief Petty Officer", 1, "MarineQuest2", "Chief Petty Officer"
            CFrameQuest = CFrame.new(-5035.0, 20.65, 4324.68)
            CFrameMon = CFrame.new(-4850.0, 22.0, 4000.0)
        elseif myLevel >= 150 and myLevel <= 174 then
            Mon, LevelQuest, NameQuest, NameMon = "Sky Bandit", 1, "SkyQuest", "Sky Bandit"
            CFrameQuest = CFrame.new(-4842.1, 717.79, -2623.13)
            CFrameMon = CFrame.new(-4950.0, 730.0, -2850.0)
        elseif myLevel >= 175 and myLevel <= 189 then
            Mon, LevelQuest, NameQuest, NameMon = "Dark Master", 2, "SkyQuest", "Dark Master"
            CFrameQuest = CFrame.new(-4842.1, 717.79, -2623.13)
            CFrameMon = CFrame.new(-5200.0, 435.0, -2250.0)
        elseif myLevel >= 190 and myLevel <= 209 then
            Mon, LevelQuest, NameQuest, NameMon = "Prisoner", 1, "PrisonerQuest", "Prisoner"
            CFrameQuest = CFrame.new(5308.93, 1.65, 475.12)
            CFrameMon = CFrame.new(5098.97, -0.32, 474.23)
        elseif myLevel >= 210 and myLevel <= 249 then
            Mon, LevelQuest, NameQuest, NameMon = "Dangerous Prisoner", 2, "PrisonerQuest", "Dangerous Prisoner"
            CFrameQuest = CFrame.new(5308.93, 1.65, 475.12)
            CFrameMon = CFrame.new(5600.0, 2.0, 750.0)
        elseif myLevel >= 250 and myLevel <= 274 then
            Mon, LevelQuest, NameQuest, NameMon = "Toga Warrior", 1, "ColosseumQuest", "Toga Warrior"
            CFrameQuest = CFrame.new(-1580.04, 6.35, -2986.47)
            CFrameMon = CFrame.new(-1820.21, 51.68, -2740.66)
        elseif myLevel >= 275 and myLevel <= 299 then
            Mon, LevelQuest, NameQuest, NameMon = "Gladiator", 2, "ColosseumQuest", "Gladiator"
            CFrameQuest = CFrame.new(-1580.04, 6.35, -2986.47)
            CFrameMon = CFrame.new(-1400.0, 10.0, -3100.0)
        elseif myLevel >= 300 and myLevel <= 324 then
            Mon, LevelQuest, NameQuest, NameMon = "Military Soldier", 1, "MagmaQuest", "Military Soldier"
            CFrameQuest = CFrame.new(-5315.0, 11.5, 8515.0)
            CFrameMon = CFrame.new(-5500.0, 15.0, 8400.0)
        elseif myLevel >= 325 and myLevel <= 374 then
            Mon, LevelQuest, NameQuest, NameMon = "Military Spy", 2, "MagmaQuest", "Military Spy"
            CFrameQuest = CFrame.new(-5315.0, 11.5, 8515.0)
            CFrameMon = CFrame.new(-5800.0, 60.0, 8800.0)
        elseif myLevel >= 375 and myLevel <= 399 then
            Mon, LevelQuest, NameQuest, NameMon = "Fishman Warrior", 1, "FishmanQuest", "Fishman Warrior"
            CFrameQuest = CFrame.new(61122.65, 18.5, 1569.4)
            CFrameMon = CFrame.new(60878.3, 18.5, 1543.8)
        elseif myLevel >= 400 and myLevel <= 449 then
            Mon, LevelQuest, NameQuest, NameMon = "Fishman Commando", 2, "FishmanQuest", "Fishman Commando"
            CFrameQuest = CFrame.new(61122.65, 18.5, 1569.4)
            CFrameMon = CFrame.new(61922.6, 18.5, 1493.9)
        elseif myLevel >= 450 and myLevel <= 474 then
            Mon, LevelQuest, NameQuest, NameMon = "God's Guard", 1, "SkyExp1Quest", "God's Guard"
            CFrameQuest = CFrame.new(-4721.88, 843.87, -1949.96)
            CFrameMon = CFrame.new(-4710.04, 845.27, -1927.31)
        elseif myLevel >= 475 and myLevel <= 524 then
            Mon, LevelQuest, NameQuest, NameMon = "Shanda", 2, "SkyExp1Quest", "Shanda"
            CFrameQuest = CFrame.new(-7859.09, 5544.19, -381.47)
            CFrameMon = CFrame.new(-7678.49, 5566.4, -497.22)
        elseif myLevel >= 525 and myLevel <= 549 then
            Mon, LevelQuest, NameQuest, NameMon = "Royal Squad", 1, "SkyExp2Quest", "Royal Squad"
            CFrameQuest = CFrame.new(-7906.81, 5634.66, -1411.99)
            CFrameMon = CFrame.new(-7624.25, 5658.13, -1467.35)
        elseif myLevel >= 550 and myLevel <= 624 then
            Mon, LevelQuest, NameQuest, NameMon = "Royal Soldier", 2, "SkyExp2Quest", "Royal Soldier"
            CFrameQuest = CFrame.new(-7906.81, 5634.66, -1411.99)
            CFrameMon = CFrame.new(-7836.75, 5645.66, -1790.62)
        elseif myLevel >= 625 and myLevel <= 649 then
            Mon, LevelQuest, NameQuest, NameMon = "Galley Pirate", 1, "FountainQuest", "Galley Pirate"
            CFrameQuest = CFrame.new(5259.81, 37.35, 4050.02)
            CFrameMon = CFrame.new(5551.02, 78.9, 3930.41)
        elseif myLevel >= 650 then
            Mon, LevelQuest, NameQuest, NameMon = "Galley Captain", 2, "FountainQuest", "Galley Captain"
            CFrameQuest = CFrame.new(5259.81, 37.35, 4050.02)
            CFrameMon = CFrame.new(5441.95, 42.5, 4950.09)
        end
    elseif World2 and myLevel >= 700 and myLevel <= 724 then
        Mon, LevelQuest, NameQuest, NameMon = "Raider", 1, "Area1Quest", "Raider"
        CFrameQuest = CFrame.new(-424.8, 71.7, 1835.4)
        CFrameMon = CFrame.new(-710.0, 80.0, 2350.0)
    elseif World3 and myLevel >= 2550 and myLevel <= 3000 then
        Mon, LevelQuest, NameQuest, NameMon = "Mythological Pirate", 2, "MarineTreeIslandQuest", "Mythological Pirate"
        CFrameQuest = CFrame.new(-13456.0, 469.4, -7039.9)
        CFrameMon = CFrame.new(-13500.0, 500.0, -7200.0)
    end
    -- Bang cu chi la du phong: khong co du lieu level 725-2549,
    -- va du lieu Sea 1 co the da sai sau Update 30.
end

-- [6] CUSTOM HUB UI (không cần tải thư viện ngoài)
local UIS = game:GetService("UserInputService")

local THEME = {
    window = Color3.fromRGB(22, 23, 27),
    row = Color3.fromRGB(31, 32, 37),
    side = Color3.fromRGB(29, 30, 35),
    sideActive = Color3.fromRGB(39, 40, 46),
    box = Color3.fromRGB(44, 45, 51),
    track = Color3.fromRGB(58, 59, 66),
    accent = Color3.fromRGB(88, 101, 242),
    text = Color3.fromRGB(235, 236, 240),
    dim = Color3.fromRGB(150, 152, 160),
    off = Color3.fromRGB(120, 122, 130),
}

local function make(class, props)
    local object = Instance.new(class)
    local parent = props.Parent
    props.Parent = nil
    for key, value in pairs(props) do object[key] = value end
    object.Parent = parent
    return object
end

local function round(object, radius)
    make("UICorner", { CornerRadius = UDim.new(0, radius or 8), Parent = object })
    return object
end

local function label(props)
    props.BackgroundTransparency = 1
    props.Font = props.Font or Enum.Font.GothamMedium
    props.TextSize = props.TextSize or 12
    props.TextColor3 = props.TextColor3 or THEME.text
    props.TextXAlignment = props.TextXAlignment or Enum.TextXAlignment.Left
    props.TextTruncate = Enum.TextTruncate.AtEnd
    return make("TextLabel", props)
end

local function button(props)
    props.AutoButtonColor = false
    props.BorderSizePixel = 0
    props.Text = props.Text or ""
    props.Font = props.Font or Enum.Font.GothamMedium
    props.TextSize = props.TextSize or 12
    props.TextColor3 = props.TextColor3 or THEME.text
    return make("TextButton", props)
end

local function fire(callback, value)
    if not callback then return end
    task.spawn(function()
        local done, err = pcall(callback, value)
        if not done then warn("[Regving] UI: " .. tostring(err)) end
    end)
end

local function isPress(input)
    return input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch
end

local function createHub(options)
    local window = {}
    local uiConnections = {}
    local activeDrag = nil -- { input, move, release }

    local function hook(signal, fn)
        table.insert(uiConnections, signal:Connect(fn))
    end

    -- một bộ xử lý kéo duy nhất cho cả chuột và cảm ứng
    local function onDrag(handle, begin)
        hook(handle.InputBegan, function(input)
            if isPress(input) and not activeDrag then
                local move, release = begin(input)
                activeDrag = { input = input, move = move, release = release }
            end
        end)
    end

    local function isActive(input)
        local start = activeDrag and activeDrag.input
        if not start then return false end
        if start.UserInputType == Enum.UserInputType.Touch then return input == start end
        return input.UserInputType == Enum.UserInputType.MouseMovement
            or input.UserInputType == Enum.UserInputType.MouseButton1
    end

    hook(UIS.InputChanged, function(input)
        if isActive(input) and activeDrag.move then activeDrag.move(input) end
    end)
    hook(UIS.InputEnded, function(input)
        if isActive(input) and (input == activeDrag.input or input.UserInputType == Enum.UserInputType.MouseButton1) then
            local release = activeDrag.release
            activeDrag = nil
            if release then release() end
        end
    end)

    local function draggable(handle, target, onTap)
        onDrag(handle, function(input)
            local start, origin, moved = input.Position, target.Position, false
            return function(current)
                local delta = current.Position - start
                if delta.Magnitude > 6 then moved = true end
                if moved then
                    target.Position = UDim2.new(origin.X.Scale, origin.X.Offset + delta.X,
                        origin.Y.Scale, origin.Y.Offset + delta.Y)
                end
            end, function()
                if not moved and onTap then onTap() end
            end
        end)
    end

    local gui = make("ScreenGui", {
        Name = "regving_gui", ResetOnSpawn = false, DisplayOrder = 10,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Parent = playerGui,
    })

    local main = round(make("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(540, 340), BackgroundColor3 = THEME.window,
        BackgroundTransparency = 0.04, BorderSizePixel = 0, Active = true, Parent = gui,
    }), 10)

    local scale = make("UIScale", { Parent = main })
    local camera = Workspace.CurrentCamera
    local function fit()
        if not camera then return end
        local view = camera.ViewportSize
        scale.Scale = math.max(0.5, math.min(1, (view.X - 24) / 540, (view.Y - 24) / 340))
    end
    fit()
    if camera then hook(camera:GetPropertyChangedSignal("ViewportSize"), fit) end

    local titleBar = make("Frame", {
        Size = UDim2.new(1, 0, 0, 36), BackgroundTransparency = 1, Active = true, Parent = main,
    })
    label({
        Position = UDim2.fromOffset(14, 0), Size = UDim2.new(1, -90, 1, 0),
        Text = options.name .. " | " .. options.subtitle, Font = Enum.Font.GothamBold,
        TextSize = 13, Parent = titleBar,
    })
    draggable(titleBar, main)

    local minimize = button({
        Position = UDim2.new(1, -68, 0, 4), Size = UDim2.fromOffset(28, 28),
        BackgroundTransparency = 1, Text = "—", TextSize = 14, Parent = titleBar,
    })
    local close = button({
        Position = UDim2.new(1, -36, 0, 4), Size = UDim2.fromOffset(28, 28),
        BackgroundTransparency = 1, Text = "X", Font = Enum.Font.GothamBold, TextSize = 14, Parent = titleBar,
    })

    hook(minimize.Activated, function() main.Visible = false end)

    -- X phải bấm 2 lần trong 2 giây, tránh lỡ tay tắt hub khi đang farm
    local closeArmed = 0
    hook(close.Activated, function()
        if os.clock() - closeArmed < 2 then
            options.onClose()
            return
        end
        closeArmed = os.clock()
        close.Text, close.TextColor3 = "?", Color3.fromRGB(239, 68, 68)
        task.delay(2, function()
            if close.Parent then close.Text, close.TextColor3 = "X", THEME.text end
        end)
    end)

    -- nút nổi: chạm để ẩn/hiện, giữ kéo để di chuyển
    local floating = round(button({
        Position = UDim2.new(0, 14, 0, 70), Size = UDim2.fromOffset(46, 46),
        BackgroundColor3 = THEME.window, Text = "R", Font = Enum.Font.GothamBlack,
        TextSize = 24, TextColor3 = THEME.accent, Parent = gui,
    }), 10)
    make("UIStroke", {
        Color = THEME.accent, Thickness = 2,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = floating,
    })
    draggable(floating, floating, function() main.Visible = not main.Visible end)

    local function scroller(props)
        props.BackgroundTransparency = 1
        props.BorderSizePixel = 0
        props.ScrollBarThickness = 3
        props.ScrollBarImageColor3 = THEME.track
        props.CanvasSize = UDim2.new()
        props.AutomaticCanvasSize = Enum.AutomaticSize.Y
        props.ScrollingDirection = Enum.ScrollingDirection.Y
        local frame = make("ScrollingFrame", props)
        make("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder, Parent = frame })
        return frame
    end

    local sidebar = scroller({
        Position = UDim2.fromOffset(8, 38), Size = UDim2.new(0, 160, 1, -46), Parent = main,
    })
    local pages = {}

    local toast = nil
    function window:Notify(info)
        if toast then toast:Destroy() end
        local frame = round(make("Frame", {
            AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -16, 1, -16),
            Size = UDim2.fromOffset(260, 56), BackgroundColor3 = THEME.window, Parent = gui,
        }))
        toast = frame
        label({ Position = UDim2.fromOffset(10, 6), Size = UDim2.new(1, -20, 0, 18),
            Text = info.title, Font = Enum.Font.GothamBold, Parent = frame })
        label({ Position = UDim2.fromOffset(10, 26), Size = UDim2.new(1, -20, 0, 24),
            Text = info.content, TextColor3 = THEME.dim, TextSize = 11, Parent = frame })
        task.delay(3, function() frame:Destroy() end)
    end

    function window:SetVisible(value) main.Visible = value end
    function window:IsVisible() return main.Visible end

    function window:Unload()
        activeDrag = nil
        for _, conn in ipairs(uiConnections) do conn:Disconnect() end
        table.clear(uiConnections)
        gui:Destroy()
    end

    function window:CreateTab(info)
        local tab = {}
        local page = scroller({
            Position = UDim2.fromOffset(176, 38), Size = UDim2.new(1, -184, 1, -46),
            Visible = #pages == 0, Parent = main,
        })

        local tabButton = round(button({
            Size = UDim2.new(1, -6, 0, 32), LayoutOrder = #pages + 1,
            BackgroundColor3 = #pages == 0 and THEME.sideActive or THEME.side, Parent = sidebar,
        }))
        local bar = round(make("Frame", {
            Position = UDim2.fromOffset(0, 6), Size = UDim2.new(0, 3, 1, -12),
            BackgroundColor3 = THEME.accent, BorderSizePixel = 0,
            Visible = #pages == 0, Parent = tabButton,
        }), 2)
        make("ImageLabel", {
            Position = UDim2.fromOffset(12, 8), Size = UDim2.fromOffset(16, 16),
            BackgroundTransparency = 1, Image = "rbxassetid://" .. tostring(info.icon), Parent = tabButton,
        })
        label({ Position = UDim2.fromOffset(36, 0), Size = UDim2.new(1, -40, 1, 0),
            Text = info.name, Parent = tabButton })

        local entry = { page = page, button = tabButton, bar = bar }
        table.insert(pages, entry)
        hook(tabButton.Activated, function()
            for _, other in ipairs(pages) do
                local selected = other == entry
                other.page.Visible = selected
                other.bar.Visible = selected
                other.button.BackgroundColor3 = selected and THEME.sideActive or THEME.side
            end
        end)

        local order = 0
        local function row(height)
            order = order + 1
            return round(make("Frame", {
                Size = UDim2.new(1, -8, 0, height or 34), LayoutOrder = order,
                BackgroundColor3 = THEME.row, BorderSizePixel = 0, ClipsDescendants = true, Parent = page,
            }))
        end
        local function rowName(parent, text, width)
            return label({ Position = UDim2.fromOffset(12, 0), Size = UDim2.new(width or 0.6, -12, 0, 34),
                Text = text, TextSize = 11, Parent = parent })
        end

        function tab:CreateSection(props)
            order = order + 1
            label({ Size = UDim2.new(1, -8, 0, 28), LayoutOrder = order, Text = "  " .. props.name,
                Font = Enum.Font.GothamBold, TextSize = 15, Parent = page })
        end

        function tab:CreateText(props)
            local frame = row()
            rowName(frame, props.name, 0.25)
            local value = label({
                Position = UDim2.new(0.25, 0, 0, 0), Size = UDim2.new(0.75, -12, 1, 0),
                Text = props.text, TextSize = 11, TextColor3 = THEME.dim,
                TextXAlignment = Enum.TextXAlignment.Right, Parent = frame,
            })
            return { Set = function(_, text) value.Text = text end }
        end

        function tab:CreateButton(props)
            local frame = row()
            rowName(frame, props.name, 0.85)
            label({ Position = UDim2.new(1, -28, 0, 0), Size = UDim2.new(0, 16, 1, 0),
                Text = ">", TextSize = 14, Parent = frame })
            local hit = button({ Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = frame })
            hook(hit.Activated, function() fire(props.callback) end)
        end

        function tab:CreateToggle(props)
            local frame = row()
            rowName(frame, props.name, 0.8)
            local pill = round(make("Frame", {
                AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0),
                Size = UDim2.fromOffset(40, 20), BackgroundColor3 = THEME.box,
                BorderSizePixel = 0, Parent = frame,
            }), 10)
            local knob = round(make("Frame", {
                AnchorPoint = Vector2.new(0, 0.5), Size = UDim2.fromOffset(14, 14),
                BorderSizePixel = 0, Parent = pill,
            }), 7)

            local state = props.value == true
            local function draw()
                knob.Position = UDim2.new(0, state and 23 or 3, 0.5, 0)
                knob.BackgroundColor3 = state and THEME.accent or THEME.off
            end
            draw()

            local toggle = {}
            function toggle:Set(value, silent)
                state = value == true
                draw()
                if not silent then fire(props.callback, state) end
            end
            local hit = button({ Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = frame })
            hook(hit.Activated, function() toggle:Set(not state) end)
            return toggle
        end

        function tab:CreateSlider(props)
            local frame = row()
            rowName(frame, props.name, 0.4)
            local minimum, maximum, step = props.range[1], props.range[2], props.increment
            local value = props.value

            local number = label({
                Position = UDim2.new(0.4, 0, 0, 0), Size = UDim2.new(0.12, 0, 1, 0),
                Text = tostring(value), Font = Enum.Font.GothamBold,
                TextXAlignment = Enum.TextXAlignment.Right, Parent = frame,
            })
            local hit = button({
                Position = UDim2.new(0.55, 0, 0, 0), Size = UDim2.new(0.45, -12, 1, 0),
                BackgroundTransparency = 1, Parent = frame,
            })
            local track_ = round(make("Frame", {
                Position = UDim2.new(0, 0, 0.5, -4), Size = UDim2.new(1, 0, 0, 8),
                BackgroundColor3 = THEME.track, BorderSizePixel = 0, Parent = hit,
            }), 4)
            local fill = round(make("Frame", {
                BackgroundColor3 = THEME.accent, BorderSizePixel = 0, Parent = track_,
            }), 4)
            local function draw()
                number.Text = tostring(value)
                fill.Size = UDim2.fromScale((value - minimum) / (maximum - minimum), 1)
            end
            draw()

            local function update(input)
                local width = track_.AbsoluteSize.X
                if width <= 0 then return end
                local ratio = math.clamp((input.Position.X - track_.AbsolutePosition.X) / width, 0, 1)
                local snapped = minimum + math.floor(ratio * (maximum - minimum) / step + 0.5) * step
                snapped = math.clamp(snapped, minimum, maximum)
                if snapped ~= value then
                    value = snapped
                    draw()
                    fire(props.callback, value)
                end
            end
            onDrag(hit, function(input)
                page.ScrollingEnabled = false -- tránh trang bị cuộn khi đang kéo slider
                update(input)
                return update, function() page.ScrollingEnabled = true end
            end)
        end

        function tab:CreateDropdown(props)
            local frame = row()
            rowName(frame, props.name, 0.45)
            local arrow = label({
                Position = UDim2.new(0.52, -20, 0, 0), Size = UDim2.fromOffset(16, 34),
                Text = "v", Parent = frame,
            })
            local box = round(make("Frame", {
                Position = UDim2.new(0.52, 0, 0, 6), Size = UDim2.new(0.48, -10, 0, 22),
                BackgroundColor3 = THEME.box, BorderSizePixel = 0, Parent = frame,
            }), 6)
            local shown = label({
                Size = UDim2.fromScale(1, 1), Font = Enum.Font.GothamBold, TextSize = 11,
                TextXAlignment = Enum.TextXAlignment.Center, Parent = box,
            })

            local picked = {}
            if props.multiSelect then
                for _, item in ipairs(props.value or {}) do picked[item] = true end
            elseif props.value then
                picked[props.value] = true
            end

            local open = false
            local optionButtons = {}
            local function selection()
                local list = {}
                for _, item in ipairs(props.options) do
                    if picked[item] then table.insert(list, item) end
                end
                return list
            end
            local function draw()
                local list = selection()
                shown.Text = #list > 0 and table.concat(list, ", ") or "Chưa chọn"
                for item, option in pairs(optionButtons) do
                    option.BackgroundColor3 = picked[item] and THEME.accent or THEME.box
                end
                arrow.Text = open and "^" or "v"
                frame.Size = UDim2.new(1, -8, 0, open and (34 + #props.options * 28 + 4) or 34)
            end

            local header = button({ Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1, Parent = frame })
            hook(header.Activated, function()
                open = not open
                draw()
            end)

            for index, item in ipairs(props.options) do
                local option = round(button({
                    Position = UDim2.fromOffset(10, 34 + (index - 1) * 28),
                    Size = UDim2.new(1, -20, 0, 24), Text = item, TextSize = 11, Parent = frame,
                }), 6)
                optionButtons[item] = option
                hook(option.Activated, function()
                    if props.multiSelect then
                        picked[item] = not picked[item] or nil
                        draw()
                        fire(props.callback, selection())
                    else
                        table.clear(picked)
                        picked[item] = true
                        open = false
                        draw()
                        fire(props.callback, item)
                    end
                end)
            end
            draw()
        end

        return tab
    end

    return window
end

window = createHub({
    name = "Regving",
    subtitle = "Blox Fruits - Auto Farm & Level 3000",
    onClose = function() Cleanup() end,
})

local mainTab = window:CreateTab({ name = "Main Farm", icon = 6023426915 })
local serverTab = window:CreateTab({ name = "Server Hop", icon = 6027356377 })
local visualTab = window:CreateTab({ name = "Visual", icon = 6023426920 })
local miscTab = window:CreateTab({ name = "Misc", icon = 93364949241311 })

local UserInputService = game:GetService("UserInputService")
local homePosition = nil
local farmEnabled, farmMethod = false, "Level"
local stopOtherModes = {} -- ham tat Raid / Dao rong / Noel khi bat Start Farm

local function applyFarm()
    Settings.AutoFarm = farmEnabled and farmMethod == "Level"
    Settings.AutoAttack = farmEnabled and farmMethod == "Nearest"
    holdCFrame = nil

    local char = Plr.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    local root = char and char:FindFirstChild("HumanoidRootPart")
    if Settings.AutoAttack then
        homePosition = root and root.Position
    else
        if targetHighlight then targetHighlight.Enabled = false end
        if hum and root then hum:MoveTo(root.Position) end
    end
end

-- Main Farm
local farmToggle = mainTab:CreateToggle({
    name = "Start Farm (RightCtrl)",
    value = false,
    flag = "StartFarm",
    callback = function(value)
        farmEnabled = value
        if value then
            for _, stop in ipairs(stopOtherModes) do stop() end
        end
        applyFarm()
    end,
})

local attackStatus = mainTab:CreateText({ name = "Trạng thái", text = "Đang tắt" })

mainTab:CreateDropdown({
    name = "Tự chọn vũ khí",
    options = { "Đang cầm", "Melee (võ)", "Sword (kiếm)", "Blox Fruit (trái)", "Gun (súng)" },
    value = "Đang cầm",
    flag = "WeaponType",
    callback = function(value) Settings.WeaponType = value or "Đang cầm" end,
})

track(UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if not gameProcessed and input.KeyCode == Enum.KeyCode.RightControl then
        farmToggle:Set(not farmEnabled)
    end
end))

-- Server Hop
local function notify(content)
    if window then window:Notify({ title = "Regving", content = content }) end
end

serverTab:CreateButton({
    name = "Server Hop (Đổi Server)",
    callback = function()
        local success, body = pcall(function()
            return HttpService:JSONDecode(game:HttpGet("https://games.roblox.com/v1/games/" .. game.PlaceId .. "/servers/Public?sortOrder=Asc&limit=100"))
        end)
        if not success or type(body) ~= "table" or type(body.data) ~= "table" then
            notify("Không lấy được danh sách server")
            return
        end

        local servers = {}
        for _, s in ipairs(body.data) do
            if type(s) == "table" and type(s.playing) == "number" and type(s.maxPlayers) == "number"
                and s.playing < s.maxPlayers and s.id ~= game.JobId then
                table.insert(servers, s.id)
            end
        end
        if #servers == 0 then
            notify("Không có server khác còn chỗ")
            return
        end

        local sent, sendError = pcall(function()
            TeleportService:TeleportToPlaceInstance(game.PlaceId, servers[math.random(1, #servers)], Plr)
        end)
        if not sent then notify("Teleport lỗi: " .. tostring(sendError)) end
    end,
})

serverTab:CreateButton({
    name = "Rejoin Server",
    callback = function()
        local sent, sendError = pcall(function()
            TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, Plr)
        end)
        if not sent then notify("Teleport lỗi: " .. tostring(sendError)) end
    end,
})

-- Visual
visualTab:CreateToggle({
    name = "Tô viền mục tiêu (Nearest)",
    value = true,
    flag = "Highlight",
    callback = function(value) Settings.Highlight = value end,
})

-- Misc
miscTab:CreateButton({
    name = "Copy Server ID",
    callback = function()
        if type(setclipboard) == "function" then
            setclipboard(game.JobId)
            window:Notify({ title = "Regving", content = "Đã copy Server ID" })
        else
            window:Notify({ title = "Regving", content = "Executor không có setclipboard" })
        end
    end,
})

miscTab:CreateButton({
    name = "Copy vị trí",
    callback = function()
        local char = Plr.Character
        local root = char and char:FindFirstChild("HumanoidRootPart")
        if not root then
            notify("Chưa có nhân vật")
            return
        end
        local p = root.Position
        local text = string.format("CFrame.new(%.2f, %.2f, %.2f)", p.X, p.Y, p.Z)
        if type(setclipboard) == "function" then
            setclipboard(text)
            notify("Đã copy " .. text)
        else
            print("[Regving] " .. text)
            notify("Đã in vị trí ra console")
        end
    end,
})

miscTab:CreateSection({ name = "Settings" })

miscTab:CreateDropdown({
    name = "Select Farm Method",
    options = { "Level", "Nearest" },
    value = "Level",
    flag = "FarmMethod",
    callback = function(value)
        farmMethod = value or "Level"
        applyFarm()
    end,
})

miscTab:CreateToggle({
    name = "Auto M1",
    value = false,
    flag = "AutoM1",
    callback = function(value) Settings.AutoM1 = value end,
})

miscTab:CreateDropdown({
    name = "Select Skills",
    options = { "X", "C", "Z", "F", "V" },
    multiSelect = true,
    value = {},
    flag = "Skills",
    callback = function(value) Settings.Skills = value or {} end,
})

miscTab:CreateSlider({
    name = "Farm Distance",
    range = {5, 30},
    increment = 1,
    value = 13,
    flag = "FarmDistance",
    callback = function(value) Settings.FarmDistance = value end,
})

miscTab:CreateSlider({
    name = "Tween Speed",
    range = {50, 200},
    increment = 10,
    value = 200,
    flag = "TweenSpeed",
    callback = function(value) Settings.TweenSpeed = value end,
})

miscTab:CreateToggle({
    name = "Bay xuyên tường khi farm",
    value = true,
    flag = "Noclip",
    callback = function(value) Settings.Noclip = value end,
})

miscTab:CreateToggle({
    name = "Auto Skill (chưa chọn thì dùng Z X C V)",
    value = false,
    flag = "AutoSkill",
    callback = function(value) Settings.AutoSkill = value end,
})

miscTab:CreateToggle({
    name = "Auto Haki",
    value = false,
    flag = "AutoHaki",
    callback = function(value) Settings.AutoHaki = value end,
})

-- bật nhiều chế độ cùng lúc: mỗi chế độ đánh theo nhịp riêng, chạy song song
for _, mode in ipairs({ "Slow", "Normal", "Fast" }) do
    miscTab:CreateToggle({
        name = mode .. " Attack",
        value = Settings.AttackModes[mode],
        flag = mode .. "Attack",
        callback = function(value) Settings.AttackModes[mode] = value end,
    })
end

miscTab:CreateToggle({
    name = "Auto Ken (Haki quan sát)",
    value = false,
    flag = "AutoKen",
    callback = function(value) Settings.AutoKen = value end,
})

miscTab:CreateToggle({
    name = "Gom quái (Bring Mobs)",
    value = true,
    flag = "BringMobs",
    callback = function(value) Settings.BringMobs = value end,
})

miscTab:CreateSlider({
    name = "Tầm gom quái",
    range = {50, 400},
    increment = 10,
    value = 400,
    flag = "BringMobsDistance",
    callback = function(value) Settings.BringMobsDistance = value end,
})

miscTab:CreateSection({ name = "Nearest" })

miscTab:CreateSlider({
    name = "Tầm đánh",
    range = {3, 30},
    increment = 1,
    value = 8,
    flag = "AttackRange",
    callback = function(value) Settings.AttackRange = value end,
})

miscTab:CreateSlider({
    name = "Tầm quét",
    range = {25, 500},
    increment = 25,
    value = 100,
    flag = "DetectRange",
    callback = function(value) Settings.DetectRange = value end,
})

miscTab:CreateToggle({
    name = "Auto Air Attack (Đánh trên cao)",
    value = false,
    flag = "AirAttack",
    callback = function(value) Settings.AirAttack = value end,
})

miscTab:CreateSlider({
    name = "Độ cao đánh quái",
    range = {8, 40},
    increment = 1,
    value = 18,
    flag = "AirHeight",
    callback = function(value) Settings.AirHeight = value end,
})

miscTab:CreateToggle({
    name = "Hết quái thì về chỗ cũ",
    value = false,
    flag = "ReturnHome",
    callback = function(value) Settings.ReturnHome = value end,
})

miscTab:CreateSection({ name = "Hub" })

miscTab:CreateButton({
    name = "Unload / Cleanup Hub",
    callback = function()
        Cleanup()
    end,
})

-- [7] CORE AUTOMATION LOOP
local function livingParts(model)
    local hum = model:FindFirstChildOfClass("Humanoid")
    local root = model:FindFirstChild("HumanoidRootPart")
    if hum and root and hum.Health > 0 then
        return hum, root
    end
    return nil
end

-- Chi keo quai ma may nay dang giu quyen vat ly. Keo quai khong so huu chi doi hinh o may ban:
-- server van thay no o cho cu nen don danh khong tru mau.
local pullWarned = false
local function pullMob(mobRoot, cf)
    if type(isnetworkowner) ~= "function" then
        if not pullWarned then
            pullWarned = true
            warn("[Regving] Executor thiếu isnetworkowner: không gom quái để tránh đánh hụt")
        end
        return
    end
    local ok, owned = pcall(isnetworkowner, mobRoot)
    if ok and owned then
        mobRoot.CFrame = cf
        mobRoot.AssemblyLinearVelocity = Vector3.zero
    end
end

local function isQuestMob(model)
    return model.Name == Mon or string.sub(model.Name, 1, #Mon + 2) == Mon .. " ["
end

-- gia dinh: Tool.ToolTip cua game la "Melee", "Sword", "Blox Fruit" hoac "Gun"
local WEAPON_TOOLTIP = {
    ["Melee (võ)"] = "Melee",
    ["Sword (kiếm)"] = "Sword",
    ["Blox Fruit (trái)"] = "Blox Fruit",
    ["Gun (súng)"] = "Gun",
}
local missingWeaponWarned = nil

local function equipTool(char, hum)
    local wanted = WEAPON_TOOLTIP[Settings.WeaponType]
    local function matches(tool)
        return tool:IsA("Tool") and (not wanted or tool.ToolTip == wanted)
    end

    for _, tool in ipairs(char:GetChildren()) do
        if matches(tool) then return tool end
    end
    local backpack = Plr:FindFirstChild("Backpack")
    if backpack then
        if not wanted then
            -- tay khong: uu tien vu khi, tranh cam nham vat pham
            for _, kind in ipairs({ "Melee", "Sword", "Blox Fruit", "Gun" }) do
                for _, tool in ipairs(backpack:GetChildren()) do
                    if tool:IsA("Tool") and tool.ToolTip == kind then
                        hum:EquipTool(tool)
                        return tool
                    end
                end
            end
        end
        for _, tool in ipairs(backpack:GetChildren()) do
            if matches(tool) then
                hum:EquipTool(tool)
                return tool
            end
        end
    end

    if wanted and missingWeaponWarned ~= wanted then
        missingWeaponWarned = wanted
        warn("[Regving] Không tìm thấy vũ khí loại " .. wanted)
    end
    return nil
end

local clickWarned = false

local function clickM1(tool)
    tool:Activate()
    -- cach thu them: gia lap click chuot that o mep phai man hinh (tranh bang hub o giua)
    if Settings.RealClick and not Settings.AuraPause then
        local sent, sendError = pcall(function()
            local view = Workspace.CurrentCamera.ViewportSize
            local vim = game:GetService("VirtualInputManager")
            vim:SendMouseButtonEvent(view.X * 0.85, view.Y * 0.4, 0, true, game, 1)
            vim:SendMouseButtonEvent(view.X * 0.85, view.Y * 0.4, 0, false, game, 1)
        end)
        if not sent and not clickWarned then
            clickWarned = true
            warn("[Regving] click that: " .. tostring(sendError))
        end
    end
    -- gia lap them click chuot trai, phong khi game doc input thay vi Tool.Activated
    local clicked, clickError = pcall(function()
        local virtualUser = game:GetService("VirtualUser")
        virtualUser:CaptureController()
        virtualUser:ClickButton1(Vector2.new(0, 0))
    end)
    if not clicked and not clickWarned then
        clickWarned = true
        warn("[Regving] M1: " .. tostring(clickError))
    end
end

local ATTACK_INTERVAL = { Slow = 0.5, Normal = 0.2, Fast = 0.1 }
local lastHaki, lastSkill, skillIndex = 0, 0, 0

-- farm / nearest / Auto M1 goi attackM1 de yeu cau danh; moi che do co vong lap rieng
local attackTool, attackUntil = nil, 0

local function attackM1(tool)
    attackTool, attackUntil = tool, os.clock() + 0.8
end

local function modeActive(mode)
    local modes = Settings.AttackModes
    if modes.Slow or modes.Normal or modes.Fast then return modes[mode] end
    return mode == "Normal" -- tat het thi danh Normal
end

for mode, interval in pairs(ATTACK_INTERVAL) do
    task.spawn(function()
        while running do
            local tool = attackTool
            if modeActive(mode) and tool and os.clock() < attackUntil and tool.Parent == Plr.Character then
                local ok, err = pcall(clickM1, tool)
                if not ok then warn("[Regving] " .. mode .. " attack: " .. tostring(err)) end
            end
            task.wait(interval)
        end
    end)
end

local function attackInterval()
    return 0.1 -- nhip kiem tra cua farm; toc do danh do cac vong lap tren quyet dinh
end

local function keepHaki(char)
    if Settings.AutoHaki and not char:FindFirstChild("HasBuso") and os.clock() - lastHaki >= 3 then
        lastHaki = os.clock()
        task.spawn(pcall, invokeCommF, "Buso")
    end
end

local function useNextSkill()
    local skills = Settings.Skills
    if #skills == 0 and Settings.AutoSkill then skills = { "Z", "X", "C", "V" } end
    local count = #skills
    if count == 0 or os.clock() - lastSkill < 1 then return end
    lastSkill = os.clock()
    skillIndex = skillIndex % count + 1
    local key = Enum.KeyCode[skills[skillIndex]]
    task.spawn(function()
        local sent, sendError = pcall(function()
            local input = game:GetService("VirtualInputManager")
            input:SendKeyEvent(true, key, false, game)
            task.wait(0.05)
            input:SendKeyEvent(false, key, false, game)
        end)
        if not sent then warn("[Regving] skill: " .. tostring(sendError)) end
    end)
end

local function findTarget(enemiesFolder, fromPosition)
    local best, bestDistance = nil, math.huge
    for _, enemy in ipairs(enemiesFolder:GetChildren()) do
        if isQuestMob(enemy) then
            local _, enemyRoot = livingParts(enemy)
            if enemyRoot then
                local distance = (enemyRoot.Position - fromPosition).Magnitude
                if distance < bestDistance then
                    best, bestDistance = enemyRoot, distance
                end
            end
        end
    end
    return best
end

local function bringMobs(enemiesFolder, targetRoot)
    for _, enemy in ipairs(enemiesFolder:GetChildren()) do
        if isQuestMob(enemy) then
            local _, enemyRoot = livingParts(enemy)
            if enemyRoot and enemyRoot ~= targetRoot
                and (enemyRoot.Position - targetRoot.Position).Magnitude <= Settings.BringMobsDistance then
                pullMob(enemyRoot, targetRoot.CFrame)
            end
        end
    end
end

local acceptedQuest = nil -- "TenQuest:so" script da nhan
local lastFarWarn = 0
local acceptedAt = 0
local questGuiSeen = false -- true khi da tung doc duoc bang quest tren man hinh
local questGuiWorks = false -- da doc duoc bang quest it nhat mot lan trong phien nay
local foreignAbandons = 0 -- so lan thu huy quest khong do script nhan
local lastQuestVisibleAt = 0
local QUEST_GUI_GRACE = 5 -- bo qua nhung lan bang quest an/tai cham ngan
local questKills = 0
local watchedMobs = {} -- [Humanoid] = true, quai quest dang theo doi
local lastSeenMob = {} -- [ten quai] = Vector3
local QUEST_TIMEOUT = 150 -- khong doc duoc bang quest thi quay lai NPC sau ngan nay giay

local function countQuestKills(enemiesFolder)
    for humanoid in pairs(watchedMobs) do
        if humanoid.Health <= 0 then
            questKills = questKills + 1
            watchedMobs[humanoid] = nil
        end
    end
    for _, enemy in ipairs(enemiesFolder:GetChildren()) do
        local humanoid, enemyRoot = livingParts(enemy)
        if humanoid and isQuestMob(enemy) then
            watchedMobs[humanoid] = true
            lastSeenMob[Mon] = enemyRoot.Position
        end
    end
end

-- quai chua duoc nap vao Workspace thuong nam trong ReplicatedStorage (gia dinh)
local function storedMobPosition()
    for _, object in ipairs(ReplicatedStorage:GetChildren()) do
        if object:IsA("Model") and isQuestMob(object) then
            local mobRoot = object:FindFirstChild("HumanoidRootPart")
            if mobRoot then return mobRoot.Position end
        end
    end
    return nil
end

local function farmStep()
    if xmasActive then return end
    CheckQuest()
    if Mon == "" then
        holdCFrame = nil
        farmPhase = ""
        return
    end

    local char = Plr.Character
    if not char then return end
    local hum, root = livingParts(char)
    if not hum then
        holdCFrame = nil
        return
    end

    keepHaki(char)

    -- dao ngam / dao troi can cong dich chuyen: bay thang qua xa de bi kick
    local questGap = (CFrameQuest.Position - root.Position).Magnitude
    if questGap > 30000 then
        holdCFrame = nil
        if os.clock() - lastFarWarn > 15 then
            lastFarWarn = os.clock()
            notify("Đảo quest quá xa, hãy tự đi qua cổng tới đảo đó")
        end
        return
    end

    local tool = equipTool(char, hum)

    local mainGui = playerGui:FindFirstChild("Main")
    local questGui = mainGui and mainGui:FindFirstChild("Quest")
    local wantedQuest = NameQuest .. ":" .. LevelQuest
    if not (questGui and questGui.Visible) then foreignAbandons = 0 end
    -- quest script khong nhan (nhan tay, chay lai script) cung phai huy; thu toi da 2 lan
    local foreign = not acceptedQuest and foreignAbandons < 2
    if questGui and questGui.Visible and (foreign or (acceptedQuest and acceptedQuest ~= wantedQuest)) then
        holdCFrame = nil
        if foreign then foreignAbandons = foreignAbandons + 1 end
        invokeCommF("AbandonQuest")
        acceptedQuest = nil
        task.wait(0.4)
        return
    end

    local questShown = questGui ~= nil and questGui.Visible
    if questShown then
        questGuiSeen, questGuiWorks = true, true
        lastQuestVisibleAt = os.clock()
    end

    local hasQuest = questShown
    if not hasQuest and acceptedQuest == wantedQuest then
        if questGuiSeen then
            -- Bang quest co the an tam thoi khi respawn/tai UI; khong bay ve NPC ngay lap tuc.
            hasQuest = os.clock() - lastQuestVisibleAt < QUEST_GUI_GRACE
        elseif questGuiWorks then
            -- bang quest doc duoc ma sau khi nhan khong hien: coi nhu nhan hut, nhan lai
            hasQuest = os.clock() - acceptedAt < QUEST_GUI_GRACE
        else
            -- Executor/game khong doc duoc bang quest: tam tin vao lan nhan vua roi.
            hasQuest = (not questAmount or questKills < questAmount)
                and os.clock() - acceptedAt < QUEST_TIMEOUT
        end
    end

    if not hasQuest then
        holdCFrame = CFrameQuest
        farmPhase = "bay đến NPC"
        if (CFrameQuest.Position - root.Position).Magnitude <= 20 then
            if not Settings.AutoFarm or xmasActive then return end
            local reply = invokeCommF("StartQuest", NameQuest, LevelQuest)
            farmPhase = "đã gửi nhận quest (" .. tostring(reply) .. ")"
            acceptedQuest, acceptedAt, questKills = wantedQuest, os.clock(), 0
            questGuiSeen, lastQuestVisibleAt = false, 0
            table.clear(watchedMobs)
            task.wait(0.4)
        end
        return
    end

    -- the toggle may have been switched off while this step was waiting
    if not Settings.AutoFarm or xmasActive then return end

    local enemiesFolder = Workspace:FindFirstChild("Enemies")
    if enemiesFolder then countQuestKills(enemiesFolder) end
    local targetRoot = enemiesFolder and findTarget(enemiesFolder, root.Position)
    local offset = Vector3.new(0, Settings.FarmDistance, 0)

    if not targetRoot then
        local spot = storedMobPosition() or lastSeenMob[Mon] or (CFrameMon and CFrameMon.Position)
        if spot then
            holdCFrame = CFrame.new(spot + offset)
            farmPhase = "bay đến bãi quái, chờ quái hiện"
        else
            holdCFrame = nil -- tha cho nguoi choi tu di toi bai quai
            farmPhase = "không tìm ra bãi " .. Mon .. ", hãy đi tới gần"
        end
        return
    end
    farmPhase = "đang đánh"

    holdCFrame = CFrame.new(targetRoot.Position + offset)
    if Settings.BringMobs then
        bringMobs(enemiesFolder, targetRoot)
    end
    if tool and tool.Parent == char then
        attackM1(tool)
        if (targetRoot.Position - root.Position).Magnitude <= Settings.FarmDistance + 10 then
            useNextSkill()
        end
    end
end

track(RunService.Heartbeat:Connect(function(deltaTime)
    if not (Settings.AutoFarm or xmasActive or Settings.Hover or Settings.Raid or Settings.Seek) or not holdCFrame then return end
    local char = Plr.Character
    local root = char and char:FindFirstChild("HumanoidRootPart")
    if root then
        local goal = holdCFrame.Position
        local flat = Vector3.new(goal.X - root.Position.X, 0, goal.Z - root.Position.Z)
        if Settings.Noclip and flat.Magnitude > 40 then
            goal = goal + Vector3.new(0, Settings.FlyHeight, 0)
        end
        local offset = goal - root.Position
        local step = Settings.TweenSpeed * deltaTime
        if offset.Magnitude > step then
            root.CFrame = CFrame.new(root.Position + offset.Unit * step)
        else
            root.CFrame = CFrame.new(goal) * holdCFrame.Rotation
        end
        root.AssemblyLinearVelocity = Vector3.zero
    end
end))

-- Stepped chay truoc buoc vat ly, nen phai tat va cham o day moi frame
track(RunService.Stepped:Connect(function()
    local char = Plr.Character
    if not (Settings.Noclip and (Settings.AutoFarm or xmasActive or Settings.Hover or Settings.Raid or Settings.Seek) and holdCFrame and char) then
        if next(noclipParts) then restoreCollision() end
        return
    end
    for _, part in ipairs(char:GetDescendants()) do
        if part:IsA("BasePart") and part.CanCollide then
            noclipParts[part] = true
            part.CanCollide = false
        end
    end
end))

task.spawn(function()
    while running do
        local delaySeconds = attackInterval()
        if Settings.AutoFarm and not xmasActive then
            local stepOk, stepError = pcall(farmStep)
            if not stepOk then
                holdCFrame = nil
                warn("[Regving] " .. tostring(stepError))
                delaySeconds = 1
            end
        end
        task.wait(delaySeconds)
    end
end)

-- Auto M1 rieng, chi chay khi khong farm (farm da tu danh)
task.spawn(function()
    while running do
        if Settings.AutoM1 and not Settings.AutoFarm and not Settings.AutoAttack and not xmasActive then
            local stepOk, stepError = pcall(function()
                local char = Plr.Character
                local hum = char and char:FindFirstChildOfClass("Humanoid")
                if not hum or hum.Health <= 0 then return end
                local tool = equipTool(char, hum)
                if tool then attackM1(tool) end
            end)
            if not stepOk then warn("[Regving] M1: " .. tostring(stepError)) end
        end
        task.wait(attackInterval())
    end
end)

-- [8] AUTO ATTACK QUÁI GẦN NHẤT (Auto Farm được ưu tiên khi cả hai cùng bật)
targetHighlight = Instance.new("Highlight")
targetHighlight.FillTransparency = 0.7
targetHighlight.OutlineColor = Color3.fromRGB(255, 255, 255)
targetHighlight.Enabled = false
targetHighlight.Parent = Workspace

local attackTarget = nil
local lastScan, lastAttack = 0, 0
local shownStatus = "Đang tắt"

local function showStatus(text)
    if text ~= shownStatus then
        shownStatus = text
        attackStatus:Set(text)
    end
end

local function nearestEnemy(fromPosition)
    local enemiesFolder = Workspace:FindFirstChild("Enemies")
    if not enemiesFolder then return nil end

    local best, bestDistance = nil, Settings.DetectRange
    for _, enemy in ipairs(enemiesFolder:GetChildren()) do
        local _, enemyRoot = livingParts(enemy)
        if enemyRoot then
            local distance = (enemyRoot.Position - fromPosition).Magnitude
            if distance < bestDistance then
                best, bestDistance = enemy, distance
            end
        end
    end
    return best
end

track(RunService.Heartbeat:Connect(function()
    if not targetHighlight then return end
    if xmasActive or Settings.Raid or Settings.Seek or (Settings.Hover and not Settings.AutoFarm) then
        targetHighlight.Enabled = false
        return
    end

    local char = Plr.Character
    local hum, root = nil, nil
    if char then hum, root = livingParts(char) end

    if not Settings.AutoAttack or Settings.AutoFarm or not hum then
        targetHighlight.Enabled = false
        attackTarget = nil
        if Settings.AutoFarm then
            if Mon ~= "" then
                showStatus(string.format("Lv %s: %s (%s) | %s", tostring(currentLevel), Mon, questSource, farmPhase))
            else
                showStatus("Chưa có dữ liệu quest cho level " .. tostring(currentLevel or "?"))
            end
        elseif not Settings.AutoAttack then
            showStatus("Đang tắt")
        else
            showStatus("Chờ hồi sinh...")
        end
        return
    end
    homePosition = homePosition or root.Position
    keepHaki(char)

    -- quét và ra lệnh di chuyển 10 lần mỗi giây
    local now = os.clock()
    local scan = now - lastScan >= 0.1
    if scan then
        lastScan = now
        attackTarget = nearestEnemy(root.Position)
    end

    local enemyHum, enemyRoot = nil, nil
    if attackTarget and attackTarget.Parent then
        enemyHum, enemyRoot = livingParts(attackTarget)
    end

    targetHighlight.Adornee = enemyRoot and attackTarget or nil
    targetHighlight.Enabled = Settings.Highlight and enemyRoot ~= nil

    if not enemyRoot then
        showStatus("Không thấy quái")
        if scan and Settings.ReturnHome and (root.Position - homePosition).Magnitude > 4 then
            hum:MoveTo(homePosition)
        end
        return
    end

    if scan and Settings.BringMobs then
        for _, other in ipairs(attackTarget.Parent:GetChildren()) do
            if other ~= attackTarget and other.Name == attackTarget.Name then
                local _, otherRoot = livingParts(other)
                if otherRoot
                    and (otherRoot.Position - enemyRoot.Position).Magnitude <= Settings.BringMobsDistance then
                    pullMob(otherRoot, enemyRoot.CFrame)
                end
            end
        end
    end

    local distance = (enemyRoot.Position - root.Position).Magnitude
    local horizontalOffset = Vector3.new(
        enemyRoot.Position.X - root.Position.X,
        0,
        enemyRoot.Position.Z - root.Position.Z
    )
    if scan then
        showStatus(string.format("%s | %d HP | %d studs",
            attackTarget.Name, math.ceil(enemyHum.Health), math.floor(distance)))
    end

    if Settings.AirAttack then
        -- Giữ nhân vật ở phía trên mục tiêu và nhìn xuống mục tiêu.
        local airPosition = enemyRoot.Position + Vector3.new(0, Settings.AirHeight, 0)
        root.CFrame = CFrame.lookAt(airPosition, enemyRoot.Position)
        root.AssemblyLinearVelocity = Vector3.zero
    elseif horizontalOffset.Magnitude > Settings.AttackRange then
        if scan then hum:MoveTo(enemyRoot.Position) end
        return
    end

    if not Settings.AirAttack then
        local lookAt = Vector3.new(enemyRoot.Position.X, root.Position.Y, enemyRoot.Position.Z)
        if (lookAt - root.Position).Magnitude > 0.1 then
            root.CFrame = CFrame.lookAt(root.Position, lookAt)
        end
    end

    if now - lastAttack >= attackInterval() then
        lastAttack = now
        local tool = equipTool(char, hum)
        if tool and tool.Parent == char then
            attackM1(tool)
            useNextSkill()
        end
    end
end))

-- [9] ESP: QUAI, TRAI AC QUY, NGUOI CHOI, DAO
local espMobs, espFruits = false, false
local espPlayers, espIslands = false, false

visualTab:CreateToggle({
    name = "ESP Người chơi",
    value = false,
    flag = "EspPlayers",
    callback = function(value) espPlayers = value end,
})

visualTab:CreateToggle({
    name = "ESP Đảo",
    value = false,
    flag = "EspIslands",
    callback = function(value) espIslands = value end,
})

visualTab:CreateToggle({
    name = "ESP Quái",
    value = false,
    flag = "EspMobs",
    callback = function(value) espMobs = value end,
})

visualTab:CreateToggle({
    name = "ESP Trái ác quỷ",
    value = false,
    flag = "EspFruits",
    callback = function(value) espFruits = value end,
})

local function createEspLabel(part, color)
    local gui = Instance.new("BillboardGui")
    gui.Name = "regving_esp"
    gui.ResetOnSpawn = false
    gui.AlwaysOnTop = true
    gui.Size = UDim2.fromOffset(200, 34)
    gui.StudsOffset = Vector3.new(0, 3, 0)
    gui.Adornee = part

    local label = Instance.new("TextLabel")
    label.Name = "Text"
    label.Size = UDim2.fromScale(1, 1)
    label.BackgroundTransparency = 1
    label.Font = Enum.Font.GothamBold
    label.TextSize = 12
    label.TextColor3 = color
    label.TextStrokeTransparency = 0.3
    label.Parent = gui

    gui.Parent = playerGui
    return gui
end

local function updateEsp()
    local char = Plr.Character
    local root = char and char:FindFirstChild("HumanoidRootPart")
    local seen = {}

    local function show(object, part, color, text)
        seen[object] = true
        local gui = espLabels[object]
        if not gui or not gui.Parent then
            if gui then gui:Destroy() end
            gui = createEspLabel(part, color)
            espLabels[object] = gui
        end
        gui.Adornee = part
        if root then
            text = string.format("%s [%d studs]", text, math.floor((part.Position - root.Position).Magnitude))
        end
        gui.Text.Text = text
    end

    local enemiesFolder = espMobs and Workspace:FindFirstChild("Enemies")
    if enemiesFolder then
        for _, enemy in ipairs(enemiesFolder:GetChildren()) do
            local hum, enemyRoot = livingParts(enemy)
            if hum then
                show(enemy, enemyRoot, Color3.fromRGB(255, 90, 90),
                    string.format("%s | %d HP", enemy.Name, math.ceil(hum.Health)))
            end
        end
    end

    if espFruits then
        -- gia dinh: trai roi la Tool/Model nam truc tiep trong Workspace, ten co chu "Fruit"
        for _, object in ipairs(Workspace:GetChildren()) do
            if (object:IsA("Tool") or object:IsA("Model"))
                and string.find(object.Name, "Fruit", 1, true)
                and not object:FindFirstChildOfClass("Humanoid") then
                local part = object:FindFirstChild("Handle")
                if not part or not part:IsA("BasePart") then
                    part = object:FindFirstChildWhichIsA("BasePart", true)
                end
                if part then
                    show(object, part, Color3.fromRGB(120, 255, 140), object.Name)
                end
            end
        end
    end

    if espPlayers then
        for _, player in ipairs(Players:GetPlayers()) do
            local character = player ~= Plr and player.Character
            local hum, playerRoot = nil, nil
            if character then hum, playerRoot = livingParts(character) end
            if hum then
                local data = player:FindFirstChild("Data")
                local level = data and data:FindFirstChild("Level")
                local text = string.format("%s | Lv %s | %d HP", player.DisplayName,
                    level and tostring(level.Value) or "?", math.ceil(hum.Health))
                show(character, playerRoot, player.TeamColor.Color, text)
                espLabels[character].Text.TextColor3 = player.TeamColor.Color
            end
        end
    end

    if espIslands then
        local origin = Workspace:FindFirstChild("_WorldOrigin")
        local locations = origin and origin:FindFirstChild("Locations")
        for _, place in ipairs(locations and locations:GetChildren() or {}) do
            if place:IsA("BasePart") and place.Name ~= "Sea" then
                show(place, place, Color3.fromRGB(120, 190, 255), place.Name)
            end
        end
    end

    for object, gui in pairs(espLabels) do
        if not seen[object] then
            gui:Destroy()
            espLabels[object] = nil
        end
    end
end

task.spawn(function()
    while running do
        local updated, updateError = pcall(updateEsp)
        if not updated then warn("[Regving] ESP: " .. tostring(updateError)) end
        task.wait(0.2)
    end
end)

-- [10] DUNG TREN NUOC
-- Gia dinh (cach cac script cong khai thuong dung, CHUA kiem chung):
-- Workspace.Map["WaterBase-Plane"] cao 80, keo len 112 thi mat va cham ngang mat nuoc.
local WATER_HEIGHT = 112

local function applyWaterWalk()
    if not Settings.WaterWalk then
        restoreWater()
        return true
    end
    local map = Workspace:FindFirstChild("Map")
    local plane = map and map:FindFirstChild("WaterBase-Plane")
    if not plane or not plane:IsA("BasePart") then return false end
    if plane ~= waterPart then
        restoreWater()
        waterPart, waterOriginalSize = plane, plane.Size
    end
    plane.Size = Vector3.new(waterOriginalSize.X, WATER_HEIGHT, waterOriginalSize.Z)
    return true
end

visualTab:CreateToggle({
    name = "Đứng trên nước",
    value = false,
    flag = "WaterWalk",
    callback = function(value)
        Settings.WaterWalk = value
        if not applyWaterWalk() then notify("Không tìm thấy WaterBase-Plane") end
    end,
})

task.spawn(function()
    while running do
        if Settings.WaterWalk then pcall(applyWaterWalk) end
        task.wait(1)
    end
end)

-- [11] SỰ KIỆN GIÁNG SINH 2026
-- Luật chơi theo nguồn công khai (12/2026), CHƯA kiểm chứng trong game: nói chuyện với Santa Claus
-- ở North Pole, nhận 8 quà, nhảy xuống ống khói, đứng vào vòng trắng, bấm Interact, giao quà,
-- rồi đi vào lò sưởi để lên lại mái. Một số nhà có nhiệm vụ riêng hoặc quái. "Trade stockings"
-- đổi 10 Stocking lấy đợt mới.
-- Tên object trong game chưa được đo; mọi giả định nằm trong bảng XMAS.
local function getRoot()
    local char = Plr.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not hum or hum.Health <= 0 then return nil end
    return char:FindFirstChild("HumanoidRootPart"), hum
end

local function setupXmas()
    local XMAS = {
        santaName = "santaclaus",   -- đoán theo tên hiển thị; "Santa Claws" là shop, không khớp
        chimneyWord = "chimney",    -- đoán
        elfWord = "elf",            -- quái có chữ Elf trong Workspace.Enemies
        bossWord = "krampus",
        interactText = "interact",
        scanRadius = 1500,
        maxTravel = 30000,          -- cùng giới hạn với farm quest
        dropHeight = 6,
        dropWait = 3,
        minFall = 4,
        batchSize = 8,
        batchPeriod = 1800,         -- đợt mới lúc :00 và :30 (một nguồn công khai)
        dropTolerance = 1.5,        -- lệch ngang tối đa khi thả xuống ống khói
        houseTime = 20,             -- giây tối đa để giao trong một nhà
        npcRange = 80,              -- bán kính ngang tìm NPC quanh điểm rơi (chưa đo)
        npcReach = 5,               -- khoảng cách ngang coi như đã đứng cạnh NPC
        npcMoveTime = 10,           -- giây tối đa để đi tới một NPC
        npcHop = 30,                -- bay mỗi đoạn tối đa; phải < 40 để Heartbeat không nâng FlyHeight
        npcMarkWords = { "gift", "present", "!" }, -- chữ trên đầu NPC đang chờ quà (đoán)
        npcHeight = 12,             -- lệch độ cao tối đa, tránh lấy NPC trên mái (chưa đo)
        npcTries = 2,               -- số lần thử mở hội thoại với mỗi NPC
        npcSteps = 5,               -- số bước hội thoại tối đa mỗi lần
        -- tên NPC lấy từ hướng dẫn công khai (nerdschalk, patchnaut, 26/12/2026); tên object CHƯA đo
        npcWords = { "jingle", "zer0", "inspector", "mrs.snowman", "tyrant", "dealer", "spinner" },
        -- nút không bao giờ bấm khi phải đoán lựa chọn hội thoại (so khớp nguyên chữ)
        dismissTexts = { x = true, no = true, close = true, back = true, exit = true },
        -- tất cả chuỗi dưới đây là đoán, chưa đo trong game
        poleWords = { "northpole", "christmas" },
        ringWords = { "circle", "marker" },
        exitWord = "fireplace",
        boxWords = { "giftbox", "presentbox" },
        santaOptions = { "gift", "deliver", "present", "accept", "yes" },
        -- "special delivery" và "all done here" lấy từ bài hướng dẫn công khai, chưa đo
        houseOptions = { "special delivery", "give", "hand", "gift", "present", "deliver", "here", "yes", "ok" },
        doneText = "all done here",
        boxEnemies = { "boxed snowman", "present goon", "runaway elf" },
        vaseWord = "vase",          -- nhà có quản gia: đánh bình để đánh lạc hướng
        cannonWord = "cannon",      -- nhà đại bác: ngắm chữ X đỏ trên quả cầu tuyết, bắn 3 phát
        globeWord = "globe",
        dealerWord = "boatdealer",
        cannonShots = 8,            -- bấm dư để bù phát trượt / hồi chiêu (chưa đo)
        stoneWord = "stonemygame",  -- nhà xích: né vùng đỏ mới hiện dưới sàn
        stoneTime = 45,             -- giây chờ "All done here" trong nhà này
        dodgeMargin = 3,
        treeElfName = "treeelf",
        treeOptions = { "stocking", "ornament", "decorate", "give", "yes" },
        portalWord = "portal",
        fruitEnd = 1798340400,      -- 27/12/2026 03:00 UTC, theo nguồn công khai
        tradeOptions = { "trade stocking" },
        confirmOptions = { "yes", "confirm" },
        neverClick = { "robux", "r$", "buy", "purchase", "shop", "pass", "stocking", "leave", "no thanks", "cancel" },
    }

    local tab = window:CreateTab({ name = "Giáng sinh", icon = 6023426915 })
    local status = tab:CreateText({ name = "Trạng thái", text = "Đang tắt" })
    local counter = tab:CreateText({ name = "Đợt quà", text = "Chưa giao" })

    local enabled = { claim = false, deliver = false, trade = false, summon = false, fruit = false, elf = false, boss = false, box = false }
    local token, working = 0, false
    local talkEnabled = true -- tự tương tác với NPC trong nhà
    local nextBatch, sentInBatch = 0, 0
    local unsureInBatch, batchWindow, retryAt = 0, nil, 0
    local RETRY_ROUND_DELAY = 60
    local tried = {}      -- [khóa ống khói] = số lần đã thử trong đợt (2 = bỏ qua)
    local attempts = setmetatable({}, { __mode = "k" }) -- [hộp/quà] = số lần đã thử
    local claimed, lastTrade, lastSummon, fruitHour = false, 0, 0, 0
    local lastClaimAttempt = 0
    local CLAIM_RETRY_DELAY = 45
    local elfTurn, lastElfSpot = false, nil -- xen ke giao qua va danh Elf; cho gap Elf lan cuoi

    local function report(text) status:Set(text) end

    -- chay fn trong luc Kill Aura tam dung (khong de no cam lai vu khi giua hoi thoai)
    local function quietly(fn, ...)
        Settings.AuraPause = true
        local results = table.pack(pcall(fn, ...))
        Settings.AuraPause = false
        if not results[1] then error(results[2], 0) end
        return table.unpack(results, 2, results.n)
    end

    local function compact(name) return (string.lower(name):gsub("[%s_]+", "")) end

    local function positionOf(object)
        if not object then return nil end
        if object:IsA("BasePart") then return object.Position end
        if object:IsA("Attachment") then return object.WorldPosition end
        if object:IsA("Model") then return object:GetPivot().Position end
        return positionOf(object.Parent)
    end

    local function active(myToken, feature)
        return running and token == myToken and (not feature or enabled[feature])
    end

    local function release() holdCFrame = nil end

    local function flyTo(myToken, feature, position, timeout, tolerance)
        local root = getRoot()
        if not root or (root.Position - position).Magnitude > XMAS.maxTravel then return false end
        local deadline = os.clock() + (timeout or 60)
        while active(myToken, feature) and os.clock() < deadline do
            root = getRoot()
            if not root then break end
            holdCFrame = CFrame.new(position)
            if (root.Position - position).Magnitude <= (tolerance or 6) then return true end
            task.wait(0.1)
        end
        release()
        return false
    end

    local function walkTo(myToken, position)
        local root, hum = getRoot()
        if not root then return end
        release()
        hum:MoveTo(position)
        local deadline = os.clock() + 4
        while active(myToken) and os.clock() < deadline do
            root = getRoot()
            if not root or (root.Position - position).Magnitude <= 4 then return end
            task.wait(0.1)
        end
    end

    -- [11.2] Tương tác: ProximityPrompt, ClickDetector, nút GUI
    local function firePrompt(prompt)
        if not prompt or not prompt.Parent or not prompt.Enabled then return false end
        if type(fireproximityprompt) == "function" and pcall(fireproximityprompt, prompt) then return true end
        return (pcall(function()
            local vim = game:GetService("VirtualInputManager")
            vim:SendKeyEvent(true, prompt.KeyboardKeyCode, false, game)
            task.wait((prompt.HoldDuration or 0) + 0.1)
            vim:SendKeyEvent(false, prompt.KeyboardKeyCode, false, game)
        end))
    end

    local function nearestPrompt(from, radius)
        local best, bestDistance = nil, radius
        for _, object in ipairs(Workspace:GetDescendants()) do
            if object:IsA("ProximityPrompt") and object.Enabled then
                local pos = positionOf(object.Parent)
                local d = pos and (pos - from).Magnitude
                if d and d < bestDistance then best, bestDistance = object, d end
            end
        end
        return best
    end

    local function isShown(object)
        while object and object ~= playerGui do
            if object:IsA("GuiObject") and not object.Visible then return false end
            if object:IsA("ScreenGui") and (not object.Enabled or object.Name == "regving_gui") then return false end
            object = object.Parent
        end
        return true
    end

    local function findGui(predicate)
        for _, object in ipairs(playerGui:GetDescendants()) do
            if (object:IsA("TextLabel") or object:IsA("TextButton"))
                and predicate(string.lower(object.Text or ""), object) and isShown(object) then
                return object
            end
        end
        return nil
    end

    local function clickGui(object)
        local target = object:IsA("GuiButton") and object or object:FindFirstAncestorWhichIsA("GuiButton")
        if not target then return false end
        return (pcall(function()
            local center = target.AbsolutePosition + target.AbsoluteSize / 2
            local screen = target:FindFirstAncestorOfClass("ScreenGui")
            if screen and not screen.IgnoreGuiInset then
                center = center + game:GetService("GuiService"):GetGuiInset()
            end
            local vim = game:GetService("VirtualInputManager")
            vim:SendMouseButtonEvent(center.X, center.Y, 0, true, game, 1)
            task.wait(0.05)
            vim:SendMouseButtonEvent(center.X, center.Y, 0, false, game, 1)
        end))
    end

    local function clickInteractButton()
        local found = findGui(function(text) return text == XMAS.interactText end)
        return found ~= nil and clickGui(found)
    end

    -- chụp các chữ đang hiện TRƯỚC khi mở hội thoại, để sau đó chỉ bấm nút mới xuất hiện
    local function shownTexts()
        local seen = {}
        findGui(function(text, object) if isShown(object) then seen[object] = text end; return false end)
        return seen
    end

    local function isSafeChoice(object, text, allowStocking)
        if not (object:IsA("GuiButton") or object:FindFirstAncestorWhichIsA("GuiButton")) then return false end
        for _, bad in ipairs(XMAS.neverClick) do
            if not (allowStocking and bad == "stocking") and text:find(bad, 1, true) then return false end
        end
        return true
    end

    local function clickOption(before, words, allowStocking, anyNew)
        for _, word in ipairs(words) do
            local found = findGui(function(text, object)
                if before[object] == text or #text > 40 or not text:find("%f[%a]" .. word) then return false end
                return isSafeChoice(object, text, allowStocking)
            end)
            if found and clickGui(found) then return true end
        end
        -- không khớp từ nào: trong hội thoại NPC thì bấm nút MỚI hiện ra
        if anyNew then
            local found = findGui(function(text, object)
                return before[object] == nil and #text > 1 and #text <= 60 and not XMAS.dismissTexts[text]
                    and isSafeChoice(object, text, false)
            end)
            if found and clickGui(found) then
                print("[Regving] Hội thoại: bấm nút chưa biết '" .. found.Text .. "'")
                return true
            end
        end
        return false
    end

    local function nobodyHome()
        return findGui(function(text)
            return text:find("nobody", 1, true) ~= nil and text:find("home", 1, true) ~= nil
        end) ~= nil
    end

    -- [11.3] Krampus và Elf
    local function findEnemy(word, wholeWord, range)
        local root = getRoot()
        local folder = Workspace:FindFirstChild("Enemies")
        if not root or not folder then return nil end
        local pattern = wholeWord and ("%f[%a]" .. word .. "%f[%A]") or word
        local best, bestDistance = nil, range
        for _, enemy in ipairs(folder:GetChildren()) do
            if string.find(string.lower(enemy.Name), pattern) then
                local _, enemyRoot = livingParts(enemy)
                local d = enemyRoot and (enemyRoot.Position - root.Position).Magnitude
                if d and d < bestDistance then best, bestDistance = enemy, d end
            end
        end
        return best
    end

    local function findListed(words, range)
        for _, word in ipairs(words) do
            local enemy = findEnemy(word, false, range)
            if enemy then return enemy end
        end
        return nil
    end

    local function fight(myToken, feature, enemy, label_, height)
        local deadline = os.clock() + 20
        local lastHealth = math.huge
        local level, lastHit = height or Settings.FarmDistance, os.clock()
        while active(myToken, feature) and enemy.Parent and os.clock() < deadline do
            local hum, enemyRoot = livingParts(enemy)
            local root, myHum = getRoot()
            if not hum or not root then break end
            if hum.Health < lastHealth then
                lastHit = os.clock()
                lastHealth = hum.Health
                deadline = os.clock() + 20 -- còn gây sát thương thì đánh tiếp
            end
            if os.clock() - lastHit >= 4 then -- 4 giây không trúng đòn nào: đứng thấp hơn
                level, lastHit = math.max(4, level - 3), os.clock()
            end
            holdCFrame = CFrame.new(enemyRoot.Position + Vector3.new(0, level, 0))
            local tool = equipTool(Plr.Character, myHum)
            if tool and tool.Parent == Plr.Character then
                attackM1(tool)
                if (enemyRoot.Position - root.Position).Magnitude <= Settings.FarmDistance + 10 then
                    useNextSkill()
                end
            end
            report(string.format("%s: %s | %d HP", label_, enemy.Name, math.ceil(hum.Health)))
            task.wait(0.1)
        end
        release()
    end

    -- [11.4] Santa
    local function findPole()
        local origin = Workspace:FindFirstChild("_WorldOrigin")
        local locations = origin and origin:FindFirstChild("Locations")
        for _, place in ipairs(locations and locations:GetChildren() or {}) do
            for _, word in ipairs(XMAS.poleWords) do
                if compact(place.Name):find(word, 1, true) then return positionOf(place) end
            end
        end
        return nil
    end

    local function findSanta()
        for _, object in ipairs(Workspace:GetDescendants()) do
            if object:IsA("Model") and compact(object.Name):find(XMAS.santaName, 1, true) then
                return object, positionOf(object)
            end
        end
        return nil, nil
    end

    local function openDialogue(santa, position)
        for _, object in ipairs(santa:GetDescendants()) do
            if object:IsA("ProximityPrompt") then return firePrompt(object) end
            if object:IsA("ClickDetector") and type(fireclickdetector) == "function" then
                return (pcall(fireclickdetector, object))
            end
        end
        -- không có prompt: bấm chuột vào NPC trên màn hình (ẩn hub để không bấm trúng nó)
        local camera = Workspace.CurrentCamera
        if not camera then return false end
        local wasVisible = window:IsVisible()
        window:SetVisible(false)
        local cameraType = camera.CameraType
        camera.CameraType = Enum.CameraType.Scriptable
        local root = getRoot()
        local from = camera.CFrame.Position
        if root then
            local toward = Vector3.new(root.Position.X - position.X, 0, root.Position.Z - position.Z)
            if toward.Magnitude > 0.1 then from = position + toward.Unit * 6 + Vector3.new(0, 2, 0) end
        end
        camera.CFrame = CFrame.lookAt(from, position)
        task.wait(0.2)
        local point, onScreen = camera:WorldToViewportPoint(position)
        local ok = onScreen and pcall(function()
            local vim = game:GetService("VirtualInputManager")
            vim:SendMouseButtonEvent(point.X, point.Y, 0, true, game, 1)
            task.wait(0.05)
            vim:SendMouseButtonEvent(point.X, point.Y, 0, false, game, 1)
        end)
        camera.CameraType = cameraType
        window:SetVisible(wasVisible)
        return ok
    end

    -- bay tới Santa, mở hội thoại; trả về bảng chữ trước khi mở (để lọc nút mới)
    local function visitSanta(myToken, feature)
        local santa, position = findSanta()
        if not position then
            local pole = findPole()
            if pole then
                report("Đang bay đến North Pole")
                flyTo(myToken, feature, pole + Vector3.new(0, 30, 0), 180)
                release()
                santa, position = findSanta()
            end
        end
        if not position then
            report("Không thấy Santa: hãy tới North Pole (icon quà trên la bàn)")
            return nil
        end
        report("Đang bay đến Santa Claus")
        if not flyTo(myToken, feature, position + Vector3.new(0, 2, 4), 90) then return nil end
        release()
        task.wait(0.5)
        santa, position = findSanta()
        if not santa then report("Đã đến nơi nhưng không thấy Santa"); return nil end
        local before = shownTexts()
        openDialogue(santa, position)
        task.wait(1)
        return before
    end

    local function claimGifts(myToken)
        local before = visitSanta(myToken, "claim")
        if not before then return false end
        local picked = false
        for _ = 1, 3 do -- hội thoại có thể nhiều bước
            if not active(myToken, "claim") then return false end
            if not clickOption(before, XMAS.santaOptions) then break end
            picked = true
            task.wait(1)
        end
        report(picked and "Đã chọn nhận quà (chưa xác nhận)" or "Không bấm được lựa chọn nhận quà; bỏ qua để tiếp tục giao quà")
        return picked and active(myToken, "claim")
    end

    local function findModel(word, from, range)
        for _, object in ipairs(Workspace:GetDescendants()) do
            if (object:IsA("Model") or object:IsA("BasePart")) and compact(object.Name):find(word, 1, true) then
                local pos = positionOf(object)
                if pos and (not from or (pos - from).Magnitude < range) then return object, pos end
            end
        end
        return nil
    end

    local function summonKrampus(myToken)
        local elf, position = findModel(XMAS.treeElfName)
        if not elf then report("Không thấy Tree Elf: hãy tới North Pole"); return end
        report("Đang bay đến Tree Elf")
        if not flyTo(myToken, "summon", position + Vector3.new(0, 2, 4), 90) then return end
        release()
        task.wait(0.5)
        local before = shownTexts()
        openDialogue(elf, position)
        task.wait(1)
        local acted = false
        for _ = 1, 3 do
            if not active(myToken, "summon") then return end
            if not clickOption(before, XMAS.treeOptions, true) then break end
            acted = true
            task.wait(1)
        end
        if not acted then report("Không thấy lựa chọn trang trí cây (cần 10 Stocking + 30 Ornament)"); return end
        task.wait(3)
        local _, portal = findModel(XMAS.portalWord, position, 300)
        if portal then
            flyTo(myToken, "summon", portal, 30, 2)
            release()
        else
            report("Đã bấm ở Tree Elf; không thấy cổng Krampus, hãy tự đi vào")
            task.wait(8)
        end
    end

    local function tradeStockings(myToken)
        local before = visitSanta(myToken, "trade")
        if not before or not active(myToken, "trade") then return false end
        if not clickOption(before, XMAS.tradeOptions, true) then
            report("Không thấy nút Trade stockings")
            return false
        end
        task.wait(1)
        clickOption(before, XMAS.confirmOptions)
        return true
    end

    -- [11.5] Ống khói quét được (cách nhau theo phương ngang)
    -- khoa cua mot ong khoi theo vi tri ngang (luoi 8 stud), de nho so lan da thu
    local function pointKey(point)
        return math.floor(point.X / 8 + 0.5) .. ":" .. math.floor(point.Z / 8 + 0.5)
    end

    local marked = {} -- diem tha do nguoi choi danh dau, mat khi chay lai script

    local function chimneyList(center)
        local list = {}
        local function add(drop)
            for _, other in ipairs(list) do
                if Vector3.new(other.drop.X - drop.X, 0, other.drop.Z - drop.Z).Magnitude < 8 then return end
            end
            table.insert(list, { key = pointKey(drop), drop = drop })
        end
        for _, drop in ipairs(marked) do
            if (drop - center).Magnitude <= XMAS.scanRadius then add(drop) end
        end
        for _, object in ipairs(Workspace:GetDescendants()) do
            if (object:IsA("Model") or object:IsA("BasePart"))
                and compact(object.Name):find(XMAS.chimneyWord, 1, true)
                and not (object.Parent and compact(object.Parent.Name):find(XMAS.chimneyWord, 1, true)) then
                local top
                if object:IsA("Model") then
                    local cf, size = object:GetBoundingBox()
                    top = cf.Position + Vector3.new(0, size.Y / 2, 0)
                else
                    top = object.Position + Vector3.new(0, object.Size.Y / 2, 0)
                end
                if (top - center).Magnitude <= XMAS.scanRadius then
                    add(top + Vector3.new(0, XMAS.dropHeight, 0))
                end
            end
        end
        return list
    end

    local function isRed(part)
        local c = part.Color
        return part.Transparency < 0.95 and c.R > 0.6 and c.G < 0.3 and c.B < 0.3
    end

    -- [Stone Mygame] vùng nguy hiểm = tấm đỏ mỏng MỚI hiện (đồ trang trí đỏ có sẵn nằm trong baseline)
    local function redParts(center, range)
        local found = {}
        local character = Plr.Character
        for _, object in ipairs(Workspace:GetDescendants()) do
            if object:IsA("BasePart") and isRed(object) and (object.Position - center).Magnitude <= range
                and not (character and object:IsDescendantOf(character)) then
                found[object] = true
            end
        end
        return found
    end

    local function inHazard(point, hazards)
        local margin = XMAS.dodgeMargin
        for _, part in ipairs(hazards) do
            local at = part.CFrame:PointToObjectSpace(Vector3.new(point.X, part.Position.Y, point.Z))
            local size = part.Size
            if math.abs(at.X) <= size.X / 2 + margin and math.abs(at.Y) <= size.Y / 2 + margin
                and math.abs(at.Z) <= size.Z / 2 + margin then
                return true
            end
        end
        return false
    end

    -- điểm an toàn gần nhất: không xuyên tường và bên dưới có sàn
    local function safePoint(from, hazards)
        local params = RaycastParams.new()
        params.FilterType = Enum.RaycastFilterType.Exclude
        local skip = { Plr.Character }
        for _, part in ipairs(hazards) do table.insert(skip, part) end
        params.FilterDescendantsInstances = skip
        for _, radius in ipairs({ 8, 14, 20, 26 }) do
            for step_ = 0, 15 do
                local angle = step_ * math.pi / 8
                local point = from + Vector3.new(math.cos(angle) * radius, 0, math.sin(angle) * radius)
                if not inHazard(point, hazards) and not Workspace:Raycast(from, point - from, params)
                    and Workspace:Raycast(point, Vector3.new(0, -10, 0), params) then
                    return point
                end
            end
        end
        return nil
    end

    -- trả về true nếu đang có vùng đỏ
    local function dodge(myToken, center, baseline)
        local root = getRoot()
        if not root then return false end
        local hazards = {}
        for part in pairs(redParts(center, 60)) do
            local size = part.Size
            if not baseline[part] and math.min(size.X, size.Y, size.Z) <= 2 then table.insert(hazards, part) end
        end
        if #hazards == 0 then return false end
        if inHazard(root.Position, hazards) then
            local point = safePoint(root.Position, hazards)
            if point then
                report("Stone Mygame: né vùng đỏ")
                flyTo(myToken, "deliver", point, 1, 2)
                release()
            end
        end
        return true
    end

    -- [Đại bác] tâm chữ X: trung bình các mảnh đỏ
    local function aimPoint(landing)
        local _, globe = findModel(XMAS.globeWord, landing, 80)
        local sum, count = Vector3.new(0, 0, 0), 0
        for part in pairs(redParts(globe or landing, globe and 25 or 40)) do
            local size = part.Size
            if math.max(size.X, size.Y, size.Z) <= 8 then sum, count = sum + part.Position, count + 1 end
        end
        if count == 0 then return nil end
        return sum / count
    end

    local function shootCannon(myToken, cannon, cannonPosition, landing)
        local aim = aimPoint(landing)
        local camera = Workspace.CurrentCamera
        if not aim or not camera then return false end
        local back = Vector3.new(cannonPosition.X - aim.X, 0, cannonPosition.Z - aim.Z)
        if back.Magnitude < 0.1 then return false end
        back = back.Unit
        walkTo(myToken, cannonPosition + back * 5)
        local _, hum = getRoot()
        if not hum then return false end
        hum:UnequipTools() -- cầm vũ khí thì bấm chuột thành đòn đánh
        firePrompt(cannon:FindFirstChildWhichIsA("ProximityPrompt", true))
        local seat = cannon:FindFirstChildWhichIsA("Seat", true) or cannon:FindFirstChildWhichIsA("VehicleSeat", true)
        if seat then seat:Sit(hum) end
        task.wait(0.5)

        report("Đang ngắm và bắn chữ X")
        local wasVisible, cameraType = window:IsVisible(), camera.CameraType
        window:SetVisible(false)
        camera.CameraType = Enum.CameraType.Scriptable
        local ok, err = pcall(function()
            local vim = game:GetService("VirtualInputManager")
            for _ = 1, XMAS.cannonShots do
                if not active(myToken, "deliver") then break end
                camera.CFrame = CFrame.lookAt(cannonPosition + back * 8 + Vector3.new(0, 4, 0), aim)
                task.wait(0.1)
                local point, onScreen = camera:WorldToViewportPoint(aim)
                if onScreen then
                    vim:SendMouseButtonEvent(point.X, point.Y, 0, true, game, 1)
                    task.wait(0.05)
                    vim:SendMouseButtonEvent(point.X, point.Y, 0, false, game, 1)
                end
                task.wait(1)
            end
        end)
        camera.CameraType = cameraType
        window:SetVisible(wasVisible)
        if seat then hum.Sit = false; hum.Jump = true end
        if not ok then warn("[Regving] đại bác: " .. tostring(err)) end
        return ok
    end

    -- vòng trắng: theo tên đoán, hoặc theo hình dạng (mỏng, trắng, không va chạm), hoặc NPC trong nhà
    local function findRing(from)
        local best, bestDistance = nil, 40
        local character = Plr.Character
        for _, object in ipairs(Workspace:GetDescendants()) do
            if character and object:IsDescendantOf(character) then continue end
            if object:IsA("BasePart") then
                local d = (object.Position - from).Magnitude
                if d < bestDistance then
                    local size, color, name = object.Size, object.Color, compact(object.Name)
                    local match = not object.CanCollide and object.Transparency < 1 and size.Y <= 1
                        and size.X >= 3 and size.X <= 12 and size.Z >= 3 and size.Z <= 12
                        and color.R > 0.9 and color.G > 0.9 and color.B > 0.9
                    for _, word in ipairs(XMAS.ringWords) do
                        match = match or name:find(word, 1, true) ~= nil
                    end
                    if match then best, bestDistance = object.Position, d end
                end
            end
        end
        -- Không dùng NPC gần nhất làm điểm đích: nếu không tìm thấy vòng giao hàng,
        -- đứng tại điểm rơi và thử prompt/nút tương tác quanh nhân vật.
        return best
    end

    local function findExit(from)
        for _, object in ipairs(Workspace:GetDescendants()) do
            if (object:IsA("Model") or object:IsA("BasePart"))
                and compact(object.Name):find(XMAS.exitWord, 1, true) then
                local pos = positionOf(object)
                if pos and (pos - from).Magnitude < 60 then return pos end
            end
        end
        return nil
    end

    local function useNearby(before, clicked)
        local root = getRoot()
        if not root then return false end
        local did = firePrompt(nearestPrompt(root.Position, 12))
        did = clickInteractButton() or did
        did = clickOption(before, XMAS.houseOptions) or did
        if type(fireclickdetector) == "function" then
            for _, object in ipairs(Workspace:GetDescendants()) do
                if object:IsA("ClickDetector") and not clicked[object] then
                    local pos = positionOf(object.Parent)
                    if pos and (pos - root.Position).Magnitude <= 20 then
                        clicked[object] = true
                        did = pcall(fireclickdetector, object) or did
                    end
                end
            end
        end
        return did
    end

    -- điểm ưu tiên: NPC nào có vẻ đang chờ quà (mọi dấu hiệu đều là đoán, chưa đo trong game)
    local function npcScore(model)
        local score = 0
        for _, word in ipairs(XMAS.npcWords) do
            if compact(model.Name):find(word, 1, true) then score = score + 4; break end
        end
        local marked_, prompted = false, false
        for _, object in ipairs(model:GetDescendants()) do
            if (object:IsA("ProximityPrompt") and object.Enabled) or object:IsA("ClickDetector") then
                prompted = true
            elseif object:IsA("BillboardGui") and object.Enabled then
                for _, child in ipairs(object:GetDescendants()) do
                    if child:IsA("TextLabel") and child.Visible then
                        local text = string.lower(child.Text)
                        for _, word in ipairs(XMAS.npcMarkWords) do
                            if text:find(word, 1, true) then marked_ = true end
                        end
                    end
                end
            end
        end
        return score + (marked_ and 8 or 0) + (prompted and 2 or 0)
    end

    -- NPC trong nhà: model có Humanoid, không phải người chơi, không nằm trong Workspace.Enemies
    -- (gia dinh, CHUA kiem chung: NPC trong nha co Humanoid)
    -- chọn điểm cao nhất trước, bằng điểm thì lấy NPC gần điểm rơi nhất
    local function findHouseNpc(landing, talked)
        local enemies = Workspace:FindFirstChild("Enemies")
        local best, bestPosition, bestScore, bestDistance = nil, nil, -1, math.huge
        for _, object in ipairs(Workspace:GetDescendants()) do
            local model = nil
            if object:IsA("Humanoid") or object:IsA("AnimationController") then
                model = object.Parent
            elseif object:IsA("Model") then
                for _, word in ipairs(XMAS.npcWords) do
                    if compact(object.Name):find(word, 1, true) then model = object; break end
                end
            end
            if model and model:IsA("Model") and not Players:GetPlayerFromCharacter(model)
                and not (enemies and model:IsDescendantOf(enemies))
                and (talked[model] or 0) < XMAS.npcTries then
                local position = positionOf(model)
                local gap = position and position - landing
                if gap and math.abs(gap.Y) <= XMAS.npcHeight then
                    local flat = Vector3.new(gap.X, 0, gap.Z).Magnitude
                    if flat <= XMAS.npcRange then
                        local score = npcScore(model)
                        if score > bestScore or (score == bestScore and flat < bestDistance) then
                            best, bestPosition, bestScore, bestDistance = model, position, score, flat
                        end
                    end
                end
            end
        end
        return best, bestPosition
    end

    -- tự đi tới NPC cho đến khi đứng cạnh; NPC đi lại thì bám theo, bị kẹt thì bay đoạn ngắn
    local function approachNpc(myToken, npc, tick)
        local deadline = os.clock() + XMAS.npcMoveTime
        local lastPosition, lastMoved = nil, os.clock()
        while active(myToken, "deliver") and os.clock() < deadline do
            local root, hum = getRoot()
            local position = npc.Parent and positionOf(npc)
            if not root or not position then break end
            local gap = position - root.Position
            local flat = Vector3.new(gap.X, 0, gap.Z)
            if flat.Magnitude <= XMAS.npcReach and math.abs(gap.Y) <= 8 then
                release()
                hum:MoveTo(root.Position) -- đứng lại
                return true
            end
            if tick then tick() end
            if not lastPosition or (root.Position - lastPosition).Magnitude > 1.5 then
                lastPosition, lastMoved = root.Position, os.clock()
            end
            local toward = flat.Magnitude > 0.1 and flat.Unit or Vector3.new(0, 0, 0)
            local goal = position - toward * 3 -- đứng trước mặt, không chui vào NPC
            if os.clock() - lastMoved < 1 then
                release()
                hum:MoveTo(goal)
                task.wait(0.1)
            else
                local step_ = goal - root.Position
                if step_.Magnitude > XMAS.npcHop then goal = root.Position + step_.Unit * XMAS.npcHop end
                flyTo(myToken, "deliver", goal, 1.5, 3)
                release()
                lastPosition, lastMoved = nil, os.clock()
            end
        end
        release()
        return false
    end

    -- đi tới NPC, mở hội thoại, bấm các lựa chọn; chỉ trả về true khi đã bấm được lựa chọn
    local function talkToNpc(myToken, npc, position, before, talked, tick)
        talked[npc] = (talked[npc] or 0) + 1
        attackUntil = 0 -- dừng M1 trước khi di chuyển
        report("Đang đi đến NPC nhận quà: " .. npc.Name)
        print(string.format("[Regving] NPC: %s | điểm %d", npc:GetFullName(), npcScore(npc)))
        if not approachNpc(myToken, npc, tick) then
            report("Không tới được NPC: " .. npc.Name)
            return false
        end
        local root, hum = getRoot()
        if not root or not active(myToken, "deliver") or not npc.Parent then return false end
        report("Đang nói chuyện với NPC: " .. npc.Name)

        hum:UnequipTools()    -- cầm vũ khí thì bấm chuột thành đòn đánh
        if not openDialogue(npc, positionOf(npc)) then return false end

        local clicked, misses = false, 0
        for _ = 1, XMAS.npcSteps do
            local untilTime = os.clock() + 1
            repeat
                if tick then tick() end
                task.wait(0.1)
            until os.clock() >= untilTime
            if not active(myToken, "deliver") then break end
            if clickOption(before, XMAS.houseOptions, false, true) then
                clicked, misses = true, 0
            else
                misses = misses + 1
                if misses >= 3 then break end
            end
        end
        if clicked then talked[npc] = XMAS.npcTries end -- đã nói xong, không lặp lại
        return clicked
    end

    local function noelReport()
        local root = getRoot()
        if not root then notify("Chưa có nhân vật"); return end
        local lines = { "PlaceId " .. game.PlaceId, "Vị trí " .. tostring(root.Position) }
        local santa = findSanta()
        table.insert(lines, "Santa: " .. (santa and santa:GetFullName() or "không thấy"))
        table.insert(lines, "Ống khói tìm được: " .. #chimneyList(root.Position))
        -- chữ trên màn hình đi trước để hội thoại không bị cắt
        for _, object in ipairs(playerGui:GetDescendants()) do
            if #lines >= 200 then break end
            if (object:IsA("TextLabel") or object:IsA("TextButton")) and object.Text ~= "" and isShown(object) then
                table.insert(lines, "GUI " .. object:GetFullName() .. " = " .. object.Text)
            end
        end
        local parts = {}
        for _, object in ipairs(Workspace:GetDescendants()) do
            local pos = positionOf(object)
            local distance = pos and (pos - root.Position).Magnitude
            if distance and distance <= 60 and #lines < 400 and (object:IsA("ProximityPrompt")
                or object:IsA("ClickDetector") or object:IsA("Model") or object:IsA("Humanoid")) then
                table.insert(lines, string.format("%s: %s (%d)", object.ClassName, object:GetFullName(), math.floor(distance)))
            end
            -- vong giao qua co the chi la mot Part: ghi ten, kich thuoc, mau
            if distance and distance <= 30 and object:IsA("BasePart")
                and not (Plr.Character and object:IsDescendantOf(Plr.Character)) then
                table.insert(parts, { object = object, distance = distance })
            end
        end
        table.sort(parts, function(x, y) return x.distance < y.distance end)
        for index = 1, math.min(#parts, 150) do
            local part = parts[index].object
            table.insert(lines, string.format("Part %s | size %s | color %s | trong suot %.2f | va cham %s | cach %d",
                part:GetFullName(), tostring(part.Size), tostring(part.Color), part.Transparency,
                tostring(part.CanCollide), math.floor(parts[index].distance)))
        end
        local text = table.concat(lines, "\n")
        print("[Regving]\n" .. text)
        if type(writefile) == "function" then pcall(writefile, "regving_noel.txt", text) end
        if type(setclipboard) == "function" then pcall(setclipboard, text) end
        notify("Đã tạo báo cáo Noel (clipboard và regving_noel.txt)")
    end

    -- giao xong: neu lo suoi chua dua len mai thi tu bay nguoc ra ong khoi
    local function climbOut(myToken, chimney, landing)
        task.wait(1) -- cho game dich chuyen neu lo suoi co tac dung
        local root = getRoot()
        if not root or not active(myToken, "deliver") then return end
        if root.Position.Y - landing.Y > XMAS.minFall then return end -- da len tren
        if (root.Position - landing).Magnitude > 100 then return end -- game da dua di cho khac
        report("Đang bay ra khỏi ống khói")
        if flyTo(myToken, "deliver", landing, 6, 3)
            and flyTo(myToken, "deliver", chimney.drop, 10, 3) then
            -- lech sang ben de khong roi lai vao ong
            flyTo(myToken, "deliver", chimney.drop + Vector3.new(12, 0, 0), 5, 3)
        end
        release()
    end

    local function deliverAt(myToken, chimney)
        -- bay lên trên miệng trước, rồi mới hạ đúng tâm
        if not flyTo(myToken, "deliver", chimney.drop, 60, XMAS.dropTolerance) then return "unreachable" end
        release() -- trả lại va chạm để rơi thật xuống ống khói
        local root = getRoot()
        if not root then return "unreachable" end
        local startY = root.Position.Y
        local deadline = os.clock() + XMAS.dropWait
        while active(myToken, "deliver") and os.clock() < deadline do
            task.wait(0.1)
        end
        root = getRoot()
        if not root or not active(myToken, "deliver") then return "unreachable" end
        if startY - root.Position.Y < XMAS.minFall then return "blocked" end

        local landing = root.Position
        local before = shownTexts()
        local _, vase = findModel(XMAS.vaseWord, landing, 60)
        if vase then
            walkTo(myToken, vase)
            local _, hum = getRoot()
            local tool = hum and equipTool(Plr.Character, hum)
            if tool then attackM1(tool); task.wait(1.5) end
        end
        local cannon, cannonPosition = findModel(XMAS.cannonWord, landing, 60)
        local _, stone = findModel(XMAS.stoneWord, landing, 60)
        local baseline = stone and redParts(landing, 60)
        local spot = findRing(landing)
        if cannon then
            if not quietly(shootCannon, myToken, cannon, cannonPosition, landing) then
                walkTo(myToken, findExit(landing) or landing)
                climbOut(myToken, chimney, landing)
                return "skip"
            end
            local _, dealer = findModel(XMAS.dealerWord, landing, 60)
            spot = dealer or spot
        end
        spot = spot or stone
        if spot then walkTo(myToken, spot) end
        local clicked, result, acted, idle = {}, nil, false, 0
        local talked = {} -- [model NPC] = số lần đã thử trong nhà này
        local houseTime = stone and XMAS.stoneTime or XMAS.houseTime
        deadline = os.clock() + houseTime
        while active(myToken, "deliver") and os.clock() < deadline do
            if not getRoot() then return "unreachable" end
            if nobodyHome() then result = "nobody"; break end
            if findGui(function(text, object)
                return before[object] ~= text and text:find(XMAS.doneText, 1, true) ~= nil -- bỏ câu còn sót từ nhà trước
            end) then
                result = "done"; break
            end
            local enemy = findEnemy("", false, 60)
            local npc, npcPosition = nil, nil
            if not enemy and talkEnabled then npc, npcPosition = findHouseNpc(landing, talked) end
            if enemy then
                fight(myToken, "deliver", enemy, "Quái trong nhà", 4)
                deadline = os.clock() + XMAS.houseTime
            elseif npc then
                local tick = stone and function() dodge(myToken, landing, baseline) end or nil
                if quietly(talkToNpc, myToken, npc, npcPosition, before, talked, tick) then
                    acted, idle = true, 0
                end
                if spot then walkTo(myToken, spot) end -- về lại vòng giao quà
                deadline = math.max(deadline, os.clock() + 6) -- còn giờ để đọc kết quả
            elseif useNearby(before, clicked) then
                acted, idle = true, 0
            elseif acted and not stone then -- nhà xích: chỉ ra khi có "All done here" hoặc hết giờ
                idle = idle + 1
                if idle >= 3 then break end -- 3 giây không còn gì để bấm (hội thoại có thể chậm)
            end
            if stone then
                local untilTime = os.clock() + 1
                while active(myToken, "deliver") and os.clock() < untilTime do
                    dodge(myToken, landing, baseline)
                    task.wait(0.1)
                end
            else
                task.wait(1)
            end
        end
        if not active(myToken, "deliver") then return "unreachable" end

        -- khong tim thay gi de bam: ghi lai can nha truoc khi di ra
        if not result and not acted then pcall(noelReport) end

        -- ra ngoài: đi vào lò sưởi (không thấy thì quay lại chỗ vừa rơi xuống)
        local exit = findExit(landing) or landing
        walkTo(myToken, exit)
        climbOut(myToken, chimney, landing)
        return result or (acted and "sent" or "nointeract")
    end

    local function endBatch(reason)
        local now = os.time()
        nextBatch = now - now % XMAS.batchPeriod + XMAS.batchPeriod + 10
        counter:Set(string.format("%s: đã giao %d/%d", reason, sentInBatch, XMAS.batchSize))
        sentInBatch, unsureInBatch, claimed = 0, 0, false
        lastClaimAttempt, retryAt = 0, 0
        table.clear(tried)
    end

    local RESULT_TEXT = {
        unreachable = "Không tới được ống khói",
        blocked = "Không rơi xuống được ống khói này",
        nointeract = "Trong nhà không thấy gì để bấm: hãy làm tay",
        nobody = "Nhà không có người, đổi ống khói",
        sent = "Đã tương tác giao quà (chưa xác nhận)",
        done = "Giao xong (game báo All done here)",
        skip = "Không tìm ra chữ X đỏ: bỏ qua nhà",
    }

    local function deliverStep(myToken)
        local root = getRoot()
        if not root then return false end
        -- sang khung 30 phut moi thi Santa co dot moi: bo so dem va danh sach ong da thu
        local current = os.time() // XMAS.batchPeriod
        if current ~= batchWindow then
            if batchWindow then
                sentInBatch, unsureInBatch, claimed, retryAt, lastClaimAttempt = 0, 0, false, 0, 0
                table.clear(tried)
            end
            batchWindow = current
        end
        if os.clock() < retryAt then return false end
        local list = chimneyList(root.Position)
        if #list == 0 then
            local pole = findPole()
            if pole and (pole - root.Position).Magnitude > 200 then
                flyTo(myToken, "deliver", pole + Vector3.new(0, 30, 0), 180)
                release()
                return true
            end
            report("Chưa thấy ống khói nào ở gần")
            return false
        end
        -- ống ít lần thử nhất trước, rồi tới ống gần nhất
        local pick
        for _, c in ipairs(list) do
            local n = tried[c.key] or 0
            if n < 2 then
                local d = (c.drop - root.Position).Magnitude
                if not pick or n < pick.n or (n == pick.n and d < pick.d) then
                    pick = { c = c, n = n, d = d }
                end
            end
        end
        if not pick then
            -- chua du 8 qua xac nhan: khong bo dot, nghi roi thu lai (trong luc nghi van danh Elf)
            retryAt = os.clock() + RETRY_ROUND_DELAY
            claimed = false
            table.clear(tried)
            report("Đã thử hết ống khói đang tải, sẽ thử lại sau")
            return false
        end
        report("Đang giao quà ở ống khói (" .. #list .. " ống đã biết)")
        tried[pick.c.key] = pick.n + 1 -- đánh dấu trước: nhà gây lỗi không bị thử lại mãi
        local result = deliverAt(myToken, pick.c)
        if not active(myToken, "deliver") then return true end
        -- mỗi nhà chỉ giao một lần trong đợt
        local delivered = result == "done" or result == "sent"
        tried[pick.c.key] = (delivered or result == "skip") and 2 or pick.n + 1
        -- chi dem la da giao khi game bao xong; "sent" chi la da bam, chua chac
        if result == "done" then sentInBatch = sentInBatch + 1 end
        if result == "sent" then unsureInBatch = unsureInBatch + 1 end
        report(RESULT_TEXT[result])
        counter:Set(string.format("Đã giao %d/%d (chưa xác nhận: %d)", sentInBatch, XMAS.batchSize, unsureInBatch))
        if sentInBatch >= XMAS.batchSize then
            endBatch("Xong đợt")
        elseif sentInBatch + unsureInBatch >= XMAS.batchSize then
            -- đủ số nhà nhưng thiếu xác nhận: nghỉ 5 phút đi đánh Elf, rồi hỏi Santa lại
            unsureInBatch, claimed, retryAt = 0, false, os.clock() + 300
            table.clear(tried)
        end
        return true
    end

    -- [11.5] Hộp quà: tìm theo tên đoán trong XMAS.boxWords
    local function findNamed(words)
        local root = getRoot()
        if not root then return nil end
        local best, bestDistance = nil, XMAS.scanRadius
        for _, object in ipairs(Workspace:GetDescendants()) do
            if (object:IsA("Model") or object:IsA("BasePart") or object:IsA("Tool"))
                and (attempts[object] or 0) < 3 then
                local match = false
                for _, word in ipairs(words) do
                    match = match or compact(object.Name):find(word, 1, true) ~= nil
                end
                if match then
                    local part = object:IsA("BasePart") and object or object:FindFirstChildWhichIsA("BasePart", true)
                    local d = part and (part.Position - root.Position).Magnitude
                    if d and d < bestDistance then best, bestDistance = { object = object, part = part }, d end
                end
            end
        end
        return best
    end

    local function collectGift(myToken, found, feature)
        report("Đang nhặt: " .. found.object.Name)
        attempts[found.object] = (attempts[found.object] or 0) + 1
        if not flyTo(myToken, feature, found.part.Position + Vector3.new(0, 2, 0), 45) then return end
        release()
        local prompt = found.object:FindFirstChildWhichIsA("ProximityPrompt", true)
        if not firePrompt(prompt) and type(firetouchinterest) == "function" then
            local root = getRoot()
            if root and found.part.Parent then
                pcall(firetouchinterest, root, found.part, 0)
                task.wait(0.1)
                pcall(firetouchinterest, root, found.part, 1)
            end
        end
        task.wait(0.5)
    end

    local function breakBox(myToken, found)
        report("Đang phá: " .. found.object.Name)
        attempts[found.object] = (attempts[found.object] or 0) + 1
        if not flyTo(myToken, "box", found.part.Position + Vector3.new(0, 4, 0), 45) then return end
        firePrompt(found.object:FindFirstChildWhichIsA("ProximityPrompt", true))
        local deadline = os.clock() + 8
        while active(myToken, "box") and found.part.Parent and os.clock() < deadline do
            local _, hum = getRoot()
            if not hum then break end
            local tool = equipTool(Plr.Character, hum)
            if tool and tool.Parent == Plr.Character then
                attackM1(tool)
                useNextSkill()
            end
            task.wait(0.2)
        end
        release()
    end

    -- trái miễn phí mỗi giờ: đứng chờ ở cây thông, nhặt những vật MỚI xuất hiện có prompt/chạm được
    local function freeFruit(myToken)
        local _, spot = findModel(XMAS.treeElfName)
        if not spot then report("Trái miễn phí: không thấy Tree Elf, hãy tới North Pole"); return false end
        report("Đang đến chỗ nhận trái miễn phí")
        if not flyTo(myToken, "fruit", spot + Vector3.new(0, 3, 0), 120) then return false end
        release()

        local added = {}
        local conn = track(Workspace.DescendantAdded:Connect(function(object)
            if object:IsA("Model") or object:IsA("Tool") or object:IsA("BasePart") then table.insert(added, object) end
        end))
        local picked = 0
        while active(myToken, "fruit") do
            local minute = (os.time() % 3600) // 60
            if minute >= 4 and minute < 58 then break end
            report("Đang chờ quà rơi từ hộp quà lớn (" .. picked .. " đã nhặt)")
            for _, object in ipairs(added) do
                if object.Parent and (attempts[object] or 0) < 1
                    and (object:FindFirstChildWhichIsA("ProximityPrompt", true)
                        or object:FindFirstChildWhichIsA("TouchTransmitter", true)) then
                    local part = object:IsA("BasePart") and object or object:FindFirstChildWhichIsA("BasePart", true)
                    if part and (part.Position - spot).Magnitude < 120 and not Players:GetPlayerFromCharacter(object) then
                        collectGift(myToken, { object = object, part = part }, "fruit")
                        picked = picked + 1
                    end
                end
            end
            task.wait(0.5)
        end
        conn:Disconnect()
        return true
    end

    local function findElf(range)
        local elf = findListed(XMAS.boxEnemies, range) or findEnemy(XMAS.elfWord, true, range)
        local position = elf and positionOf(elf)
        if position then lastElfSpot = position end
        return elf
    end

    -- [11.6] Một vòng điều phối duy nhất, theo thứ tự ưu tiên
    local function step(myToken)
        if not getRoot() then report("Chờ hồi sinh"); release(); return end
        if Settings.Raid or Settings.Seek then report("Tắt Auto Raid / Đảo rồng để chạy Noel"); release(); return end
        if enabled.fruit and os.time() < XMAS.fruitEnd then
            local minute = (os.time() % 3600) // 60
            local hour = (os.time() + 120) // 3600
            if (minute >= 58 or minute < 4) and fruitHour ~= hour then
                if freeFruit(myToken) then fruitHour = hour end
                return
            end
        end
        if enabled.summon and os.time() - lastSummon >= 600 and not findEnemy(XMAS.bossWord, false, XMAS.maxTravel) then
            lastSummon = os.time()
            return quietly(summonKrampus, myToken)
        end
        if enabled.boss then
            local boss = findEnemy(XMAS.bossWord, false, XMAS.maxTravel)
            if boss then return fight(myToken, "boss", boss, "Boss") end
        end
        local waiting = nextBatch - os.time()
        -- đổi Stocking: tối đa một lần mỗi khung 30 phút
        local window30 = os.time() // XMAS.batchPeriod
        local delivering = enabled.claim or enabled.deliver
        if enabled.trade and (waiting > 0 or not delivering) and lastTrade ~= window30 then
            lastTrade = window30
            if quietly(tradeStockings, myToken) then
                nextBatch, claimed, waiting = 0, false, 0
                lastClaimAttempt, retryAt = 0, 0
                table.clear(tried)
            end
            return
        end
        -- giữa hai nhà đánh một con Elf ở gần, để việc giao quà không chặn mất nguồn kẹo này
        if enabled.elf and elfTurn then
            elfTurn = false
            local elf = findElf(300)
            if elf then return fight(myToken, "elf", elf, "Quái Noel") end
        end
        if waiting <= 0 then
            -- Thử Santa có giới hạn; nếu hội thoại không mở/không nhận được nút,
            -- không đứng bay tới NPC lặp vô hạn và vẫn cho phép phần giao quà chạy.
            if enabled.claim and not claimed and os.clock() - lastClaimAttempt >= CLAIM_RETRY_DELAY then
                lastClaimAttempt = os.clock()
                claimed = quietly(claimGifts, myToken)
                if claimed and not enabled.deliver then
                    endBatch("Đã nhận quà")
                    return
                end
            end
            if enabled.deliver then
                if deliverStep(myToken) then
                    elfTurn = true
                    return
                end
            elseif enabled.claim and not claimed then
                report("Chưa nhận được lựa chọn ở Santa; sẽ thử lại sau 45 giây")
                return
            end
        end
        -- Elf đứng trước hộp quà: Elf chắc chắn cho kẹo, còn tên hộp quà chỉ là đoán
        if enabled.elf then
            local elf = findElf(XMAS.scanRadius)
            if elf then return fight(myToken, "elf", elf, "Quái Noel") end
        end
        if enabled.box then
            local jumped = findListed(XMAS.boxEnemies, 80) -- quái vừa chui ra từ hộp
            if jumped then return fight(myToken, "box", jumped, "Quái trong hộp") end
            local found = findNamed(XMAS.boxWords)
            if found then return breakBox(myToken, found) end
        end
        -- hết mục tiêu: quay lại chỗ gặp Elf lần cuối để chờ chúng hiện lại
        local here = getRoot()
        if enabled.elf and lastElfSpot and here and (here.Position - lastElfSpot).Magnitude > 60 then
            report("Đang quay lại chỗ có Elf")
            flyTo(myToken, "elf", lastElfSpot + Vector3.new(0, 30, 0), 60)
        end
        release()
        if (enabled.claim or enabled.deliver) and waiting > 0 then
            report(string.format("Chờ đợt quà mới: %d phút %d giây", waiting // 60, waiting % 60))
        elseif not (enabled.claim or enabled.deliver) then
            report("Đang chờ mục tiêu")
        end
    end

    local function refresh()
        local any = false
        for _, value in pairs(enabled) do any = any or value end
        if any == working then return end
        working, xmasActive = any, any
        token = token + 1
        release()
        if not any then report("Đang tắt"); return end
        if farmEnabled then farmToggle:Set(false) end
        local myToken = token
        task.spawn(function()
            task.wait(0.2) -- chờ các công tắc của NOEL FULL bật đủ rồi mới chạy
            while active(myToken) do
                local ok, err = pcall(step, myToken)
                if not ok then
                    release()
                    warn("[Regving] Giáng sinh: " .. tostring(err))
                    report("Lỗi: " .. tostring(err))
                    task.wait(3)
                end
                task.wait(0.5)
            end
        end)
    end

    -- [11.7] Giao diện
    tab:CreateSection({ name = "Tự động" })
    local toggles = {}
    local function featureToggle(feature, name)
        toggles[feature] = tab:CreateToggle({
            name = name, value = false, flag = "Xmas_" .. feature,
            callback = function(value)
                enabled[feature] = value
                refresh()
            end,
        })
    end
    -- một nút cho mọi việc không tốn Stocking/Ornament
    local FULL_FEATURES = { "claim", "deliver", "boss", "elf", "box", "fruit" }
    local fullToggle = tab:CreateToggle({
        name = "NOEL FULL (không tiêu Stocking/Ornament)", value = false, flag = "XmasQuest",
        callback = function(value)
            for _, feature in ipairs(FULL_FEATURES) do enabled[feature] = value end
            Settings.NoelAura = value
            refresh()
        end,
    })
    table.insert(stopOtherModes, function()
        if enabled.claim then fullToggle:Set(false) end
        for _, toggle in pairs(toggles) do toggle:Set(false) end
    end)
    featureToggle("trade", "Đổi 10 Stocking lấy đợt mới (tốn Stocking)")
    featureToggle("summon", "Gọi Krampus: đổi 10 Stocking + 30 Ornament")
    tab:CreateButton({
        name = "Bắt đầu đợt quà ngay (sau khi đổi Stocking)",
        callback = function()
            nextBatch, sentInBatch, unsureInBatch, claimed = 0, 0, 0, false
            lastClaimAttempt, retryAt = 0, 0
            table.clear(tried)
            counter:Set("Đã đặt lại đợt")
        end,
    })

    tab:CreateButton({ name = "Đánh dấu ống khói (đứng trên miệng ống)", callback = function()
        local root = getRoot()
        if not root then notify("Chưa có nhân vật"); return end
        table.insert(marked, root.Position + Vector3.new(0, 3, 0))
        retryAt = 0
        notify("Đã đánh dấu " .. #marked .. " ống khói")
    end })

    tab:CreateButton({ name = "Chẩn đoán Noel (copy báo cáo)", callback = function() noelReport() end })
end
setupXmas()

miscTab:CreateButton({
    name = "Chẩn đoán (copy báo cáo)",
    callback = function()
        local lines = { "PlaceId " .. game.PlaceId }
        local function add(text) table.insert(lines, text) end
        local ok, err = pcall(function()
            local level = Plr.Data.Level.Value
            local found = questFromGame(math.min(level, MAX_LEVEL))
            add("Level " .. level .. " | quest: " .. (found and (found.name .. " #" .. found.index
                .. " " .. found.mob) or "không tìm được"))
        end)
        if not ok then add("Lỗi quest: " .. tostring(err)) end
        local map = Workspace:FindFirstChild("Map")
        local plane = map and map:FindFirstChild("WaterBase-Plane")
        add("Nước: " .. (plane and (tostring(plane.Size) .. " tại " .. tostring(plane.Position)) or "không thấy"))
        local origin = Workspace:FindFirstChild("_WorldOrigin")
        add("EnemySpawns: " .. tostring(origin and origin:FindFirstChild("EnemySpawns") ~= nil))
        local root = getRoot()
        if root then
            for _, object in ipairs(Workspace:GetDescendants()) do
                if object:IsA("ProximityPrompt") or object:IsA("ClickDetector") then
                    local holder = object.Parent
                    local position = holder and holder:IsA("Attachment") and holder.WorldPosition
                    if not position then
                        local cf = holder and toCFrame(holder)
                        position = cf and cf.Position
                    end
                    if position and (position - root.Position).Magnitude <= 30 then
                        add(object.ClassName .. ": " .. object:GetFullName())
                    end
                end
            end
        end
        for _, object in ipairs(playerGui:GetDescendants()) do
            if object:IsA("GuiButton") and object.Visible and object.AbsoluteSize.X > 0
                and not object:FindFirstAncestor("regving_gui") then
                add("Nút: " .. object:GetFullName())
                if #lines > 80 then break end
            end
        end
        local report = table.concat(lines, "\n")
        print("[Regving]\n" .. report)
        if type(setclipboard) == "function" then setclipboard(report) end
        notify("Đã tạo báo cáo (clipboard/console)")
    end,
})

-- [11.9] QUAY TRAI TU XA
-- Gia dinh (theo script cong khai, CHUA kiem chung trong game): CommF_:InvokeServer("Cousin", "Buy")
-- quay trai o NPC Cousin, ton Beli; thoi gian cho do server kiem soat.
;(function()
    miscTab:CreateSection({ name = "Quay trái" })
    local status = miscTab:CreateText({ name = "Quay trái", text = "Chưa quay" })
    local auto, busy, run = false, false, 0

    local function roll()
        if busy then return end
        busy = true
        status:Set("Đang gửi lệnh quay...")
        local ok, reply = pcall(invokeCommF, "Cousin", "Buy")
        busy = false
        status:Set((ok and "Game trả về: " or "Lỗi: ") .. tostring(reply))
        print("[Regving] Quay trái: " .. tostring(reply))
    end

    miscTab:CreateButton({ name = "Quay trái ngay (tốn Beli)", callback = roll })
    miscTab:CreateToggle({
        name = "Tự quay trái (thử mỗi 5 phút, tốn Beli)",
        value = false,
        flag = "AutoGacha",
        callback = function(value)
            auto = value
            run = run + 1
            local myRun = run
            while running and auto and run == myRun do
                roll()
                task.wait(300)
            end
        end,
    })
end)()

-- [12] AUTO HAKI / KEN (chay ca khi khong farm)
-- Gia dinh (CHUA kiem chung): Remotes.CommE:FireServer("Ken", true) bat Ken.
task.spawn(function()
    local lastKen, kenWarned = 0, false
    while running do
        local char = Plr.Character
        if char and getRoot() then
            keepHaki(char) -- tu kiem tra Settings.AutoHaki va HasBuso
            if Settings.AutoKen and os.clock() - lastKen >= 5 then
                lastKen = os.clock()
                local ok, err = pcall(function()
                    ReplicatedStorage.Remotes.CommE:FireServer("Ken", true)
                end)
                if not ok and not kenWarned then
                    kenWarned = true
                    warn("[Regving] Ken: " .. tostring(err))
                end
            end
        end
        task.wait(1)
    end
end)

-- [13] KILL AURA: den gan la tu danh, khong can cham man hinh (chi quai trong Workspace.Enemies)
-- Cach 1 gui hit thang qua remote. Gia dinh (script cong khai, CHUA kiem chung; cac nguon dung tham so KHAC NHAU):
--   Net["RE/RegisterAttack"]:FireServer(0.5)
--   Net["RE/RegisterHit"]:FireServer(phanChinh, { {quai, phan}, ... })
-- Cach 2 tu bam M1 bang script. Hai cach chay CUNG LUC, lien tuc; mau quai chi dung de hien trang thai.
local rangedOn, rangedDistance, rangedWarned = false, 40, false
local AURA_DAMAGE_WINDOW = 3 -- giay: con thay quai mat mau trong khoang nay thi bao "dang mat mau"

mainTab:CreateToggle({
    name = "Kill Aura (đến gần là tự đánh)",
    value = false,
    flag = "RangedAttack",
    callback = function(value) rangedOn = value end,
})

mainTab:CreateSlider({
    name = "Tầm Kill Aura",
    range = {10, 60},
    increment = 5,
    value = 40,
    flag = "RangedDistance",
    callback = function(value) rangedDistance = value end,
})

local auraStatus = mainTab:CreateText({ name = "Kill Aura", text = "Đang tắt" })

mainTab:CreateToggle({
    name = "Kill Aura không click (chỉ remote)",
    value = false,
    flag = "NoClick",
    callback = function(value)
        Settings.NoClick = value
        if value then attackUntil = 0 end
    end,
})

mainTab:CreateToggle({
    name = "Đánh bằng click chuột thật (thử khi không đánh)",
    value = false,
    flag = "RealClick",
    callback = function(value) Settings.RealClick = value end,
})
local lastDamage = nil -- lan cuoi thay quai mat mau
local auraHealth = setmetatable({}, { __mode = "k" }) -- [Humanoid] = mau lan truoc

local function auraReset()
    lastDamage = nil
    table.clear(auraHealth)
end

local function rangedStep()
    local root, hum = getRoot()
    local folder = Workspace:FindFirstChild("Enemies")
    if not root or not folder then
        auraReset()
        return
    end

    -- khi dang bay, tam danh phai du voi toi quai ben duoi
    local reach = rangedDistance
    if Settings.Hover or Settings.Raid or Settings.Seek then
        reach = math.max(reach, math.max(Settings.AirHeight, Settings.FarmDistance) + 10)
    end

    local hits, nearest, nearestDistance, damaged = {}, nil, math.huge, false
    for _, enemy in ipairs(folder:GetChildren()) do
        local enemyHum, enemyRoot = livingParts(enemy)
        local distance = enemyRoot and (enemyRoot.Position - root.Position).Magnitude
        -- quai vua chet cung tinh la co sat thuong
        local body = enemyHum or enemy:FindFirstChildOfClass("Humanoid")
        if body and auraHealth[body] and body.Health < auraHealth[body] then damaged = true end
        if distance and distance <= reach then
            table.insert(hits, { enemy, enemy:FindFirstChild("Head") or enemyRoot })
            auraHealth[enemyHum] = enemyHum.Health
            if distance < nearestDistance then nearest, nearestDistance = enemyRoot, distance end
        end
    end
    if #hits == 0 then
        auraReset()
        auraStatus:Set("Chưa có quái trong tầm")
        return
    end

    local tool = equipTool(Plr.Character, hum)
    if not tool or tool.Parent ~= Plr.Character then
        auraReset()
        auraStatus:Set("Chưa cầm được vũ khí")
        return
    end

    if damaged then lastDamage = os.clock() end

    -- M1: ra lenh moi nhip nen cac vong lap danh khong bao gio het han khi con quai trong tam
    -- quay mat ve quai gan nhat de don danh thuong trung (khong quay khi script dang giu vi tri)
    if not holdCFrame and not hum.SeatPart then
        local look = Vector3.new(nearest.Position.X, root.Position.Y, nearest.Position.Z)
        if (look - root.Position).Magnitude > 0.1 then
            root.CFrame = CFrame.lookAt(root.Position, look)
        end
    end
    -- "Khong click": chi gui hit qua remote, khong bam M1
    if not Settings.NoClick then attackM1(tool) end

    -- remote: loi thi chi canh bao mot lan, M1 van tiep tuc
    local ok, err = pcall(function()
        local net = ReplicatedStorage.Modules.Net
        net["RE/RegisterAttack"]:FireServer(0.5)
        net["RE/RegisterHit"]:FireServer(hits[1][2], hits)
    end)
    if not ok and not rangedWarned then
        rangedWarned = true
        warn("[Regving] Kill Aura remote: " .. tostring(err))
    end

    local hurting = lastDamage ~= nil and os.clock() - lastDamage < AURA_DAMAGE_WINDOW
    auraStatus:Set(string.format("%s | %d quái | %s", Settings.NoClick and (ok and "Chỉ remote" or "Remote lỗi") or (ok and "M1 + remote" or "Chỉ M1"),
        #hits, hurting and "quái đang mất máu" or "chưa thấy mất máu"))
end

task.spawn(function()
    local wasOn = false
    while running do
        local delaySeconds = ATTACK_INTERVAL.Normal
        for mode, interval in pairs(ATTACK_INTERVAL) do
            if modeActive(mode) then delaySeconds = math.min(delaySeconds, interval) end
        end
        local on = (rangedOn or Settings.NoelAura or Settings.Hover or Settings.Raid or Settings.Seek)
            and not Settings.AuraPause
        if on then
            local ok, err = pcall(rangedStep)
            if not ok and not rangedWarned then
                rangedWarned = true
                warn("[Regving] Kill Aura: " .. tostring(err))
            end
        elseif wasOn then
            attackUntil = 0 -- dung M1 ngay khi tat
            auraReset()
            auraStatus:Set("Đang tắt")
        end
        wasOn = on
        task.wait(delaySeconds)
    end
end)

-- [14] GOM QUAI KHI KHONG FARM (bat/tat o tab Misc): khi khong farm thi keo quai cung ten ve con gan nhat
-- Luc dang farm, farmStep / Nearest tu gom nen vong nay dung.
task.spawn(function()
    local warned = false
    while running do
        if Settings.BringMobs and not (Settings.AutoFarm or Settings.AutoAttack or Settings.Seek or xmasActive) then
            local ok, err = pcall(function()
                local root = getRoot()
                local folder = Workspace:FindFirstChild("Enemies")
                if not root or not folder then return end

                local anchor, best = nil, Settings.BringMobsDistance
                for _, enemy in ipairs(folder:GetChildren()) do
                    local _, enemyRoot = livingParts(enemy)
                    if enemyRoot and (enemyRoot.Position - root.Position).Magnitude < best then
                        anchor, best = enemy, (enemyRoot.Position - root.Position).Magnitude
                    end
                end
                if not anchor then return end

                local anchorRoot = anchor.HumanoidRootPart
                for _, enemy in ipairs(folder:GetChildren()) do
                    if enemy ~= anchor and enemy.Name == anchor.Name then
                        local _, enemyRoot = livingParts(enemy)
                        if enemyRoot and (enemyRoot.Position - anchorRoot.Position).Magnitude
                            <= Settings.BringMobsDistance then
                            pullMob(enemyRoot, anchorRoot.CFrame)
                        end
                    end
                end
            end)
            if not ok and not warned then
                warned = true
                warn("[Regving] Gom quái: " .. tostring(err))
            end
        end
        task.wait(0.1)
    end
end)

-- [15] TU BAY LEN DAU QUAI + DANH TU XA (khong can cham vao man hinh)
mainTab:CreateToggle({
    name = "Tự bay đầu quái + đánh xa",
    value = false,
    flag = "Hover",
    callback = function(value)
        Settings.Hover = value
        if not Settings.AutoFarm and not xmasActive then holdCFrame = nil end
    end,
})

task.spawn(function()
    while running do
        -- Start Farm va Giang sinh tu dieu khien vi tri, vong nay chi lo khi ca hai tat
        if Settings.Hover and not Settings.Raid and not Settings.AutoFarm and not xmasActive then
            local root = getRoot()
            local folder = Workspace:FindFirstChild("Enemies")
            if not root then
                holdCFrame = nil
            elseif folder then
                local target, best = nil, math.max(Settings.DetectRange, 500)
                for _, enemy in ipairs(folder:GetChildren()) do
                    local _, enemyRoot = livingParts(enemy)
                    if enemyRoot then
                        -- khoang cach ngang: khong doi muc tieu chi vi dang o tren cao
                        local gap = enemyRoot.Position - root.Position
                        local flat = Vector3.new(gap.X, 0, gap.Z).Magnitude
                        if flat < best then target, best = enemyRoot, flat end
                    end
                end
                -- het quai thi giu nguyen cho dang bay, khong de rot xuong
                if target then
                    holdCFrame = CFrame.new(target.Position + Vector3.new(0, Settings.AirHeight, 0))
                end
            end
        end
        task.wait(0.1)
    end
end)

-- [16] RAID: mua chip, bat dau, danh lan luot dao 1 -> 5
-- Gia dinh (theo script cong khai, CHUA kiem chung trong game):
--   CommF_:InvokeServer("RaidsNpc", "Select", ten)  mua chip "Special Microchip"
--   ClickDetector nam trong model "RaidSummon2" bat dau raid
--   Workspace._WorldOrigin.Locations["Island 1".."Island 5"]
local raidTab = window:CreateTab({ name = "Raid", icon = 6023426915 })
local raidChip, raidAutoBuy, raidRun = "Flame", false, 0
local raidStatus = raidTab:CreateText({ name = "Trạng thái", text = "Đang tắt" })

raidTab:CreateDropdown({
    name = "Loại raid",
    options = { "Flame", "Ice", "Quake", "Light", "Dark", "Spider", "Rumble", "Magma", "Buddha", "Sand", "Phoenix", "Dough" },
    value = "Flame",
    flag = "RaidChip",
    callback = function(value) raidChip = value or "Flame" end,
})

raidTab:CreateToggle({
    name = "Auto mua chip (tốn Beli)",
    value = false,
    flag = "RaidAutoBuy",
    callback = function(value) raidAutoBuy = value end,
})

local function hasChip()
    local char, backpack = Plr.Character, Plr:FindFirstChild("Backpack")
    return (char and char:FindFirstChild("Special Microchip")
        or backpack and backpack:FindFirstChild("Special Microchip")) ~= nil
end

-- dao raid so <index> gan nguoi choi (moi nhom raid o mot khu rieng)
local function raidIsland(index, from)
    local origin = Workspace:FindFirstChild("_WorldOrigin")
    local locations = origin and origin:FindFirstChild("Locations")
    if not locations then return nil end
    local best, bestDistance = nil, 4500
    for _, object in ipairs(locations:GetChildren()) do
        if object.Name == "Island " .. index then
            local cf = toCFrame(object)
            if cf and (cf.Position - from).Magnitude < bestDistance then
                best, bestDistance = cf.Position, (cf.Position - from).Magnitude
            end
        end
    end
    return best
end

local function pressRaidButton()
    local map = Workspace:FindFirstChild("Map")
    local summon = map and map:FindFirstChild("RaidSummon2", true)
    local detector = summon and summon:FindFirstChildWhichIsA("ClickDetector", true)
    if detector and type(fireclickdetector) == "function" then
        fireclickdetector(detector)
        return true
    end
    return false
end

-- Dao 4-5: ha quai ngay. Chi tac dong len quai ma may ban dang giu quyen vat ly
-- (isnetworkowner); neu khong, Health = 0 chi la gia o may ban va script se bo sot quai.
local ownerWarned = false

local function instantKill(folder, center)
    if type(isnetworkowner) ~= "function" then
        if not ownerWarned then
            ownerWarned = true
            notify("Executor thiếu isnetworkowner: chỉ đánh aura")
        end
        return
    end
    for _, enemy in ipairs(folder:GetChildren()) do
        local hum, enemyRoot = livingParts(enemy)
        if hum and (enemyRoot.Position - center).Magnitude < 1000 then
            local ok, owned = pcall(isnetworkowner, enemyRoot)
            if ok and owned then hum.Health = 0 end
        end
    end
end

local function raidLoop(run)
    local island, clearSince, lastBuy, lastPress = 1, nil, 0, 0
    local retreating = false -- mau thap: bay cao de hoi mau
    while running and run == raidRun do
        local root = getRoot()
        local first = root and raidIsland(1, root.Position)
        local current = root and (raidIsland(island, root.Position) or first)

        if not root then
            holdCFrame, island, clearSince = nil, 1, nil
            raidStatus:Set("Chờ hồi sinh")
        elseif not current then
            holdCFrame, island, clearSince = nil, 1, nil
            if not hasChip() then
                raidStatus:Set(raidAutoBuy and "Đang mua chip" or "Chưa có chip")
                if raidAutoBuy and os.clock() - lastBuy >= 15 then
                    lastBuy = os.clock()
                    local ok, result = pcall(invokeCommF, "RaidsNpc", "Select", raidChip)
                    if not ok then warn("[Regving] mua chip: " .. tostring(result)) end
                end
            elseif os.clock() - lastPress >= 20 then
                lastPress = os.clock()
                raidStatus:Set(pressRaidButton() and "Đã bấm bắt đầu" or "Hãy tự bấm nút bắt đầu raid")
            end
        else
            local folder = Workspace:FindFirstChild("Enemies")
            local target, best = nil, 1000
            for _, enemy in ipairs(folder and folder:GetChildren() or {}) do
                local _, enemyRoot = livingParts(enemy)
                if enemyRoot and (enemyRoot.Position - current).Magnitude < best then
                    target, best = enemyRoot, (enemyRoot.Position - current).Magnitude
                end
            end
            raidStatus:Set("Raid: đảo " .. island)
            if island >= 4 and folder then instantKill(folder, current) end
            local _, hum = getRoot()
            local ratio = hum and hum.Health / math.max(hum.MaxHealth, 1) or 1
            -- duoi 35% thi rut, hoi tren 70% moi danh tiep
            retreating = ratio < 0.35 or (retreating and ratio < 0.7)
            if retreating then
                clearSince = nil
                holdCFrame = CFrame.new(current + Vector3.new(0, Settings.AirHeight + 120, 0))
                raidStatus:Set("Raid: máu thấp, đang bay cao hồi máu")
            elseif target then
                clearSince = nil
                holdCFrame = CFrame.new(target.Position + Vector3.new(0, Settings.AirHeight, 0))
                if (target.Position - root.Position).Magnitude <= Settings.AirHeight + 15 then
                    useNextSkill() -- theo "Select Skills" / "Auto Skill" o tab Misc
                end
            else
                holdCFrame = CFrame.new(current + Vector3.new(0, Settings.AirHeight + 20, 0))
                clearSince = clearSince or os.clock()
                -- sach quai 5 giay va dao sau da co thi qua dao
                if os.clock() - clearSince >= 5 and island < 5 and raidIsland(island + 1, root.Position) then
                    island, clearSince = island + 1, nil
                end
            end
        end
        task.wait(0.2)
    end
end

local raidToggle = raidTab:CreateToggle({
    name = "Auto Raid (aura + đảo 1-5)",
    value = false,
    flag = "AutoRaid",
    callback = function(value)
        raidRun = raidRun + 1
        Settings.Raid = value
        holdCFrame = nil
        if not value then
            raidStatus:Set("Đang tắt")
            return
        end
        if farmEnabled then farmToggle:Set(false) end
        raidLoop(raidRun)
    end,
})
table.insert(stopOtherModes, function()
    if Settings.Raid then raidToggle:Set(false) end
end)

-- [17] DAO RONG: cac nut doc lap
-- Luu y: ten object/remote cua su kien co the thay doi theo ban cap nhat Blox Fruits.
local dragonTab = window:CreateTab({ name = "Đảo rồng", icon = 6023426915 })
local seekStatus = dragonTab:CreateText({ name = "Trạng thái", text = "Đang tắt" })
local dragonRun = { sail = 0, collect = 0, activate = 0, golem = 0, lava = 0, all = 0 }
local dragonFlags = { sail = false, collect = false, activate = false, golem = false, lava = false, all = false }
local boatName, boatSpeed = "PirateGrandBrigade", 150
-- kich hoat ProximityPrompt / ClickDetector gan nhan vat nhat
local function interact()
    local root = getRoot()
    if not root then return false end
    local best, bestDistance = nil, 12
    for _, object in ipairs(Workspace:GetDescendants()) do
        if (object:IsA("ProximityPrompt") and object.Enabled) or object:IsA("ClickDetector") then
            local holder = object.Parent
            local position = holder and holder:IsA("Attachment") and holder.WorldPosition
            if not position then
                local cf = holder and toCFrame(holder)
                position = cf and cf.Position
            end
            local distance = position and (position - root.Position).Magnitude
            if distance and distance < bestDistance then best, bestDistance = object, distance end
        end
    end
    if not best then return false end
    if best:IsA("ProximityPrompt") then
        return type(fireproximityprompt) == "function" and (pcall(fireproximityprompt, best))
    end
    return type(fireclickdetector) == "function" and (pcall(fireclickdetector, best))
end

dragonTab:CreateDropdown({
    name = "Loại thuyền",
    options = { "PirateGrandBrigade", "PirateBrigade", "Guardian" },
    value = boatName,
    flag = "DragonBoatName",
    callback = function(value) boatName = value or "PirateGrandBrigade" end,
})
dragonTab:CreateSlider({
    name = "Tốc độ thuyền",
    range = {50, 300}, increment = 25, value = 150,
    flag = "DragonBoatSpeed",
    callback = function(value) boatSpeed = value end,
})
local function dragonActive(key, token)
    return running and dragonRun[key] == token and dragonFlags[key]
end

local function dragonIsland()
    local map = Workspace:FindFirstChild("Map")
    return map and map:FindFirstChild("PrehistoricIsland")
end

local function dragonMove(key, token, position, seconds)
    local deadline = os.clock() + (seconds or 120)
    while dragonActive(key, token) and os.clock() < deadline do
        local root, hum = getRoot()
        if not root then return false end
        if hum.SeatPart then
            holdCFrame = nil
            hum.Sit = false
            hum.Jump = true
            task.wait(0.3)
            continue
        end
        holdCFrame = CFrame.new(position)
        if (root.Position - position).Magnitude <= 6 then return true end
        task.wait(0.1)
    end
    return false
end

local function dragonRelic(island)
    for _, obj in ipairs(island:GetDescendants()) do
        local n = obj.Name:lower()
        if n:find("relic", 1, true) or n:find("skull", 1, true) then
            local cf = toCFrame(obj)
            if cf then return obj, cf.Position end
        end
    end
end

-- Vi tri nguoi ban thuyen o Tiki, ten "Owner" va huong Sea 6 lay tu script cong khai, CHUA kiem chung
local TIKI_DEALER = Vector3.new(-16927.451, 9.086, 433.864)
local SEA_SIX = Vector3.new(-10000000, 31, 37016.25)

local claimedBoat = nil -- thuyen da xac dinh la cua minh
local claimedSeat = nil -- ghe minh da tung ngoi tren thuyen do (co the khong phai VehicleSeat)
local buyNote = "" -- ket qua lan mua gan nhat

-- model thuyen = con truc tiep cua Workspace.Boats chua part do
local function boatOf(part)
    local boats = Workspace:FindFirstChild("Boats")
    if not boats or not part or not part:IsDescendantOf(boats) then return nil end
    while part.Parent ~= boats do part = part.Parent end
    return part
end

local function seatOf(boat)
    return boat:FindFirstChildWhichIsA("VehicleSeat", true)
end

local function myBoatSeat()
    local boats = Workspace:FindFirstChild("Boats")
    if not boats then return nil end
    local root, hum = getRoot()

    -- dang tu ngoi ghe lai thuyen nao thi dung thuyen do
    local sitting = hum and hum.SeatPart
    local sittingBoat = sitting and boatOf(sitting)
    if sittingBoat then
        -- nhan ca Seat lan VehicleSeat, tru thuyen ghi ro chu la nguoi khac
        local owner = sittingBoat:FindFirstChild("Owner")
        local value = sittingBoat:GetAttribute("Owner")
        if owner and owner:IsA("ValueBase") then value = owner.Value end
        if value == nil or value == Plr or tostring(value) == Plr.Name or tostring(value) == tostring(Plr.UserId) then
            claimedBoat, claimedSeat = sittingBoat, sitting
            return sitting, claimedBoat
        end
    end
    if claimedBoat and claimedBoat.Parent == boats then
        local seat = claimedSeat and claimedSeat:IsDescendantOf(claimedBoat) and claimedSeat or seatOf(claimedBoat)
        if seat then return seat, claimedBoat end
    end
    claimedBoat = nil

    for _, boat in ipairs(boats:GetChildren()) do
        local owner = boat:FindFirstChild("Owner")
        local value = boat:GetAttribute("Owner")
        if owner and owner:IsA("ValueBase") then value = owner.Value end
        local seat = seatOf(boat)
        if seat then
            if value ~= nil then
                if value == Plr or tostring(value) == Plr.Name or tostring(value) == tostring(Plr.UserId) then
                    return seat, boat
                end
            elseif boat.Name == boatName and root and not seat.Occupant
                and (seat.Position - root.Position).Magnitude < 150 then
                return seat, boat
            end
        end
    end
    return nil
end

-- thuyen moi xuat hien sau khi mua, gan nguoi ban nhat va chua ai lai
local function newBoatSeat(before)
    local boats = Workspace:FindFirstChild("Boats")
    local best, bestBoat, bestScore = nil, nil, 1500
    for _, boat in ipairs(boats and boats:GetChildren() or {}) do
        local seat = not before[boat] and seatOf(boat)
        if seat and not seat.Occupant then
            -- uu tien dung ten loai thuyen da chon
            local score = (seat.Position - TIKI_DEALER).Magnitude - (boat.Name == boatName and 500 or 0)
            if score < bestScore then best, bestBoat, bestScore = seat, boat, score end
        end
    end
    return best, bestBoat
end

local function boatReport(reply)
    local lines = { "PlaceId " .. game.PlaceId, "Team " .. tostring(Plr.Team),
        "Loai thuyen " .. boatName, "BuyBoat tra ve: " .. tostring(reply) }
    local root = getRoot()
    if root then table.insert(lines, "Vi tri " .. tostring(root.Position)) end
    local _, hum = getRoot()
    local sitting = hum and hum.SeatPart
    table.insert(lines, "SeatPart: " .. (sitting and (sitting.ClassName .. " | " .. sitting:GetFullName()) or "nil"))
    local boats = Workspace:FindFirstChild("Boats")
    if not boats then table.insert(lines, "Khong co Workspace.Boats") end
    for _, boat in ipairs(boats and boats:GetChildren() or {}) do
        if #lines > 300 then break end
        local owner = boat:FindFirstChild("Owner")
        local seat = seatOf(boat)
        table.insert(lines, string.format("%s | Owner=%s (%s) | attr=%s | ghe=%s", boat.Name,
            tostring(owner and owner:IsA("ValueBase") and owner.Value), owner and owner.ClassName or "khong",
            tostring(boat:GetAttribute("Owner")),
            seat and tostring(math.floor((seat.Position - TIKI_DEALER).Magnitude)) or "khong"))
        for _, child in ipairs(boat:GetChildren()) do
            table.insert(lines, "  " .. child.ClassName .. " " .. child.Name)
        end
        for _, part in ipairs(boat:GetDescendants()) do
            if part:IsA("Seat") or part:IsA("VehicleSeat") or part.Name:lower():find("seat", 1, true) then
                table.insert(lines, "  SEAT? " .. part.ClassName .. " " .. part:GetFullName())
            end
        end
    end
    local text = table.concat(lines, "\n")
    print("[Regving] Thuyen\n" .. text)
    if type(writefile) == "function" then pcall(writefile, "regving_boat.txt", text) end
    if type(setclipboard) == "function" then pcall(setclipboard, text) end
end

local function boardBoat(key, token, seat)
    local deadline = os.clock() + 120
    while dragonActive(key, token) and seat.Parent and os.clock() < deadline do
        local root, hum = getRoot()
        if not root then break end
        if hum.SeatPart == seat then holdCFrame = nil; return true end
        if (root.Position - seat.Position).Magnitude > 10 then
            holdCFrame = CFrame.new(seat.Position + Vector3.new(0, 3, 0))
            task.wait(0.1)
        else
            holdCFrame = nil
            hum.Sit = false
            root.CFrame = seat.CFrame * CFrame.new(0, 1, 0)
            seat:Sit(hum)
            task.wait(0.6)
        end
    end
    holdCFrame = nil
    return false
end

local boughtToken = nil -- moi lan bat cong tac chi mua mot chiec
local arrivedToken = nil -- cong tac lai thuyen chi bay vao dao mot lan

local function buyAndBoard(token)
    local seat = myBoatSeat()
    if not seat then
        if boughtToken == token then
            seekStatus:Set(buyNote)
            return
        end
        if World1 or World2 then seekStatus:Set("Đảo Rồng chỉ có ở Sea 3"); return end
        seekStatus:Set("Đang bay đến người bán thuyền ở Tiki")
        if not dragonMove("sail", token, TIKI_DEALER, 180) then return end
        task.wait(1) -- giu nguyen vi tri canh NPC trong luc mua
        if not dragonActive("sail", token) then return end
        boughtToken = token
        local before = {}
        local boats = Workspace:FindFirstChild("Boats")
        for _, boat in ipairs(boats and boats:GetChildren() or {}) do before[boat] = true end
        local ok, reply = pcall(invokeCommF, "BuyBoat", boatName)
        seekStatus:Set("Đã gửi lệnh mua (" .. tostring(reply) .. ")")
        if not ok then warn("[Regving] BuyBoat: " .. tostring(reply)) end
        local deadline = os.clock() + 8
        repeat
            task.wait(0.5)
            seat = myBoatSeat()
            if not seat then
                seat, claimedBoat = newBoatSeat(before)
            end
        until seat or os.clock() > deadline or not dragonActive("sail", token)
        holdCFrame = nil
        if not seat then
            buyNote = "Không thấy thuyền (" .. tostring(reply) .. "). Hãy tự mua và ngồi ghế lái"
            seekStatus:Set(buyNote)
            boatReport(reply)
            return
        end
    end
    local _, hum = getRoot()
    if hum and hum.SeatPart == seat then return end
    seekStatus:Set("Đang bay lên ghế lái")
    if boardBoat("sail", token, seat) then
        seekStatus:Set("Đã lên ghế lái")
    elseif dragonActive("sail", token) then
        seekStatus:Set("Chưa ngồi được vào ghế, đang thử lại")
    end
end

local function dragonLocation()
    local island = dragonIsland()
    if island then return island:GetPivot().Position end
    local origin = Workspace:FindFirstChild("_WorldOrigin")
    local locations = origin and origin:FindFirstChild("Locations")
    local place = locations and locations:FindFirstChild("Prehistoric Island")
    local cf = place and toCFrame(place)
    return cf and cf.Position
end

local function sailToDragon(token, seat)
    local boat = boatOf(seat)
    if not boat then return end
    seekStatus:Set("Đang lái thuyền ra Sea 6 tìm đảo")
    while dragonActive("sail", token) and not dragonLocation() and seat.Parent do
        local delta = RunService.Heartbeat:Wait()
        local _, hum = getRoot()
        if not hum or hum.SeatPart ~= seat then
            seekStatus:Set("Đã rời ghế thuyền, đang lên lại")
            return
        end
        local gap = SEA_SIX - seat.Position
        local direction = Vector3.new(gap.X, 0, gap.Z).Unit
        boat:PivotTo(boat:GetPivot() + direction * boatSpeed * delta)
        seat.AssemblyLinearVelocity = Vector3.zero
    end
end

local function dragonLava(island)
    local rocks = island:FindFirstChild("VolcanoRocks", true)
    for _, rock in ipairs(rocks and rocks:GetChildren() or {}) do
        for _, obj in ipairs(rock:GetDescendants()) do
            if (obj:IsA("ParticleEmitter") or obj:IsA("Beam")) and obj.Enabled then
                local cf = toCFrame(rock)
                if cf then return cf.Position end
            end
        end
    end
end

local function dragonGolem(from)
    local enemies = Workspace:FindFirstChild("Enemies")
    local best, bestD = nil, 1500
    for _, enemy in ipairs(enemies and enemies:GetChildren() or {}) do
        if enemy.Name:lower():find("golem", 1, true) then
            local hum, root = livingParts(enemy)
            if hum and root and hum.Health > 0 then
                local d = (root.Position - from).Magnitude
                if d < bestD then best, bestD = root, d end
            end
        end
    end
    return best
end

local function dragonAttackAt(position, height)
    local root, hum = getRoot()
    if not root or not hum then return end
    holdCFrame = CFrame.new(position + Vector3.new(0, height or Settings.AirHeight, 0))
    local tool = equipTool(Plr.Character, hum)
    if tool and tool.Parent == Plr.Character then
        attackM1(tool)
        local old = Settings.AutoSkill
        Settings.AutoSkill = true
        useNextSkill()
        Settings.AutoSkill = old
    end
end

local function dragonIdle(island)
    local _, relic = dragonRelic(island)
    holdCFrame = CFrame.new(relic and relic + Vector3.new(0, 30, 0)
        or island:GetPivot().Position + Vector3.new(0, 150, 0))
end

local function activateDragonIsland(token, key)
    local island = dragonIsland()
    if not island then return false end
    local relic, position = dragonRelic(island)
    local prompt = nil
    local core = island:FindFirstChild("Core")
    local holder = core and core:FindFirstChild("ActivationPrompt") -- ten doan theo script cong khai
    prompt = (holder or relic) and (holder or relic):FindFirstChildWhichIsA("ProximityPrompt", true)
    if prompt then
        local cf = toCFrame(prompt.Parent)
        position = cf and cf.Position or position
    end
    if not position then
        seekStatus:Set("Không thấy cổ vật/hộp sọ để kích hoạt")
        return false
    end
    seekStatus:Set("Đang bay đến điểm kích hoạt đảo")
    if not dragonMove(key, token, position + Vector3.new(0, 4, 0), 120) then return false end
    holdCFrame = nil
    task.wait(0.5)
    if not (prompt and type(fireproximityprompt) == "function" and pcall(fireproximityprompt, prompt)) then
        interact()
        pcall(function()
            local vim = game:GetService("VirtualInputManager")
            vim:SendKeyEvent(true, Enum.KeyCode.E, false, game)
            task.wait((prompt and prompt.HoldDuration or 1) + 0.2)
            vim:SendKeyEvent(false, Enum.KeyCode.E, false, game)
        end)
    end
    seekStatus:Set("Đã thử kích hoạt; chờ trạng thái sự kiện")
    return true
end

local function collectDragonDrops(token, key)
    local island = dragonIsland()
    if not island then return end
    local found = {}
    for _, obj in ipairs(Workspace:GetDescendants()) do
        local n = obj.Name:lower()
        -- chi nhan vat nhat duoc, tranh bay quanh do trang tri co chu egg/bone
        if (n:find("egg", 1, true) or n:find("bone", 1, true))
            and (obj:IsA("BasePart") or obj:IsA("Model"))
            and (n == "dinobone" or n == "dragonegg"
                or obj:FindFirstChildWhichIsA("ProximityPrompt", true)
                or obj:FindFirstChildWhichIsA("TouchTransmitter", true)) then
            local cf = toCFrame(obj)
            if cf and (cf.Position - island:GetPivot().Position).Magnitude < 1800 then
                table.insert(found, { object = obj, position = cf.Position })
            end
        end
    end
    table.sort(found, function(a, b)
        local root = getRoot()
        if not root then return false end
        return (a.position - root.Position).Magnitude < (b.position - root.Position).Magnitude
    end)
    for _, drop in ipairs(found) do
        if not dragonActive(key, token) then break end
        if drop.object.Parent then
            seekStatus:Set("Đang tìm nhặt trứng/xương")
            if dragonMove(key, token, drop.position + Vector3.new(0, 2, 0), 35) then
                holdCFrame = nil
                local obj = drop.object
                local part = obj:IsA("BasePart") and obj or obj:FindFirstChildWhichIsA("BasePart", true)
                local prompt = obj:FindFirstChildWhichIsA("ProximityPrompt", true)
                if prompt and type(fireproximityprompt) == "function" then
                    pcall(fireproximityprompt, prompt)
                elseif part and type(firetouchinterest) == "function" then
                    pcall(function()
                        firetouchinterest(getRoot(), part, 0)
                        task.wait(0.1)
                        firetouchinterest(getRoot(), part, 1)
                    end)
                else
                    interact()
                end
                task.wait(0.35)
            end
        end
    end
    if #found == 0 and key == "collect" then seekStatus:Set("Không thấy vật phẩm trứng/xương trong Workspace") end
end

local dragonToggles = {}
local ISLAND_KEYS = { collect = true, activate = true, golem = true, lava = true, all = true }

local function startDragonToggle(key, value, worker)
    if value and ISLAND_KEYS[key] then
        for other in pairs(ISLAND_KEYS) do
            if other ~= key and dragonFlags[other] then
                dragonFlags[other] = false
                dragonRun[other] = dragonRun[other] + 1
                dragonToggles[other]:Set(false, true)
                holdCFrame = nil
            end
        end
    end
    dragonFlags[key] = value
    dragonRun[key] = dragonRun[key] + 1
    -- Seek cho phep vong Heartbeat/Stepped bay theo holdCFrame khi co muc Dao rong dang bat
    local seeking = false
    for _, on in pairs(dragonFlags) do seeking = seeking or on end
    Settings.Seek = seeking
    local token = dragonRun[key]
    if not value then
        holdCFrame = nil
        seekStatus:Set("Đã tắt mục: " .. key)
        return
    end
    if farmEnabled then farmToggle:Set(false) end
    task.spawn(function()
        while dragonActive(key, token) do
            local ok, err = pcall(worker, token)
            if not ok then warn("[Regving] Đảo Rồng/" .. key .. ": " .. tostring(err)) end
            if dragonActive(key, token) then task.wait(1.5) end
        end
    end)
end

table.insert(stopOtherModes, function()
    for key, toggle in pairs(dragonToggles) do
        if dragonFlags[key] then toggle:Set(false) end
    end
end)

dragonTab:CreateSection({ name = "Di chuyển ra biển" })
dragonToggles.sail = dragonTab:CreateToggle({
    name = "1. Tự mua thuyền và lái ra đảo",
    value = false, flag = "DragonAutoSail",
    callback = function(v)
        startDragonToggle("sail", v, function(token)
            local root = getRoot()
            if not root then return end
            local spot = dragonLocation()
            if spot then
                if arrivedToken == token then return end
                local island = dragonIsland()
                local _, relic = nil, nil
                if island then _, relic = dragonRelic(island) end
                local goal = relic and relic + Vector3.new(0, 30, 0) or spot + Vector3.new(0, 150, 0)
                seekStatus:Set("Thấy Đảo Rồng, đang bay vào")
                if dragonMove("sail", token, goal, 180) then
                    arrivedToken = token
                    seekStatus:Set("Đã tới Đảo Rồng, tự làm sự kiện")
                    if not dragonFlags.all then dragonToggles.all:Set(true) end
                end
                return
            end
            arrivedToken = nil
            buyAndBoard(token) -- chua co thuyen thi mua, co roi thi chi len ghe
            local seat = myBoatSeat()
            local _, current = getRoot()
            if seat and current and current.SeatPart == seat then sailToDragon(token, seat) end
        end)
    end,
})

dragonTab:CreateButton({
    name = "Chẩn đoán thuyền (copy báo cáo)",
    callback = function()
        boatReport("bam nut chan doan")
        notify("Đã tạo báo cáo thuyền (clipboard và regving_boat.txt)")
    end,
})

dragonTab:CreateSection({ name = "Đảo Rồng" })
dragonToggles.collect = dragonTab:CreateToggle({
    name = "2. Tự nhặt trứng và xương",
    value = false, flag = "DragonCollect",
    callback = function(v)
        startDragonToggle("collect", v, function(token)
            collectDragonDrops(token, "collect")
            task.wait(3)
        end)
    end,
})
dragonToggles.activate = dragonTab:CreateToggle({
    name = "3. Tự kích hoạt Đảo Rồng",
    value = false, flag = "DragonActivate",
    callback = function(v)
        startDragonToggle("activate", v, function(token)
            if dragonIsland() then activateDragonIsland(token, "activate")
            else seekStatus:Set("Chưa phát hiện PrehistoricIsland") end
            task.wait(5)
        end)
    end,
})
dragonToggles.golem = dragonTab:CreateToggle({
    name = "4. Tự đánh Lava Golem",
    value = false, flag = "DragonGolem",
    callback = function(v)
        startDragonToggle("golem", v, function(token)
            local island = dragonIsland()
            if not island then seekStatus:Set("Chưa có Đảo Rồng"); task.wait(2); return end
            local golem = dragonGolem(island:GetPivot().Position)
            if golem then
                seekStatus:Set("Đang đánh Lava Golem")
                dragonAttackAt(golem.Position, Settings.AirHeight)
            else
                seekStatus:Set("Đang tìm Lava Golem")
                dragonIdle(island)
            end
            task.wait(0.2)
        end)
    end,
})
dragonToggles.lava = dragonTab:CreateToggle({
    name = "5. Tự lấp khe Lava (tự dùng chiêu)",
    value = false, flag = "DragonLava",
    callback = function(v)
        startDragonToggle("lava", v, function(token)
            local island = dragonIsland()
            if not island then seekStatus:Set("Chưa có Đảo Rồng"); task.wait(2); return end
            local lava = dragonLava(island)
            if lava then
                seekStatus:Set("Đang xử lý khe Lava bằng M1 + chiêu")
                dragonAttackAt(lava, 10)
            else
                seekStatus:Set("Không phát hiện khe Lava đang hoạt động")
                dragonIdle(island)
            end
            task.wait(0.25)
        end)
    end,
})
local activatedIsland, lastActivate, lastDrops = nil, 0, 0

dragonToggles.all = dragonTab:CreateToggle({
    name = "6. Tự làm Đảo Rồng (tổng hợp)",
    value = false, flag = "DragonAutoAll",
    callback = function(v)
        startDragonToggle("all", v, function(token)
            local island = dragonIsland()
            if not island then
                seekStatus:Set("Đang chờ Đảo Rồng xuất hiện")
                task.wait(3)
                return
            end
            local center = island:GetPivot().Position
            local golem = dragonGolem(center)
            local lava = dragonLava(island)
            if golem then
                seekStatus:Set("Đảo Rồng: đang đánh Golem")
                dragonAttackAt(golem.Position, Settings.AirHeight)
            elseif lava then
                seekStatus:Set("Đảo Rồng: đang lấp khe Lava và dùng chiêu")
                dragonAttackAt(lava, 10)
            else
                seekStatus:Set("Đảo Rồng: đang chờ khe Lava/Golem")
                dragonIdle(island)
                -- da kich hoat roi thi nhat trung/xuong khi co (quet toi da 3 giay mot lan)
                if activatedIsland == island and os.clock() - lastDrops >= 3 then
                    lastDrops = os.clock()
                    collectDragonDrops(token, "all")
                end
                -- chi kich hoat khi khong co gi de danh; khong biet da thanh cong chua nen thu lai sau 30 giay
                if not dragonFlags.activate and (activatedIsland ~= island or os.clock() - lastActivate >= 30)
                    and dragonRelic(island) and activateDragonIsland(token, "all") then
                    activatedIsland, lastActivate = island, os.clock()
                end
            end
            task.wait(0.25)
        end)
    end,
})
