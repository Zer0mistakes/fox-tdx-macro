-- FOX Macro for TDX — Neverlose-Inspired Animated UI
return function(C, Engine)
    local S = C.Services
    local TweenService = S.TweenService
    local UserInputService = S.UserInputService
    local CONFIG = C.CONFIG
    local State = C.State

    local UI = {}

    local THEME = {
        BgMain = Color3.fromRGB(13, 12, 16),
        BgSidebar = Color3.fromRGB(9, 9, 12),
        BgCard = Color3.fromRGB(18, 17, 22),
        BgInput = Color3.fromRGB(24, 22, 29),
        BgNavActive = Color3.fromRGB(34, 27, 24),
        Border = Color3.fromRGB(40, 35, 34),
        Divider = Color3.fromRGB(28, 25, 28),
        Accent = Color3.fromRGB(255, 132, 46),
        AccentBright = Color3.fromRGB(255, 172, 86),
        AccentDim = Color3.fromRGB(185, 84, 24),
        Danger = Color3.fromRGB(224, 68, 76),
        DangerBtn = Color3.fromRGB(128, 40, 46),
        Success = Color3.fromRGB(68, 204, 132),
        SuccessBtn = Color3.fromRGB(38, 114, 74),
        Warning = Color3.fromRGB(255, 196, 84),
        LogDefault = Color3.fromRGB(175, 228, 175),
        TextPrimary = Color3.fromRGB(244, 240, 236),
        TextMuted = Color3.fromRGB(148, 140, 138),
        TextSection = Color3.fromRGB(102, 95, 96)
    }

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

    local function buildVectorFox(parent, sizePx, thickness)
        local box = Instance.new("Frame")
        box.Size = UDim2.fromOffset(sizePx, sizePx)
        box.Position = UDim2.fromScale(0.5, 0.5)
        box.AnchorPoint = Vector2.new(0.5, 0.5)
        box.BackgroundTransparency = 1
        box.Parent = parent

        for _, edge in ipairs(FOX_EDGES) do
            local p1, p2 = FOX_VERTS[edge[1]], FOX_VERTS[edge[2]]
            local mx, my = (p1[1] + p2[1]) * 0.5, (p1[2] + p2[2]) * 0.5
            local dx, dy = p2[1] - p1[1], p2[2] - p1[2]
            local len = math.sqrt(dx * dx + dy * dy)
            local deg = math.deg(math.atan2(dy, dx))

            local seg = Instance.new("Frame")
            seg.AnchorPoint = Vector2.new(0.5, 0.5)
            seg.Position = UDim2.fromScale(mx, my)
            seg.Size = UDim2.new(len, 0, 0, thickness or 1.5)
            seg.Rotation = deg
            seg.BackgroundColor3 = Color3.new(1, 1, 1)
            seg.BorderSizePixel = 0
            seg.Parent = box

            local c = Instance.new("UICorner")
            c.CornerRadius = UDim.new(1, 0)
            c.Parent = seg

            local g = Instance.new("UIGradient")
            g.Color = ColorSequence.new({
                ColorSequenceKeypoint.new(0, THEME.Accent),
                ColorSequenceKeypoint.new(1, THEME.AccentBright)
            })
            g.Parent = seg
        end

        for _, info in ipairs({
            { pos = UDim2.fromScale(0.34, 0.50), size = UDim2.fromScale(0.072, 0.072), col = THEME.AccentBright },
            { pos = UDim2.fromScale(0.66, 0.50), size = UDim2.fromScale(0.072, 0.072), col = THEME.AccentBright },
            { pos = UDim2.fromScale(0.50, 0.83), size = UDim2.fromScale(0.085, 0.085), col = THEME.Accent }
        }) do
            local d = Instance.new("Frame")
            d.AnchorPoint = Vector2.new(0.5, 0.5)
            d.Position = info.pos
            d.Size = info.size
            d.Rotation = 45
            d.BackgroundColor3 = info.col
            d.BorderSizePixel = 0
            d.Parent = box

            local dc = Instance.new("UICorner")
            dc.CornerRadius = UDim.new(0, 1)
            dc.Parent = d
        end

        return box
    end

    local function tween(obj, dur, props, style, dir)
        if not obj then return nil end
        local info = TweenInfo.new(
            dur or 0.18,
            style or Enum.EasingStyle.Quint,
            dir or Enum.EasingDirection.Out
        )
        local t = TweenService:Create(obj, info, props)
        t:Play()
        return t
    end

    local function addCorner(parent, radius)
        local c = Instance.new("UICorner")
        c.CornerRadius = UDim.new(0, radius or 6)
        c.Parent = parent
        return c
    end

    local function addStroke(parent, color, thickness)
        local s = Instance.new("UIStroke")
        s.Color = color or THEME.Border
        s.Thickness = thickness or 1
        s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
        s.Parent = parent
        return s
    end

    local function makeDraggable(frame, handle)
        local dragging, dragStart, startPos
        C.trackConn(handle.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 then
                dragging = true
                dragStart = input.Position
                startPos = frame.Position
            end
        end))
        C.trackConn(UserInputService.InputChanged:Connect(function(input)
            if dragging and input.UserInputType == Enum.UserInputType.MouseMovement then
                local delta = input.Position - dragStart
                frame.Position = UDim2.new(
                    startPos.X.Scale, startPos.X.Offset + delta.X,
                    startPos.Y.Scale, startPos.Y.Offset + delta.Y
                )
            end
        end))
        C.trackConn(UserInputService.InputEnded:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 then
                dragging = false
            end
        end))
    end

    function UI.Init()
        local Gui = Instance.new("ScreenGui")
        Gui.Name = "FoxMacro_NL"
        Gui.ResetOnSpawn = false
        Gui.IgnoreGuiInset = true
        Gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
        Gui.Parent = C.UiParent
        table.insert(Engine.IgnoredGuis, Gui)

        local Root = Instance.new("Frame")
        Root.Name = "RootWindow"
        Root.Size = UDim2.new(0, 660, 0, 430)
        Root.Position = UDim2.new(0.5, -330, 0.5, -215)
        Root.BackgroundColor3 = THEME.BgMain
        Root.BorderSizePixel = 0
        Root.ClipsDescendants = true
        Root.Parent = Gui
        addCorner(Root, 10)
        addStroke(Root, THEME.Border, 1)

        -- Верхняя огненно-оранжевая акцентная линия
        local TopAccentStrip = Instance.new("Frame")
        TopAccentStrip.Size = UDim2.new(1, 0, 0, 2)
        TopAccentStrip.BackgroundColor3 = Color3.new(1, 1, 1)
        TopAccentStrip.BorderSizePixel = 0
        TopAccentStrip.ZIndex = 5
        TopAccentStrip.Parent = Root
        local stripGrad = Instance.new("UIGradient")
        stripGrad.Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, THEME.AccentDim),
            ColorSequenceKeypoint.new(0.5, THEME.Accent),
            ColorSequenceKeypoint.new(1, THEME.AccentBright)
        })
        stripGrad.Parent = TopAccentStrip

        local RootScale = Instance.new("UIScale")
        RootScale.Scale = 0.94
        RootScale.Parent = Root
        tween(RootScale, 0.24, { Scale = 1 }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)

        -- ================= ЛЕВАЯ ПАНЕЛЬ (SIDEBAR) =================
        local Sidebar = Instance.new("Frame")
        Sidebar.Size = UDim2.new(0, 170, 1, 0)
        Sidebar.BackgroundColor3 = THEME.BgSidebar
        Sidebar.BorderSizePixel = 0
        Sidebar.Parent = Root

        local SidebarDiv = Instance.new("Frame")
        SidebarDiv.Size = UDim2.new(0, 1, 1, 0)
        SidebarDiv.Position = UDim2.new(1, -1, 0, 0)
        SidebarDiv.BackgroundColor3 = THEME.Divider
        SidebarDiv.BorderSizePixel = 0
        SidebarDiv.Parent = Sidebar

        local BrandBox = Instance.new("Frame")
        BrandBox.Size = UDim2.new(1, 0, 0, 60)
        BrandBox.BackgroundTransparency = 1
        BrandBox.Parent = Sidebar
        makeDraggable(Root, BrandBox)

        local LogoBadge = Instance.new("Frame")
        LogoBadge.Size = UDim2.new(0, 34, 0, 34)
        LogoBadge.Position = UDim2.new(0, 14, 0.5, -17)
        LogoBadge.BackgroundColor3 = THEME.BgNavActive
        LogoBadge.Parent = BrandBox
        addCorner(LogoBadge, 7)
        addStroke(LogoBadge, THEME.AccentDim, 1)

        buildVectorFox(LogoBadge, 26, 1.4)

        local BrandName = Instance.new("TextLabel")
        BrandName.Size = UDim2.new(1, -60, 0, 18)
        BrandName.Position = UDim2.new(0, 56, 0, 13)
        BrandName.BackgroundTransparency = 1
        BrandName.Text = "FOX Macro"
        BrandName.Font = Enum.Font.GothamBold
        BrandName.TextSize = 14
        BrandName.TextColor3 = THEME.TextPrimary
        BrandName.TextXAlignment = Enum.TextXAlignment.Left
        BrandName.Parent = BrandBox

        local BrandSub = Instance.new("TextLabel")
        BrandSub.Size = UDim2.new(1, -60, 0, 14)
        BrandSub.Position = UDim2.new(0, 56, 0, 31)
        BrandSub.BackgroundTransparency = 1
        BrandSub.Text = "Tower Defense X"
        BrandSub.Font = Enum.Font.Gotham
        BrandSub.TextSize = 10
        BrandSub.TextColor3 = THEME.TextMuted
        BrandSub.TextXAlignment = Enum.TextXAlignment.Left
        BrandSub.Parent = BrandBox

        local NavContainer = Instance.new("Frame")
        NavContainer.Size = UDim2.new(1, -16, 1, -104)
        NavContainer.Position = UDim2.new(0, 8, 0, 66)
        NavContainer.BackgroundTransparency = 1
        NavContainer.Parent = Sidebar

        local NavLayout = Instance.new("UIListLayout")
        NavLayout.SortOrder = Enum.SortOrder.LayoutOrder
        NavLayout.Padding = UDim.new(0, 4)
        NavLayout.Parent = NavContainer

        local SidebarHint = Instance.new("TextLabel")
        SidebarHint.Size = UDim2.new(1, -20, 0, 24)
        SidebarHint.Position = UDim2.new(0, 10, 1, -30)
        SidebarHint.BackgroundTransparency = 1
        SidebarHint.Text = "RightShift · Toggle"
        SidebarHint.Font = Enum.Font.Gotham
        SidebarHint.TextSize = 11
        SidebarHint.TextColor3 = THEME.TextSection
        SidebarHint.TextXAlignment = Enum.TextXAlignment.Left
        SidebarHint.Parent = Sidebar

        -- ================= ВЕРХНЯЯ ПАНЕЛЬ (TOP BAR) =================
        local MainArea = Instance.new("Frame")
        MainArea.Size = UDim2.new(1, -170, 1, 0)
        MainArea.Position = UDim2.new(0, 170, 0, 0)
        MainArea.BackgroundTransparency = 1
        MainArea.Parent = Root

        local TopBar = Instance.new("Frame")
        TopBar.Size = UDim2.new(1, 0, 0, 48)
        TopBar.BackgroundTransparency = 1
        TopBar.Parent = MainArea
        makeDraggable(Root, TopBar)

        local TopDiv = Instance.new("Frame")
        TopDiv.Size = UDim2.new(1, 0, 0, 1)
        TopDiv.Position = UDim2.new(0, 0, 1, -1)
        TopDiv.BackgroundColor3 = THEME.Divider
        TopDiv.BorderSizePixel = 0
        TopDiv.Parent = TopBar

        local MacroPill = Instance.new("TextButton")
        MacroPill.Size = UDim2.new(0, 170, 0, 28)
        MacroPill.Position = UDim2.new(0, 14, 0.5, -14)
        MacroPill.BackgroundColor3 = THEME.BgInput
        MacroPill.Text = ""
        MacroPill.AutoButtonColor = false
        MacroPill.Parent = TopBar
        addCorner(MacroPill, 6)
        addStroke(MacroPill, THEME.Border, 1)

        local MacroPillIcon = Instance.new("TextLabel")
        MacroPillIcon.Size = UDim2.new(0, 22, 1, 0)
        MacroPillIcon.Position = UDim2.new(0, 6, 0, 0)
        MacroPillIcon.BackgroundTransparency = 1
        MacroPillIcon.Text = "◆"
        MacroPillIcon.Font = Enum.Font.GothamBold
        MacroPillIcon.TextSize = 11
        MacroPillIcon.TextColor3 = THEME.Accent
        MacroPillIcon.Parent = MacroPill

        local MacroPillText = Instance.new("TextLabel")
        MacroPillText.Size = UDim2.new(1, -34, 1, 0)
        MacroPillText.Position = UDim2.new(0, 26, 0, 0)
        MacroPillText.BackgroundTransparency = 1
        MacroPillText.Text = "Unnamed"
        MacroPillText.Font = Enum.Font.GothamMedium
        MacroPillText.TextSize = 12
        MacroPillText.TextColor3 = THEME.TextPrimary
        MacroPillText.TextXAlignment = Enum.TextXAlignment.Left
        MacroPillText.TextTruncate = Enum.TextTruncate.AtEnd
        MacroPillText.Parent = MacroPill

        local StatusPill = Instance.new("Frame")
        StatusPill.Size = UDim2.new(0, 155, 0, 28)
        StatusPill.Position = UDim2.new(0, 192, 0.5, -14)
        StatusPill.BackgroundColor3 = THEME.BgInput
        StatusPill.Parent = TopBar
        addCorner(StatusPill, 6)
        addStroke(StatusPill, THEME.Border, 1)

        local StatusDot = Instance.new("Frame")
        StatusDot.Size = UDim2.new(0, 7, 0, 7)
        StatusDot.Position = UDim2.new(0, 10, 0.5, -3)
        StatusDot.BackgroundColor3 = THEME.TextMuted
        StatusDot.Parent = StatusPill
        addCorner(StatusDot, 4)

        local StatusLabel = Instance.new("TextLabel")
        StatusLabel.Size = UDim2.new(1, -26, 1, 0)
        StatusLabel.Position = UDim2.new(0, 22, 0, 0)
        StatusLabel.BackgroundTransparency = 1
        StatusLabel.Text = "Idle"
        StatusLabel.Font = Enum.Font.GothamMedium
        StatusLabel.TextSize = 11
        StatusLabel.TextColor3 = THEME.TextMuted
        StatusLabel.TextXAlignment = Enum.TextXAlignment.Left
        StatusLabel.TextTruncate = Enum.TextTruncate.AtEnd
        StatusLabel.Parent = StatusPill

        local function makeTopBtn(text, xOffset, width, cb)
            local b = Instance.new("TextButton")
            b.Size = UDim2.new(0, width, 0, 26)
            b.Position = UDim2.new(1, xOffset, 0.5, -13)
            b.BackgroundColor3 = THEME.BgInput
            b.Text = text
            b.Font = Enum.Font.GothamMedium
            b.TextSize = 11
            b.TextColor3 = THEME.TextMuted
            b.AutoButtonColor = false
            b.Parent = TopBar
            addCorner(b, 6)
            addStroke(b, THEME.Border, 1)

            b.MouseEnter:Connect(function()
                tween(b, 0.14, { BackgroundColor3 = THEME.BgNavActive, TextColor3 = THEME.TextPrimary })
            end)
            b.MouseLeave:Connect(function()
                tween(b, 0.14, { BackgroundColor3 = THEME.BgInput, TextColor3 = THEME.TextMuted })
            end)
            b.MouseButton1Click:Connect(cb)
            return b
        end

        local ContentHost = Instance.new("Frame")
        ContentHost.Size = UDim2.new(1, -24, 1, -60)
        ContentHost.Position = UDim2.new(0, 12, 0, 54)
        ContentHost.BackgroundTransparency = 1
        ContentHost.ClipsDescendants = true
        ContentHost.Parent = MainArea

        -- ================= СИСТЕМА ВКЛАДОК =================
        local tabs = {}
        local navButtons = {}
        local activeTab = nil
        local navOrder = 0

        local function addNavSection(title)
            navOrder += 1
            local lbl = Instance.new("TextLabel")
            lbl.LayoutOrder = navOrder
            lbl.Size = UDim2.new(1, -12, 0, 22)
            lbl.BackgroundTransparency = 1
            lbl.Text = "  " .. string.upper(title)
            lbl.Font = Enum.Font.GothamBold
            lbl.TextSize = 10
            lbl.TextColor3 = THEME.TextSection
            lbl.TextXAlignment = Enum.TextXAlignment.Left
            lbl.Parent = NavContainer
        end

        local function switchTab(tabName)
            if activeTab == tabName then return end
            activeTab = tabName

            for name, btnData in pairs(navButtons) do
                local isSel = (name == tabName)
                tween(btnData.btn, 0.18, {
                    BackgroundColor3 = isSel and THEME.BgNavActive or THEME.BgSidebar,
                    BackgroundTransparency = isSel and 0 or 1
                })
                tween(btnData.label, 0.18, {
                    TextColor3 = isSel and THEME.TextPrimary or THEME.TextMuted
                })
                tween(btnData.dot, 0.18, {
                    BackgroundColor3 = isSel and THEME.Accent or THEME.TextSection
                })
                tween(btnData.bar, 0.18, {
                    BackgroundTransparency = isSel and 0 or 1,
                    Size = isSel and UDim2.new(0, 3, 0, 18) or UDim2.new(0, 3, 0, 6)
                })
            end

            for name, page in pairs(tabs) do
                if name == tabName then
                    page.Visible = true
                    page.Position = UDim2.new(0, 10, 0, 0)
                    tween(page, 0.2, { Position = UDim2.new(0, 0, 0, 0) }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
                else
                    page.Visible = false
                end
            end
        end

        local function createTab(tabName, glyph)
            navOrder += 1
            local btn = Instance.new("TextButton")
            btn.LayoutOrder = navOrder
            btn.Size = UDim2.new(1, 0, 0, 32)
            btn.BackgroundColor3 = THEME.BgSidebar
            btn.BackgroundTransparency = 1
            btn.Text = ""
            btn.AutoButtonColor = false
            btn.Parent = NavContainer
            addCorner(btn, 6)

            local bar = Instance.new("Frame")
            bar.Size = UDim2.new(0, 3, 0, 6)
            bar.Position = UDim2.new(0, 0, 0.5, 0)
            bar.AnchorPoint = Vector2.new(0, 0.5)
            bar.BackgroundColor3 = THEME.Accent
            bar.BackgroundTransparency = 1
            bar.BorderSizePixel = 0
            bar.Parent = btn
            addCorner(bar, 2)

            local dot = Instance.new("TextLabel")
            dot.Size = UDim2.new(0, 18, 1, 0)
            dot.Position = UDim2.new(0, 10, 0, 0)
            dot.BackgroundTransparency = 1
            dot.Text = glyph or "•"
            dot.Font = Enum.Font.GothamBold
            dot.TextSize = 13
            dot.TextColor3 = THEME.TextSection
            dot.Parent = btn

            local label = Instance.new("TextLabel")
            label.Size = UDim2.new(1, -36, 1, 0)
            label.Position = UDim2.new(0, 32, 0, 0)
            label.BackgroundTransparency = 1
            label.Text = tabName
            label.Font = Enum.Font.GothamMedium
            label.TextSize = 12
            label.TextColor3 = THEME.TextMuted
            label.TextXAlignment = Enum.TextXAlignment.Left
            label.Parent = btn

            local page = Instance.new("Frame")
            page.Size = UDim2.new(1, 0, 1, 0)
            page.BackgroundTransparency = 1
            page.Visible = false
            page.Parent = ContentHost

            navButtons[tabName] = { btn = btn, label = label, dot = dot, bar = bar }
            tabs[tabName] = page

            btn.MouseEnter:Connect(function()
                if activeTab ~= tabName then
                    tween(btn, 0.14, { BackgroundColor3 = THEME.BgInput, BackgroundTransparency = 0.35 })
                    tween(label, 0.14, { TextColor3 = THEME.TextPrimary })
                end
            end)
            btn.MouseLeave:Connect(function()
                if activeTab ~= tabName then
                    tween(btn, 0.14, { BackgroundTransparency = 1 })
                    tween(label, 0.14, { TextColor3 = THEME.TextMuted })
                end
            end)
            btn.MouseButton1Click:Connect(function()
                switchTab(tabName)
            end)

            return page
        end

        -- ================= ПОМОЩНИКИ КАРТОЧЕК И КОНТРОЛОВ =================
        local function createCard(parent, title, size, pos)
            local wrap = Instance.new("Frame")
            wrap.Size = size
            wrap.Position = pos
            wrap.BackgroundTransparency = 1
            wrap.Parent = parent

            local header = Instance.new("TextLabel")
            header.Size = UDim2.new(1, 0, 0, 18)
            header.BackgroundTransparency = 1
            header.Text = string.upper(title)
            header.Font = Enum.Font.GothamBold
            header.TextSize = 10
            header.TextColor3 = THEME.TextSection
            header.TextXAlignment = Enum.TextXAlignment.Left
            header.Parent = wrap

            local card = Instance.new("Frame")
            card.Size = UDim2.new(1, 0, 1, -22)
            card.Position = UDim2.new(0, 0, 0, 22)
            card.BackgroundColor3 = THEME.BgCard
            card.Parent = wrap
            addCorner(card, 8)
            addStroke(card, THEME.Border, 1)

            local inner = Instance.new("Frame")
            inner.Size = UDim2.new(1, -20, 1, -18)
            inner.Position = UDim2.new(0, 10, 0, 9)
            inner.BackgroundTransparency = 1
            inner.Parent = card

            return card, inner
        end

        local function createButton(parent, text, pos, size, baseColor, cb)
            local btn = Instance.new("TextButton")
            btn.Size = size
            btn.Position = pos
            btn.BackgroundColor3 = baseColor or THEME.BgInput
            btn.Text = text
            btn.Font = Enum.Font.GothamMedium
            btn.TextSize = 12
            btn.TextColor3 = THEME.TextPrimary
            btn.AutoButtonColor = false
            btn.Parent = parent
            addCorner(btn, 6)
            local stroke = addStroke(btn, THEME.Border, 1)

            local currentBase = baseColor or THEME.BgInput
            local hoverColor = currentBase:Lerp(Color3.new(1, 1, 1), 0.08)

            btn.MouseEnter:Connect(function()
                tween(btn, 0.14, { BackgroundColor3 = hoverColor })
            end)
            btn.MouseLeave:Connect(function()
                tween(btn, 0.14, { BackgroundColor3 = currentBase })
            end)
            btn.MouseButton1Down:Connect(function()
                tween(btn, 0.08, { BackgroundColor3 = currentBase:Lerp(Color3.new(0, 0, 0), 0.12) })
            end)
            btn.MouseButton1Up:Connect(function()
                tween(btn, 0.12, { BackgroundColor3 = hoverColor })
            end)
            btn.MouseButton1Click:Connect(cb)

            local function setBaseColor(newCol)
                currentBase = newCol
                hoverColor = newCol:Lerp(Color3.new(1, 1, 1), 0.08)
                tween(btn, 0.18, { BackgroundColor3 = newCol })
            end

            return btn, setBaseColor, stroke
        end

        local settingSyncCallbacks = {}
        local function syncAllToggles(key)
            local list = settingSyncCallbacks[key]
            if list then
                for _, fn in ipairs(list) do
                    fn()
                end
            end
        end

        local function createToggleRow(parent, labelText, settingKey, layoutOrder)
            local row = Instance.new("TextButton")
            row.LayoutOrder = layoutOrder or 1
            row.Size = UDim2.new(1, 0, 0, 34)
            row.BackgroundTransparency = 1
            row.Text = ""
            row.AutoButtonColor = false
            row.Parent = parent

            local div = Instance.new("Frame")
            div.Size = UDim2.new(1, 0, 0, 1)
            div.Position = UDim2.new(0, 0, 1, -1)
            div.BackgroundColor3 = THEME.Divider
            div.BorderSizePixel = 0
            div.Parent = row

            local lbl = Instance.new("TextLabel")
            lbl.Size = UDim2.new(1, -48, 1, 0)
            lbl.BackgroundTransparency = 1
            lbl.Text = labelText
            lbl.Font = Enum.Font.Gotham
            lbl.TextSize = 12
            lbl.TextColor3 = THEME.TextPrimary
            lbl.TextXAlignment = Enum.TextXAlignment.Left
            lbl.Parent = row

            local track = Instance.new("Frame")
            track.Size = UDim2.new(0, 36, 0, 18)
            track.Position = UDim2.new(1, -36, 0.5, -9)
            track.BackgroundColor3 = THEME.BgNavActive
            track.Parent = row
            addCorner(track, 9)

            local knob = Instance.new("Frame")
            knob.Size = UDim2.new(0, 14, 0, 14)
            knob.Position = UDim2.new(0, 2, 0.5, -7)
            knob.BackgroundColor3 = THEME.TextPrimary
            knob.Parent = track
            addCorner(knob, 7)

            local function syncVisual()
                local on = State.Settings[settingKey] == true
                tween(track, 0.18, { BackgroundColor3 = on and THEME.Accent or THEME.BgNavActive })
                tween(knob, 0.18, { Position = on and UDim2.new(1, -16, 0.5, -7) or UDim2.new(0, 2, 0.5, -7) })
                tween(lbl, 0.18, { TextColor3 = on and THEME.TextPrimary or THEME.TextMuted })
            end

            settingSyncCallbacks[settingKey] = settingSyncCallbacks[settingKey] or {}
            table.insert(settingSyncCallbacks[settingKey], syncVisual)
            syncVisual()

            row.MouseButton1Click:Connect(function()
                State.Settings[settingKey] = not State.Settings[settingKey]
                syncAllToggles(settingKey)
            end)

            return row
        end

        local function createSliderRow(parent, labelText, minVal, maxVal, step, initialVal, suffix, layoutOrder, onChange)
            local row = Instance.new("Frame")
            row.LayoutOrder = layoutOrder or 1
            row.Size = UDim2.new(1, 0, 0, 44)
            row.BackgroundTransparency = 1
            row.Parent = parent

            local lbl = Instance.new("TextLabel")
            lbl.Size = UDim2.new(1, -56, 0, 18)
            lbl.Position = UDim2.new(0, 0, 0, 2)
            lbl.BackgroundTransparency = 1
            lbl.Text = labelText
            lbl.Font = Enum.Font.Gotham
            lbl.TextSize = 12
            lbl.TextColor3 = THEME.TextPrimary
            lbl.TextXAlignment = Enum.TextXAlignment.Left
            lbl.Parent = row

            local valBadge = Instance.new("TextLabel")
            valBadge.Size = UDim2.new(0, 50, 0, 18)
            valBadge.Position = UDim2.new(1, -50, 0, 2)
            valBadge.BackgroundColor3 = THEME.BgInput
            valBadge.Font = Enum.Font.Code
            valBadge.TextSize = 11
            valBadge.TextColor3 = THEME.TextPrimary
            valBadge.Parent = row
            addCorner(valBadge, 4)
            addStroke(valBadge, THEME.Border, 1)

            local barHit = Instance.new("TextButton")
            barHit.Size = UDim2.new(1, 0, 0, 16)
            barHit.Position = UDim2.new(0, 0, 0, 24)
            barHit.BackgroundTransparency = 1
            barHit.Text = ""
            barHit.Parent = row

            local barBg = Instance.new("Frame")
            barBg.Size = UDim2.new(1, 0, 0, 4)
            barBg.Position = UDim2.new(0, 0, 0.5, -2)
            barBg.BackgroundColor3 = THEME.BgInput
            barBg.Parent = barHit
            addCorner(barBg, 2)

            local barFill = Instance.new("Frame")
            barFill.Size = UDim2.new(0, 0, 1, 0)
            barFill.BackgroundColor3 = THEME.Accent
            barFill.Parent = barBg
            addCorner(barFill, 2)

            local dot = Instance.new("Frame")
            dot.Size = UDim2.new(0, 10, 0, 10)
            dot.AnchorPoint = Vector2.new(0.5, 0.5)
            dot.Position = UDim2.new(0, 0, 0.5, 0)
            dot.BackgroundColor3 = THEME.TextPrimary
            dot.Parent = barBg
            addCorner(dot, 5)

            local function formatVal(v)
                if step >= 1 then
                    return string.format("%d%s", math.floor(v + 0.5), suffix or "")
                elseif step >= 0.1 then
                    return string.format("%.1f%s", v, suffix or "")
                else
                    return string.format("%.2f%s", v, suffix or "")
                end
            end

            local function applyValue(v, instant)
                local clamped = math.clamp(v, minVal, maxVal)
                local snapped = minVal + math.floor(((clamped - minVal) / step) + 0.5) * step
                snapped = math.clamp(snapped, minVal, maxVal)
                local alpha = (snapped - minVal) / math.max(0.0001, maxVal - minVal)

                valBadge.Text = formatVal(snapped)
                if instant then
                    barFill.Size = UDim2.new(alpha, 0, 1, 0)
                    dot.Position = UDim2.new(alpha, 0, 0.5, 0)
                else
                    tween(barFill, 0.08, { Size = UDim2.new(alpha, 0, 1, 0) })
                    tween(dot, 0.08, { Position = UDim2.new(alpha, 0, 0.5, 0) })
                end
                if onChange then onChange(snapped) end
            end

            applyValue(initialVal, true)

            local draggingSlider = false
            local function updateFromX(mouseX)
                local absPos = barBg.AbsolutePosition.X
                local absSize = math.max(1, barBg.AbsoluteSize.X)
                local alpha = math.clamp((mouseX - absPos) / absSize, 0, 1)
                applyValue(minVal + alpha * (maxVal - minVal), false)
            end

            barHit.InputBegan:Connect(function(input)
                if input.UserInputType == Enum.UserInputType.MouseButton1 then
                    draggingSlider = true
                    updateFromX(input.Position.X)
                end
            end)
            C.trackConn(UserInputService.InputChanged:Connect(function(input)
                if draggingSlider and input.UserInputType == Enum.UserInputType.MouseMovement then
                    updateFromX(input.Position.X)
                end
            end))
            C.trackConn(UserInputService.InputEnded:Connect(function(input)
                if input.UserInputType == Enum.UserInputType.MouseButton1 then
                    draggingSlider = false
                end
            end))

            return row
        end

        -- ================= СТРУКТУРА НАВИГАЦИИ =================
        addNavSection("Macro")
        local pageMacro = createTab("Macro", "◉")
        local pagePlace = createTab("Placement", "⌖")
        addNavSection("System")
        local pageSettings = createTab("Settings", "⚙")
        local pageConsole = createTab("Console", "▤")

        MacroPill.MouseButton1Click:Connect(function()
            switchTab("Macro")
        end)

        makeTopBtn("Console", -96, 56, function()
            switchTab("Console")
        end)

        local minimized = false
        makeTopBtn("-", -34, 24, function()
            minimized = not minimized
            tween(Root, 0.22, { Size = minimized and UDim2.new(0, 660, 0, 48) or UDim2.new(0, 660, 0, 430) })
        end)

        -- ================= ВКЛАДКА 1: MACRO =================
        local _, ctrlInner = createCard(pageMacro, "Control", UDim2.new(0.49, -5, 1, 0), UDim2.new(0, 0, 0, 0))
        local _, filesInner = createCard(pageMacro, "Files", UDim2.new(0.51, -5, 1, 0), UDim2.new(0.49, 5, 0, 0))

        local recBtn, setRecColor = createButton(ctrlInner, "Start Recording", UDim2.new(0, 0, 0, 2), UDim2.new(1, 0, 0, 34), THEME.SuccessBtn, function()
            if State.Recording then Engine.StopRecording() else Engine.StartRecording() end
        end)

        local playBtn, setPlayColor = createButton(ctrlInner, "Play Selected Macro", UDim2.new(0, 0, 0, 44), UDim2.new(1, 0, 0, 34), THEME.AccentDim, function()
            if State.Playing then Engine.StopPlayback() else Engine.StartPlayback() end
        end)

        local ctrlToggles = Instance.new("Frame")
        ctrlToggles.Size = UDim2.new(1, 0, 1, -90)
        ctrlToggles.Position = UDim2.new(0, 0, 0, 88)
        ctrlToggles.BackgroundTransparency = 1
        ctrlToggles.Parent = ctrlInner

        local ctrlLayout = Instance.new("UIListLayout")
        ctrlLayout.SortOrder = Enum.SortOrder.LayoutOrder
        ctrlLayout.Padding = UDim.new(0, 2)
        ctrlLayout.Parent = ctrlToggles

        createToggleRow(ctrlToggles, "Native HUD Abilities", "NativeHudAbilities", 1)
        createToggleRow(ctrlToggles, "Auto 1.5x Speed", "AutoSpeed", 2)
        createToggleRow(ctrlToggles, "Auto Return Lobby", "AutoReturnLobby", 3)

        local nameInput = Instance.new("TextBox")
        nameInput.Size = UDim2.new(1, -76, 0, 30)
        nameInput.Position = UDim2.new(0, 0, 0, 2)
        nameInput.BackgroundColor3 = THEME.BgInput
        nameInput.PlaceholderText = "Имя макроса..."
        nameInput.Text = ""
        nameInput.Font = Enum.Font.Gotham
        nameInput.TextSize = 12
        nameInput.TextColor3 = THEME.TextPrimary
        nameInput.PlaceholderColor3 = THEME.TextSection
        nameInput.ClearTextOnFocus = false
        nameInput.Parent = filesInner
        addCorner(nameInput, 6)
        addStroke(nameInput, THEME.Border, 1)

        createButton(filesInner, "Create", UDim2.new(1, -70, 0, 2), UDim2.new(0, 70, 0, 30), THEME.Accent, function()
            local ok = Engine.CreateMacro(nameInput.Text)
            if ok then nameInput.Text = "" end
        end)

        local fileListScroll = Instance.new("ScrollingFrame")
        fileListScroll.Size = UDim2.new(1, 0, 1, -78)
        fileListScroll.Position = UDim2.new(0, 0, 0, 38)
        fileListScroll.BackgroundColor3 = THEME.BgMain
        fileListScroll.BorderSizePixel = 0
        fileListScroll.ScrollBarThickness = 4
        fileListScroll.ScrollBarImageColor3 = THEME.BgNavActive
        fileListScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
        fileListScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
        fileListScroll.Parent = filesInner
        addCorner(fileListScroll, 6)
        addStroke(fileListScroll, THEME.Border, 1)

        local fileListLayout = Instance.new("UIListLayout")
        fileListLayout.Padding = UDim.new(0, 4)
        fileListLayout.Parent = fileListScroll

        local fileListPad = Instance.new("UIPadding")
        fileListPad.PaddingTop = UDim.new(0, 5)
        fileListPad.PaddingBottom = UDim.new(0, 5)
        fileListPad.PaddingLeft = UDim.new(0, 5)
        fileListPad.PaddingRight = UDim.new(0, 5)
        fileListPad.Parent = fileListScroll

        createButton(filesInner, "Refresh", UDim2.new(0, 0, 1, -30), UDim2.new(0.5, -4, 0, 30), THEME.BgInput, function()
            Engine.RefreshMacroList()
            Engine.Callbacks.OnLog("Список макросов обновлён.", THEME.TextMuted)
        end)

        createButton(filesInner, "Delete", UDim2.new(0.5, 4, 1, -30), UDim2.new(0.5, -4, 0, 30), THEME.DangerBtn, function()
            Engine.DeleteSelectedMacro()
        end)

        -- ================= ВКЛАДКА 2: PLACEMENT =================
        local _, spiralInner = createCard(pagePlace, "Spiral & Collision", UDim2.new(0.5, -5, 1, 0), UDim2.new(0, 0, 0, 0))
        local _, timingInner = createCard(pagePlace, "Timing & Jitter", UDim2.new(0.5, -5, 1, 0), UDim2.new(0.5, 5, 0, 0))

        local spiralLayout = Instance.new("UIListLayout")
        spiralLayout.SortOrder = Enum.SortOrder.LayoutOrder
        spiralLayout.Padding = UDim.new(0, 6)
        spiralLayout.Parent = spiralInner

        createToggleRow(spiralInner, "Smart 360° Randomizer", "HumanCoordJitter", 1)
        createSliderRow(spiralInner, "Spiral Max Radius", 0.2, 2.5, 0.05, CONFIG.SpiralMaxRadius, "", 2, function(v)
            CONFIG.SpiralMaxRadius = v
        end)
        createSliderRow(spiralInner, "Place Max Wait", 3.0, 20.0, 0.5, CONFIG.PlaceMaxWaitSec, "s", 3, function(v)
            CONFIG.PlaceMaxWaitSec = v
        end)
        createSliderRow(spiralInner, "Retry Interval", 0.08, 0.50, 0.02, CONFIG.PlaceRetryInterval, "s", 4, function(v)
            CONFIG.PlaceRetryInterval = v
        end)

        local timingLayout = Instance.new("UIListLayout")
        timingLayout.SortOrder = Enum.SortOrder.LayoutOrder
        timingLayout.Padding = UDim.new(0, 6)
        timingLayout.Parent = timingInner

        createToggleRow(timingInner, "Human Timing Jitter", "HumanTimingJitter", 1)
        createSliderRow(timingInner, "Ability UI Wait", 0.5, 3.0, 0.05, CONFIG.AbilityUiWaitSec, "s", 2, function(v)
            CONFIG.AbilityUiWaitSec = v
        end)
        createSliderRow(timingInner, "Switch Tower Gap", 0.2, 1.5, 0.05, CONFIG.SwitchTowerGapMin, "s", 3, function(v)
            CONFIG.SwitchTowerGapMin = v
            CONFIG.SwitchTowerGapMax = v + 0.45
        end)
        createSliderRow(timingInner, "Upgrade Max Wait", 3.0, 20.0, 0.5, CONFIG.UpgradeMaxWaitSec, "s", 4, function(v)
            CONFIG.UpgradeMaxWaitSec = v
        end)

        -- ================= ВКЛАДКА 3: SETTINGS =================
        local _, autoInner = createCard(pageSettings, "Automation", UDim2.new(0.5, -5, 1, 0), UDim2.new(0, 0, 0, 0))
        local _, sysInner = createCard(pageSettings, "System", UDim2.new(0.5, -5, 1, 0), UDim2.new(0.5, 5, 0, 0))

        local autoLayout = Instance.new("UIListLayout")
        autoLayout.SortOrder = Enum.SortOrder.LayoutOrder
        autoLayout.Padding = UDim.new(0, 2)
        autoLayout.Parent = autoInner

        createToggleRow(autoInner, "Native HUD Abilities (UI)", "NativeHudAbilities", 1)
        createToggleRow(autoInner, "Auto 1.5x Speed (on Replay)", "AutoSpeed", 2)
        createToggleRow(autoInner, "Auto Return Lobby (on Replay)", "AutoReturnLobby", 3)

        local function createInfoRow(parent, title, value, yPos)
            local row = Instance.new("Frame")
            row.Size = UDim2.new(1, 0, 0, 34)
            row.Position = UDim2.new(0, 0, 0, yPos)
            row.BackgroundTransparency = 1
            row.Parent = parent

            local div = Instance.new("Frame")
            div.Size = UDim2.new(1, 0, 0, 1)
            div.Position = UDim2.new(0, 0, 1, -1)
            div.BackgroundColor3 = THEME.Divider
            div.BorderSizePixel = 0
            div.Parent = row

            local t = Instance.new("TextLabel")
            t.Size = UDim2.new(0.45, 0, 1, 0)
            t.BackgroundTransparency = 1
            t.Text = title
            t.Font = Enum.Font.Gotham
            t.TextSize = 12
            t.TextColor3 = THEME.TextMuted
            t.TextXAlignment = Enum.TextXAlignment.Left
            t.Parent = row

            local v = Instance.new("TextLabel")
            v.Size = UDim2.new(0.55, 0, 1, 0)
            v.Position = UDim2.new(0.45, 0, 0, 0)
            v.BackgroundTransparency = 1
            v.Text = value
            v.Font = Enum.Font.Code
            v.TextSize = 11
            v.TextColor3 = THEME.TextPrimary
            v.TextXAlignment = Enum.TextXAlignment.Right
            v.Parent = row
        end

        createInfoRow(sysInner, "Toggle Key", "RightShift", 0)
        createInfoRow(sysInner, "Macro Folder", "workspace/" .. CONFIG.Folder, 36)
        createInfoRow(sysInner, "GitHub Repo", "Zer0mistakes/fox-tdx-macro", 72)

        createButton(sysInner, "Copy Loadstring", UDim2.new(0, 0, 1, -34), UDim2.new(1, 0, 0, 32), THEME.AccentDim, function()
            local copyFn = setclipboard or toclipboard
            if copyFn then
                copyFn(C.LoaderSnippet)
                Engine.Callbacks.OnLog("Loadstring скопирован в буфер обмена.", THEME.Accent)
            else
                Engine.Callbacks.OnLog("Экзекьютор не поддерживает setclipboard.", THEME.Warning)
            end
        end)

        -- ================= ВКЛАДКА 4: CONSOLE =================
        local _, logInner = createCard(pageConsole, "Macro Log", UDim2.new(1, 0, 1, 0), UDim2.new(0, 0, 0, 0))

        local logHistory = {}
        local logCounter = 0

        local logScroll = Instance.new("ScrollingFrame")
        logScroll.Size = UDim2.new(1, 0, 1, -40)
        logScroll.Position = UDim2.new(0, 0, 0, 38)
        logScroll.BackgroundColor3 = THEME.BgMain
        logScroll.BorderSizePixel = 0
        logScroll.ScrollBarThickness = 5
        logScroll.ScrollBarImageColor3 = THEME.BgNavActive
        logScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
        logScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
        logScroll.Parent = logInner
        addCorner(logScroll, 6)
        addStroke(logScroll, THEME.Border, 1)

        local logLayout = Instance.new("UIListLayout")
        logLayout.SortOrder = Enum.SortOrder.LayoutOrder
        logLayout.Padding = UDim.new(0, 2)
        logLayout.Parent = logScroll

        local logPad = Instance.new("UIPadding")
        logPad.PaddingTop = UDim.new(0, 6)
        logPad.PaddingBottom = UDim.new(0, 6)
        logPad.PaddingLeft = UDim.new(0, 8)
        logPad.PaddingRight = UDim.new(0, 8)
        logPad.Parent = logScroll

        createButton(logInner, "Copy Log", UDim2.new(0, 0, 0, 0), UDim2.new(0, 90, 0, 28), THEME.BgInput, function()
            local copyFn = setclipboard or toclipboard
            if copyFn then
                copyFn(table.concat(logHistory, "\n"))
                Engine.Callbacks.OnLog("Лог скопирован в буфер обмена.", THEME.Accent)
            else
                Engine.Callbacks.OnLog("Экзекьютор не поддерживает setclipboard.", THEME.Warning)
            end
        end)

        createButton(logInner, "Clear", UDim2.new(0, 98, 0, 0), UDim2.new(0, 74, 0, 28), THEME.BgInput, function()
            logHistory = {}
            for _, child in ipairs(logScroll:GetChildren()) do
                if child:IsA("TextLabel") then child:Destroy() end
            end
        end)

        -- ================= КОЛЛБЭКИ ENGINE -> UI =================
        Engine.Callbacks.OnLog = function(text, color)
            logCounter += 1
            local stamp = os.date("%H:%M:%S")
            local lineText = string.format("[%s] %s", stamp, tostring(text))
            table.insert(logHistory, lineText)

            pcall(function()
                local lbl = Instance.new("TextLabel")
                lbl.LayoutOrder = logCounter
                lbl.Size = UDim2.new(1, -4, 0, 0)
                lbl.AutomaticSize = Enum.AutomaticSize.Y
                lbl.BackgroundTransparency = 1
                lbl.Font = Enum.Font.Code
                lbl.TextSize = 11
                lbl.TextColor3 = color or THEME.LogDefault
                lbl.TextXAlignment = Enum.TextXAlignment.Left
                lbl.TextWrapped = true
                lbl.Text = lineText
                lbl.Parent = logScroll

                if #logHistory > CONFIG.MaxLogLines then
                    table.remove(logHistory, 1)
                    for _, child in ipairs(logScroll:GetChildren()) do
                        if child:IsA("TextLabel") then
                            child:Destroy()
                            break
                        end
                    end
                end

                logScroll.CanvasPosition = Vector2.new(0, logScroll.AbsoluteCanvasSize.Y + 200)
            end)
        end

        -- ================= ЛЕВЫЙ ДОК-ЗНАЧОК ЛИСИЦЫ =================
        local FoxDock = Instance.new("TextButton")
        FoxDock.Name = "FoxDockIcon"
        FoxDock.Size = UDim2.fromOffset(44, 44)
        FoxDock.Position = UDim2.new(0, 36, 0.5, 0)
        FoxDock.AnchorPoint = Vector2.new(0.5, 0.5)
        FoxDock.BackgroundColor3 = THEME.BgMain
        FoxDock.Text = ""
        FoxDock.AutoButtonColor = false
        FoxDock.ZIndex = 20
        FoxDock.Parent = Gui
        addCorner(FoxDock, 12)
        local dockStroke = addStroke(FoxDock, THEME.Accent, 1.5)

        local dockScale = Instance.new("UIScale")
        dockScale.Scale = 1
        dockScale.Parent = FoxDock

        buildVectorFox(FoxDock, 32, 1.5)

        FoxDock.MouseEnter:Connect(function()
            tween(dockScale, 0.16, { Scale = 1.08 })
            tween(FoxDock, 0.16, { BackgroundColor3 = THEME.BgNavActive })
        end)
        FoxDock.MouseLeave:Connect(function()
            tween(dockScale, 0.16, { Scale = 1 })
            tween(FoxDock, 0.16, { BackgroundColor3 = THEME.BgMain })
        end)

        Engine.Callbacks.OnStatus = function(statusText)
            StatusLabel.Text = statusText or "Idle"
            local dotCol = THEME.TextMuted
            local ringCol = THEME.Accent
            if State.Recording then
                dotCol = THEME.Danger
                ringCol = THEME.Danger
            elseif State.Playing then
                dotCol = THEME.Success
                ringCol = THEME.Success
            end
            tween(StatusDot, 0.16, { BackgroundColor3 = dotCol })
            tween(dockStroke, 0.18, { Color = ringCol })
        end

        Engine.Callbacks.OnStateChange = function()
            if State.Recording then
                recBtn.Text = "Stop & Save Recording"
                setRecColor(THEME.Danger)
            else
                recBtn.Text = "Start Recording"
                setRecColor(THEME.SuccessBtn)
            end

            if State.Playing then
                playBtn.Text = "Stop Replay"
                setPlayColor(THEME.Danger)
            else
                playBtn.Text = "Play Selected Macro"
                setPlayColor(THEME.AccentDim)
            end
        end

        Engine.Callbacks.OnMacroListChanged = function()
            MacroPillText.Text = State.SelectedMacro or "Unnamed"
            for _, ch in ipairs(fileListScroll:GetChildren()) do
                if ch:IsA("TextButton") then ch:Destroy() end
            end

            local macros = C.getMacroList()
            for _, mName in ipairs(macros) do
                local isSel = (mName == State.SelectedMacro)
                local item = Instance.new("TextButton")
                item.Size = UDim2.new(1, -2, 0, 28)
                item.BackgroundColor3 = isSel and THEME.BgNavActive or THEME.BgCard
                item.Text = ""
                item.AutoButtonColor = false
                item.Parent = fileListScroll
                addCorner(item, 5)

                local bar = Instance.new("Frame")
                bar.Size = UDim2.new(0, 3, 0, isSel and 16 or 0)
                bar.Position = UDim2.new(0, 0, 0.5, 0)
                bar.AnchorPoint = Vector2.new(0, 0.5)
                bar.BackgroundColor3 = THEME.Accent
                bar.BorderSizePixel = 0
                bar.Visible = isSel
                bar.Parent = item
                addCorner(bar, 2)

                local lbl = Instance.new("TextLabel")
                lbl.Size = UDim2.new(1, -16, 1, 0)
                lbl.Position = UDim2.new(0, 10, 0, 0)
                lbl.BackgroundTransparency = 1
                lbl.Text = mName
                lbl.Font = isSel and Enum.Font.GothamBold or Enum.Font.Gotham
                lbl.TextSize = 12
                lbl.TextColor3 = isSel and THEME.TextPrimary or THEME.TextMuted
                lbl.TextXAlignment = Enum.TextXAlignment.Left
                lbl.TextTruncate = Enum.TextTruncate.AtEnd
                lbl.Parent = item

                item.MouseEnter:Connect(function()
                    if not isSel then
                        tween(item, 0.12, { BackgroundColor3 = THEME.BgInput })
                    end
                end)
                item.MouseLeave:Connect(function()
                    if not isSel then
                        tween(item, 0.12, { BackgroundColor3 = THEME.BgCard })
                    end
                end)
                item.MouseButton1Click:Connect(function()
                    Engine.SelectMacro(mName)
                end)
            end
        end

        -- ================= ОТКРЫТИЕ / СКРЫТИЕ ПО RIGHTSHIFT И ЗНАЧКУ =================
        local isOpen = true
        local animatingToggle = false

        local function toggleWindow()
            if animatingToggle then return end
            animatingToggle = true
            if isOpen then
                isOpen = false
                local t = tween(RootScale, 0.16, { Scale = 0.94 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
                t.Completed:Connect(function()
                    Root.Visible = false
                    animatingToggle = false
                end)
            else
                isOpen = true
                RootScale.Scale = 0.94
                Root.Visible = true
                local t = tween(RootScale, 0.22, { Scale = 1 }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
                t.Completed:Connect(function()
                    animatingToggle = false
                end)
            end
        end

        local dockDragging, dockMoved = false, false
        local dockDragStart, dockStartPos
        C.trackConn(FoxDock.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 then
                dockDragging = true
                dockMoved = false
                dockDragStart = input.Position
                dockStartPos = FoxDock.Position
            end
        end))
        C.trackConn(UserInputService.InputChanged:Connect(function(input)
            if dockDragging and input.UserInputType == Enum.UserInputType.MouseMovement then
                local delta = input.Position - dockDragStart
                if delta.Magnitude > 5 then
                    dockMoved = true
                end
                if dockMoved then
                    FoxDock.Position = UDim2.new(
                        dockStartPos.X.Scale, dockStartPos.X.Offset + delta.X,
                        dockStartPos.Y.Scale, dockStartPos.Y.Offset + delta.Y
                    )
                end
            end
        end))
        C.trackConn(UserInputService.InputEnded:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 and dockDragging then
                dockDragging = false
                if not dockMoved then
                    toggleWindow()
                end
            end
        end))

        C.trackConn(UserInputService.InputBegan:Connect(function(input, gp)
            if not gp and input.KeyCode == Enum.KeyCode.RightShift then
                toggleWindow()
            end
        end))

        -- ================= СТАРТ =================
        switchTab("Macro")
        Engine.RefreshMacroList()
        Engine.Callbacks.OnLog("FOX Macro (Ember Orange UI) загружен. Папка: workspace/" .. CONFIG.Folder, THEME.Accent)
    end

    return UI
end
