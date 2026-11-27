-- FOX Macro for TDX — Animated Vector-Fox GitHub Loader
local REPO_BASE = "https://raw.githubusercontent.com/Zer0mistakes/fox-tdx-macro/main/src/"

local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local CoreGui = game:GetService("CoreGui")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

local function getUiParent()
    if gethui then
        local ok, res = pcall(gethui)
        if ok and res then return res end
    end
    local ok = pcall(function() return CoreGui.Name end)
    if ok then return CoreGui end
    return PlayerGui
end

local uiParent = getUiParent()
local oldSplash = uiParent:FindFirstChild("FoxMacro_Splash") or PlayerGui:FindFirstChild("FoxMacro_Splash")
if oldSplash then oldSplash:Destroy() end

local PALETTE = {
    BgMain = Color3.fromRGB(13, 12, 16),
    BgInput = Color3.fromRGB(24, 22, 29),
    Border = Color3.fromRGB(48, 38, 34),
    Accent = Color3.fromRGB(255, 132, 46),
    AccentBright = Color3.fromRGB(255, 178, 92),
    AccentDim = Color3.fromRGB(185, 84, 24),
    TextPrimary = Color3.fromRGB(244, 240, 236),
    TextMuted = Color3.fromRGB(148, 140, 138)
}

local function tween(obj, dur, props, style, dir)
    local info = TweenInfo.new(dur or 0.25, style or Enum.EasingStyle.Quint, dir or Enum.EasingDirection.Out)
    local t = TweenService:Create(obj, info, props)
    t:Play()
    return t
end

-- ================= СПЛЕШ-ЭКРАН ЗАГРУЗКИ =================
local SplashGui = Instance.new("ScreenGui")
SplashGui.Name = "FoxMacro_Splash"
SplashGui.ResetOnSpawn = false
SplashGui.IgnoreGuiInset = true
SplashGui.DisplayOrder = 999
SplashGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
SplashGui.Parent = uiParent

local Card = Instance.new("Frame")
Card.Size = UDim2.fromOffset(260, 260)
Card.Position = UDim2.new(0.5, 0, 0.5, 0)
Card.AnchorPoint = Vector2.new(0.5, 0.5)
Card.BackgroundColor3 = PALETTE.BgMain
Card.BorderSizePixel = 0
Card.Parent = SplashGui

local cardCorner = Instance.new("UICorner")
cardCorner.CornerRadius = UDim.new(0, 18)
cardCorner.Parent = Card

local cardStroke = Instance.new("UIStroke")
cardStroke.Thickness = 1.5
cardStroke.Color = Color3.new(1, 1, 1)
cardStroke.Parent = Card

local cardStrokeGrad = Instance.new("UIGradient")
cardStrokeGrad.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, PALETTE.Accent),
    ColorSequenceKeypoint.new(0.5, PALETTE.Border),
    ColorSequenceKeypoint.new(1, PALETTE.AccentBright)
})
cardStrokeGrad.Parent = cardStroke

local cardScale = Instance.new("UIScale")
cardScale.Scale = 0.86
cardScale.Parent = Card
tween(cardScale, 0.32, { Scale = 1 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)

-- Центр орбитальных колец (совпадает с центром foxBox)
local SpinnerCenter = Instance.new("Frame")
SpinnerCenter.Size = UDim2.fromOffset(164, 164)
SpinnerCenter.Position = UDim2.new(0.5, 0, 0.5, -18)
SpinnerCenter.AnchorPoint = Vector2.new(0.5, 0.5)
SpinnerCenter.BackgroundTransparency = 1
SpinnerCenter.Parent = Card

local function makeSpinnerRing(diameter, thickness, colorA, colorB)
    local ring = Instance.new("Frame")
    ring.Size = UDim2.fromOffset(diameter, diameter)
    ring.Position = UDim2.fromScale(0.5, 0.5)
    ring.AnchorPoint = Vector2.new(0.5, 0.5)
    ring.BackgroundTransparency = 1
    ring.Parent = SpinnerCenter

    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(1, 0)
    c.Parent = ring

    local st = Instance.new("UIStroke")
    st.Thickness = thickness
    st.Color = Color3.new(1, 1, 1)
    st.Parent = ring

    local grad = Instance.new("UIGradient")
    grad.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, colorA),
        ColorSequenceKeypoint.new(0.5, colorB),
        ColorSequenceKeypoint.new(1, colorA)
    })
    grad.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0.05),
        NumberSequenceKeypoint.new(0.35, 0.78),
        NumberSequenceKeypoint.new(0.7, 0.92),
        NumberSequenceKeypoint.new(1, 0.15)
    })
    grad.Parent = st

    return st, grad
end

local outerStroke, outerGrad = makeSpinnerRing(154, 2.0, PALETTE.Accent, PALETTE.AccentBright)
local innerStroke, innerGrad = makeSpinnerRing(128, 1.5, PALETTE.AccentBright, PALETTE.AccentDim)

-- Орбитальные искорки
local SparksOrbit = Instance.new("Frame")
SparksOrbit.Size = UDim2.fromOffset(142, 142)
SparksOrbit.Position = UDim2.fromScale(0.5, 0.5)
SparksOrbit.AnchorPoint = Vector2.new(0.5, 0.5)
SparksOrbit.BackgroundTransparency = 1
SparksOrbit.Parent = SpinnerCenter

local sparkDots = {}
for _, pos in ipairs({
    UDim2.fromScale(0.5, 0),
    UDim2.fromScale(1, 0.5),
    UDim2.fromScale(0.5, 1),
    UDim2.fromScale(0, 0.5)
}) do
    local sp = Instance.new("Frame")
    sp.Size = UDim2.fromOffset(5, 5)
    sp.Position = pos
    sp.AnchorPoint = Vector2.new(0.5, 0.5)
    sp.BackgroundColor3 = PALETTE.AccentBright
    sp.BorderSizePixel = 0
    sp.Parent = SparksOrbit
    local sc = Instance.new("UICorner")
    sc.CornerRadius = UDim.new(1, 0)
    sc.Parent = sp
    table.insert(sparkDots, sp)
end

-- Ударная волна и оранжевая точка (Фаза 1)
local ShockRing = Instance.new("Frame")
ShockRing.Size = UDim2.fromOffset(14, 14)
ShockRing.Position = UDim2.fromScale(0.5, 0.5)
ShockRing.AnchorPoint = Vector2.new(0.5, 0.5)
ShockRing.BackgroundTransparency = 1
ShockRing.Parent = SpinnerCenter
local shockCorner = Instance.new("UICorner")
shockCorner.CornerRadius = UDim.new(1, 0)
shockCorner.Parent = ShockRing
local shockStroke = Instance.new("UIStroke")
shockStroke.Thickness = 2
shockStroke.Color = PALETTE.AccentBright
shockStroke.Parent = ShockRing

local CenterDot = Instance.new("Frame")
CenterDot.Size = UDim2.fromOffset(14, 14)
CenterDot.Position = UDim2.fromScale(0.5, 0.5)
CenterDot.AnchorPoint = Vector2.new(0.5, 0.5)
CenterDot.BackgroundColor3 = PALETTE.Accent
CenterDot.BorderSizePixel = 0
CenterDot.Parent = SpinnerCenter
local dotCorner = Instance.new("UICorner")
dotCorner.CornerRadius = UDim.new(1, 0)
dotCorner.Parent = CenterDot
local dotScale = Instance.new("UIScale")
dotScale.Scale = 0
dotScale.Parent = CenterDot

-- Векторная лиса (отдельный слой поверх окна, чтобы свободно улететь влево)
local FoxBox = Instance.new("Frame")
FoxBox.Size = UDim2.fromOffset(110, 110)
FoxBox.Position = UDim2.new(0.5, 0, 0.5, -18)
FoxBox.AnchorPoint = Vector2.new(0.5, 0.5)
FoxBox.BackgroundTransparency = 1
FoxBox.ZIndex = 10
FoxBox.Parent = SplashGui

local FOX_VERTS = {
    EL = { 0.18, 0.12 }, ER = { 0.82, 0.12 },
    TL = { 0.14, 0.44 }, TR = { 0.86, 0.44 },
    FL = { 0.37, 0.30 }, FR = { 0.63, 0.30 },
    BC = { 0.50, 0.42 },
    CL = { 0.20, 0.62 }, CR = { 0.80, 0.62 },
    SL = { 0.41, 0.60 }, SR = { 0.59, 0.60 },
    NT = { 0.50, 0.86 }
}

local FOX_EDGES = {
    { "EL", "FL" }, { "ER", "FR" },
    { "EL", "TL" }, { "ER", "TR" },
    { "FL", "TL" }, { "FR", "TR" },
    { "FL", "BC" }, { "FR", "BC" },
    { "TL", "CL" }, { "TR", "CR" },
    { "BC", "SL" }, { "BC", "SR" },
    { "CL", "SL" }, { "CR", "SR" },
    { "CL", "NT" }, { "CR", "NT" }
}

local foxSegments = {}
for _, edge in ipairs(FOX_EDGES) do
    local p1, p2 = FOX_VERTS[edge[1]], FOX_VERTS[edge[2]]
    local mx, my = (p1[1] + p2[1]) * 0.5, (p1[2] + p2[2]) * 0.5
    local dx, dy = p2[1] - p1[1], p2[2] - p1[2]
    local len = math.sqrt(dx * dx + dy * dy)
    local deg = math.deg(math.atan2(dy, dx))

    local seg = Instance.new("Frame")
    seg.AnchorPoint = Vector2.new(0.5, 0.5)
    seg.Position = UDim2.fromScale(0.5, 0.5)
    seg.Size = UDim2.new(0, 0, 0, 2.5)
    seg.Rotation = deg
    seg.BackgroundColor3 = Color3.new(1, 1, 1)
    seg.BackgroundTransparency = 1
    seg.BorderSizePixel = 0
    seg.ZIndex = 11
    seg.Parent = FoxBox

    local sc = Instance.new("UICorner")
    sc.CornerRadius = UDim.new(1, 0)
    sc.Parent = seg

    local sg = Instance.new("UIGradient")
    sg.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, PALETTE.Accent),
        ColorSequenceKeypoint.new(1, PALETTE.AccentBright)
    })
    sg.Parent = seg

    table.insert(foxSegments, { seg = seg, mx = mx, my = my, len = len })
end

local foxAccents = {}
for _, info in ipairs({
    { pos = UDim2.fromScale(0.34, 0.50), size = UDim2.fromScale(0.068, 0.068), col = PALETTE.AccentBright },
    { pos = UDim2.fromScale(0.66, 0.50), size = UDim2.fromScale(0.068, 0.068), col = PALETTE.AccentBright },
    { pos = UDim2.fromScale(0.50, 0.83), size = UDim2.fromScale(0.078, 0.078), col = PALETTE.Accent }
}) do
    local d = Instance.new("Frame")
    d.AnchorPoint = Vector2.new(0.5, 0.5)
    d.Position = info.pos
    d.Size = info.size
    d.Rotation = 45
    d.BackgroundColor3 = info.col
    d.BackgroundTransparency = 1
    d.BorderSizePixel = 0
    d.ZIndex = 12
    d.Parent = FoxBox

    local dc = Instance.new("UICorner")
    dc.CornerRadius = UDim.new(0, 2)
    dc.Parent = d

    local ds = Instance.new("UIScale")
    ds.Scale = 0
    ds.Parent = d

    table.insert(foxAccents, { frame = d, scale = ds })
end

-- Прогресс-бар и текст статуса
local TitleLbl = Instance.new("TextLabel")
TitleLbl.Size = UDim2.new(1, -32, 0, 18)
TitleLbl.Position = UDim2.new(0, 16, 1, -56)
TitleLbl.BackgroundTransparency = 1
TitleLbl.Text = "FOX · TDX MACRO"
TitleLbl.Font = Enum.Font.GothamBold
TitleLbl.TextSize = 12
TitleLbl.TextColor3 = PALETTE.TextPrimary
TitleLbl.Parent = Card

local StatusLbl = Instance.new("TextLabel")
StatusLbl.Size = UDim2.new(1, -32, 0, 14)
StatusLbl.Position = UDim2.new(0, 16, 1, -38)
StatusLbl.BackgroundTransparency = 1
StatusLbl.Text = "Initializing..."
StatusLbl.Font = Enum.Font.Code
StatusLbl.TextSize = 11
StatusLbl.TextColor3 = PALETTE.TextMuted
StatusLbl.Parent = Card

local BarBg = Instance.new("Frame")
BarBg.Size = UDim2.fromOffset(180, 4)
BarBg.Position = UDim2.new(0.5, 0, 1, -18)
BarBg.AnchorPoint = Vector2.new(0.5, 0.5)
BarBg.BackgroundColor3 = PALETTE.BgInput
BarBg.BorderSizePixel = 0
BarBg.Parent = Card
local barBgCorner = Instance.new("UICorner")
barBgCorner.CornerRadius = UDim.new(1, 0)
barBgCorner.Parent = BarBg

local BarFill = Instance.new("Frame")
BarFill.Size = UDim2.new(0.05, 0, 1, 0)
BarFill.BackgroundColor3 = Color3.new(1, 1, 1)
BarFill.BorderSizePixel = 0
BarFill.Parent = BarBg
local barFillCorner = Instance.new("UICorner")
barFillCorner.CornerRadius = UDim.new(1, 0)
barFillCorner.Parent = BarFill
local barFillGrad = Instance.new("UIGradient")
barFillGrad.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, PALETTE.AccentDim),
    ColorSequenceKeypoint.new(0.5, PALETTE.Accent),
    ColorSequenceKeypoint.new(1, PALETTE.AccentBright)
})
barFillGrad.Parent = BarFill

local function setProgress(frac, text)
    StatusLbl.Text = text
    tween(BarFill, 0.25, { Size = UDim2.new(math.clamp(frac, 0.04, 1), 0, 1, 0) })
end

-- Постоянное вращение колец, искр и градиента рамки
local spinConn = RunService.RenderStepped:Connect(function(dt)
    outerGrad.Rotation = (outerGrad.Rotation + 135 * dt) % 360
    innerGrad.Rotation = (innerGrad.Rotation - 95 * dt) % 360
    cardStrokeGrad.Rotation = (cardStrokeGrad.Rotation + 45 * dt) % 360
    SparksOrbit.Rotation = (SparksOrbit.Rotation + 65 * dt) % 360
end)

-- Анимация Фазы 1 (точка) -> Фазы 2 (морф в лису)
local splashStart = os.clock()
local morphDone = false

task.spawn(function()
    tween(dotScale, 0.26, { Scale = 1.2 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
    tween(ShockRing, 0.45, { Size = UDim2.fromOffset(144, 144) }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
    tween(shockStroke, 0.45, { Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
    task.wait(0.24)
    tween(dotScale, 0.16, { Scale = 0.85 }, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)
    task.wait(0.14)

    -- Морф из центральной точки в 16 векторных граней лисы
    tween(CenterDot, 0.28, { BackgroundTransparency = 1 })
    tween(dotScale, 0.28, { Scale = 0.1 })

    for i, item in ipairs(foxSegments) do
        task.delay((i - 1) * 0.022, function()
            if not item.seg.Parent then return end
            tween(item.seg, 0.40, {
                Position = UDim2.fromScale(item.mx, item.my),
                Size = UDim2.new(item.len, 0, 0, 2.5),
                BackgroundTransparency = 0
            }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
        end)
    end

    task.wait(0.46)
    for _, acc in ipairs(foxAccents) do
        if acc.frame.Parent then
            acc.frame.BackgroundTransparency = 0
            tween(acc.scale, 0.26, { Scale = 1 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
        end
    end
    task.wait(0.25)
    morphDone = true
end)

-- ================= ЗАГРУЗКА МОДУЛЕЙ =================
local function fetch(file)
    local url = REPO_BASE .. file .. "?v=" .. tostring(os.time())
    local ok, source = pcall(function()
        return game:HttpGet(url)
    end)
    if not ok or type(source) ~= "string" or #source == 0 then
        error(string.format("[FOX] Не удалось загрузить %s: %s", file, tostring(source)))
    end

    local fn, compileErr = loadstring(source, "@" .. file)
    if not fn then
        error(string.format("[FOX] Ошибка компиляции %s: %s", file, tostring(compileErr)))
    end

    return fn()
end

local loadOk, loadResult = pcall(function()
    setProgress(0.22, "Loading config.lua...")
    local config = fetch("config.lua")

    setProgress(0.55, "Loading engine.lua...")
    local engine = fetch("engine.lua")(config)

    setProgress(0.88, "Loading ui.lua...")
    local ui = fetch("ui.lua")(config, engine)

    setProgress(1.0, "Ready")
    return ui
end)

if not loadOk then
    if spinConn then spinConn:Disconnect() end
    if SplashGui then SplashGui:Destroy() end
    error(loadResult)
end

-- Дожидаемся окончания показа морфа (минимум ~1.3s), затем перелёт лисы в левый значок
while not morphDone or (os.clock() - splashStart) < 1.30 do
    task.wait(0.03)
end
task.wait(0.12)

-- Фаза 3: гасим карточку и плавно уводим векторную лису в левый край экрана
tween(Card, 0.22, { BackgroundTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
tween(cardStroke, 0.20, { Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
tween(outerStroke, 0.20, { Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
tween(innerStroke, 0.20, { Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
tween(TitleLbl, 0.18, { TextTransparency = 1 })
tween(StatusLbl, 0.18, { TextTransparency = 1 })
tween(BarBg, 0.18, { BackgroundTransparency = 1 })
tween(BarFill, 0.18, { BackgroundTransparency = 1 })
for _, sp in ipairs(sparkDots) do
    tween(sp, 0.18, { BackgroundTransparency = 1 })
end

-- Перелёт векторной лисы в позицию левого док-значка (X=36, Y=0.5, размер 32x32)
local flyTween = tween(FoxBox, 0.52, {
    Position = UDim2.new(0, 36, 0.5, 0),
    Size = UDim2.fromOffset(32, 32)
}, Enum.EasingStyle.Quint, Enum.EasingDirection.InOut)

for _, item in ipairs(foxSegments) do
    tween(item.seg, 0.52, {
        Size = UDim2.new(item.len, 0, 0, 1.5)
    }, Enum.EasingStyle.Quint, Enum.EasingDirection.InOut)
end

flyTween.Completed:Wait()

loadResult.Init()
RunService.RenderStepped:Wait()

if spinConn then spinConn:Disconnect() end
if SplashGui then SplashGui:Destroy() end
