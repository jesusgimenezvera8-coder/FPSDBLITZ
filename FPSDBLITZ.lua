--[[ ============================================================
     BLITZ FPS  |  AIM + ESP  |  Mobile / Delta
     Aimbot 90% cabeza / 10% pecho · ESP rojo · Menú verde
     Interruptor EQUIPO: ON = solo enemigos · OFF = todos
     ============================================================ ]]

if getgenv().BlitzCleanup then pcall(getgenv().BlitzCleanup) end

local Players     = game:GetService("Players")
local RunService  = game:GetService("RunService")
local UIS         = game:GetService("UserInputService")
local StarterGui  = game:GetService("StarterGui")
local LP          = Players.LocalPlayer

repeat task.wait() until workspace.CurrentCamera
local cam = workspace.CurrentCamera

local CFG = {
    aim        = true,
    esp        = true,
    teamCheck  = true,                     -- ON: ignora compañeros / OFF: todos
    fov        = 110,
    smooth     = 0.50,
    headChance = 0.90,
    red        = Color3.fromRGB(255, 45, 45),
    green      = Color3.fromRGB(0, 255, 130),
    bg         = Color3.fromRGB(9, 20, 14),
}

local conns, espData, choiceCache = {}, {}, {}

local function bind(c) table.insert(conns, c) end
local function notify(t)
    pcall(function()
        StarterGui:SetCore("SendNotification", {Title = "BLITZ", Text = t, Duration = 3})
    end)
end

-- ============================ MODO DE JUEGO ============================
local _tm, _tmTime = false, 0
local function teamMode()
    if tick() - _tmTime < 1.5 then return _tm end
    _tmTime = tick()
    local seen, n = {}, 0
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LP and p.Team then seen[p.Team] = true; n = n + 1 end
    end
    local c = 0
    for _ in pairs(seen) do c = c + 1 end
    _tm = (c >= 2 and n >= 2)
    return _tm
end

-- Filtro central: lo usan AIMBOT y ESP
local function isEnemy(p)
    if p == LP then return false end
    if not CFG.teamCheck then return true end        -- interruptor apagado = todos
    if LP.Team and p.Team == LP.Team then return false end  -- mi compañero
    if teamMode() then return p.Team ~= LP.Team end
    return true                                      -- FFA / sin equipos
end

-- ============================ AIMBOT ============================
local rp = RaycastParams.new()
if not pcall(function() rp.FilterType = Enum.RaycastFilterType.Exclude end) then
    rp.FilterType = Enum.RaycastFilterType.Blacklist
end

local function visible(char, part)
    local ignore = {char}
    if LP.Character then table.insert(ignore, LP.Character) end
    rp.FilterDescendantsInstances = ignore
    local origin = cam.CFrame.Position
    local hit = workspace:Raycast(origin, part.Position - origin, rp)
    return hit == nil or hit.Instance:IsDescendantOf(char)
end

local function aimPart(p)
    local char = p.Character
    if not char then return nil end
    local head  = char:FindFirstChild("Head")
    local chest = char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso")
    local root  = char:FindFirstChild("HumanoidRootPart")
    if not head then return chest or root end
    local c = choiceCache[p]
    if not c or tick() - c.t > 0.2 then
        c = {t = tick(), head = math.random() < CFG.headChance}
        choiceCache[p] = c
    end
    if c.head then return head end
    return chest or root or head
end

local function bestTarget()
    local center, bestD, bestP, bestPart = cam.ViewportSize / 2, math.huge
    for _, p in ipairs(Players:GetPlayers()) do
        if isEnemy(p) then
            local char = p.Character
            local hum  = char and char:FindFirstChildOfClass("Humanoid")
            if hum and hum.Health > 0 then
                local part = aimPart(p)
                if part then
                    local sp, on = cam:WorldToViewportPoint(part.Position)
                    if on then
                        local d = (Vector2.new(sp.X, sp.Y) - center).Magnitude
                        if d < CFG.fov and d < bestD and visible(char, part) then
                            bestD, bestP, bestPart = d, p, part
                        end
                    end
                end
            end
        end
    end
    return bestP, bestPart
end

bind(RunService.RenderStepped:Connect(function(dt)
    if not CFG.aim then return end
    local _, part = bestTarget()
    if not part then return end
    local goal = CFrame.lookAt(cam.CFrame.Position, part.Position)
    cam.CFrame = cam.CFrame:Lerp(goal, math.clamp(CFG.smooth * (dt * 60), 0, 1))
end))

-- ============================ ESP ============================
local useDrawing = (Drawing ~= nil)
local fovCircle

if useDrawing then
    fovCircle = Drawing.new("Circle")
    fovCircle.Thickness, fovCircle.NumSides = 1, 40
    fovCircle.Color, fovCircle.Transparency = CFG.red, 0.65
    fovCircle.Filled, fovCircle.Radius = false, CFG.fov
end

local function newESP(p)
    local d = {}
    if useDrawing then
        d.box = Drawing.new("Square")
        d.box.Thickness, d.box.Filled = 1, false
        d.box.Color, d.box.Transparency = CFG.red, 1
        d.name = Drawing.new("Text")
        d.name.Size, d.name.Center, d.name.Outline = 13, true, true
        d.name.Color, d.name.OutlineColor = CFG.red, Color3.new(0, 0, 0)
        pcall(function() d.name.Font = Drawing.Fonts.UI end)
        d.dist = Drawing.new("Text")
        d.dist.Size, d.dist.Center, d.dist.Outline = 12, true, true
        d.dist.Color, d.dist.OutlineColor = CFG.red, Color3.new(0, 0, 0)
        pcall(function() d.dist.Font = Drawing.Fonts.UI end)
    else
        local hl = Instance.new("Highlight")
        hl.FillColor, hl.OutlineColor = CFG.red, CFG.red
        hl.FillTransparency, hl.OutlineTransparency = 0.65, 0
        hl.DepthMode, hl.Adornee = Enum.HighlightDepthMode.AlwaysOnTop, p.Character
        hl.Parent = p.Character
        d.hl = hl
    end
    espData[p] = d
end

local function clearESP(p)
    local d = espData[p]
    if not d then return end
    if d.box then
        for _, o in pairs(d) do pcall(function() o:Remove() end) end
    elseif d.hl then
        pcall(function() d.hl:Destroy() end)
    end
    espData[p] = nil
    choiceCache[p] = nil
end

bind(RunService.RenderStepped:Connect(function()
    local center = cam.ViewportSize / 2
    if fovCircle then
        fovCircle.Position, fovCircle.Visible = center, CFG.aim
    end

    for _, p in ipairs(Players:GetPlayers()) do
        local char = p.Character
        local hum  = char and char:FindFirstChildOfClass("Humanoid")
        local show = CFG.esp and isEnemy(p) and char and hum and hum.Health > 0
        if show and not espData[p] then newESP(p) end
        local d = espData[p]
        if d then
            if not show then
                if d.box then
                    d.box.Visible, d.name.Visible, d.dist.Visible = false, false, false
                else
                    d.hl.Enabled = false
                end
            else
                local head = char:FindFirstChild("Head") or char:FindFirstChild("HumanoidRootPart")
                local root = char:FindFirstChild("HumanoidRootPart")
                if head and root then
                    local top = cam:WorldToViewportPoint(head.Position + Vector3.new(0, 0.8, 0))
                    local bot = cam:WorldToViewportPoint(root.Position - Vector3.new(0, 2.4, 0))
                    if d.box then
                        if top.Z > 0 and bot.Z > 0 then
                            local h = math.abs(bot.Y - top.Y)
                            local w = h * 0.5
                            local x, y = top.X - w / 2, top.Y
                            d.box.Position = Vector2.new(x, y)
                            d.box.Size = Vector2.new(w, h)
                            d.name.Text = p.Name
                            d.name.Position = Vector2.new(x + w / 2, y - 18)
                            d.dist.Text = math.floor((cam.CFrame.Position - root.Position).Magnitude) .. "m"
                            d.dist.Position = Vector2.new(x + w / 2, y + h + 2)
                            d.box.Visible, d.name.Visible, d.dist.Visible = true, true, true
                        else
                            d.box.Visible, d.name.Visible, d.dist.Visible = false, false, false
                        end
                    else
                        d.hl.Enabled, d.hl.Adornee = true, char
                    end
                end
            end
        end
    end
end))

-- ============================ INTERFAZ ============================
local sg = Instance.new("ScreenGui")
sg.Name, sg.ResetOnSpawn, sg.DisplayOrder = "BlitzMenu", false, 999
sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
sg.Parent = LP:WaitForChild("PlayerGui")
getgenv().BlitzGui = sg

local function corner(obj, r)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, r)
    c.Parent = obj
end

local function stroke(obj, color, th)
    local s = Instance.new("UIStroke")
    s.Color, s.Thickness, s.Transparency = color, th or 1, 0.15
    s.Parent = obj
    return s
end

local scale = Instance.new("UIScale")
local function fitScale()
    scale.Scale = math.clamp(cam.ViewportSize.X / 390, 0.82, 1.12)
end
fitScale()
bind(cam:GetPropertyChangedSignal("ViewportSize"):Connect(fitScale))

local main = Instance.new("Frame")
main.Size = UDim2.fromOffset(158, 190)
main.Position = UDim2.fromOffset(12, 54)
main.BackgroundColor3 = CFG.bg
main.BackgroundTransparency = 0.12
main.BorderSizePixel = 0
main.Parent = sg
scale.Parent = main
corner(main, 12)
stroke(main, CFG.green, 1.4)

local bar = Instance.new("Frame")
bar.Size = UDim2.new(1, 0, 0, 30)
bar.BackgroundTransparency = 1
bar.Parent = main

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -34, 1, 0)
title.Position = UDim2.fromOffset(10, 0)
title.BackgroundTransparency = 1
title.Font = Enum.Font.GothamBold
title.TextSize = 12
title.TextXAlignment = Enum.TextXAlignment.Left
title.TextColor3 = CFG.green
title.Text = "BLITZ // MOBILE"
title.Parent = bar

local minBtn = Instance.new("TextButton")
minBtn.Size = UDim2.fromOffset(24, 24)
minBtn.Position = UDim2.new(1, -30, 0, 3)
minBtn.BackgroundColor3 = Color3.fromRGB(16, 40, 28)
minBtn.Text = "–"
minBtn.TextColor3 = CFG.green
minBtn.Font = Enum.Font.GothamBold
minBtn.TextSize = 14
minBtn.AutoButtonColor = false
minBtn.BorderSizePixel = 0
minBtn.Parent = bar
corner(minBtn, 7)

local circle = Instance.new("TextButton")
circle.Size = UDim2.fromOffset(46, 46)
circle.Position = main.Position
circle.BackgroundColor3 = CFG.bg
circle.BackgroundTransparency = 0.1
circle.Text = "B"
circle.TextColor3 = CFG.green
circle.Font = Enum.Font.GothamBold
circle.TextSize = 16
circle.AutoButtonColor = false
circle.BorderSizePixel = 0
circle.Visible = false
circle.Parent = sg
corner(circle, 500)
stroke(circle, CFG.green, 1.6)

local function setMin(v)
    if v then circle.Position = main.Position end
    main.Visible = not v
    circle.Visible = v
    if not v then main.Position = circle.Position end
end

local function makeToggle(text, key, order, onColor)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(1, -16, 0, 34)
    b.Position = UDim2.new(0, 8, 0, 34 + order * 38)
    b.BackgroundColor3 = Color3.fromRGB(15, 36, 25)
    b.Text = ""
    b.AutoButtonColor = false
    b.BorderSizePixel = 0
    b.Parent = main
    corner(b, 8)
    local s = stroke(b, Color3.fromRGB(45, 80, 62), 1)

    local l = Instance.new("TextLabel")
    l.Size = UDim2.new(1, -56, 1, 0)
    l.Position = UDim2.fromOffset(10, 0)
    l.BackgroundTransparency = 1
    l.Font = Enum.Font.GothamBold
    l.TextSize = 12
    l.TextXAlignment = Enum.TextXAlignment.Left
    l.TextColor3 = Color3.fromRGB(150, 190, 170)
    l.Text = text
    l.Parent = b

    local st = Instance.new("TextLabel")
    st.Size = UDim2.fromOffset(42, 34)
    st.Position = UDim2.new(1, -46, 0, 0)
    st.BackgroundTransparency = 1
    st.Font = Enum.Font.GothamBold
    st.TextSize = 11
    st.TextColor3 = Color3.fromRGB(110, 140, 125)
    st.Text = "OFF"
    st.Parent = b

    local function refresh()
        local on = CFG[key]
        local col = onColor or CFG.green
        s.Color = on and col or Color3.fromRGB(45, 80, 62)
        s.Transparency = on and 0.05 or 0.15
        l.TextColor3 = on and col or Color3.fromRGB(150, 190, 170)
        st.TextColor3 = on and col or Color3.fromRGB(110, 140, 125)
        st.Text = on and "ON" or "OFF"
    end
    refresh()
    b.MouseButton1Click:Connect(function()
        CFG[key] = not CFG[key]
        refresh()
    end)
    b.Destroying:Connect(function() end)
    return b, refresh
end

makeToggle("AIMBOT", "aim", 0)
makeToggle("ESP", "esp", 1)
makeToggle("EQUIPO", "teamCheck", 2, Color3.fromRGB(80, 200, 255))

local modeLabel = Instance.new("TextLabel")
modeLabel.Size = UDim2.new(1, -16, 0, 16)
modeLabel.Position = UDim2.new(0, 8, 1, -20)
modeLabel.BackgroundTransparency = 1
modeLabel.Font = Enum.Font.GothamBold
modeLabel.TextSize = 9
modeLabel.TextColor3 = Color3.fromRGB(90, 150, 120)
modeLabel.Text = "OBJETIVO: --"
modeLabel.Parent = main

task.spawn(function()
    while sg.Parent do
        if not CFG.teamCheck then
            modeLabel.Text = "OBJETIVO: TODOS (equipo OFF)"
            modeLabel.TextColor3 = Color3.fromRGB(255, 190, 90)
        elseif teamMode() then
            modeLabel.Text = "OBJETIVO: SOLO ENEMIGOS"
            modeLabel.TextColor3 = CFG.green
        else
            modeLabel.Text = "OBJETIVO: FFA (todos)"
            modeLabel.TextColor3 = Color3.fromRGB(120, 200, 160)
        end
        task.wait(1)
    end
end)

local function draggable(handle, target, onTap)
    local dragging, startInput, startPos, moved = false, nil, nil, false

    bind(handle.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.Touch
        or input.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging, moved, startInput, startPos = true, false, input.Position, target.Position
        end
    end))

    bind(UIS.InputChanged:Connect(function(input)
        if not dragging then return end
        if input.UserInputType == Enum.UserInputType.Touch
        or input.UserInputType == Enum.UserInputType.MouseMovement then
            local d = input.Position - startInput
            if d.Magnitude > 7 then moved = true end
            target.Position = UDim2.new(
                startPos.X.Scale, startPos.X.Offset + d.X,
                startPos.Y.Scale, startPos.Y.Offset + d.Y)
        end
    end))

    bind(UIS.InputEnded:Connect(function(input)
        if not dragging then return end
        if input.UserInputType == Enum.UserInputType.Touch
        or input.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = false
            if onTap and not moved then onTap() end
        end
    end))
end

draggable(bar, main)
draggable(circle, circle, function() setMin(false) end)
bind(minBtn.MouseButton1Click:Connect(function() setMin(true) end))

-- ============================ LIMPIEZA ============================
local function cleanup()
    for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
    for p in pairs(espData) do clearESP(p) end
    if fovCircle then pcall(function() fovCircle:Remove() end) end
    pcall(function() sg:Destroy() end)
    getGenv().BlitzCleanup = nil
end
getgenv().BlitzCleanup = cleanup

bind(Players.PlayerRemoving:Connect(clearESP))
notify("BLITZ cargado · EQUIPO ON = solo enemigos")
