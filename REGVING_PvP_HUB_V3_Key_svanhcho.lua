-- REGVING PvP HUB V3 - Practice Edition + Key Gate
-- Key: svanhcho
-- For a Roblox place you own / practice NPCs only.
-- Client-side key gates are not secure authentication; the key can be read from this script.

local Players = game:GetService("Players")
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local previousGate = playerGui:FindFirstChild("REGVING_KEY_GATE")
if previousGate then previousGate:Destroy() end

local gate = Instance.new("ScreenGui")
gate.Name = "REGVING_KEY_GATE"
gate.ResetOnSpawn = false
gate.IgnoreGuiInset = true
gate.DisplayOrder = 10000
gate.Parent = playerGui

local frame = Instance.new("Frame")
frame.Size = UDim2.fromOffset(310, 190)
frame.Position = UDim2.new(0.5, -155, 0.5, -95)
frame.BackgroundColor3 = Color3.fromRGB(24, 22, 34)
frame.BorderSizePixel = 0
frame.Parent = gate
Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 12)
local outline = Instance.new("UIStroke")
outline.Color = Color3.fromRGB(157, 111, 255)
outline.Thickness = 1.5
outline.Parent = frame

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -20, 0, 36)
title.Position = UDim2.fromOffset(10, 12)
title.BackgroundTransparency = 1
title.Text = "REGVING PvP HUB - KEY"
title.TextColor3 = Color3.fromRGB(245, 242, 250)
title.Font = Enum.Font.GothamBold
title.TextSize = 16
title.Parent = frame

local box = Instance.new("TextBox")
box.Size = UDim2.new(1, -36, 0, 38)
box.Position = UDim2.fromOffset(18, 60)
box.BackgroundColor3 = Color3.fromRGB(43, 39, 59)
box.BorderSizePixel = 0
box.PlaceholderText = "Nhập key..."
box.Text = ""
box.ClearTextOnFocus = false
box.TextColor3 = Color3.fromRGB(255, 255, 255)
box.PlaceholderColor3 = Color3.fromRGB(177, 169, 194)
box.Font = Enum.Font.Gotham
box.TextSize = 14
box.Parent = frame
Instance.new("UICorner", box).CornerRadius = UDim.new(0, 7)

local submit = Instance.new("TextButton")
submit.Size = UDim2.new(1, -36, 0, 36)
submit.Position = UDim2.fromOffset(18, 108)
submit.BackgroundColor3 = Color3.fromRGB(93, 65, 145)
submit.BorderSizePixel = 0
submit.Text = "UNLOCK"
submit.TextColor3 = Color3.fromRGB(255, 255, 255)
submit.Font = Enum.Font.GothamBold
submit.TextSize = 13
submit.Parent = frame
Instance.new("UICorner", submit).CornerRadius = UDim.new(0, 7)

local message = Instance.new("TextLabel")
message.Size = UDim2.new(1, -24, 0, 24)
message.Position = UDim2.fromOffset(12, 150)
message.BackgroundTransparency = 1
message.Text = "Nhập key để mở giao diện."
message.TextColor3 = Color3.fromRGB(177, 169, 194)
message.Font = Enum.Font.Gotham
message.TextSize = 11
message.Parent = frame

local unlocked = false
local function checkKey()
    if unlocked then return end
    if box.Text == "svanhcho" then
        unlocked = true
        gate:Destroy()
        task.spawn(function()
            local loadHub = function()
    -- REGVING PvP HUB V3 - Practice Edition
    -- Local practice GUI. Cam Lock and ESP only recognize NPC practice dummies,
    -- never player characters. Designed as a LocalScript for your own Roblox place.
    -- No player aimbot, auto-attack, anti-cheat bypass, or movement exploits.
    
    local Players = game:GetService("Players")
    local UserInputService = game:GetService("UserInputService")
    local RunService = game:GetService("RunService")
    local Workspace = game:GetService("Workspace")
    
    local player = Players.LocalPlayer
    local playerGui = player:WaitForChild("PlayerGui")
    local camera = Workspace.CurrentCamera
    
    local old = playerGui:FindFirstChild("REGVING_PvP_HUB_V3")
    if old then old:Destroy() end
    
    local gui = Instance.new("ScreenGui")
    gui.Name = "REGVING_PvP_HUB_V3"
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    gui.DisplayOrder = 999
    gui.Parent = playerGui
    
    local C = {
        bg = Color3.fromRGB(20, 19, 29),
        panel = Color3.fromRGB(31, 29, 43),
        panel2 = Color3.fromRGB(43, 39, 59),
        purple = Color3.fromRGB(157, 111, 255),
        red = Color3.fromRGB(255, 65, 75),
        white = Color3.fromRGB(245, 242, 250),
        muted = Color3.fromRGB(177, 169, 194),
        green = Color3.fromRGB(85, 210, 145)
    }
    
    local function make(class, props, parent)
        local obj = Instance.new(class)
        for k, v in pairs(props or {}) do obj[k] = v end
        obj.Parent = parent
        return obj
    end
    
    local function round(obj, radius)
        make("UICorner", {CornerRadius = UDim.new(0, radius or 8)}, obj)
    end
    
    local function stroke(obj, color, thickness)
        make("UIStroke", {Color = color or C.purple, Thickness = thickness or 1.2}, obj)
    end
    
    local main = make("Frame", {
        Name = "Main", Size = UDim2.fromOffset(570, 390),
        Position = UDim2.new(0.5, -285, 0.5, -195),
        BackgroundColor3 = C.bg, BorderSizePixel = 0
    }, gui)
    round(main, 12)
    stroke(main, C.purple, 1.5)
    
    local top = make("Frame", {
        Size = UDim2.new(1, 0, 0, 44), BackgroundColor3 = C.panel,
        BorderSizePixel = 0
    }, main)
    round(top, 12)
    
    make("TextLabel", {
        BackgroundTransparency = 1, Position = UDim2.fromOffset(14, 0),
        Size = UDim2.new(1, -120, 1, 0), Font = Enum.Font.GothamBold,
        Text = "REGVING PvP HUB V3  |  PRACTICE", TextSize = 15,
        TextColor3 = C.white, TextXAlignment = Enum.TextXAlignment.Left
    }, top)
    
    local close = make("TextButton", {
        Size = UDim2.fromOffset(32, 28), Position = UDim2.new(1, -40, 0, 8),
        BackgroundColor3 = Color3.fromRGB(105, 54, 75), Text = "×",
        TextColor3 = C.white, TextSize = 21, Font = Enum.Font.GothamBold,
        BorderSizePixel = 0
    }, top)
    round(close, 7)
    close.MouseButton1Click:Connect(function()
        gui:Destroy()
    end)
    
    local minimize = make("TextButton", {
        Size = UDim2.fromOffset(32, 28), Position = UDim2.new(1, -78, 0, 8),
        BackgroundColor3 = C.panel2, Text = "—", TextColor3 = C.white,
        TextSize = 18, Font = Enum.Font.GothamBold, BorderSizePixel = 0
    }, top)
    round(minimize, 7)
    
    -- Dragging works with mouse and touch.
    do
        local dragging, dragInput, dragStart, startPos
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
        top.InputChanged:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseMovement
            or input.UserInputType == Enum.UserInputType.Touch then
                dragInput = input
            end
        end)
        UserInputService.InputChanged:Connect(function(input)
            if dragging and (input == dragInput or input.UserInputType == Enum.UserInputType.Touch) then
                local delta = input.Position - dragStart
                main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X,
                    startPos.Y.Scale, startPos.Y.Offset + delta.Y)
            end
        end)
    end
    
    local side = make("Frame", {
        Position = UDim2.fromOffset(10, 54), Size = UDim2.fromOffset(142, 326),
        BackgroundColor3 = C.panel, BorderSizePixel = 0
    }, main)
    round(side, 9)
    
    local body = make("Frame", {
        Position = UDim2.fromOffset(162, 54), Size = UDim2.new(1, -172, 1, -64),
        BackgroundTransparency = 1
    }, main)
    
    local pages = {}
    local activePage
    local function newPage(name)
        local page = make("ScrollingFrame", {
            Name = name, Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1, BorderSizePixel = 0,
            ScrollBarThickness = 4, ScrollBarImageColor3 = C.purple,
            CanvasSize = UDim2.new(0, 0, 0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y,
            Visible = false
        }, body)
        make("UIListLayout", {
            Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder
        }, page)
        make("UIPadding", {
            PaddingTop = UDim.new(0, 8), PaddingLeft = UDim.new(0, 8),
            PaddingRight = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8)
        }, page)
        pages[name] = page
        return page
    end
    
    local function showPage(name)
        if activePage then activePage.Visible = false end
        activePage = pages[name]
        if activePage then activePage.Visible = true end
    end
    
    local function heading(parent, text)
        return make("TextLabel", {
            Size = UDim2.new(1, -4, 0, 30), BackgroundTransparency = 1,
            Font = Enum.Font.GothamBold, Text = text, TextSize = 16,
            TextColor3 = C.white, TextXAlignment = Enum.TextXAlignment.Left
        }, parent)
    end
    
    local function note(parent, text, height)
        return make("TextLabel", {
            Size = UDim2.new(1, -4, 0, height or 48), BackgroundTransparency = 1,
            Font = Enum.Font.Gotham, Text = text, TextSize = 12,
            TextColor3 = C.muted, TextWrapped = true,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextYAlignment = Enum.TextYAlignment.Top
        }, parent)
    end
    
    local function button(parent, text, callback)
        local b = make("TextButton", {
            Size = UDim2.new(1, -4, 0, 36), BackgroundColor3 = C.panel2,
            BorderSizePixel = 0, Text = text, TextColor3 = C.white,
            Font = Enum.Font.GothamSemibold, TextSize = 13
        }, parent)
        round(b, 7)
        b.MouseButton1Click:Connect(callback)
        return b
    end
    
    local function slider(parent, title, minValue, maxValue, initial, callback)
        local wrap = make("Frame", {
            Size = UDim2.new(1, -4, 0, 58), BackgroundTransparency = 1
        }, parent)
        local value = initial
        local txt = make("TextLabel", {
            Size = UDim2.new(1, 0, 0, 22), BackgroundTransparency = 1,
            Font = Enum.Font.Gotham, TextColor3 = C.white, TextSize = 12,
            Text = title .. ": " .. tostring(value), TextXAlignment = Enum.TextXAlignment.Left
        }, wrap)
        local bar = make("Frame", {
            Position = UDim2.fromOffset(0, 31), Size = UDim2.new(1, -2, 0, 12),
            BackgroundColor3 = C.panel2, BorderSizePixel = 0
        }, wrap)
        round(bar, 6)
        local fill = make("Frame", {
            Size = UDim2.new((value - minValue) / (maxValue - minValue), 0, 1, 0),
            BackgroundColor3 = C.purple, BorderSizePixel = 0
        }, bar)
        round(fill, 6)
        local knob = make("TextButton", {
            Size = UDim2.fromOffset(22, 22), AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.new((value - minValue) / (maxValue - minValue), 0, 0.5, 0),
            BackgroundColor3 = C.white, Text = "", BorderSizePixel = 0
        }, bar)
        round(knob, 11)
    
        local function setFromX(x)
            local pct = math.clamp((x - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)
            value = math.floor((minValue + (maxValue - minValue) * pct) * 10 + 0.5) / 10
            local ratio = (value - minValue) / (maxValue - minValue)
            fill.Size = UDim2.new(ratio, 0, 1, 0)
            knob.Position = UDim2.new(ratio, 0, 0.5, 0)
            txt.Text = title .. ": " .. tostring(value)
            callback(value)
        end
    
        local sliding = false
        knob.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then sliding = true end
        end)
        bar.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
                sliding = true
                setFromX(input.Position.X)
            end
        end)
        UserInputService.InputChanged:Connect(function(input)
            if sliding and (input.UserInputType == Enum.UserInputType.MouseMovement
            or input.UserInputType == Enum.UserInputType.Touch) then
                setFromX(input.Position.X)
            end
        end)
        UserInputService.InputEnded:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then sliding = false end
        end)
    end
    
    -- Only NPCs explicitly placed in a folder named PracticeTargets are eligible.
    local function getPracticeTargets()
        local folder = Workspace:FindFirstChild("PracticeTargets")
        local targets = {}
        if not folder then return targets end
        for _, model in ipairs(folder:GetChildren()) do
            if model:IsA("Model") and model ~= player.Character
            and not Players:GetPlayerFromCharacter(model) then
                local hum = model:FindFirstChildOfClass("Humanoid")
                local root = model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart
                if hum and hum.Health > 0 and root and root:IsA("BasePart") then
                    table.insert(targets, model)
                end
            end
        end
        return targets
    end
    
    -- Red FOV ring is a screen overlay only.
    local fov = make("Frame", {
        Name = "PracticeFOV", Size = UDim2.fromOffset(180, 180),
        Position = UDim2.new(0.5, -90, 0.5, -90),
        BackgroundTransparency = 1, Visible = false, ZIndex = 20
    }, gui)
    round(fov, 100)
    stroke(fov, C.red, 2)
    
    local fovOn = false
    local camOn = false
    local espOn = false
    local fovSize = 180
    local cameraSmoothness = 8
    local currentTarget = nil
    local savedCameraType = nil
    local savedCameraSubject = nil
    local highlights = {}
    
    local function updateFov()
        fov.Size = UDim2.fromOffset(fovSize, fovSize)
        fov.Position = UDim2.new(0.5, -fovSize / 2, 0.5, -fovSize / 2)
        fov.Visible = fovOn
    end
    
    local function nearestPracticeTarget()
        local center = Vector2.new(camera.ViewportSize.X / 2, camera.ViewportSize.Y / 2)
        local best, bestDistance
        for _, model in ipairs(getPracticeTargets()) do
            local root = model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart
            local point, visible = camera:WorldToViewportPoint(root.Position)
            if visible then
                local distance = (Vector2.new(point.X, point.Y) - center).Magnitude
                if distance <= fovSize / 2 and (not bestDistance or distance < bestDistance) then
                    best, bestDistance = model, distance
                end
            end
        end
        return best
    end
    
    local function clearHighlights()
        for model, highlight in pairs(highlights) do
            if highlight then highlight:Destroy() end
            highlights[model] = nil
        end
    end
    
    local function refreshHighlights()
        if not espOn then clearHighlights() return end
        local alive = {}
        for _, model in ipairs(getPracticeTargets()) do
            alive[model] = true
            if not highlights[model] then
                local h = Instance.new("Highlight")
                h.Name = "PracticeTargetHighlight"
                h.FillColor = C.red
                h.OutlineColor = C.white
                h.FillTransparency = 0.72
                h.OutlineTransparency = 0
                h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                h.Adornee = model
                h.Parent = gui
                highlights[model] = h
            end
        end
        for model, h in pairs(highlights) do
            if not alive[model] then
                h:Destroy()
                highlights[model] = nil
            end
        end
    end
    
    -- Pages
    local home = newPage("Home")
    heading(home, "REGVING PvP HUB V3")
    note(home, "Bản luyện tập dành cho NPC trong game Roblox do bạn tạo. Kéo thanh tiêu đề để di chuyển GUI.", 52)
    note(home, "Để Cam Lock / ESP hoạt động, hãy đặt NPC hình nộm vào Workspace > PracticeTargets. NPC cần Humanoid và HumanoidRootPart (hoặc PrimaryPart).", 76)
    local status = make("TextLabel", {
        Size = UDim2.new(1, -4, 0, 28), BackgroundTransparency = 1,
        Font = Enum.Font.GothamSemibold, Text = "Trạng thái: Sẵn sàng",
        TextSize = 12, TextColor3 = C.green, TextXAlignment = Enum.TextXAlignment.Left
    }, home)
    
    local camPage = newPage("CamLock")
    heading(camPage, "CAM LOCK - PRACTICE NPC")
    note(camPage, "Chỉ khóa camera vào NPC trong Workspace/PracticeTargets, không khóa người chơi.", 46)
    local camButton
    camButton = button(camPage, "Cam Lock: OFF", function()
        camOn = not camOn
        if camOn then
            savedCameraType = camera.CameraType
            savedCameraSubject = camera.CameraSubject
            camera.CameraType = Enum.CameraType.Scriptable
            status.Text = "Trạng thái: Cam Lock luyện tập ON"
        else
            camera.CameraType = savedCameraType or Enum.CameraType.Custom
            if savedCameraSubject then camera.CameraSubject = savedCameraSubject end
            currentTarget = nil
            status.Text = "Trạng thái: Cam Lock OFF"
        end
        camButton.Text = camOn and "Cam Lock: ON" or "Cam Lock: OFF"
    end)
    slider(camPage, "Tốc độ xoay camera", 1, 20, 8, function(v)
        cameraSmoothness = v
    end)
    button(camPage, "Chọn lại NPC gần tâm", function()
        currentTarget = nearestPracticeTarget()
        status.Text = currentTarget and ("Mục tiêu: " .. currentTarget.Name) or "Không thấy NPC trong vòng FOV"
    end)
    button(camPage, "Reset Camera", function()
        camOn = false
        camButton.Text = "Cam Lock: OFF"
        camera.CameraType = Enum.CameraType.Custom
        local char = player.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if hum then camera.CameraSubject = hum end
        currentTarget = nil
        status.Text = "Trạng thái: Camera đã reset"
    end)
    
    local visual = newPage("Visual")
    heading(visual, "VISUAL / FOV")
    local fovButton
    fovButton = button(visual, "Vòng FOV đỏ: OFF", function()
        fovOn = not fovOn
        updateFov()
        fovButton.Text = fovOn and "Vòng FOV đỏ: ON" or "Vòng FOV đỏ: OFF"
    end)
    slider(visual, "Kích thước FOV", 80, 420, 180, function(v)
        fovSize = v
        updateFov()
    end)
    local espButton
    espButton = button(visual, "ESP NPC luyện tập: OFF", function()
        espOn = not espOn
        espButton.Text = espOn and "ESP NPC luyện tập: ON" or "ESP NPC luyện tập: OFF"
        refreshHighlights()
    end)
    button(visual, "Xóa ESP", function()
        espOn = false
        espButton.Text = "ESP NPC luyện tập: OFF"
        clearHighlights()
    end)
    note(visual, "ESP chỉ đánh dấu NPC trong PracticeTargets; không hiển thị Hải tặc hoặc Hải quân là người chơi.", 52)
    
    local settings = newPage("Settings")
    heading(settings, "SETTINGS")
    button(settings, "Đưa GUI về giữa màn hình", function()
        main.Position = UDim2.new(0.5, -285, 0.5, -195)
    end)
    button(settings, "Tắt FOV + ESP + Cam Lock", function()
        fovOn = false
        updateFov()
        fovButton.Text = "Vòng FOV đỏ: OFF"
        espOn = false
        espButton.Text = "ESP NPC luyện tập: OFF"
        clearHighlights()
        camOn = false
        camButton.Text = "Cam Lock: OFF"
        camera.CameraType = Enum.CameraType.Custom
        local char = player.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if hum then camera.CameraSubject = hum end
        currentTarget = nil
        status.Text = "Trạng thái: Đã tắt các tính năng"
    end)
    note(settings, "Không có aimbot người chơi, tự đánh, chỉnh hitbox, bypass anti-cheat hoặc speed/jump exploit.", 55)
    
    local tabs = {
        {"HOME", "Home"},
        {"CAM LOCK", "CamLock"},
        {"VISUAL / ESP", "Visual"},
        {"SETTINGS", "Settings"}
    }
    for i, item in ipairs(tabs) do
        local b = make("TextButton", {
            Position = UDim2.fromOffset(8, 10 + (i - 1) * 46),
            Size = UDim2.new(1, -16, 0, 36),
            BackgroundColor3 = C.panel2, BorderSizePixel = 0,
            Text = item[1], TextColor3 = C.white,
            Font = Enum.Font.GothamSemibold, TextSize = 12
        }, side)
        round(b, 7)
        b.MouseButton1Click:Connect(function() showPage(item[2]) end)
    end
    
    local minimized = false
    minimize.MouseButton1Click:Connect(function()
        minimized = not minimized
        side.Visible = not minimized
        body.Visible = not minimized
        main.Size = minimized and UDim2.fromOffset(570, 44) or UDim2.fromOffset(570, 390)
        minimize.Text = minimized and "+" or "—"
    end)
    
    -- Smooth camera tracking for the selected NPC practice dummy.
    local renderConnection
    renderConnection = RunService.RenderStepped:Connect(function(dt)
        if not gui.Parent then
            if renderConnection then renderConnection:Disconnect() end
            return
        end
    
        if espOn then refreshHighlights() end
    
        if camOn then
            if not currentTarget or not currentTarget.Parent then
                currentTarget = nearestPracticeTarget()
            end
            if currentTarget then
                local root = currentTarget:FindFirstChild("HumanoidRootPart") or currentTarget.PrimaryPart
                local hum = currentTarget:FindFirstChildOfClass("Humanoid")
                if root and hum and hum.Health > 0 then
                    local lookAt = root.Position + Vector3.new(0, 1.5, 0)
                    local desired = CFrame.lookAt(camera.CFrame.Position, lookAt)
                    local alpha = 1 - math.exp(-cameraSmoothness * dt)
                    camera.CFrame = camera.CFrame:Lerp(desired, alpha)
                else
                    currentTarget = nil
                end
            end
        end
    end)
    
    player.CharacterAdded:Connect(function()
        task.wait(0.5)
        if not camOn then
            local char = player.Character
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            if hum then
                camera.CameraType = Enum.CameraType.Custom
                camera.CameraSubject = hum
            end
        end
    end)
    
    showPage("Home")
    print("REGVING PvP HUB V3 Practice Edition loaded.")
            end
            loadHub()
        end)
    else
        message.Text = "Key không đúng, thử lại nhé."
        message.TextColor3 = Color3.fromRGB(255, 100, 110)
        box.Text = ""
    end
end

submit.MouseButton1Click:Connect(checkKey)
box.FocusLost:Connect(function(enterPressed)
    if enterPressed then checkKey() end
end)
