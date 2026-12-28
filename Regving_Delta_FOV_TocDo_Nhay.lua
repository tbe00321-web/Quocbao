-- Regving PvP Hub - Delta-compatible client UI
-- UI/settings shell only. Server-side PvP, teams, damage, bounty and DataStore
-- cannot be installed or controlled by a client executor.
-- Execute once in Delta. Use the X button to close; reopen by executing again.

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local old = playerGui:FindFirstChild("RegvingDeltaUI")
if old then old:Destroy() end

local purple = Color3.fromRGB(132, 91, 220)
local panelColor = Color3.fromRGB(25, 24, 35)
local cardColor = Color3.fromRGB(39, 37, 52)
local textColor = Color3.fromRGB(240, 237, 250)
local muted = Color3.fromRGB(164, 158, 181)

local gui = Instance.new("ScreenGui")
gui.Name = "RegvingDeltaUI"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

gui.Parent = playerGui

-- Vong FOV mau vang (chi hien thi pham vi, khong tu dong aim/ban).
local fovRadius = 150
local fovCircle = Instance.new("Frame")
fovCircle.Name = "RegvingFOVCircle"
fovCircle.AnchorPoint = Vector2.new(0.5, 0.5)
fovCircle.Position = UDim2.fromScale(0.5, 0.5)
fovCircle.Size = UDim2.fromOffset(fovRadius * 2, fovRadius * 2)
fovCircle.BackgroundTransparency = 1
fovCircle.BorderSizePixel = 0
fovCircle.ZIndex = 20
fovCircle.Parent = gui

local fovRound = Instance.new("UICorner")
fovRound.CornerRadius = UDim.new(1, 0)
fovRound.Parent = fovCircle

local fovStroke = Instance.new("UIStroke")
fovStroke.Color = Color3.fromRGB(255, 220, 35)
fovStroke.Thickness = 2
fovStroke.Transparency = 0.08
fovStroke.Parent = fovCircle

local function make(class, props, parent)
    local obj = Instance.new(class)
    for k, v in pairs(props) do obj[k] = v end
    obj.Parent = parent
    return obj
end

local main = make("Frame", {
    Name = "Main", Size = UDim2.fromOffset(560, 350),
    Position = UDim2.new(0.5, -280, 0.5, -175),
    BackgroundColor3 = panelColor, BorderSizePixel = 0,
}, gui)
make("UICorner", {CornerRadius = UDim.new(0, 12)}, main)
make("UIStroke", {Color = Color3.fromRGB(78, 68, 105), Thickness = 1}, main)

local top = make("Frame", {
    Size = UDim2.new(1, 0, 0, 48), BackgroundColor3 = Color3.fromRGB(31, 29, 44),
    BorderSizePixel = 0,
}, main)
make("UICorner", {CornerRadius = UDim.new(0, 12)}, top)
make("Frame", {Position = UDim2.new(0, 0, 1, -12), Size = UDim2.new(1, 0, 0, 12),
    BackgroundColor3 = Color3.fromRGB(31, 29, 44), BorderSizePixel = 0}, top)

make("TextLabel", {
    Position = UDim2.fromOffset(16, 0), Size = UDim2.new(1, -110, 1, 0),
    BackgroundTransparency = 1, Text = "Regving Hub | PvP",
    TextColor3 = textColor, Font = Enum.Font.GothamBold, TextSize = 17,
    TextXAlignment = Enum.TextXAlignment.Left,
}, top)

local close = make("TextButton", {
    Position = UDim2.new(1, -42, 0, 8), Size = UDim2.fromOffset(30, 30),
    Text = "×", TextSize = 22, Font = Enum.Font.GothamBold,
    TextColor3 = textColor, BackgroundColor3 = cardColor, BorderSizePixel = 0,
}, top)
make("UICorner", {CornerRadius = UDim.new(0, 8)}, close)
close.Activated:Connect(function() gui:Destroy() end)

local minimize = make("TextButton", {
    Position = UDim2.new(1, -80, 0, 8), Size = UDim2.fromOffset(30, 30),
    Text = "—", TextSize = 18, Font = Enum.Font.GothamBold,
    TextColor3 = textColor, BackgroundColor3 = cardColor, BorderSizePixel = 0,
}, top)
make("UICorner", {CornerRadius = UDim.new(0, 8)}, minimize)

local sidebar = make("Frame", {
    Position = UDim2.fromOffset(10, 58), Size = UDim2.fromOffset(145, 282),
    BackgroundColor3 = Color3.fromRGB(30, 28, 42), BorderSizePixel = 0,
}, main)
make("UICorner", {CornerRadius = UDim.new(0, 9)}, sidebar)

local content = make("Frame", {
    Position = UDim2.fromOffset(165, 58), Size = UDim2.new(1, -175, 1, -68),
    BackgroundTransparency = 1,
}, main)

local pageTitle = make("TextLabel", {
    Size = UDim2.new(1, 0, 0, 32), BackgroundTransparency = 1,
    Text = "Tổng quan", TextColor3 = textColor, Font = Enum.Font.GothamBold,
    TextSize = 20, TextXAlignment = Enum.TextXAlignment.Left,
}, content)

local status = make("TextLabel", {
    Position = UDim2.fromOffset(0, 32), Size = UDim2.new(1, 0, 0, 36),
    BackgroundTransparency = 1, Text = "Delta client UI đã tải. Chế độ giao diện.",
    TextColor3 = muted, Font = Enum.Font.Gotham, TextSize = 11,
    TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true,
}, content)

local body = make("ScrollingFrame", {
    Position = UDim2.fromOffset(0, 72), Size = UDim2.new(1, 0, 1, -72),
    BackgroundTransparency = 1, BorderSizePixel = 0,
    ScrollBarThickness = 3, ScrollBarImageColor3 = purple,
    CanvasSize = UDim2.new(0, 0, 0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y,
}, content)
make("UIListLayout", {Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder}, body)


-- Thanh keo chinh ban kinh vong FOV tu 50 den 300.
local function fovSlider()
    local row = make("Frame", {
        Size = UDim2.new(1, -5, 0, 76),
        BackgroundColor3 = cardColor,
        BorderSizePixel = 0,
    }, body)
    make("UICorner", {CornerRadius = UDim.new(0, 8)}, row)

    local title = make("TextLabel", {
        Position = UDim2.fromOffset(12, 5),
        Size = UDim2.new(1, -90, 0, 22),
        BackgroundTransparency = 1,
        Text = "Kich thuoc vong FOV",
        TextColor3 = textColor,
        Font = Enum.Font.GothamSemibold,
        TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, row)

    local valueLabel = make("TextLabel", {
        Position = UDim2.new(1, -72, 0, 5),
        Size = UDim2.fromOffset(60, 22),
        BackgroundTransparency = 1,
        Text = tostring(fovRadius),
        TextColor3 = Color3.fromRGB(255, 220, 35),
        Font = Enum.Font.GothamBold,
        TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Right,
    }, row)

    local bar = make("Frame", {
        Position = UDim2.fromOffset(12, 43),
        Size = UDim2.new(1, -24, 0, 8),
        BackgroundColor3 = Color3.fromRGB(75, 72, 88),
        BorderSizePixel = 0,
    }, row)
    make("UICorner", {CornerRadius = UDim.new(1, 0)}, bar)

    local fill = make("Frame", {
        Size = UDim2.new((fovRadius - 50) / 250, 0, 1, 0),
        BackgroundColor3 = Color3.fromRGB(255, 220, 35),
        BorderSizePixel = 0,
    }, bar)
    make("UICorner", {CornerRadius = UDim.new(1, 0)}, fill)

    local knob = make("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new((fovRadius - 50) / 250, 0, 0.5, 0),
        Size = UDim2.fromOffset(16, 16),
        BackgroundColor3 = Color3.fromRGB(255, 235, 120),
        BorderSizePixel = 0,
        ZIndex = 2,
    }, bar)
    make("UICorner", {CornerRadius = UDim.new(1, 0)}, knob)

    local draggingSlider = false
    local function setFromX(x)
        local width = math.max(bar.AbsoluteSize.X, 1)
        local alpha = math.clamp((x - bar.AbsolutePosition.X) / width, 0, 1)
        fovRadius = math.floor(50 + alpha * 250 + 0.5)
        local p = (fovRadius - 50) / 250
        fill.Size = UDim2.new(p, 0, 1, 0)
        knob.Position = UDim2.new(p, 0, 0.5, 0)
        valueLabel.Text = tostring(fovRadius)
        fovCircle.Size = UDim2.fromOffset(fovRadius * 2, fovRadius * 2)
    end

    bar.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.Touch
            or input.UserInputType == Enum.UserInputType.MouseButton1 then
            draggingSlider = true
            setFromX(input.Position.X)
        end
    end)

    UserInputService.InputChanged:Connect(function(input)
        if draggingSlider and (input.UserInputType == Enum.UserInputType.Touch
            or input.UserInputType == Enum.UserInputType.MouseMovement) then
            setFromX(input.Position.X)
        end
    end)

    UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.Touch
            or input.UserInputType == Enum.UserInputType.MouseButton1 then
            draggingSlider = false
        end
    end)
end

-- Thanh chinh toc do va do cao nhay tren nhan vat local.
local function movementSlider(titleText, minValue, maxValue, defaultValue, applyValue)
    local row = make("Frame", {
        Size = UDim2.new(1, -5, 0, 76),
        BackgroundColor3 = cardColor,
        BorderSizePixel = 0,
    }, body)
    make("UICorner", {CornerRadius = UDim.new(0, 8)}, row)

    make("TextLabel", {
        Position = UDim2.fromOffset(12, 5),
        Size = UDim2.new(1, -90, 0, 22),
        BackgroundTransparency = 1,
        Text = titleText,
        TextColor3 = textColor,
        Font = Enum.Font.GothamSemibold,
        TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, row)

    local valueLabel = make("TextLabel", {
        Position = UDim2.new(1, -72, 0, 5),
        Size = UDim2.fromOffset(60, 22),
        BackgroundTransparency = 1,
        Text = tostring(defaultValue),
        TextColor3 = purple,
        Font = Enum.Font.GothamBold,
        TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Right,
    }, row)

    local bar = make("Frame", {
        Position = UDim2.fromOffset(12, 43),
        Size = UDim2.new(1, -24, 0, 8),
        BackgroundColor3 = Color3.fromRGB(75, 72, 88),
        BorderSizePixel = 0,
    }, row)
    make("UICorner", {CornerRadius = UDim.new(1, 0)}, bar)

    local initialAlpha = (defaultValue - minValue) / (maxValue - minValue)
    local fill = make("Frame", {
        Size = UDim2.new(initialAlpha, 0, 1, 0),
        BackgroundColor3 = purple,
        BorderSizePixel = 0,
    }, bar)
    make("UICorner", {CornerRadius = UDim.new(1, 0)}, fill)

    local knob = make("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(initialAlpha, 0, 0.5, 0),
        Size = UDim2.fromOffset(16, 16),
        BackgroundColor3 = Color3.new(1, 1, 1),
        BorderSizePixel = 0,
        ZIndex = 2,
    }, bar)
    make("UICorner", {CornerRadius = UDim.new(1, 0)}, knob)

    local draggingSlider = false
    local function setFromX(x)
        local width = math.max(bar.AbsoluteSize.X, 1)
        local alpha = math.clamp((x - bar.AbsolutePosition.X) / width, 0, 1)
        local value = math.floor(minValue + alpha * (maxValue - minValue) + 0.5)
        local p = (value - minValue) / (maxValue - minValue)
        fill.Size = UDim2.new(p, 0, 1, 0)
        knob.Position = UDim2.new(p, 0, 0.5, 0)
        valueLabel.Text = tostring(value)
        applyValue(value)
    end

    bar.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.Touch
            or input.UserInputType == Enum.UserInputType.MouseButton1 then
            draggingSlider = true
            setFromX(input.Position.X)
        end
    end)

    UserInputService.InputChanged:Connect(function(input)
        if draggingSlider and (input.UserInputType == Enum.UserInputType.Touch
            or input.UserInputType == Enum.UserInputType.MouseMovement) then
            setFromX(input.Position.X)
        end
    end)

    UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.Touch
            or input.UserInputType == Enum.UserInputType.MouseButton1 then
            draggingSlider = false
        end
    end)
end

local function getLocalHumanoid()
    local character = player.Character or player.CharacterAdded:Wait()
    return character:FindFirstChildOfClass("Humanoid")
end

local function applyWalkSpeed(value)
    local humanoid = getLocalHumanoid()
    if humanoid then humanoid.WalkSpeed = value end
end

local function applyJumpPower(value)
    local humanoid = getLocalHumanoid()
    if humanoid then
        humanoid.UseJumpPower = true
        humanoid.JumpPower = value
    end
end

player.CharacterAdded:Connect(function()
    task.wait(0.5)
    -- Ap dung lai gia tri hien tai sau khi hoi sinh.
    if currentWalkSpeed then applyWalkSpeed(currentWalkSpeed) end
    if currentJumpPower then applyJumpPower(currentJumpPower) end
end)

local currentWalkSpeed = 16
local currentJumpPower = 50

local pages = {}
local function clearBody()
    for _, child in ipairs(body:GetChildren()) do
        if not child:IsA("UIListLayout") then child:Destroy() end
    end
end

local function section(text)
    make("TextLabel", {
        Size = UDim2.new(1, -5, 0, 24), BackgroundTransparency = 1,
        Text = text, TextColor3 = purple, Font = Enum.Font.GothamBold,
        TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left,
    }, body)
end

local function infoRow(title, detail)
    local row = make("Frame", {
        Size = UDim2.new(1, -5, 0, 54), BackgroundColor3 = cardColor, BorderSizePixel = 0,
    }, body)
    make("UICorner", {CornerRadius = UDim.new(0, 8)}, row)
    make("TextLabel", {
        Position = UDim2.fromOffset(12, 5), Size = UDim2.new(1, -24, 0, 22),
        BackgroundTransparency = 1, Text = title, TextColor3 = textColor,
        Font = Enum.Font.GothamSemibold, TextSize = 13,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, row)
    make("TextLabel", {
        Position = UDim2.fromOffset(12, 27), Size = UDim2.new(1, -24, 0, 20),
        BackgroundTransparency = 1, Text = detail, TextColor3 = muted,
        Font = Enum.Font.Gotham, TextSize = 10,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, row)
end

local function toggleRow(title, detail, initial)
    local row = make("Frame", {
        Size = UDim2.new(1, -5, 0, 58), BackgroundColor3 = cardColor, BorderSizePixel = 0,
    }, body)
    make("UICorner", {CornerRadius = UDim.new(0, 8)}, row)
    make("TextLabel", {
        Position = UDim2.fromOffset(12, 5), Size = UDim2.new(1, -75, 0, 23),
        BackgroundTransparency = 1, Text = title, TextColor3 = textColor,
        Font = Enum.Font.GothamSemibold, TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, row)
    make("TextLabel", {
        Position = UDim2.fromOffset(12, 29), Size = UDim2.new(1, -75, 0, 19),
        BackgroundTransparency = 1, Text = detail, TextColor3 = muted,
        Font = Enum.Font.Gotham, TextSize = 10,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, row)
    local on = initial == true
    local track = make("TextButton", {
        Position = UDim2.new(1, -58, 0.5, -12), Size = UDim2.fromOffset(46, 24),
        Text = "", AutoButtonColor = false,
        BackgroundColor3 = on and purple or Color3.fromRGB(75, 72, 88),
        BorderSizePixel = 0,
    }, row)
    make("UICorner", {CornerRadius = UDim.new(1, 0)}, track)
    local knob = make("Frame", {
        Position = on and UDim2.new(1, -21, 0, 3) or UDim2.fromOffset(3, 3),
        Size = UDim2.fromOffset(18, 18), BackgroundColor3 = Color3.new(1, 1, 1),
        BorderSizePixel = 0,
    }, track)
    make("UICorner", {CornerRadius = UDim.new(1, 0)}, knob)
    track.Activated:Connect(function()
        on = not on
        TweenService:Create(track, TweenInfo.new(0.15), {
            BackgroundColor3 = on and purple or Color3.fromRGB(75, 72, 88)
        }):Play()
        TweenService:Create(knob, TweenInfo.new(0.15), {
            Position = on and UDim2.new(1, -21, 0, 3) or UDim2.fromOffset(3, 3)
        }):Play()
        status.Text = title .. (on and ": Bật (giao diện)" or ": Tắt")
    end)
end

local function makePage(name, builder)
    pages[name] = builder
end

makePage("Trang chủ", function()
    section("REGVING HUB")
    infoRow("Trạng thái", "Đã chạy trên môi trường client Delta.")
    infoRow("Người chơi", player.DisplayName .. "  (@" .. player.Name .. ")")
    infoRow("Lưu ý", "Đây là bản UI client, không cài hệ thống server.")
    section("GIỚI THIỆU")
    infoRow("Tương thích", "Giao diện Roblox Lua dùng LocalPlayer và PlayerGui.")
end)

makePage("Chỉnh", function()
    section("VÒNG FOV MÀU VÀNG")
    infoRow("Trạng thái", "Vòng luôn hiển thị ở giữa màn hình.")
    fovSlider()
    infoRow("Phạm vi", "Kéo thanh để chỉnh bán kính từ 50 đến 300.")

    section("DI CHUYỂN NHÂN VẬT")
    movementSlider("Tốc độ chạy", 16, 100, currentWalkSpeed, function(value)
        currentWalkSpeed = value
        applyWalkSpeed(value)
        status.Text = "Toc do chay: " .. tostring(value)
    end)
    movementSlider("Độ cao nhảy", 50, 150, currentJumpPower, function(value)
        currentJumpPower = value
        applyJumpPower(value)
        status.Text = "Do cao nhay: " .. tostring(value)
    end)
    infoRow("Lưu ý", "Đây là chỉnh sửa phía client; game có thể đặt lại thông số.")

    section("TÙY CHỈNH GIAO DIỆN")
    toggleRow("Hiệu ứng giao diện", "Bật/tắt trạng thái minh họa trong menu.", true)
    toggleRow("Thông báo trạng thái", "Hiển thị phản hồi khi nhấn công tắc.", true)
    infoRow("Aim", "Vòng FOV chỉ hiển thị; không tự khóa mục tiêu hoặc tự tấn công.")
end)

makePage("PvP", function()
    section("HỆ THỐNG PVP")
    infoRow("Chọn đội", "Cần RemoteEvent ChooseTeam từ server của game.")
    infoRow("Tấn công", "Sát thương phải được xác thực và xử lý ở server.")
    infoRow("Bounty", "Cần leaderstats và DataStore do chủ game thiết lập.")
end)

makePage("Thông tin", function()
    section("THÔNG TIN BẢN CHUYỂN")
    infoRow("Tên", "Regving Hub - Delta UI")
    infoRow("Phiên bản", "Client UI shell")
    infoRow("Giới hạn", "Không thể tạo ServerScriptService/ReplicatedStorage server từ executor.")
end)

local navNames = {"Trang chủ", "Chỉnh", "PvP", "Thông tin"}
local function showPage(name)
    clearBody()
    pageTitle.Text = name
    pages[name]()
end

for i, name in ipairs(navNames) do
    local b = make("TextButton", {
        Position = UDim2.fromOffset(7, 8 + (i - 1) * 43),
        Size = UDim2.new(1, -14, 0, 36), BackgroundColor3 = cardColor,
        BorderSizePixel = 0, Text = name, TextColor3 = textColor,
        Font = Enum.Font.GothamSemibold, TextSize = 12,
    }, sidebar)
    make("UICorner", {CornerRadius = UDim.new(0, 7)}, b)
    b.Activated:Connect(function() showPage(name) end)
end

local minimized = false
minimize.Activated:Connect(function()
    minimized = not minimized
    sidebar.Visible = not minimized
    content.Visible = not minimized
    main:TweenSize(minimized and UDim2.fromOffset(220, 48) or UDim2.fromOffset(560, 350),
        Enum.EasingDirection.Out, Enum.EasingStyle.Quad, 0.18, true)
    minimize.Text = minimized and "+" or "—"
end)

-- Drag window with mouse or touch.
local dragging, dragStart, startPos
top.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        startPos = main.Position
        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then dragging = false end
        end)
    end
end)
UserInputService.InputChanged:Connect(function(input)
    if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
        or input.UserInputType == Enum.UserInputType.Touch) then
        local delta = input.Position - dragStart
        main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X,
            startPos.Y.Scale, startPos.Y.Offset + delta.Y)
    end
end)

showPage("Trang chủ")
