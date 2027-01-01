-- Regving Hub Cheat - auto nhặt rương Blox Fruits
-- RightShift: bật/tắt nhặt | Nút tròn "RH": ẩn/hiện bảng | Nút "Quét": in danh sách rương ra console (F9)

local CONFIG = {
    -- Tag, attribute và tên rương lấy từ script công khai, CHƯA kiểm chứng trên bản game hiện tại.
    ChestTag = "_ChestTagged",
    DisabledAttribute = "IsDisabled",
    FallbackNames = { Chest1 = true, Chest2 = true, Chest3 = true },

    Speed = 300,            -- studs/giây
    ArriveDistance = 3,
    Teleport = true,        -- true: tele thẳng tới rương, false: bay với tốc độ Speed
    TeleportDelay = 0.3,    -- giây nghỉ trước mỗi lần tele
    IslandWait = 2,         -- giây chờ rương tải sau khi tele sang đảo
    IslandHeight = 60,      -- tele cao hơn tâm đảo chừng này studs
    TouchSeconds = 1.5,     -- thời gian chờ server ghi nhận chạm rương
    RetrySeconds = 60,      -- bỏ qua rương không nhặt được trong khoảng này
    RescanSeconds = 5,      -- chu kỳ quét lại theo tên khi không có tag
    ToggleKey = Enum.KeyCode.RightShift,

    -- Kaitun
    AutoStart = true,           -- chạy script là tự nhặt
    Team = "Marines",           -- Hải quân
    AutoHop = true,
    HopNoChestSeconds = 8,      -- hết rương liên tục chừng này giây thì đổi server
    HopMaxSeconds = 600,        -- ở một server quá lâu thì đổi (0 = tắt)
    -- Tên file trong thư mục workspace của executor, dùng để tự chạy lại sau khi hop
    ScriptFile = "RegvingHubCheat.lua",
    -- Lưu số rương, thời gian treo và các server đã vào giữa hai lần hop
    StateFile = "RegvingHubState.json",
    BrowserPages = 100,
    HopAttempts = 5,            -- số server thử trong mỗi lần hop
    TeleportTimeout = 15,       -- giây chờ trước khi coi là teleport thất bại
}

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TeleportService = game:GetService("TeleportService")
local HttpService = game:GetService("HttpService")

if not game:IsLoaded() then
    game.Loaded:Wait()
end

local LocalPlayer = Players.LocalPlayer
local env = (getgenv and getgenv()) or _G

-- Chạy lại script thì dọn bản cũ trước (kể cả bản tên cũ)
if env.SucVatBienStop then
    env.SucVatBienStop()
end
if env.RegvingHubStop then
    env.RegvingHubStop()
end

local alive = true
local enabled = false
-- Đọc trạng thái do lần hop trước ghi lại (chỉ dùng một lần, hết hạn sau 10 phút)
local function loadState()
    local ok, state = pcall(function()
        if not isfile(CONFIG.StateFile) then return nil end
        local decoded = HttpService:JSONDecode(readfile(CONFIG.StateFile))
        writefile(CONFIG.StateFile, "{}")
        return decoded
    end)
    if ok and type(state) == "table" and state.placeId == game.PlaceId
        and type(state.savedAt) == "number" and os.time() - state.savedAt < 600 then
        return state
    end
    return {}
end

local carry = loadState()
local collected = tonumber(carry.collected) or 0
local autoHop = CONFIG.AutoHop
local useTeleport = CONFIG.Teleport
local hopping, queued = false, false
local tried = { [game.JobId] = true }
for _, jobId in ipairs(type(carry.tried) == "table" and carry.tried or {}) do
    tried[jobId] = true
end
local teleportFailure = nil
local hopButton
local skipUntil = setmetatable({}, { __mode = "k" })
local connections = {}
local noclipped = {}
local namedCache, namedCacheTime = {}, -math.huge
local statusLabel, toggleButton, collectedValue
local startedAt = os.clock() - (tonumber(carry.elapsed) or 0)
local joinedAt = os.clock()

local THEME = {
    Background = Color3.fromRGB(16, 16, 20),
    Card = Color3.fromRGB(28, 28, 35),
    Accent = Color3.fromRGB(255, 205, 50),
    Danger = Color3.fromRGB(235, 80, 80),
    Text = Color3.fromRGB(245, 245, 245),
    Muted = Color3.fromRGB(160, 160, 172),
    Dark = Color3.fromRGB(20, 20, 20),
}

local function setStatus(text)
    if statusLabel then
        statusLabel.Text = "Trạng thái: " .. text
    end
    if collectedValue then
        collectedValue.Text = tostring(collected)
    end
end

local function getCharacter()
    local character = LocalPlayer.Character
    if not character then return nil end
    local humanoid = character:FindFirstChildOfClass("Humanoid")
    local root = character:FindFirstChild("HumanoidRootPart")
    if not humanoid or not root or humanoid.Health <= 0 then return nil end
    return character, root, humanoid
end

local function isFinite(v)
    return v.X == v.X and v.Y == v.Y and v.Z == v.Z and v.Magnitude < 1e7
end

local function getPosition(chest)
    if chest:IsA("BasePart") then
        return chest.Position
    elseif chest:IsA("Model") then
        return chest:GetPivot().Position
    end
    return nil
end

local function isAvailable(chest)
    return chest:IsDescendantOf(workspace) and not chest:GetAttribute(CONFIG.DisabledAttribute)
end

local function listChests()
    local tagged = CollectionService:GetTagged(CONFIG.ChestTag)
    if #tagged > 0 then
        return tagged, "tag"
    end
    if os.clock() - namedCacheTime >= CONFIG.RescanSeconds then
        namedCache, namedCacheTime = {}, os.clock()
        for _, item in ipairs(workspace:GetDescendants()) do
            if CONFIG.FallbackNames[item.Name] and (item:IsA("BasePart") or item:IsA("Model")) then
                table.insert(namedCache, item)
            end
        end
    end
    return namedCache, "tên"
end

local function findNearest(origin)
    local best, bestDistance = nil, math.huge
    local now = os.clock()
    for _, chest in ipairs((listChests())) do
        if isAvailable(chest) and (skipUntil[chest] or 0) <= now then
            local position = getPosition(chest)
            if position and isFinite(position) then
                local distance = (position - origin).Magnitude
                if distance < bestDistance then
                    best, bestDistance = chest, distance
                end
            end
        end
    end
    return best
end

-- Đứng yên trên không khi chờ, nếu không noclip sẽ làm nhân vật rơi xuyên đất xuống biển
local heldRoot = nil
local function hold(root)
    if heldRoot and heldRoot ~= root then
        heldRoot.Anchored = false
    end
    heldRoot = root
    if root then
        root.AssemblyLinearVelocity = Vector3.zero
        root.Anchored = true
    end
end

-- Danh sách đảo: workspace._WorldOrigin.Locations theo script công khai, CHƯA kiểm chứng
local visited = {}
local function nextIsland(origin)
    local world = workspace:FindFirstChild("_WorldOrigin")
    local locations = world and world:FindFirstChild("Locations")
    if not locations then return nil end
    local best, bestPosition, bestDistance = nil, nil, math.huge
    for _, island in ipairs(locations:GetChildren()) do
        local position = not visited[island] and island.Name ~= "Sea" and getPosition(island)
        if position and isFinite(position) then
            local distance = (position - origin).Magnitude
            if distance < bestDistance then
                best, bestPosition, bestDistance = island, position, distance
            end
        end
    end
    if best then visited[best] = true end
    return best, bestPosition
end

local function restoreCollision()
    for part in pairs(noclipped) do
        if part.Parent then
            part.CanCollide = true
        end
    end
    noclipped = {}
end

local function canContinue(character)
    local current = getCharacter()
    return alive and enabled and current == character
end

-- Log ra file workspace/RegvingHubLog.txt để xem được trên điện thoại
local logLines = {}
local function log(text)
    print("[RH] " .. text)
    table.insert(logLines, os.date("%H:%M:%S") .. " " .. text)
    if #logLines > 200 then table.remove(logLines, 1) end
    if writefile then
        pcall(writefile, "RegvingHubLog.txt", table.concat(logLines, "\n"))
    end
end

-- Part thật sự nhận chạm (có TouchInterest); không có thì lấy chính rương / part đầu tiên
local function getTouchPart(chest)
    local transmitter = chest:FindFirstChildWhichIsA("TouchTransmitter", true)
    if transmitter then return transmitter.Parent, true end
    if chest:IsA("BasePart") then return chest, false end
    return chest:FindFirstChildWhichIsA("BasePart", true), false
end

local function readBeli()
    local data = LocalPlayer:FindFirstChild("Data")
    local value = data and data:FindFirstChild("Beli")
    return value and value.Value or "?"
end

local function collect(chest)
    local character, root, humanoid = getCharacter()
    if not character then return end
    if humanoid.SeatPart then
        humanoid.Sit = false
        task.wait(0.2)
    end

    local part, hasTouch = getTouchPart(chest)
    local function goal()
        if part and part.Parent then return part.Position end
        return getPosition(chest)
    end
    local beliBefore = readBeli()

    if useTeleport then
        -- Tele thẳng tới rương
        task.wait(CONFIG.TeleportDelay)
        local target = canContinue(character) and isAvailable(chest) and goal()
        if not target then return end
        root.CFrame = root.CFrame.Rotation + target
        root.AssemblyLinearVelocity = Vector3.zero
    end

    -- Bay tới rương (sau khi tele thì đã ở sát rương, trừ khi bị server kéo về)
    while not useTeleport and canContinue(character) and isAvailable(chest) do
        local target = goal()
        if not target then return end
        local offset = target - root.Position
        if offset.Magnitude <= CONFIG.ArriveDistance then break end
        local dt = RunService.Heartbeat:Wait()
        if not canContinue(character) then return end
        local step = math.min(CONFIG.Speed * dt, offset.Magnitude)
        root.CFrame = root.CFrame.Rotation + (root.Position + offset.Unit * step)
        root.AssemblyLinearVelocity = Vector3.zero
    end

    -- Chạm rương cho tới khi nó biến mất/bị vô hiệu hoá
    if canContinue(character) then
        humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
    end
    local deadline = os.clock() + CONFIG.TouchSeconds
    local side = 1
    local farthest = 0
    while canContinue(character) and isAvailable(chest) and os.clock() < deadline do
        local target = goal()
        if not target then break end
        -- Lệch xa trước khi đặt lại vị trí nghĩa là bị kéo về hoặc bị rơi
        farthest = math.max(farthest, (root.Position - target).Magnitude)
        root.CFrame = root.CFrame.Rotation + (target + Vector3.new(0, side, 0))
        root.AssemblyLinearVelocity = Vector3.zero
        if firetouchinterest and part and hasTouch then
            pcall(firetouchinterest, root, part, 0)
            pcall(firetouchinterest, root, part, 1)
        end
        side = -side
        task.wait(0.1)
    end

    if canContinue(character) then
        local taken = not isAvailable(chest)
        if taken then
            -- Có thể người khác nhặt trước; số đếm chỉ mang tính tham khảo
            collected = collected + 1
        else
            skipUntil[chest] = os.clock() + CONFIG.RetrySeconds
        end
        log(string.format("%s %s | touch=%s fire=%s | lệch=%d | Beli %s -> %s | %s",
            chest.ClassName, chest:GetFullName(), tostring(hasTouch), tostring(firetouchinterest ~= nil),
            math.floor(farthest), tostring(beliBefore), tostring(readBeli()), taken and "OK" or "TRƯỢT"))
    end
end

local function dumpChests()
    local chests, source = listChests()
    print("[RH] Nguồn: " .. source .. " | số lượng: " .. #chests)
    for i = 1, math.min(#chests, 20) do
        local chest = chests[i]
        print("[RH]", chest.ClassName, chest:GetFullName(),
            "disabled=" .. tostring(chest:GetAttribute(CONFIG.DisabledAttribute)))
    end
    -- Dò thêm mọi thứ có chữ "chest" để sửa CONFIG nếu game đã đổi
    local shown = 0
    for _, item in ipairs(workspace:GetDescendants()) do
        if shown < 30 and string.find(string.lower(item.Name), "chest", 1, true) then
            local attributes = {}
            for name, value in pairs(item:GetAttributes()) do
                table.insert(attributes, name .. "=" .. tostring(value))
            end
            print("[RH?]", item.ClassName, item:GetFullName(),
                "tags=" .. table.concat(CollectionService:GetTags(item), ","),
                table.concat(attributes, ","))
            shown = shown + 1
        end
    end
    setStatus("Đã in " .. #chests .. " rương (F9)")
end

-- Chọn phe: remote lấy theo script công khai, CHƯA kiểm chứng trên bản game hiện tại
local function chooseTeam()
    for _ = 1, 10 do
        if not alive then return false end
        if LocalPlayer.Team and LocalPlayer.Team.Name == CONFIG.Team then return true end
        setStatus("Đang chọn phe Hải quân")
        local remotes = ReplicatedStorage:FindFirstChild("Remotes")
        local commF = remotes and remotes:FindFirstChild("CommF_")
        if commF then
            -- spawn riêng để remote không trả lời cũng không treo script
            task.spawn(pcall, function() commF:InvokeServer("SetTeam", CONFIG.Team) end)
        end
        task.wait(2)
    end
    return LocalPlayer.Team ~= nil and LocalPlayer.Team.Name == CONFIG.Team
end

local function saveState()
    local list = {}
    for jobId in pairs(tried) do
        if #list >= 200 then break end
        table.insert(list, jobId)
    end
    return pcall(function()
        writefile(CONFIG.StateFile, HttpService:JSONEncode({
            placeId = game.PlaceId,
            savedAt = os.time(),
            collected = collected,
            elapsed = math.floor(os.clock() - startedAt),
            tried = list,
        }))
    end)
end

local function queueSelf()
    if queued then return true end
    local queue = queue_on_teleport or (syn and syn.queue_on_teleport)
        or (fluxus and fluxus.queue_on_teleport)
    if not queue or not isfile or not isfile(CONFIG.ScriptFile) then return false end
    queued = pcall(queue, string.format("loadstring(readfile(%q))()", CONFIG.ScriptFile))
    return queued
end

local function canHop()
    return alive and enabled and autoHop
end

-- Gọi hàm có thể treo (remote, HTTP) với giới hạn thời gian
local function callWithTimeout(seconds, callback)
    local done, ok, result = false, false, "hết giờ chờ"
    task.spawn(function()
        ok, result = pcall(callback)
        done = true
    end)
    local deadline = os.clock() + seconds
    while alive and not done and os.clock() < deadline do
        task.wait(0.1)
    end
    if not done then return false, "hết giờ chờ" end
    return ok, result
end

-- Teleport thành công thì script bị huỷ; hàm này chỉ trả về khi chưa đi được
local function tryTeleport(jobId, request)
    tried[jobId] = true
    saveState()
    teleportFailure = nil
    setStatus("Đang đổi server")
    task.spawn(function()
        local ok, err = pcall(request)
        if not ok then teleportFailure = tostring(err) end
    end)
    local deadline = os.clock() + CONFIG.TeleportTimeout
    while alive and not teleportFailure and os.clock() < deadline do
        task.wait(0.2)
    end
    warn("[RH] Teleport thất bại: " .. (teleportFailure or "hết giờ chờ"))
    task.wait(2)
end

-- Chỉ dùng __ServerBrowser của game: TeleportService gọi từ client bị chặn (lỗi 773)
-- __ServerBrowser (theo script công khai, CHƯA kiểm chứng)
local function hopByBrowser()
    local browser = ReplicatedStorage:FindFirstChild("__ServerBrowser")
    if not browser then
        warn("[RH] Không thấy ReplicatedStorage.__ServerBrowser")
        return
    end
    local attempts = 0
    for page = 1, CONFIG.BrowserPages do
        if not canHop() then return end
        local ok, servers = callWithTimeout(5, function() return browser:InvokeServer(page) end)
        if not ok or type(servers) ~= "table" then
            warn("[RH] __ServerBrowser trang " .. page .. ": " .. tostring(servers))
            return
        end
        for jobId, info in pairs(servers) do
            if not canHop() or attempts >= CONFIG.HopAttempts then return end
            if type(jobId) == "string" and not tried[jobId] and type(info) == "table"
                and (tonumber(info.Count) or 99) < 10 then
                attempts = attempts + 1
                tryTeleport(jobId, function() browser:InvokeServer("teleport", jobId) end)
            end
        end
    end
    if attempts == 0 then
        warn("[RH] __ServerBrowser không trả về server phù hợp")
        tried = { [game.JobId] = true } -- quên lịch sử để lần sau thử lại
    end
end

local function hop()
    if hopping or not canHop() then return end
    hopping = true
    if not queueSelf() then
        warn("[RH] Không tự chạy lại được sau khi hop: cần queue_on_teleport và file workspace/"
            .. CONFIG.ScriptFile)
    end
    hopByBrowser()
    -- Còn ở đây nghĩa là chưa teleport được
    if canHop() then
        setStatus("Đổi server thất bại, xem F9")
        task.wait(10)
    end
    hopping = false
end

local function setEnabled(value)
    enabled = value
    toggleButton.Text = value and "TẮT (RightShift)" or "BẬT (RightShift)"
    toggleButton.BackgroundColor3 = value and THEME.Danger or THEME.Accent
    if not value then
        hold(nil)
        restoreCollision()
    end
    setStatus(value and "Đang chạy" or "Đã dừng")
end

-- Giao diện
local function create(className, properties, parent)
    local object = Instance.new(className)
    for name, value in pairs(properties) do
        object[name] = value
    end
    object.Parent = parent
    return object
end

local function round(object, radius)
    create("UICorner", { CornerRadius = UDim.new(0, radius) }, object)
end

local function outline(object, thickness)
    create("UIStroke", {
        Color = THEME.Accent,
        Thickness = thickness,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
    }, object)
end

local function makeText(className, parent, text, x, y, width, height, size, color)
    return create(className, {
        Position = UDim2.fromOffset(x, y),
        Size = UDim2.fromOffset(width, height),
        BackgroundTransparency = 1,
        Font = Enum.Font.GothamBold,
        TextSize = size,
        TextColor3 = color,
        TextTruncate = Enum.TextTruncate.AtEnd,
        Text = text,
    }, parent)
end

local gui = create("ScreenGui", { Name = "RegvingHubCheat", ResetOnSpawn = false }, nil)

local PANEL = {
    Back = Color3.fromRGB(24, 104, 166),
    Box = Color3.fromRGB(17, 80, 132),
    Edge = Color3.fromRGB(240, 165, 45),
    Yes = Color3.fromRGB(80, 220, 100),
    No = Color3.fromRGB(235, 70, 70),
    Unknown = Color3.fromRGB(150, 160, 170),
}

local frame = create("Frame", {
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromOffset(560, 382),
    BackgroundColor3 = PANEL.Back,
    Active = true,
    Draggable = true,
}, gui)
round(frame, 6)
create("UIStroke", { Color = PANEL.Edge, Thickness = 3 }, frame)

-- Thu nhỏ bảng cho màn hình điện thoại
local camera = workspace.CurrentCamera
if camera then
    local view = camera.ViewportSize
    create("UIScale", {
        Scale = math.max(0.4, math.min(1, (view.X - 20) / 560, (view.Y - 20) / 382)),
    }, frame)
end

makeText("TextLabel", frame, "Regving Hub Stats Checker", 12, 8, 536, 26, 20, THEME.Text)
statusLabel = makeText("TextLabel", frame, "", 12, 34, 536, 18, 13, THEME.Accent)

-- Cột trái: thông số tài khoản
makeText("TextLabel", frame, "Account Stats", 16, 60, 170, 20, 15, THEME.Text)
local function makeRow(title, index)
    local y = 88 + index * 24
    local name = makeText("TextLabel", frame, title, 16, y, 78, 20, 13, THEME.Text)
    name.TextXAlignment = Enum.TextXAlignment.Left
    local value = makeText("TextLabel", frame, "?", 96, y, 92, 20, 13, THEME.Text)
    value.TextXAlignment = Enum.TextXAlignment.Left
    return value
end
local dataCards = {
    -- Tên giá trị trong LocalPlayer.Data lấy theo script công khai, CHƯA kiểm chứng
    Level = makeRow("Level:", 0),
    Race = makeRow("Race:", 2),
    Beli = makeRow("Beli:", 3),
    Fragments = makeRow("Frag:", 4),
}
local seaValue = makeRow("Third Sea:", 1)
collectedValue = makeRow("Rương:", 5)
local timeValue = makeRow("Treo:", 6)
local fpsValue = makeRow("FPS:", 7)

-- Giữa: ảnh nhân vật
create("ImageLabel", {
    Position = UDim2.fromOffset(195, 66),
    Size = UDim2.fromOffset(170, 206),
    BackgroundTransparency = 1,
    ScaleType = Enum.ScaleType.Fit,
    Image = "rbxthumb://type=Avatar&id=" .. LocalPlayer.UserId .. "&w=420&h=420",
}, frame)

-- Cột phải: phụ kiện đang có trong kho
makeText("TextLabel", frame, "Account Items", 374, 60, 170, 20, 15, THEME.Text)
local itemList = create("ScrollingFrame", {
    Position = UDim2.fromOffset(374, 86),
    Size = UDim2.fromOffset(170, 186),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    ScrollBarThickness = 4,
    CanvasSize = UDim2.fromOffset(0, 0),
}, frame)
local itemLabels = {}
local function showItems(names)
    for _, label in ipairs(itemLabels) do
        label:Destroy()
    end
    itemLabels = {}
    for index, name in ipairs(names) do
        itemLabels[index] = makeText("TextLabel", itemList, name, 0, (index - 1) * 20, 164, 18, 12, THEME.Text)
    end
    itemList.CanvasSize = UDim2.fromOffset(0, #names * 20)
end
showItems({ "Đang tải..." })

-- Dưới: chấm xanh = có, đỏ = chưa có, xám = không kiểm tra được
local box = create("Frame", {
    Position = UDim2.fromOffset(12, 280),
    Size = UDim2.fromOffset(536, 48),
    BackgroundColor3 = PANEL.Box,
}, frame)
round(box, 6)
local dots = {}
local function makeCheck(name, column, row)
    local x, y = 10 + column * 178, 6 + row * 20
    local dot = create("Frame", {
        Position = UDim2.fromOffset(x, y + 3),
        Size = UDim2.fromOffset(10, 10),
        BackgroundColor3 = PANEL.Unknown,
        BorderSizePixel = 0,
    }, box)
    round(dot, 5)
    local label = makeText("TextLabel", box, name, x + 16, y, 154, 16, 12, THEME.Text)
    label.TextXAlignment = Enum.TextXAlignment.Left
    dots[name] = dot
end
makeCheck("GodHuman", 0, 0)
makeCheck("Cursed Dual Katana", 1, 0)
makeCheck("Valkyrie Helm", 2, 0)
makeCheck("Skull Guitar", 0, 1)
makeCheck("Mirror Fractal", 1, 1)
makeCheck("Pull Lever", 2, 1)

local function setCheck(name, state)
    if state == nil then
        dots[name].BackgroundColor3 = PANEL.Unknown
    else
        dots[name].BackgroundColor3 = state and PANEL.Yes or PANEL.No
    end
end

local function makeButton(text, x, width, color, textColor)
    local button = makeText("TextButton", frame, text, x, 336, width, 36, 14, textColor)
    button.BackgroundTransparency = 0
    button.BackgroundColor3 = color
    round(button, 8)
    return button
end

toggleButton = makeButton("BẬT (RightShift)", 12, 210, THEME.Accent, THEME.Dark)
hopButton = makeButton(autoHop and "Hop: BẬT" or "Hop: TẮT", 334, 110, THEME.Card, THEME.Text)
local modeButton = makeButton(useTeleport and "Tele" or "Bay", 228, 100, THEME.Card, THEME.Text)
local scanButton = makeButton("Quét", 450, 98, THEME.Card, THEME.Text)

local hideButton = makeText("TextButton", gui, "RH", 16, 110, 46, 46, 16, THEME.Accent)
hideButton.BackgroundTransparency = 0
hideButton.BackgroundColor3 = THEME.Background
round(hideButton, 23)
outline(hideButton, 2)

setStatus("Đã dừng")

local ok, hidden = pcall(function() return gethui() end)
gui.Parent = (ok and hidden) or LocalPlayer:WaitForChild("PlayerGui")

local function updateStats(fps)
    local elapsed = math.floor(os.clock() - startedAt)
    timeValue.Text = string.format("%02d:%02d:%02d",
        math.floor(elapsed / 3600), math.floor(elapsed / 60) % 60, elapsed % 60)
    fpsValue.Text = tostring(fps)
    -- PlaceId Sea 3 CHƯA kiểm chứng; đang không ở Sea 3 thì không kết luận được nên hiện "?"
    seaValue.Text = (game.PlaceId == 7449423635 or game.PlaceId == 100117331123089) and "✅" or "?"
    local data = LocalPlayer:FindFirstChild("Data")
    for name, label in pairs(dataCards) do
        local value = data and data:FindFirstChild(name)
        label.Text = (value and value:IsA("ValueBase")) and tostring(value.Value) or "?"
    end
end

local frames, lastUpdate = 0, os.clock()
table.insert(connections, RunService.RenderStepped:Connect(function()
    frames = frames + 1
    local passed = os.clock() - lastUpdate
    if passed >= 1 then
        updateStats(math.floor(frames / passed + 0.5))
        frames, lastUpdate = 0, os.clock()
    end
end))
table.insert(connections, hideButton.MouseButton1Click:Connect(function()
    frame.Visible = not frame.Visible
end))

table.insert(connections, toggleButton.MouseButton1Click:Connect(function()
    setEnabled(not enabled)
end))
table.insert(connections, scanButton.MouseButton1Click:Connect(dumpChests))
table.insert(connections, modeButton.MouseButton1Click:Connect(function()
    useTeleport = not useTeleport
    modeButton.Text = useTeleport and "Tele" or "Bay"
end))
table.insert(connections, TeleportService.TeleportInitFailed:Connect(function(player, result, message)
    if player == LocalPlayer then
        teleportFailure = tostring(result) .. " " .. tostring(message)
    end
end))
table.insert(connections, hopButton.MouseButton1Click:Connect(function()
    autoHop = not autoHop
    hopButton.Text = autoHop and "Hop: BẬT" or "Hop: TẮT"
end))
table.insert(connections, UserInputService.InputBegan:Connect(function(input, processed)
    if not processed and input.KeyCode == CONFIG.ToggleKey then
        setEnabled(not enabled)
    end
end))

-- Noclip chỉ khi đang bật
table.insert(connections, RunService.Stepped:Connect(function()
    local character = LocalPlayer.Character
    if not enabled or not character then return end
    for _, part in ipairs(character:GetDescendants()) do
        if part:IsA("BasePart") and part.CanCollide then
            noclipped[part] = true
            part.CanCollide = false
        end
    end
end))

env.RegvingHubStop = function()
    alive = false
    enabled = false
    hold(nil)
    for _, connection in ipairs(connections) do
        connection:Disconnect()
    end
    restoreCollision()
    gui:Destroy()
    env.RegvingHubStop = nil
end

-- Kho đồ: "getInventory" và "CheckTempleDoor" theo script công khai, CHƯA kiểm chứng
local function refreshInventory()
    local remotes = ReplicatedStorage:FindFirstChild("Remotes")
    local commF = remotes and remotes:FindFirstChild("CommF_")
    local inventory = nil
    if commF then
        local ok, result = callWithTimeout(5, function() return commF:InvokeServer("getInventory") end)
        if ok and type(result) == "table" then inventory = result end
    end

    local owned, wears = {}, {}
    for _, item in pairs(inventory or {}) do
        if type(item) == "table" and type(item.Name) == "string" then
            owned[item.Name] = true
            if item.Type == "Wear" then table.insert(wears, item.Name) end
        end
    end
    -- Đồ đang cầm / trong balo cũng tính là có
    for _, container in pairs({ LocalPlayer:FindFirstChild("Backpack"), LocalPlayer.Character }) do
        for _, tool in ipairs(container:GetChildren()) do
            if tool:IsA("Tool") then owned[tool.Name] = true end
        end
    end
    if not alive then return end

    table.sort(wears)
    if not inventory then
        showItems({ "Không đọc được kho" })
    else
        showItems(#wears > 0 and wears or { "Không có" })
    end

    for _, name in ipairs({ "Cursed Dual Katana", "Valkyrie Helm", "Skull Guitar", "Mirror Fractal" }) do
        if owned[name] then
            setCheck(name, true)
        elseif inventory then
            setCheck(name, false)
        else
            setCheck(name, nil)
        end
    end
    -- Võ không nằm trong kho: chỉ biết khi đang trang bị, không thấy thì để xám
    setCheck("GodHuman", owned["Godhuman"] and true or nil)

    if commF then
        local ok, pulled = callWithTimeout(5, function() return commF:InvokeServer("CheckTempleDoor") end)
        if alive and ok and type(pulled) == "boolean" then
            setCheck("Pull Lever", pulled)
        end
    end
end

task.spawn(function()
    while alive and not LocalPlayer.Team do task.wait(1) end
    while alive do
        local ok, err = pcall(refreshInventory)
        if not ok then warn("[RH] Không cập nhật được kho đồ: " .. tostring(err)) end
        task.wait(60)
    end
end)

task.spawn(function()
    local joinedTeam = chooseTeam()
    if not joinedTeam then
        warn("[RH] Chưa chọn được phe, hãy bấm Hải quân bằng tay")
        setStatus("Hãy chọn phe bằng tay")
        while alive and not LocalPlayer.Team do task.wait(1) end
    end
    if alive and CONFIG.AutoStart and not enabled then
        setEnabled(true)
    end

    local emptySince = nil
    while alive do
        local character, root = getCharacter()
        if enabled and character then
            local expired = CONFIG.HopMaxSeconds > 0 and os.clock() - joinedAt >= CONFIG.HopMaxSeconds
            local chest = findNearest(root.Position)
            if autoHop and expired then
                hold(root)
                hop()
                joinedAt = os.clock() -- chưa đi được thì tiếp tục nhặt, thử lại sau
            elseif chest then
                hold(nil)
                emptySince = nil
                setStatus("Đang tới " .. chest.Name)
                collect(chest)
            else
                local island, position = nil, nil
                if useTeleport then
                    island, position = nextIsland(root.Position)
                end
                if island then
                    emptySince = nil
                    setStatus("Sang đảo " .. island.Name)
                    root.CFrame = root.CFrame.Rotation + (position + Vector3.new(0, CONFIG.IslandHeight, 0))
                    hold(root)
                    task.wait(CONFIG.IslandWait)
                else
                    hold(root)
                    emptySince = emptySince or os.clock()
                    setStatus("Không thấy rương")
                    if autoHop and os.clock() - emptySince >= CONFIG.HopNoChestSeconds then
                        hop()
                        emptySince = nil
                        visited = {} -- chưa đi được thì đi lại vòng đảo, rương có thể đã hồi
                    end
                    task.wait(1)
                end
            end
        else
            emptySince = nil
        end
        task.wait(0.1)
    end
end)
