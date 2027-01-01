-- BloxFruitHop: tìm trái ác quỷ, bay tới nhặt, lưu kho, đổi server.
-- Chạy bằng executor (dán vào hoặc bỏ vào autoexec). Toàn bộ script nằm
-- trong chuỗi SOURCE để tự mang sang server mới bằng queue_on_teleport.

local SOURCE = [==[
local Config = {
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

    Team = "Marines",       -- "Marines" (Hải quân) hoặc "Pirates"
    SettleSeconds = 0,      -- giây chờ trái trước khi đổi server (0 = đổi luôn)
    MaxPlayers = 11,        -- bỏ qua server đông hơn số này
    VisitedTtl = 3600,      -- giây trước khi được quay lại server cũ
    FlyTimeout = 150,
    GrabAttempts = 3,       -- nhặt hỏng chừng này lần thì bỏ trái đó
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
local runId = (env.BloxFruitHopRun or 0) + 1
env.BloxFruitHopRun = runId

-- Chỉ chạy trong Blox Fruits: autoexec chạy ở mọi game.
local remoteFolder = ReplicatedStorage:WaitForChild("Remotes", 60)
if not (remoteFolder and remoteFolder:WaitForChild(Config.Game.CommRemote, 30)) then
    warn("[BloxFruitHop] Không thấy remote của Blox Fruits, dừng script")
    return
end

if env.BloxFruitHopRun ~= runId then return end

local alive = true
local connections = {}
local savedCollision = {}

-- Server đã ghé ------------------------------------------------------------

local visited = {}

local Settings = {
    AutoFind = true,
    AutoStore = true,
    AutoHop = true,
    AutoTeam = true,
    NoClip = true,
    UseShip = true,
    AutoReload = true,
    ClearError = true,
    HopWithDuplicate = Config.HopWithDuplicate,
    JoinTeam = Config.Team,
    Speed = Config.Speed,
    MaxPlayers = Config.MaxPlayers,
    SettleSeconds = Config.SettleSeconds,
}

local function loadData()
    if not (isfile and readfile and isfile(Config.SettingsFile)) then return end
    local ok, data = pcall(function()
        return HttpService:JSONDecode(readfile(Config.SettingsFile))
    end)
    if not ok or type(data) ~= "table" then return end
    if type(data.Visited) == "table" then visited = data.Visited end
    if type(data.Settings) == "table" then
        for key, default in pairs(Settings) do
            local value = data.Settings[key]
            if type(value) == type(default) then Settings[key] = value end
        end
    end
end

local function saveData()
    if not writefile then return end
    pcall(function()
        writefile(Config.SettingsFile,
            HttpService:JSONEncode({ Visited = visited, Settings = Settings }))
    end)
end

loadData()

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

-- Giao diện ----------------------------------------------------------------

local release -- gán ở phần Game
local stop    -- gán ở phần vòng lặp chính

local ACCENT = Color3.fromRGB(90, 130, 255)
local BACK = Color3.fromRGB(20, 20, 26)
local PANEL = Color3.fromRGB(32, 32, 42)
local OFF = Color3.fromRGB(70, 70, 82)

local layoutOrder = 0
local function make(class, props, parent)
    local object = Instance.new(class)
    for key, value in pairs(props) do object[key] = value end
    if object:IsA("GuiObject") then -- giữ đúng thứ tự tạo trong UIListLayout
        layoutOrder = layoutOrder + 1
        object.LayoutOrder = layoutOrder
    end
    object.Parent = parent
    return object
end

local function rounded(object, radius)
    make("UICorner", { CornerRadius = UDim.new(0, radius or 8) }, object)
    return object
end

local function label(parent, props)
    props.BackgroundTransparency = 1
    props.Font = props.Font or Enum.Font.Gotham
    props.TextSize = props.TextSize or 14
    props.TextColor3 = Color3.new(1, 1, 1)
    props.TextXAlignment = props.TextXAlignment or Enum.TextXAlignment.Left
    return make("TextLabel", props, parent)
end

local function button(parent, props)
    props.BorderSizePixel = 0
    props.Font = Enum.Font.GothamBold
    props.TextSize = props.TextSize or 14
    props.TextColor3 = Color3.new(1, 1, 1)
    props.BackgroundColor3 = props.BackgroundColor3 or OFF
    return rounded(make("TextButton", props, parent), 6)
end

local gui = Instance.new("ScreenGui")
gui.Name = "BloxFruitHop"
gui.ResetOnSpawn = false
local parented = pcall(function()
    gui.Parent = (gethui and gethui()) or game:GetService("CoreGui")
end)
if not parented then gui.Parent = player:WaitForChild("PlayerGui") end

local window = rounded(make("Frame", {
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromOffset(440, 280),
    BackgroundColor3 = BACK,
    BorderSizePixel = 0,
}, gui), 10)
make("UIStroke", { Color = ACCENT, Thickness = 1.5 }, window)

-- Thu cửa sổ cho vừa màn hình nhỏ.
local camera = workspace.CurrentCamera
if camera then
    local view = camera.ViewportSize
    make("UIScale", {
        Scale = math.clamp(math.min(view.X / 520, view.Y / 360), 0.6, 1),
    }, window)
end

local titleBar = make("Frame", {
    Size = UDim2.new(1, 0, 0, 36),
    BackgroundTransparency = 1,
    Active = true,
}, window)
label(titleBar, {
    Position = UDim2.fromOffset(12, 0),
    Size = UDim2.new(1, -60, 1, 0),
    Font = Enum.Font.GothamBold,
    TextSize = 16,
    Text = "regving | Blox Fruits",
})
local minimize = button(titleBar, {
    Position = UDim2.new(1, -34, 0, 6),
    Size = UDim2.fromOffset(26, 24),
    Text = "-",
})

local opener = button(gui, {
    Position = UDim2.fromOffset(20, 90),
    Size = UDim2.fromOffset(84, 34),
    BackgroundColor3 = ACCENT,
    Text = "regving",
    Visible = false,
})

local status = label(window, {
    Position = UDim2.new(0, 12, 1, -44),
    Size = UDim2.new(1, -24, 0, 38),
    TextSize = 13,
    TextWrapped = true,
    Text = "Đang khởi động...",
})

local sidebar = make("Frame", {
    Position = UDim2.fromOffset(8, 40),
    Size = UDim2.new(0, 96, 1, -90),
    BackgroundTransparency = 1,
}, window)
make("UIListLayout", {
    Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder,
}, sidebar)

local pages = {}
local function showPage(selected)
    for _, entry in ipairs(pages) do
        entry.page.Visible = entry == selected
        entry.tab.BackgroundColor3 = entry == selected and ACCENT or PANEL
    end
end

local function addPage(name)
    local entry = {}
    entry.tab = button(sidebar, { Size = UDim2.new(1, 0, 0, 32), Text = name })
    entry.page = make("ScrollingFrame", {
        Position = UDim2.fromOffset(112, 40),
        Size = UDim2.new(1, -120, 1, -90),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ScrollBarThickness = 4,
        CanvasSize = UDim2.new(),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
    }, window)
    make("UIListLayout", {
        Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder,
    }, entry.page)
    table.insert(pages, entry)
    entry.tab.Activated:Connect(function() showPage(entry) end)
    return entry
end

local function row(entry, text)
    local frame = rounded(make("Frame", {
        Size = UDim2.new(1, -8, 0, 38),
        BackgroundColor3 = PANEL,
        BorderSizePixel = 0,
    }, entry.page))
    label(frame, {
        Position = UDim2.fromOffset(10, 0),
        Size = UDim2.new(1, -130, 1, 0),
        Text = text,
    })
    return frame
end

local function toggle(entry, text, key, changed)
    local control = button(row(entry, text), {
        Position = UDim2.new(1, -62, 0, 7),
        Size = UDim2.fromOffset(52, 24),
    })
    local function draw()
        control.Text = Settings[key] and "BẬT" or "TẮT"
        control.BackgroundColor3 = Settings[key] and ACCENT or OFF
    end
    control.Activated:Connect(function()
        Settings[key] = not Settings[key]
        draw()
        saveData()
        if changed then changed(Settings[key]) end
    end)
    draw()
end

local function stepper(entry, text, key, minimum, maximum, step)
    local frame = row(entry, text)
    local value = label(frame, {
        Position = UDim2.new(1, -82, 0, 0),
        Size = UDim2.new(0, 44, 1, 0),
        TextXAlignment = Enum.TextXAlignment.Center,
    })
    local function set(number)
        Settings[key] = math.clamp(number, minimum, maximum)
        value.Text = tostring(Settings[key])
    end
    local function add(x, text2, delta)
        button(frame, {
            Position = UDim2.new(1, x, 0, 7),
            Size = UDim2.fromOffset(26, 24),
            Text = text2,
        }).Activated:Connect(function()
            set(Settings[key] + delta)
            saveData()
        end)
    end
    add(-112, "-", -step)
    add(-36, "+", step)
    set(Settings[key])
end

local fruitPage = addPage("Trái")
toggle(fruitPage, "Tự bay nhặt trái", "AutoFind", function(on)
    if not on and release then release() end
end)
toggle(fruitPage, "Tự lưu kho", "AutoStore")
toggle(fruitPage, "Xuyên tường khi bay", "NoClip")
toggle(fruitPage, "Đi cổng Tàu Ma", "UseShip")
stepper(fruitPage, "Tốc độ bay", "Speed", 100, 350, 25)

local serverPage = addPage("Server")
toggle(serverPage, "Tự đổi server", "AutoHop")
toggle(serverPage, "Đổi khi trái trùng", "HopWithDuplicate")
toggle(serverPage, "Tự chạy lại script", "AutoReload")
toggle(serverPage, "Tự đóng bảng lỗi", "ClearError")
stepper(serverPage, "Số người tối đa", "MaxPlayers", 1, 11, 1)
stepper(serverPage, "Chờ trái (giây)", "SettleSeconds", 0, 15, 1)

local settingsPage = addPage("Cài đặt")
toggle(settingsPage, "Tự chọn phe", "AutoTeam")
local teamButton = button(row(settingsPage, "Phe khi vào"), {
    Position = UDim2.new(1, -92, 0, 7),
    Size = UDim2.fromOffset(82, 24),
    BackgroundColor3 = ACCENT,
    Text = Settings.JoinTeam,
})
teamButton.Activated:Connect(function()
    Settings.JoinTeam = Settings.JoinTeam == "Pirates" and "Marines" or "Pirates"
    teamButton.Text = Settings.JoinTeam
    saveData()
end)
button(settingsPage.page, {
    Size = UDim2.new(1, -8, 0, 34),
    BackgroundColor3 = Color3.fromRGB(190, 60, 70),
    Text = "Tắt script",
}).Activated:Connect(function()
    if stop then stop() end
end)

showPage(fruitPage)

minimize.Activated:Connect(function()
    window.Visible = false
    opener.Visible = true
end)
opener.Activated:Connect(function()
    window.Visible = true
    opener.Visible = false
end)

-- Kéo cửa sổ bằng chuột hoặc cảm ứng.
local dragInput, dragFrom, windowFrom
titleBar.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
        dragInput, dragFrom, windowFrom = input, input.Position, window.Position
    end
end)
table.insert(connections, UserInputService.InputChanged:Connect(function(input)
    if not dragInput then return end
    local isMouse = dragInput.UserInputType == Enum.UserInputType.MouseButton1
        and input.UserInputType == Enum.UserInputType.MouseMovement
    if input == dragInput or isMouse then
        local delta = input.Position - dragFrom
        window.Position = UDim2.new(windowFrom.X.Scale, windowFrom.X.Offset + delta.X,
            windowFrom.Y.Scale, windowFrom.Y.Offset + delta.Y)
    end
end))
table.insert(connections, UserInputService.InputEnded:Connect(function(input)
    if not dragInput then return end
    if input == dragInput
        or input.UserInputType == Enum.UserInputType.MouseButton1 then
        dragInput = nil
    end
end))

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

local function toVector(t)
    return Vector3.new(t[1], t[2], t[3])
end

local function inShip(position)
    return (position - toVector(Config.Ship.Inside)).Magnitude < Config.Ship.InsideRadius
end

local function findFruit(origin)
    local best, bestHandle, bestDistance = nil, nil, math.huge
    for _, item in ipairs(workspace:GetChildren()) do
        if (item:IsA("Tool") or item:IsA("Model")) and isFruitName(item)
            and (failedFruit[item] or 0) < Config.GrabAttempts then
            local handle = item:FindFirstChild("Handle")
            if handle and handle:IsA("BasePart") and validPosition(handle.Position)
                and (Settings.UseShip or inShip(handle.Position) == inShip(origin)) then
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

function release()
    if hovering and hovering.Parent then hovering.Anchored = false end
    hovering = nil
end

-- Bay tới điểm mà getTarget() trả về; nil nghĩa là mục tiêu đã mất.
local function flyTo(character, humanoid, root, getTarget, label, direct)
    release()
    humanoid.Sit = false
    local started = os.clock()
    local arrived = false
    while alive do
        if player.Character ~= character or humanoid.Health <= 0 then break end
        if not Settings.AutoFind then break end
        local target = getTarget()
        if not target or not validPosition(target) then break end
        if os.clock() - started > Config.FlyTimeout then break end

        local _, dt = RunService.Stepped:Wait()
        if Settings.NoClip then noclip(character) else restoreCollision() end
        local p = root.Position
        local x, y, z, phase = planStep(p.X, p.Y, p.Z, target.X, target.Y, target.Z,
            Settings.Speed * math.min(dt, 0.1),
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
    if not arrived and alive and Settings.AutoFind and humanoid.Health > 0 and root.Parent then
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
    while alive and Settings.AutoFind and os.clock() < deadline
        and fruit.Parent == workspace do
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

-- Chỉ lấy server qua ServerBrowser của game (server game tự chuyển).
-- Không dùng TeleportToPlaceInstance từ client: nghi là nguồn lỗi 773 (chưa xác nhận).
-- Trả về danh sách và, nếu rỗng, lý do.
local function serversFromBrowser()
    local remote = ReplicatedStorage:FindFirstChild(Config.Game.BrowserRemote)
    if not remote then
        return {}, "không thấy " .. Config.Game.BrowserRemote
    end
    local found, seenIds = {}, {}
    local total, unreadable, crowded, old, failed = 0, 0, 0, 0, 0
    local lastError = ""
    for page = 1, 100 do
        if not alive or not Settings.AutoHop then break end
        local _, _, root = getCharacter()
        if Settings.AutoFind and root and findFruit(root.Position) then break end
        local ok, list = pcall(remote.InvokeServer, remote, page)
        if ok and type(list) == "table" then
            for jobId, info in pairs(list) do
                total = total + 1
                local count = type(info) == "table" and tonumber(info.Count)
                if type(jobId) ~= "string" or #jobId < 32 or not count then
                    unreadable = unreadable + 1
                elseif count > Settings.MaxPlayers then
                    crowded = crowded + 1
                elseif jobId == game.JobId or visited[jobId] then
                    old = old + 1
                elseif not seenIds[jobId] then
                    seenIds[jobId] = true
                    table.insert(found, { id = jobId, browser = remote })
                end
            end
        else
            failed = failed + 1
            lastError = ok and ("trả về " .. type(list)) or tostring(list)
        end
        if #found >= 20 or failed >= 3 then break end
    end
    return found, string.format("tổng %d, sai dạng %d, đông %d, đã ghé %d, trang lỗi %d %s",
        total, unreadable, crowded, old, failed, lastError)
end

local function queueReload()
    if env.BloxFruitHopQueued then return end
    local queue = queue_on_teleport or queueonteleport
        or (syn and syn.queue_on_teleport)
        or (fluxus and fluxus.queue_on_teleport)
    local source = env.BloxFruitHopSource
    if not queue or type(source) ~= "string" then
        reloadWarning = "\n(Executor không hỗ trợ tự chạy lại, dùng autoexec)"
        return
    end
    -- Mang theo cả mã nguồn nên không cần file trong workspace.
    -- Không hủy được hàng đợi, nên đoạn chạy lại tự đọc công tắc.
    local ok, err = pcall(queue, string.format([[
local ok, data = pcall(function()
    return game:GetService("HttpService"):JSONDecode(readfile(%q))
end)
if ok and data.Settings and data.Settings.AutoReload == false then return end
local env = (getgenv and getgenv()) or _G
env.BloxFruitHopSource = %q
assert(loadstring(env.BloxFruitHopSource))()
]], Config.SettingsFile, source))
    if ok then
        env.BloxFruitHopQueued = true
    else
        reloadWarning = "\n(Không xếp hàng tự chạy lại được)"
        warn("[BloxFruitHop] queue_on_teleport: " .. tostring(err))
    end
end

local teleportError = nil
table.insert(connections, TeleportService.TeleportInitFailed:Connect(function(who, result, message)
    if who == player then
        teleportError = tostring(result) .. " " .. tostring(message)
        warn("[BloxFruitHop] TeleportInitFailed: " .. teleportError)
    end
end))

-- Bảng lỗi dịch chuyển của Roblox vẫn nằm trên màn hình cho tới khi bị đóng.
local function clearErrorPrompt()
    if not Settings.ClearError then return end
    pcall(function() game:GetService("GuiService"):ClearError() end)
end

local function fruitAvailable()
    local _, _, root = getCharacter()
    return Settings.AutoFind and root ~= nil and findFruit(root.Position) ~= nil
end

local function hop()
    setStatus("Đang tìm server...")
    local now = os.time()
    for id, seen in pairs(visited) do
        if type(seen) ~= "number" or now - seen > Config.VisitedTtl then
            visited[id] = nil
        end
    end
    visited[game.JobId] = now

    local list, reason = serversFromBrowser()
    if not Settings.AutoHop or fruitAvailable() then return end
    if #list == 0 then
        local message = "Không có server phù hợp: " .. reason
        warn("[BloxFruitHop] " .. message)
        setStatus(message)
        local retryAt = os.clock() + 10
        while alive and os.clock() < retryAt and not fruitAvailable() do
            task.wait(0.5)
        end
        return
    end

    for _ = 1, math.min(5, #list) do
        if not alive or not Settings.AutoHop or fruitAvailable() then return end
        local server = table.remove(list, math.random(1, #list))
        visited[server.id] = os.time()
        saveData()
        teleportError = nil
        setStatus("Đang chuyển server...")
        local ok, reply = pcall(function()
            return server.browser:InvokeServer("teleport", server.id)
        end)
        if not ok then teleportError = tostring(reply) end
        warn("[BloxFruitHop] teleport " .. server.id .. " -> " .. tostring(reply))
        -- Chờ đủ lâu để không gọi chồng lên lần chuyển đang chạy.
        local deadline = os.clock() + 30
        while alive and not teleportError and os.clock() < deadline do
            task.wait(0.5)
        end
        setStatus("Chuyển thất bại: " .. tostring(teleportError or "hết thời gian"))
        task.wait(2)
        clearErrorPrompt()
    end
end

-- Vòng lặp chính -----------------------------------------------------------

function stop()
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
        if not Settings.AutoTeam then
            setStatus("Hãy chọn phe, tự chọn phe đang tắt")
            return
        end
        setStatus("Đang chọn phe " .. Settings.JoinTeam)
        comm(Config.Game.SetTeamCommand, Settings.JoinTeam)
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
        if Settings.AutoStore and not duplicates[tool] then storeFruit(tool) end
    end

    local fruit, handle = findFruit(root.Position)
    if fruit then
        noFruitSince = nil
        if not Settings.AutoFind then
            setStatus("Có " .. fruit.Name .. ", tự bay nhặt đang tắt")
        elseif not flyAndGrab(fruit, handle) and Settings.AutoFind
            and fruit.Parent == workspace and getCharacter() then
            failedFruit[fruit] = (failedFruit[fruit] or 0) + 1
        end
        return
    end

    local blocked = false
    for _, tool in ipairs(heldFruits()) do
        if not (duplicates[tool] and Settings.HopWithDuplicate) then blocked = true end
    end

    if not Settings.AutoHop then
        noFruitSince = nil
        setStatus("Không thấy trái, tự đổi server đang tắt")
        return
    end

    noFruitSince = noFruitSince or os.clock()
    local waited = os.clock() - noFruitSince
    if waited < Settings.SettleSeconds then
        setStatus(string.format("Không thấy trái, đổi server sau %d giây",
            math.ceil(Settings.SettleSeconds - waited)))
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
]==]

local env = (getgenv and getgenv()) or _G
env.BloxFruitHopSource = SOURCE
assert(loadstring(SOURCE, "BloxFruitHop"))()
