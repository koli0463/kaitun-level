--[[
    KaitunUI Library — Blue Dragon Glass Edition (Headless Orchestrator UI)
    Standalone Roblox Luau UI Library for Kaitun Level
    Features:
      - Floating draggable glass window (never blocks full screen; sits above Black Screen overlay)
      - Topbar: Logo + "Kaitun Level" | Centered tabs ("Showing", "Manual") | Wrench Hide/Show button
      - Floating Wrench restore button when main window is minimized
      - "Showing" tab:
          * Exclusive CORE STATUS Banner: Primary orchestrator status + live active Banana V2 flags readout
          * Primary Hero Grid: 6 core progression cards (Level, Race / V3, Pull Lever, rip_indra, Mirror Fractal, Valkyrie Helm)
          * Secondary Verification Grid: Real-time Melee Mastery per fighting style, Economy (Beli/Fragments/Bones), and Weapons/Stash check
      - "Manual" tab: Interactive toggles & input actions with green/red circular status dots
]]

local CoreGui = game:GetService("CoreGui")
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local KaitunUI = {}
KaitunUI.__index = KaitunUI

local COLORS = {
    Bg         = Color3.fromRGB(8, 14, 28),
    Topbar     = Color3.fromRGB(6, 11, 22),
    BannerBg   = Color3.fromRGB(10, 24, 48),
    Card       = Color3.fromRGB(12, 22, 42),
    CardHover  = Color3.fromRGB(18, 32, 60),
    Border     = Color3.fromRGB(70, 165, 240),
    BorderDim  = Color3.fromRGB(45, 95, 145),
    TextMain   = Color3.fromRGB(238, 246, 255),
    TextSub    = Color3.fromRGB(150, 175, 208),
    Accent     = Color3.fromRGB(56, 189, 248),
    Green      = Color3.fromRGB(34, 197, 94),
    Red        = Color3.fromRGB(239, 68, 68),
    Yellow     = Color3.fromRGB(250, 204, 21),
}

local DEFAULT_WRENCH_ICON = "rbxassetid://6034509993"

local function makeCorner(parent, radius)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, radius)
    c.Parent = parent
    return c
end

local function makeStroke(parent, color, thickness, transparency)
    local s = Instance.new("UIStroke")
    s.Color = color or COLORS.Border
    s.Thickness = thickness or 1
    s.Transparency = transparency or 0.55
    s.Parent = parent
    return s
end

local function makeDraggable(dragHandle, targetFrame)
    local dragging, dragInput, dragStart, startPos
    dragHandle.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = input.Position
            startPos = targetFrame.Position
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    dragging = false
                end
            end)
        end
    end)
    dragHandle.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
            dragInput = input
        end
    end)
    UserInputService.InputChanged:Connect(function(input)
        if input == dragInput and dragging then
            local delta = input.Position - dragStart
            targetFrame.Position = UDim2.new(
                startPos.X.Scale, startPos.X.Offset + delta.X,
                startPos.Y.Scale, startPos.Y.Offset + delta.Y
            )
        end
    end)
end

function KaitunUI.CreateWindow(opts)
    opts = opts or {}
    local titleText = opts.Title or "Kaitun Level"
    local logoImage = opts.LogoImage or ""
    local wrenchIcon = opts.WrenchIcon or DEFAULT_WRENCH_ICON

    local lp = Players.LocalPlayer
    local parentGui = (gethui and gethui())
        or (pcall(function() return CoreGui.Name end) and CoreGui)
        or lp:WaitForChild("PlayerGui")
    local existing = parentGui:FindFirstChild("KaitunLevelUI")
    if existing then existing:Destroy() end

    local sg = Instance.new("ScreenGui")
    sg.Name = "KaitunLevelUI"
    sg.DisplayOrder = 100
    sg.ResetOnSpawn = false
    sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    sg.Parent = parentGui

    -- Floating Wrench Button (shown when main window is minimized)
    local floatBtn = Instance.new("ImageButton")
    floatBtn.Name = "FloatingWrench"
    floatBtn.Size = UDim2.fromOffset(44, 44)
    floatBtn.Position = UDim2.new(1, -64, 0, 20)
    floatBtn.BackgroundColor3 = COLORS.Bg
    floatBtn.BackgroundTransparency = 0.12
    floatBtn.Image = wrenchIcon
    floatBtn.ImageColor3 = COLORS.Accent
    floatBtn.ScaleType = Enum.ScaleType.Fit
    floatBtn.Visible = false
    floatBtn.Parent = sg
    makeCorner(floatBtn, 12)
    makeStroke(floatBtn, COLORS.Accent, 1.4, 0.35)
    local fPad = Instance.new("UIPadding", floatBtn)
    fPad.PaddingTop = UDim.new(0, 9)
    fPad.PaddingBottom = UDim.new(0, 9)
    fPad.PaddingLeft = UDim.new(0, 9)
    fPad.PaddingRight = UDim.new(0, 9)
    makeDraggable(floatBtn, floatBtn)

    -- Main Floating Window
    local win = Instance.new("Frame")
    win.Name = "MainWindow"
    win.Size = UDim2.fromOffset(740, 480)
    win.Position = UDim2.new(0.5, -370, 0.5, -240)
    win.BackgroundColor3 = COLORS.Bg
    win.BackgroundTransparency = 0.14
    win.BorderSizePixel = 0
    win.ClipsDescendants = true
    win.Parent = sg
    makeCorner(win, 14)
    makeStroke(win, COLORS.Border, 1.4, 0.45)

    if logoImage ~= "" then
        local bgImg = Instance.new("ImageLabel")
        bgImg.Name = "DragonBackdrop"
        bgImg.Size = UDim2.fromScale(1, 1)
        bgImg.BackgroundTransparency = 1
        bgImg.Image = logoImage
        bgImg.ImageTransparency = 0.72
        bgImg.ScaleType = Enum.ScaleType.Crop
        bgImg.ZIndex = 0
        bgImg.Parent = win
    end

    -- Topbar
    local topbar = Instance.new("Frame")
    topbar.Name = "Topbar"
    topbar.Size = UDim2.new(1, 0, 0, 50)
    topbar.BackgroundColor3 = COLORS.Topbar
    topbar.BackgroundTransparency = 0.2
    topbar.BorderSizePixel = 0
    topbar.ZIndex = 2
    topbar.Parent = win
    makeDraggable(topbar, win)

    local topLine = Instance.new("Frame")
    topLine.Size = UDim2.new(1, 0, 0, 1)
    topLine.Position = UDim2.new(0, 0, 1, -1)
    topLine.BackgroundColor3 = COLORS.Border
    topLine.BackgroundTransparency = 0.72
    topLine.BorderSizePixel = 0
    topLine.ZIndex = 3
    topLine.Parent = topbar

    -- Left Brand (Logo + Title)
    local brandFrame = Instance.new("Frame")
    brandFrame.Size = UDim2.new(0, 210, 1, 0)
    brandFrame.Position = UDim2.fromOffset(14, 0)
    brandFrame.BackgroundTransparency = 1
    brandFrame.ZIndex = 3
    brandFrame.Parent = topbar

    local logoDot = Instance.new("ImageLabel")
    logoDot.Size = UDim2.fromOffset(26, 26)
    logoDot.Position = UDim2.new(0, 0, 0.5, -13)
    logoDot.BackgroundColor3 = Color3.fromRGB(16, 45, 85)
    logoDot.Image = logoImage
    logoDot.ScaleType = Enum.ScaleType.Crop
    logoDot.ZIndex = 3
    logoDot.Parent = brandFrame
    makeCorner(logoDot, 7)
    makeStroke(logoDot, COLORS.Accent, 1, 0.35)

    local titleLbl = Instance.new("TextLabel")
    titleLbl.Size = UDim2.new(1, -36, 1, 0)
    titleLbl.Position = UDim2.fromOffset(36, 0)
    titleLbl.BackgroundTransparency = 1
    titleLbl.Font = Enum.Font.GothamBold
    titleLbl.TextSize = 15
    titleLbl.TextColor3 = COLORS.TextMain
    titleLbl.TextXAlignment = Enum.TextXAlignment.Left
    titleLbl.Text = titleText
    titleLbl.ZIndex = 3
    titleLbl.Parent = brandFrame

    -- Centered Tabs Container ("Showing" | "Manual")
    local tabHolder = Instance.new("Frame")
    tabHolder.Size = UDim2.fromOffset(196, 32)
    tabHolder.Position = UDim2.new(0.5, -98, 0.5, -16)
    tabHolder.BackgroundColor3 = COLORS.Card
    tabHolder.BackgroundTransparency = 0.25
    tabHolder.ZIndex = 3
    tabHolder.Parent = topbar
    makeCorner(tabHolder, 9)
    makeStroke(tabHolder, COLORS.BorderDim, 1, 0.5)

    local tabLayout = Instance.new("UIListLayout", tabHolder)
    tabLayout.FillDirection = Enum.FillDirection.Horizontal
    tabLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
    tabLayout.VerticalAlignment = Enum.VerticalAlignment.Center
    tabLayout.Padding = UDim.new(0, 4)

    -- Right Wrench Hide/Show Button
    local hideBtn = Instance.new("ImageButton")
    hideBtn.Name = "WrenchHideBtn"
    hideBtn.Size = UDim2.fromOffset(32, 32)
    hideBtn.Position = UDim2.new(1, -44, 0.5, -16)
    hideBtn.BackgroundColor3 = COLORS.Card
    hideBtn.BackgroundTransparency = 0.2
    hideBtn.Image = wrenchIcon
    hideBtn.ImageColor3 = COLORS.Accent
    hideBtn.ScaleType = Enum.ScaleType.Fit
    hideBtn.ZIndex = 3
    hideBtn.Parent = topbar
    makeCorner(hideBtn, 8)
    makeStroke(hideBtn, COLORS.Border, 1, 0.55)
    local hPad = Instance.new("UIPadding", hideBtn)
    hPad.PaddingTop = UDim.new(0, 6)
    hPad.PaddingBottom = UDim.new(0, 6)
    hPad.PaddingLeft = UDim.new(0, 6)
    hPad.PaddingRight = UDim.new(0, 6)

    hideBtn.MouseButton1Click:Connect(function()
        win.Visible = false
        floatBtn.Visible = true
    end)
    floatBtn.MouseButton1Click:Connect(function()
        win.Visible = true
        floatBtn.Visible = false
    end)

    -- Content Area
    local content = Instance.new("Frame")
    content.Name = "Content"
    content.Size = UDim2.new(1, 0, 1, -50)
    content.Position = UDim2.fromOffset(0, 50)
    content.BackgroundTransparency = 1
    content.ZIndex = 2
    content.Parent = win

    -- Page 1: Showing
    local showingPage = Instance.new("ScrollingFrame")
    showingPage.Name = "ShowingPage"
    showingPage.Size = UDim2.fromScale(1, 1)
    showingPage.BackgroundTransparency = 1
    showingPage.BorderSizePixel = 0
    showingPage.ScrollBarThickness = 4
    showingPage.ScrollBarImageColor3 = COLORS.Accent
    showingPage.AutomaticCanvasSize = Enum.AutomaticSize.Y
    showingPage.CanvasSize = UDim2.new(0, 0, 0, 0)
    showingPage.ZIndex = 2
    showingPage.Parent = content

    local sPad = Instance.new("UIPadding", showingPage)
    sPad.PaddingTop = UDim.new(0, 14)
    sPad.PaddingBottom = UDim.new(0, 16)
    sPad.PaddingLeft = UDim.new(0, 16)
    sPad.PaddingRight = UDim.new(0, 16)

    local sList = Instance.new("UIListLayout", showingPage)
    sList.Padding = UDim.new(0, 12)
    sList.SortOrder = Enum.SortOrder.LayoutOrder

    -- Exclusive CORE STATUS Banner (Decoupled from base Banana UI)
    local statusBanner = Instance.new("Frame")
    statusBanner.Name = "CoreStatusBanner"
    statusBanner.Size = UDim2.new(1, 0, 0, 52)
    statusBanner.AutomaticSize = Enum.AutomaticSize.Y
    statusBanner.BackgroundColor3 = COLORS.BannerBg
    statusBanner.BackgroundTransparency = 0.16
    statusBanner.BorderSizePixel = 0
    statusBanner.LayoutOrder = 1
    statusBanner.Parent = showingPage
    makeCorner(statusBanner, 10)
    local bannerStroke = makeStroke(statusBanner, COLORS.Accent, 1.2, 0.35)

    local bPad = Instance.new("UIPadding", statusBanner)
    bPad.PaddingTop = UDim.new(0, 8)
    bPad.PaddingBottom = UDim.new(0, 8)
    bPad.PaddingLeft = UDim.new(0, 12)
    bPad.PaddingRight = UDim.new(0, 12)

    local bList = Instance.new("UIListLayout", statusBanner)
    bList.Padding = UDim.new(0, 4)
    bList.SortOrder = Enum.SortOrder.LayoutOrder

    local heroHeader = Instance.new("TextLabel")
    heroHeader.Name = "PrimaryCoreStatus"
    heroHeader.Size = UDim2.new(1, 0, 0, 18)
    heroHeader.AutomaticSize = Enum.AutomaticSize.Y
    heroHeader.BackgroundTransparency = 1
    heroHeader.Font = Enum.Font.GothamBold
    heroHeader.TextSize = 12
    heroHeader.TextWrapped = true
    heroHeader.TextColor3 = COLORS.Accent
    heroHeader.TextXAlignment = Enum.TextXAlignment.Left
    heroHeader.Text = "CORE STATUS • Initializing Headless State Machine..."
    heroHeader.LayoutOrder = 1
    heroHeader.Parent = statusBanner

    local flagsHeader = Instance.new("TextLabel")
    flagsHeader.Name = "ActiveFlagsStatus"
    flagsHeader.Size = UDim2.new(1, 0, 0, 15)
    flagsHeader.AutomaticSize = Enum.AutomaticSize.Y
    flagsHeader.BackgroundTransparency = 1
    flagsHeader.Font = Enum.Font.GothamMedium
    flagsHeader.TextSize = 11
    flagsHeader.TextWrapped = true
    flagsHeader.TextColor3 = COLORS.TextSub
    flagsHeader.TextXAlignment = Enum.TextXAlignment.Left
    flagsHeader.Text = "Active Flags: Waiting for Banana Cat Hub V2 Options..."
    flagsHeader.LayoutOrder = 2
    flagsHeader.Parent = statusBanner

    -- Primary Hero Cards Grid
    local heroContainer = Instance.new("Frame")
    heroContainer.Name = "HeroGrid"
    heroContainer.Size = UDim2.new(1, 0, 0, 114)
    heroContainer.AutomaticSize = Enum.AutomaticSize.Y
    heroContainer.BackgroundTransparency = 1
    heroContainer.LayoutOrder = 2
    heroContainer.Parent = showingPage

    local heroGrid = Instance.new("UIGridLayout", heroContainer)
    heroGrid.CellSize = UDim2.new(0.323, 0, 0, 50)
    heroGrid.CellPadding = UDim2.fromOffset(9, 9)
    heroGrid.HorizontalAlignment = Enum.HorizontalAlignment.Center
    heroGrid.SortOrder = Enum.SortOrder.LayoutOrder

    -- Divider
    local divider = Instance.new("Frame")
    divider.Size = UDim2.new(1, 0, 0, 1)
    divider.BackgroundColor3 = COLORS.Border
    divider.BackgroundTransparency = 0.72
    divider.BorderSizePixel = 0
    divider.LayoutOrder = 3
    divider.Parent = showingPage

    -- Secondary Melee Mastery, Economy & Stash Section
    local itemsHeader = Instance.new("TextLabel")
    itemsHeader.Size = UDim2.new(1, 0, 0, 16)
    itemsHeader.BackgroundTransparency = 1
    itemsHeader.Font = Enum.Font.GothamBold
    itemsHeader.TextSize = 11
    itemsHeader.TextColor3 = COLORS.TextSub
    itemsHeader.TextXAlignment = Enum.TextXAlignment.Left
    itemsHeader.Text = "MELEE MASTERY (GODHUMAN), ECONOMY & STASH VERIFICATION"
    itemsHeader.LayoutOrder = 4
    itemsHeader.Parent = showingPage

    local itemsContainer = Instance.new("Frame")
    itemsContainer.Name = "ItemsGrid"
    itemsContainer.Size = UDim2.new(1, 0, 0, 160)
    itemsContainer.AutomaticSize = Enum.AutomaticSize.Y
    itemsContainer.BackgroundTransparency = 1
    itemsContainer.LayoutOrder = 5
    itemsContainer.Parent = showingPage

    local itemsGrid = Instance.new("UIGridLayout", itemsContainer)
    itemsGrid.CellSize = UDim2.new(0.323, 0, 0, 40)
    itemsGrid.CellPadding = UDim2.fromOffset(9, 8)
    itemsGrid.SortOrder = Enum.SortOrder.LayoutOrder

    -- Page 2: Manual
    local manualPage = Instance.new("ScrollingFrame")
    manualPage.Name = "ManualPage"
    manualPage.Size = UDim2.fromScale(1, 1)
    manualPage.BackgroundTransparency = 1
    manualPage.BorderSizePixel = 0
    manualPage.ScrollBarThickness = 4
    manualPage.ScrollBarImageColor3 = COLORS.Accent
    manualPage.AutomaticCanvasSize = Enum.AutomaticSize.Y
    manualPage.CanvasSize = UDim2.new(0, 0, 0, 0)
    manualPage.Visible = false
    manualPage.ZIndex = 2
    manualPage.Parent = content

    local mPad = Instance.new("UIPadding", manualPage)
    mPad.PaddingTop = UDim.new(0, 14)
    mPad.PaddingBottom = UDim.new(0, 16)
    mPad.PaddingLeft = UDim.new(0, 16)
    mPad.PaddingRight = UDim.new(0, 16)

    local mList = Instance.new("UIListLayout", manualPage)
    mList.Padding = UDim.new(0, 8)
    mList.SortOrder = Enum.SortOrder.LayoutOrder

    local function createTabBtn(name)
        local b = Instance.new("TextButton")
        b.Size = UDim2.fromOffset(90, 24)
        b.BackgroundColor3 = COLORS.Accent
        b.BackgroundTransparency = 1
        b.Font = Enum.Font.GothamBold
        b.TextSize = 12
        b.TextColor3 = COLORS.TextSub
        b.Text = name
        b.AutoButtonColor = false
        b.ZIndex = 4
        b.Parent = tabHolder
        makeCorner(b, 6)
        return b
    end

    local btnShowing = createTabBtn("Showing")
    local btnManual  = createTabBtn("Manual")

    local function selectTab(which)
        local isShowing = (which == "Showing")
        showingPage.Visible = isShowing
        manualPage.Visible  = not isShowing
        btnShowing.BackgroundTransparency = isShowing and 0.72 or 1
        btnShowing.TextColor3 = isShowing and COLORS.TextMain or COLORS.TextSub
        btnManual.BackgroundTransparency = (not isShowing) and 0.72 or 1
        btnManual.TextColor3 = (not isShowing) and COLORS.TextMain or COLORS.TextSub
    end

    btnShowing.MouseButton1Click:Connect(function() selectTab("Showing") end)
    btnManual.MouseButton1Click:Connect(function() selectTab("Manual") end)
    selectTab("Showing")

    local self = setmetatable({
        ScreenGui = sg,
        Window = win,
        HeroHeader = heroHeader,
        FlagsHeader = flagsHeader,
        BannerStroke = bannerStroke,
        HeroContainer = heroContainer,
        ItemsContainer = itemsContainer,
        ManualPage = manualPage,
        Colors = COLORS,
        _heroOrder = 0,
        _itemOrder = 0,
        _manualOrder = 0,
    }, KaitunUI)

    return self
end

function KaitunUI:SetHeroTitle(text, tone)
    if self.HeroHeader then
        self.HeroHeader.Text = tostring(text)
        local col = COLORS.Accent
        if tone == "warn" then
            col = COLORS.Yellow
        elseif tone == "danger" then
            col = COLORS.Red
        elseif tone == "ok" then
            col = COLORS.Green
        end
        self.HeroHeader.TextColor3 = col
        if self.BannerStroke then
            self.BannerStroke.Color = col
        end
    end
end

function KaitunUI:SetActiveFlags(text)
    if self.FlagsHeader then
        self.FlagsHeader.Text = tostring(text)
    end
end

function KaitunUI:AddCoreStatus(label, initialSubtext, initialActive)
    self._heroOrder = self._heroOrder + 1
    local card = Instance.new("Frame")
    card.BackgroundColor3 = COLORS.Card
    card.BackgroundTransparency = 0.22
    card.BorderSizePixel = 0
    card.LayoutOrder = self._heroOrder
    card.Parent = self.HeroContainer
    makeCorner(card, 10)
    makeStroke(card, COLORS.Border, 1, 0.65)

    local nameLbl = Instance.new("TextLabel")
    nameLbl.Size = UDim2.new(1, -34, 0, 19)
    nameLbl.Position = UDim2.fromOffset(12, 6)
    nameLbl.BackgroundTransparency = 1
    nameLbl.Font = Enum.Font.GothamBold
    nameLbl.TextSize = 12
    nameLbl.TextColor3 = COLORS.TextMain
    nameLbl.TextXAlignment = Enum.TextXAlignment.Left
    nameLbl.Text = label
    nameLbl.Parent = card

    local subLbl = Instance.new("TextLabel")
    subLbl.Size = UDim2.new(1, -34, 0, 16)
    subLbl.Position = UDim2.fromOffset(12, 26)
    subLbl.BackgroundTransparency = 1
    subLbl.Font = Enum.Font.GothamMedium
    subLbl.TextSize = 11
    subLbl.TextColor3 = COLORS.TextSub
    subLbl.TextXAlignment = Enum.TextXAlignment.Left
    subLbl.Text = initialSubtext or "..."
    subLbl.Parent = card

    local dot = Instance.new("Frame")
    dot.Size = UDim2.fromOffset(11, 11)
    dot.Position = UDim2.new(1, -21, 0.5, -5)
    dot.BackgroundColor3 = initialActive and COLORS.Green or COLORS.Red
    dot.BorderSizePixel = 0
    dot.Parent = card
    makeCorner(dot, 99)

    return {
        Set = function(_, isActive, subtext)
            dot.BackgroundColor3 = isActive and COLORS.Green or COLORS.Red
            if subtext ~= nil then
                subLbl.Text = tostring(subtext)
            end
        end
    }
end

function KaitunUI:AddItemStatus(label, initialActive)
    self._itemOrder = self._itemOrder + 1
    local card = Instance.new("Frame")
    card.BackgroundColor3 = COLORS.Card
    card.BackgroundTransparency = 0.25
    card.BorderSizePixel = 0
    card.LayoutOrder = self._itemOrder
    card.Parent = self.ItemsContainer
    makeCorner(card, 9)
    makeStroke(card, COLORS.BorderDim, 1, 0.65)

    local nameLbl = Instance.new("TextLabel")
    nameLbl.Size = UDim2.new(1, -30, 1, 0)
    nameLbl.Position = UDim2.fromOffset(11, 0)
    nameLbl.BackgroundTransparency = 1
    nameLbl.Font = Enum.Font.GothamSemibold
    nameLbl.TextSize = 11
    nameLbl.TextColor3 = COLORS.TextMain
    nameLbl.TextXAlignment = Enum.TextXAlignment.Left
    nameLbl.TextTruncate = Enum.TextTruncate.AtEnd
    nameLbl.Text = label
    nameLbl.Parent = card

    local dot = Instance.new("Frame")
    dot.Size = UDim2.fromOffset(10, 10)
    dot.Position = UDim2.new(1, -19, 0.5, -5)
    dot.BackgroundColor3 = initialActive and COLORS.Green or COLORS.Red
    dot.BorderSizePixel = 0
    dot.Parent = card
    makeCorner(dot, 99)

    return {
        Set = function(_, isActive, customText)
            dot.BackgroundColor3 = isActive and COLORS.Green or COLORS.Red
            if customText ~= nil then
                nameLbl.Text = tostring(customText)
            end
        end
    }
end

function KaitunUI:AddManualToggle(label, desc, defaultVal, callback)
    self._manualOrder = self._manualOrder + 1
    local state = defaultVal == true

    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, 0, 0, 48)
    btn.BackgroundColor3 = COLORS.Card
    btn.BackgroundTransparency = 0.22
    btn.BorderSizePixel = 0
    btn.Text = ""
    btn.AutoButtonColor = false
    btn.LayoutOrder = self._manualOrder
    btn.Parent = self.ManualPage
    makeCorner(btn, 10)
    makeStroke(btn, COLORS.BorderDim, 1, 0.6)

    local nameLbl = Instance.new("TextLabel")
    nameLbl.Size = UDim2.new(1, -46, 0, 20)
    nameLbl.Position = UDim2.fromOffset(14, 6)
    nameLbl.BackgroundTransparency = 1
    nameLbl.Font = Enum.Font.GothamBold
    nameLbl.TextSize = 13
    nameLbl.TextColor3 = COLORS.TextMain
    nameLbl.TextXAlignment = Enum.TextXAlignment.Left
    nameLbl.Text = label
    nameLbl.Parent = btn

    local descLbl = Instance.new("TextLabel")
    descLbl.Size = UDim2.new(1, -46, 0, 16)
    descLbl.Position = UDim2.fromOffset(14, 26)
    descLbl.BackgroundTransparency = 1
    descLbl.Font = Enum.Font.Gotham
    descLbl.TextSize = 11
    descLbl.TextColor3 = COLORS.TextSub
    descLbl.TextXAlignment = Enum.TextXAlignment.Left
    descLbl.Text = desc or ""
    descLbl.Parent = btn

    local dot = Instance.new("Frame")
    dot.Size = UDim2.fromOffset(13, 13)
    dot.Position = UDim2.new(1, -26, 0.5, -6)
    dot.BackgroundColor3 = state and COLORS.Green or COLORS.Red
    dot.BorderSizePixel = 0
    dot.Parent = btn
    makeCorner(dot, 99)

    local function setState(v, silent)
        state = v == true
        dot.BackgroundColor3 = state and COLORS.Green or COLORS.Red
        if not silent and callback then
            task.spawn(callback, state)
        end
    end

    btn.MouseButton1Click:Connect(function()
        setState(not state, false)
    end)

    return {
        Set = function(_, v, silent) setState(v, silent) end,
        Get = function() return state end
    }
end

function KaitunUI:AddInputAction(label, placeholder, btnText, callback)
    self._manualOrder = self._manualOrder + 1
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, 0, 0, 48)
    row.BackgroundColor3 = COLORS.Card
    row.BackgroundTransparency = 0.22
    row.BorderSizePixel = 0
    row.LayoutOrder = self._manualOrder
    row.Parent = self.ManualPage
    makeCorner(row, 10)
    makeStroke(row, COLORS.BorderDim, 1, 0.6)

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(0, 120, 1, 0)
    lbl.Position = UDim2.fromOffset(14, 0)
    lbl.BackgroundTransparency = 1
    lbl.Font = Enum.Font.GothamBold
    lbl.TextSize = 12
    lbl.TextColor3 = COLORS.TextMain
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Text = label
    lbl.Parent = row

    local box = Instance.new("TextBox")
    box.Size = UDim2.new(1, -226, 0, 30)
    box.Position = UDim2.new(0, 136, 0.5, -15)
    box.BackgroundColor3 = COLORS.Topbar
    box.BackgroundTransparency = 0.15
    box.Font = Enum.Font.Gotham
    box.TextSize = 11
    box.TextColor3 = COLORS.TextMain
    box.PlaceholderColor3 = COLORS.TextSub
    box.PlaceholderText = placeholder or "Paste here..."
    box.Text = ""
    box.ClearTextOnFocus = false
    box.Parent = row
    makeCorner(box, 7)
    makeStroke(box, COLORS.BorderDim, 1, 0.5)

    local actBtn = Instance.new("TextButton")
    actBtn.Size = UDim2.fromOffset(72, 30)
    actBtn.Position = UDim2.new(1, -82, 0.5, -15)
    actBtn.BackgroundColor3 = COLORS.Accent
    actBtn.BackgroundTransparency = 0.25
    actBtn.Font = Enum.Font.GothamBold
    actBtn.TextSize = 12
    actBtn.TextColor3 = COLORS.TextMain
    actBtn.Text = btnText or "Run"
    actBtn.Parent = row
    makeCorner(actBtn, 7)

    actBtn.MouseButton1Click:Connect(function()
        if callback then
            task.spawn(callback, box.Text)
        end
    end)

    return box
end

return KaitunUI
