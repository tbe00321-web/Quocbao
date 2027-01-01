-- BloxFruitHop: tìm trái ác quỷ, bay tới nhặt, lưu kho, đổi server.
-- Chạy bằng executor. Lưu file này vào thư mục "workspace" của executor
-- với đúng tên Config.ScriptFile để tự chạy lại sau khi đổi server.

local Config = {
    ScriptFile = "BloxFruitHop.luau",
    SettingsFile = "BloxFruitHop.settings.json",

    -- Tên phụ thuộc game. Nguồn: script công khai của cộng đồng,
    -- CHƯA đo trên bản Blox Fruits hiện tại. Sai thì sửa ở đây.
    Game = {
        CommRemote = "CommF_",             -- ReplicatedStorage.Remotes.CommF_
        BrowserRemote = "__ServerBrowser", -- ReplicatedStorage.__ServerBrowser
        SetTeamCommand = "SetTeam",
        StoreCommand = "StoreFruit",
        InventoryCommand = "getInventory",
        FruitItemType = "Blox Fruit",
        FruitNameMatch = "Fruit",
        OriginalNameAttribute = "OriginalName",
    },

    Team = "Pirates",       -- "Pirates" hoặc "Marines"
    SettleSeconds = 8,      -- chờ map tải trước khi kết luận không có trái
    MaxPlayers = 11,        -- bỏ qua server đông hơn số này
    VisitedTtl = 3600,      -- giây trước khi được quay lại server cũ
    FlyTimeout = 150,
    MaxCoordinate = 1000000,

    Speed = 250,          -- studs/giây, chưa hiệu chỉnh
    CruiseHeight = 300,   -- độ cao bay ngang tối thiểu (Y), chưa đo
    CruiseClearance = 100,-- luôn cao hơn trái ít nhất chừng này
    NearRadius = 60,      -- khoảng cách ngang thì bắt đầu hạ xuống
    HopWithDuplicate = true, -- trái ĐÃ CÓ trong kho: vẫn đổi server (mất trái đó)

    -- Tàu Ma (Sea 2). Tọa độ lấy từ script công khai, CHƯA đo.
    Ship = {
        EntranceCommand = "requestEntrance",
        Inside = { 923.21252441406, 126.9760055542, 32852.83203125 },
        Outside = { -6508.5581054688, 89.034996032715, -132.83953857422 },
        InsideRadius = 3000, -- giả định: trái trong bán kính này là ở trong tàu
    },
}

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")
local HttpService = game:GetService("HttpService")
local UserInputService = game:GetService("UserInputService")

if not game:IsLoaded() then game.Loaded:Wait() end
local player = Players.LocalPlayer

local env = (getgenv and getgenv()) or _G
if env.BloxFruitHopStop then env.BloxFruitHopStop() end

-- Chỉ chạy trong Blox Fruits: autoexec chạy ở mọi game.
local remoteFolder = ReplicatedStorage:WaitForChild("Remotes", 60)
if not (remoteFolder and remoteFolder:WaitForChild(Config.Game.CommRemote, 30)) then
    warn("[BloxFruitHop] Không thấy remote của Blox Fruits, dừng script")
    return
end

local alive = true
local connections = {}
local savedCollision = {}

-- Server đã ghé ------------------------------------------------------------

local visited = {}

local function loadVisited()
    if not (isfile and readfile and isfile(Config.SettingsFile)) then return end
    local ok, data = pcall(function()
        return HttpService:JSONDecode(readfile(Config.SettingsFile))
    end)
    if ok and type(data) == "table" and type(data.Visited) == "table" then
        visited = data.Visited
    end
end

local function saveVisited()
    if not writefile then return end
    pcall(function()
        writefile(Config.SettingsFile, HttpService:JSONEncode({ Visited = visited }))
    end)
end

loadVisited()

-- Đường bay (hàm thuần) ----------------------------------------------------

-- PLAN-BEGIN
-- Y là trục lên. Xa: bay thẳng đứng lên, rồi bay ngang. Gần: hạ xuống trái.
local function planStep(px, py, pz, tx, ty, tz, step, cruiseY, nearRadius, direct)
    local dx, dy, dz = tx - px, ty - py, tz - pz
    local flat = math.sqrt(dx * dx + dz * dz)
    if not direct and flat > nearRadius then
        if py < cruiseY - 1 then
            return px, math.min(py + step, cruiseY), pz, "lên"
        end
        local t = math.min(step / flat, 1)
        return px + dx * t, py, pz + dz * t, "ngang"
    end
    local length = math.sqrt(dx * dx + dy * dy + dz * dz)
    if length <= step then return tx, ty, tz, "đến" end
    local t = step / length
    return px + dx * t, py + dy * t, pz + dz * t, "xuống"
end
-- PLAN-END

-- Bảng trạng thái (không có nút bật/tắt) -----------------------------------

local gui = Instance.new("ScreenGui")
gui.Name = "BloxFruitHop"
gui.ResetOnSpawn = false
local parented = pcall(function()
    gui.Parent = (gethui and gethui()) or game:GetService("CoreGui")
end)
if not parented then gui.Parent = player:WaitForChild("PlayerGui") end

local status = Instance.new("TextLabel")
status.Size = UDim2.fromOffset(280, 52)
status.Position = UDim2.fromOffset(20, 90)
status.BackgroundColor3 = Color3.fromRGB(25, 25, 30)
status.BorderSizePixel = 0
status.TextColor3 = Color3.new(1, 1, 1)
status.Font = Enum.Font.Gotham
status.TextSize = 14
status.TextWrapped = true
status.Text = "Đang khởi động..."
status.Parent = gui

local title = Instance.new("TextLabel") -- gắn theo bảng trạng thái
title.Size = UDim2.new(1, 0, 0, 24)
title.Position = UDim2.fromOffset(0, -24)
title.BackgroundColor3 = Color3.fromRGB(45, 45, 55)
title.BorderSizePixel = 0
title.TextColor3 = Color3.new(1, 1, 1)
title.Font = Enum.Font.GothamBold
title.TextSize = 15
title.Text = "regving"
title.Parent = status

local reloadWarning = ""
local function setStatus(text)
    status.Text = text .. reloadWarning
end

-- Game ---------------------------------------------------------------------

local function comm(...)
    local remotes = ReplicatedStorage:FindFirstChild("Remotes")
    local remote = remotes and remotes:FindFirstChild(Config.Game.CommRemote)
    if not remote then
        return false, "không thấy remote " .. Config.Game.CommRemote
    end
    return pcall(remote.InvokeServer, remote, ...)
end

local function getCharacter()
    local character = player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if humanoid and root and humanoid.Health > 0 then
        return character, humanoid, root
    end
end

local function validPosition(position)
    -- NaN không bằng chính nó; inf vượt giới hạn.
    for _, v in ipairs({ position.X, position.Y, position.Z }) do
        if v ~= v or math.abs(v) > Config.MaxCoordinate then return false end
    end
    return true
end

local function isFruitName(instance)
    return string.find(instance.Name, Config.Game.FruitNameMatch, 1, true) ~= nil
end

local function heldFruits()
    local result = {}
    local containers = { player:FindFirstChildOfClass("Backpack"), player.Character }
    for i = 1, 2 do
        local container = containers[i]
        if container then
            for _, item in ipairs(container:GetChildren()) do
                if item:IsA("Tool") and isFruitName(item) then
                    table.insert(result, item)
                end
            end
        end
    end
    return result
end

local failedFruit = setmetatable({}, { __mode = "k" })

local function findFruit(origin)
    local best, bestHandle, bestDistance = nil, nil, math.huge
    for _, item in ipairs(workspace:GetChildren()) do
        if (item:IsA("Tool") or item:IsA("Model")) and isFruitName(item)
            and (failedFruit[item] or 0) < os.clock() then
            local handle = item:FindFirstChild("Handle")
            if handle and handle:IsA("BasePart") and validPosition(handle.Position) then
                local distance = (handle.Position - origin).Magnitude
                if distance < bestDistance then
                    best, bestHandle, bestDistance = item, handle, distance
                end
            end
        end
    end
    return best, bestHandle, bestDistance
end

local function restoreCollision()
    for part, value in pairs(savedCollision) do
        if part.Parent then part.CanCollide = value end
    end
    table.clear(savedCollision)
end

local function noclip(character)
    for _, part in ipairs(character:GetDescendants()) do
        if part:IsA("BasePart") and part.CanCollide then
            savedCollision[part] = true
            part.CanCollide = false
        end
    end
end

local hovering = nil

local function release()
    if hovering and hovering.Parent then hovering.Anchored = false end
    hovering = nil
end

local function toVector(t)
    return Vector3.new(t[1], t[2], t[3])
end

local function inShip(position)
    return (position - toVector(Config.Ship.Inside)).Magnitude < Config.Ship.InsideRadius
end

-- Bay tới điểm mà getTarget() trả về; nil nghĩa là mục tiêu đã mất.
local function flyTo(character, humanoid, root, getTarget, label, direct)
    release()
    humanoid.Sit = false
    local started = os.clock()
    local arrived = false
    while alive do
        if player.Character ~= character or humanoid.Health <= 0 then break end
        local target = getTarget()
        if not target or not validPosition(target) then break end
        if os.clock() - started > Config.FlyTimeout then break end

        local _, dt = RunService.Stepped:Wait()
        noclip(character)
        local p = root.Position
        local x, y, z, phase = planStep(p.X, p.Y, p.Z, target.X, target.Y, target.Z,
            Config.Speed * math.min(dt, 0.1),
            math.max(Config.CruiseHeight, target.Y + Config.CruiseClearance),
            Config.NearRadius, direct)
        root.AssemblyLinearVelocity = Vector3.zero
        root.CFrame = CFrame.new(x, y, z) * root.CFrame.Rotation
        if phase == "đến" then
            arrived = true
            break
        end
        setStatus(string.format("%s: bay %s, còn %d studs",
            label, phase, (target - root.Position).Magnitude))
    end
    restoreCollision()
    -- Mất mục tiêu giữa trời: treo tại chỗ để không rơi xuống biển.
    if not arrived and alive and humanoid.Health > 0 and root.Parent then
        root.AssemblyLinearVelocity = Vector3.zero
        root.Anchored = true
        hovering = root
    end
    return arrived
end

-- Gọi cổng của game rồi chờ nhân vật thật sự sang đúng phía.
local function useEntrance(destination, wantInside)
    release()
    for _ = 1, 3 do
        comm(Config.Ship.EntranceCommand, toVector(destination))
        task.wait(1.5)
        local character, _, root = getCharacter()
        if character and inShip(root.Position) == wantInside then return true end
    end
    return false
end

local function flyAndGrab(fruit, handle)
    local character, humanoid, root = getCharacter()
    if not character then return false end

    local function fruitPosition()
        if fruit.Parent == workspace and handle.Parent then return handle.Position end
    end

    local targetInside = inShip(handle.Position)
    if targetInside and not inShip(root.Position) then
        local door = toVector(Config.Ship.Outside)
        local atDoor = flyTo(character, humanoid, root, function()
            if fruitPosition() then return door end
        end, "Ra Tàu Ma", false)
        if not atDoor then return false end
        setStatus("Đang vào Tàu Ma")
        if not useEntrance(Config.Ship.Inside, true) then
            setStatus("Không vào được Tàu Ma")
            return false
        end
    elseif not targetInside and inShip(root.Position) then
        setStatus("Đang ra khỏi Tàu Ma")
        if not useEntrance(Config.Ship.Outside, false) then
            setStatus("Không ra được Tàu Ma")
            return false
        end
    end

    character, humanoid, root = getCharacter()
    if not character then return false end

    local before = #heldFruits()
    if not flyTo(character, humanoid, root, fruitPosition, fruit.Name, targetInside) then
        return false
    end

    -- Chạm vào Handle để nhặt; chờ server chuyển trái vào túi.
    local deadline = os.clock() + 4
    while alive and os.clock() < deadline and fruit.Parent == workspace do
        if player.Character ~= character or not handle.Parent then break end
        if (handle.Position - root.Position).Magnitude > 15 then break end
        root.CFrame = handle.CFrame
        if firetouchinterest then
            firetouchinterest(root, handle, 0)
            firetouchinterest(root, handle, 1)
        end
        task.wait(0.2)
    end
    task.wait(0.5)
    return #heldFruits() > before
end

-- true = đã có trong kho, false = chưa có, nil = không đọc được kho
local function isOwned(originalName)
    local ok, inventory = comm(Config.Game.InventoryCommand)
    if not ok or type(inventory) ~= "table" then return nil end
    for _, item in pairs(inventory) do
        if type(item) == "table" and item.Type == Config.Game.FruitItemType
            and item.Name == originalName then
            return true
        end
    end
    return false
end

local storeRetryAt = setmetatable({}, { __mode = "k" })
local duplicates = setmetatable({}, { __mode = "k" })

local function storeFruit(tool)
    if (storeRetryAt[tool] or 0) > os.clock() then return end
    storeRetryAt[tool] = os.clock() + 15

    local originalName = tool:GetAttribute(Config.Game.OriginalNameAttribute)
    if type(originalName) ~= "string" then
        setStatus("Không đọc được tên gốc của " .. tool.Name .. ", chưa lưu")
        return
    end
    if isOwned(originalName) == true then
        duplicates[tool] = true
        setStatus("Kho đã có " .. originalName .. ", giữ trên người")
        return
    end

    local ok, reply = comm(Config.Game.StoreCommand, originalName, tool)
    local deadline = os.clock() + 3
    while os.clock() < deadline do
        local parent = tool.Parent
        if parent ~= player.Character
            and parent ~= player:FindFirstChildOfClass("Backpack") then
            break
        end
        task.wait(0.2)
    end
    local stillHeld = table.find(heldFruits(), tool) ~= nil
    -- Chết cũng làm mất tool, nên xác nhận thêm bằng danh sách kho.
    if ok and not stillHeld and isOwned(originalName) ~= false then
        setStatus("Đã lưu " .. originalName)
    else
        setStatus("Lưu thất bại " .. originalName .. ": " .. tostring(reply))
    end
end

-- Đổi server ---------------------------------------------------------------

local function serversFromBrowser()
    local remote = ReplicatedStorage:FindFirstChild(Config.Game.BrowserRemote)
    if not remote then return {} end
    local found = {}
    for page = 1, 30 do
        if not alive then break end
        local ok, list = pcall(remote.InvokeServer, remote, page)
        if ok and type(list) == "table" then
            for jobId, info in pairs(list) do
                local count = type(info) == "table" and tonumber(info.Count)
                if type(jobId) == "string" and #jobId >= 32
                    and count and count <= Config.MaxPlayers then
                    table.insert(found, { id = jobId, browser = remote })
                end
            end
        end
        if #found >= 20 then break end
    end
    return found
end

local function serversFromWebApi()
    local found, cursor = {}, nil
    for _ = 1, 5 do
        local url = "https://games.roblox.com/v1/games/" .. game.PlaceId
            .. "/servers/Public?sortOrder=Asc&excludeFullGames=true&limit=100"
        if cursor then url = url .. "&cursor=" .. HttpService:UrlEncode(cursor) end
        local ok, body = pcall(function()
            return HttpService:JSONDecode(game:HttpGet(url))
        end)
        if not ok or type(body) ~= "table" or type(body.data) ~= "table" then break end
        for _, server in ipairs(body.data) do
            if type(server.id) == "string" and tonumber(server.playing)
                and server.playing <= Config.MaxPlayers then
                table.insert(found, { id = server.id })
            end
        end
        cursor = type(body.nextPageCursor) == "string" and body.nextPageCursor or nil
        if #found >= 20 or not cursor then break end
    end
    return found
end

local function queueReload()
    if env.BloxFruitHopQueued then return end
    local queue = queue_on_teleport or (syn and syn.queue_on_teleport)
    if not queue then
        reloadWarning = "\n(Executor không hỗ trợ tự chạy lại, dùng autoexec)"
    elseif not (isfile and isfile(Config.ScriptFile)) then
        reloadWarning = "\n(Không có file trong workspace, bỏ qua nếu dùng autoexec)"
    else
        queue(string.format("loadstring(readfile(%q))()", Config.ScriptFile))
        env.BloxFruitHopQueued = true
    end
end

local function freshServers(list)
    local result = {}
    for _, server in ipairs(list) do
        if server.id ~= game.JobId and not visited[server.id] then
            table.insert(result, server)
        end
    end
    return result
end

local teleportError = nil
table.insert(connections, TeleportService.TeleportInitFailed:Connect(function(who, _, message)
    if who == player then teleportError = message end
end))

local function hop()
    setStatus("Đang tìm server...")
    local now = os.time()
    for id, seen in pairs(visited) do
        if type(seen) ~= "number" or now - seen > Config.VisitedTtl then
            visited[id] = nil
        end
    end
    visited[game.JobId] = now

    local list = freshServers(serversFromBrowser())
    if #list == 0 then list = freshServers(serversFromWebApi()) end
    if #list == 0 then
        setStatus("Không lấy được server nào, thử lại sau 10 giây")
        task.wait(10)
        return
    end

    for _ = 1, math.min(5, #list) do
        if not alive then return end
        local server = table.remove(list, math.random(1, #list))
        visited[server.id] = os.time()
        saveVisited()
        teleportError = nil
        setStatus("Đang chuyển server...")
        local ok, err = pcall(function()
            if server.browser then
                server.browser:InvokeServer("teleport", server.id)
            else
                TeleportService:TeleportToPlaceInstance(game.PlaceId, server.id, player)
            end
        end)
        if not ok then teleportError = tostring(err) end
        local deadline = os.clock() + 15
        while alive and not teleportError and os.clock() < deadline do
            task.wait(0.5)
        end
        setStatus("Chuyển thất bại: " .. tostring(teleportError or "hết thời gian"))
        task.wait(2)
    end
end

-- Vòng lặp chính -----------------------------------------------------------

local function stop()
    if not alive then return end
    alive = false
    for _, connection in ipairs(connections) do connection:Disconnect() end
    restoreCollision()
    release()
    gui:Destroy()
    env.BloxFruitHopStop = nil
end
env.BloxFruitHopStop = stop -- chỉ dùng khi chạy lại script
queueReload()

local noFruitSince = nil

local function tick()
    if not player.Team then
        setStatus("Đang chọn phe " .. Config.Team)
        comm(Config.Game.SetTeamCommand, Config.Team)
        task.wait(3)
        return
    end
    local character, _, root = getCharacter()
    if not character then
        noFruitSince = nil
        setStatus("Chờ nhân vật...")
        return
    end

    for _, tool in ipairs(heldFruits()) do
        if not duplicates[tool] then storeFruit(tool) end
    end

    local fruit, handle = findFruit(root.Position)
    if fruit then
        noFruitSince = nil
        if not flyAndGrab(fruit, handle) and fruit.Parent == workspace
            and getCharacter() then
            failedFruit[fruit] = os.clock() + 20
        end
        return
    end

    local blocked = false
    for _, tool in ipairs(heldFruits()) do
        if not (duplicates[tool] and Config.HopWithDuplicate) then blocked = true end
    end

    noFruitSince = noFruitSince or os.clock()
    local waited = os.clock() - noFruitSince
    if waited < Config.SettleSeconds then
        setStatus(string.format("Không thấy trái, đổi server sau %d giây",
            math.ceil(Config.SettleSeconds - waited)))
    elseif blocked then
        setStatus("Đang cầm trái chưa lưu được, thử lưu lại trước khi đổi server")
    else
        hop()
        noFruitSince = nil
    end
end

while alive do
    local ok, err = pcall(tick)
    if not ok and alive then
        restoreCollision()
        warn("[BloxFruitHop] " .. tostring(err))
        setStatus("Lỗi: " .. tostring(err))
        task.wait(2)
    end
    task.wait(0.5)
end
