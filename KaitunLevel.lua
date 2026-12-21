--[[
    Kaitun Level — Headless State-Machine Wrapper for Banana Cat Hub V2 (mainbf)
    Architecture:
      - 100% Headless orchestration of verified flags from flags_manifest.md (getgenv().Options / Settings)
      - Zero-Frame suppression of original Banana Cat Hub V2 UI (Nousigi Hub GUI / Btn / Notification)
      - Strict Mutual Exclusion Mode Switching: Shutdown Old -> Stop Tween -> 0.8s Settle -> Set Params -> Enable
      - Authoritative v30+ Stash, Weapons & 9-Style Melee Mastery verification (Zero cache / getgc false-positives)
      - Volatile Item Safe Guard: Holds all ServerHops / Rejoins when holding Chalices, Keys, Flowers, or Fist
]]

repeat task.wait() until game:IsLoaded() and game.Players.LocalPlayer

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CoreGui = game:GetService("CoreGui")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local HttpService = game:GetService("HttpService")

local lp = Players.LocalPlayer

-- ============================================================================
-- -1. PASSIVE READ-ONLY GUARD: ABORT IF BANANA CAT HUB V2 IS ALREADY RUNNING
-- ============================================================================
local function isBananaHubAlreadyRunning()
    local g = getgenv()
    if type(g.Options) == "table" and g.Options["Start Farm"] ~= nil and g.Options["Select Method Farm"] ~= nil then
        return true, "getgenv().Options already contains 'Start Farm' & 'Select Method Farm'"
    end
    if type(g.Settings) == "table" and g.__BANANA_SCRIPT_ROUTE == "mainbf" then
        return true, "getgenv().Settings exists with __BANANA_SCRIPT_ROUTE == 'mainbf'"
    end
    local guiNames = {
        "Nousigi Hub GUI",
        "Nousigi Hub Btn",
        "Nousigi Hub Notification",
    }
    local roots = { CoreGui, lp:FindFirstChild("PlayerGui") }
    if gethui then
        local okH, h = pcall(gethui)
        if okH and h then table.insert(roots, h) end
    end
    for _, root in ipairs(roots) do
        if root then
            for _, gName in ipairs(guiNames) do
                if root:FindFirstChild(gName) then
                    return true, string.format("Found %q in %s", gName, root.Name)
                end
            end
        end
    end
    return false, nil
end

local isTeleportResume = (getgenv().__KAITUN_TELEPORT_RESUME == true)
if isTeleportResume then
    getgenv().__KAITUN_TELEPORT_RESUME = nil
end

if (not isTeleportResume) and (getgenv().ALLOW_ATTACH_EXISTING_BANANA ~= true) then
    local alreadyRunning, reason = isBananaHubAlreadyRunning()
    if alreadyRunning then
        warn("[KaitunLevel][GUARD] Banana Cat Hub V2 is already running (" .. tostring(reason) .. "). Aborting launch to prevent override.")
        return
    end
end

local mySessionId = os.clock() + math.random()
getgenv().__KAITUN_SESSION_ID = mySessionId

local function isSessionAlive(uiObj)
    return getgenv().__KAITUN_SESSION_ID == mySessionId
        and uiObj and uiObj.ScreenGui and uiObj.ScreenGui.Parent ~= nil
end

-- ============================================================================
-- 0. ZERO-FRAME HEADLESS BLOCKING OF ORIGINAL BANANA CAT HUB V2 UI
-- ============================================================================
local OUR_GUI_WHITELIST = {
    ["KaitunLevelUI"] = true,
    ["KaitunLizzarxBlackScreen"] = true,
}

local BANANA_EXACT_GUIS = {
    ["Nousigi Hub GUI"] = true,
    ["Nousigi Hub Btn"] = true,
    ["Nousigi Hub Notification"] = true,
}

local NATIVE_PLAYERGUI_IGNORE = {
    ["Main"] = true, ["Inventory"] = true, ["Backpack"] = true, ["HUDRoot"] = true,
    ["HUDNoInset"] = true, ["Notifications"] = true, ["Topbar"] = true, ["StatsRoot"] = true,
    ["ShopMenuRoot"] = true, ["FruitShopAndDealer"] = true, ["MapRoot"] = true,
    ["PlayerProfile"] = true, ["TitlesMenu"] = true, ["Popups"] = true, ["Prompt"] = true,
    ["DialogueGui"] = true, ["LoadingGui"] = true, ["TeleportBlackscreen"] = true,
    ["CustomCursor"] = true, ["RaceEnergyUI"] = true, ["TransformationHUD"] = true,
}

local NATIVE_COREGUI_IGNORE = {
    ["RobloxGui"] = true, ["TeleportGui"] = true, ["RobloxPromptGui"] = true,
    ["ExperienceChat"] = true, ["PlayerList"] = true, ["PurchasePromptApp"] = true,
    ["InGameFullscreenTitleBarScreen"] = true, ["CaptureManager"] = true,
    ["CaptureOverlay"] = true, ["ScreenshotsCarousel"] = true, ["FoundationOverlay"] = true,
}

local lockedBananaGuis = {}
local watchedCandidateGuis = {}

local function lockGuiHidden(sg)
    if not sg or OUR_GUI_WHITELIST[sg.Name] then return end
    pcall(function()
        if sg:IsA("LayerCollector") then
            sg.Enabled = false
        end
        for _, ch in ipairs(sg:GetChildren()) do
            if ch:IsA("GuiObject") then
                ch.Visible = false
            end
        end
    end)
    if lockedBananaGuis[sg] then return end
    lockedBananaGuis[sg] = true

    pcall(function()
        if sg:IsA("LayerCollector") then
            sg:GetPropertyChangedSignal("Enabled"):Connect(function()
                if sg.Enabled then
                    sg.Enabled = false
                end
            end)
        end
        sg.ChildAdded:Connect(function(ch)
            if ch:IsA("GuiObject") then
                ch.Visible = false
                ch:GetPropertyChangedSignal("Visible"):Connect(function()
                    if ch.Visible then
                        ch.Visible = false
                    end
                end)
            end
        end)
        for _, ch in ipairs(sg:GetChildren()) do
            if ch:IsA("GuiObject") then
                ch:GetPropertyChangedSignal("Visible"):Connect(function()
                    if ch.Visible then
                        ch.Visible = false
                    end
                end)
            end
        end
    end)
end

local function isBananaScreenGui(sg)
    if not sg or not sg:IsA("ScreenGui") then return false end
    if OUR_GUI_WHITELIST[sg.Name] then return false end
    if NATIVE_PLAYERGUI_IGNORE[sg.Name] or NATIVE_COREGUI_IGNORE[sg.Name] then return false end
    if BANANA_EXACT_GUIS[sg.Name] then return true end
    local lowName = string.lower(sg.Name)
    if string.find(lowName, "nousigi", 1, true) or string.find(lowName, "banana", 1, true) then
        return true
    end
    for _, desc in ipairs(sg:GetDescendants()) do
        if desc:IsA("TextLabel") or desc:IsA("TextButton") then
            local t = tostring(desc.Text or "")
            if string.find(t, "Banana Cat", 1, true) or string.find(t, "Nousigi Hub", 1, true) then
                return true
            end
        end
    end
    return false
end

local function inspectAndGuardGui(inst)
    if not inst or not inst:IsA("ScreenGui") then return end
    if OUR_GUI_WHITELIST[inst.Name] or NATIVE_PLAYERGUI_IGNORE[inst.Name] or NATIVE_COREGUI_IGNORE[inst.Name] then
        return
    end
    if isBananaScreenGui(inst) then
        lockGuiHidden(inst)
        return
    end
    if not watchedCandidateGuis[inst] then
        watchedCandidateGuis[inst] = true
        pcall(function()
            inst.DescendantAdded:Connect(function(desc)
                if lockedBananaGuis[inst] then return end
                if desc:IsA("TextLabel") or desc:IsA("TextButton") then
                    local t = tostring(desc.Text or "")
                    if string.find(t, "Banana Cat", 1, true) or string.find(t, "Nousigi Hub", 1, true) then
                        lockGuiHidden(inst)
                    end
                end
            end)
        end)
    end
end

local function installZeroFrameBananaBlocker()
    local roots = {}
    if gethui then
        local okH, h = pcall(gethui)
        if okH and h then table.insert(roots, h) end
    end
    table.insert(roots, CoreGui)
    local pg = lp:FindFirstChild("PlayerGui") or lp:WaitForChild("PlayerGui", 5)
    if pg then table.insert(roots, pg) end

    for _, root in ipairs(roots) do
        pcall(function()
            for _, ch in ipairs(root:GetChildren()) do
                inspectAndGuardGui(ch)
            end
            root.ChildAdded:Connect(function(ch)
                inspectAndGuardGui(ch)
            end)
        end)
    end
end

installZeroFrameBananaBlocker()

-- ============================================================================
-- 1. BOOTSTRAP, KEY, FPS CAP & TELEPORT PERSISTENCE
-- ============================================================================
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local CommF = Remotes:WaitForChild("CommF_")

local DEFAULT_UI_URL = "https://raw.githubusercontent.com/koli0463/kaitun-level/main/KaitunUI.lua"
local DEFAULT_MAIN_URL = "https://raw.githubusercontent.com/koli0463/kaitun-level/main/KaitunLevel.lua"

if setfpscap then
    pcall(setfpscap, 30)
end

local DEFAULT_BANANA_KEY = "64f00fbe7611e284be4acb47"
if type(getgenv().Key) ~= "string" or not string.match(getgenv().Key, "^%x+$") or #getgenv().Key ~= 24 then
    getgenv().Key = DEFAULT_BANANA_KEY
end

if lp.Team == nil then
    pcall(function()
        CommF:InvokeServer("SetTeam", "Pirates")
    end)
end

if getgenv().AUTO_REEXEC_KAITUN ~= false and not getgenv().__KAITUN_QOT_SET then
    local qot = queue_on_teleport or (syn and syn.queue_on_teleport)
    if qot then
        getgenv().__KAITUN_QOT_SET = true
        pcall(function()
            qot(string.format(
                'if getgenv().AUTO_REEXEC_KAITUN ~= false then getgenv().__KAITUN_TELEPORT_RESUME = true; getgenv().Key = %q; loadstring(game:HttpGet(%q))() end',
                tostring(getgenv().Key),
                DEFAULT_MAIN_URL
            ))
        end)
    end
end

-- Load KaitunUI Library (with cache-busting query for latest GitHub raw version)
local RAW_UI_URL = getgenv().KAITUN_UI_URL or (DEFAULT_UI_URL .. "?v=" .. tostring(math.floor(os.time() / 60)))
local KaitunUI
if getgenv().USE_LOCAL_KAITUN_UI and isfile and isfile("KaitunUI.lua") then
    KaitunUI = loadfile("KaitunUI.lua")()
else
    local okUI, uiRes = pcall(function()
        return loadstring(game:HttpGet(RAW_UI_URL))()
    end)
    if okUI and type(uiRes) == "table" then
        KaitunUI = uiRes
    elseif isfile and isfile("KaitunUI.lua") then
        KaitunUI = loadfile("KaitunUI.lua")()
    else
        warn("[KaitunLevel] Failed to load KaitunUI library:", tostring(uiRes))
        return
    end
end

-- ============================================================================
-- 2. CONTROLLER STATE (ENABLE KAITUN & DISABLE RENDERING ALWAYS ON BY DEFAULT)
-- ============================================================================
local prevState = type(getgenv().KaitunState) == "table" and getgenv().KaitunState or {}

getgenv().KaitunState = {
    EnableKaitun      = true, -- Always ON at startup per specification
    DisableRendering  = true, -- Always ON at startup per specification
    AutoMasteryRouter = (prevState.AutoMasteryRouter ~= false),
    AutoRipIndra      = (prevState.AutoRipIndra ~= false),
    AutoDoughKing     = (prevState.AutoDoughKing ~= false),
    AutoMirageLever   = (prevState.AutoMirageLever ~= false),
    AutoRaceV3        = (prevState.AutoRaceV3 ~= false),
    SafeZoneChalice   = (prevState.SafeZoneChalice ~= false),
    AutoGodhuman      = (prevState.AutoGodhuman ~= false),
    AutoItems         = (prevState.AutoItems ~= false),
    IdleFarmLevel     = (prevState.IdleFarmLevel ~= false),
    AutoBuyFruits     = (prevState.AutoBuyFruits ~= false),
    AutoExecute       = (prevState.AutoExecute ~= false),
    WebhookEnabled    = (prevState.WebhookEnabled ~= false),
    WebhookUrl        = prevState.WebhookUrl or "https://discord.com/api/webhooks/1356613915450019851/VbTXE0iVdFW-IucmT4ysRITBzzonfcon4V5QQY5AKQmk8hEI3JkI6pSPErNqT-_BbM58",
    Tracker           = (prevState.Tracker == true),
}

local ui = KaitunUI.CreateWindow({
    Title = "Kaitun Level • " .. lp.Name,
    LogoImage = getgenv().KAITUN_LOGO_ID or "",
})
if not ui.SetActiveFlags then
    ui.SetActiveFlags = function() end
end

-- Black Screen + 3D Rendering Disabler Overlay ("Kaitun Lizzarx")
local existingBlack = ui.ScreenGui.Parent:FindFirstChild("KaitunLizzarxBlackScreen")
if existingBlack then existingBlack:Destroy() end

local blackGui = Instance.new("ScreenGui")
blackGui.Name = "KaitunLizzarxBlackScreen"
blackGui.IgnoreGuiInset = true
blackGui.DisplayOrder = -1
blackGui.ResetOnSpawn = false
blackGui.Enabled = false
blackGui.Parent = ui.ScreenGui.Parent

local blackFrame = Instance.new("Frame")
blackFrame.Size = UDim2.fromScale(1, 1)
blackFrame.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
blackFrame.BorderSizePixel = 0
blackFrame.Parent = blackGui

-- Lightweight Zero-Impact Snow Container (confined to Kaitun Lizzarx text area)
local snowFrame = Instance.new("Frame")
snowFrame.Size = UDim2.fromOffset(380, 130)
snowFrame.Position = UDim2.new(0.5, -190, 0.5, -65)
snowFrame.BackgroundTransparency = 1
snowFrame.ClipsDescendants = true
snowFrame.ZIndex = 1
snowFrame.Parent = blackFrame

local SNOW_COUNT = 22
local snowflakes = {}
for i = 1, SNOW_COUNT do
    local sz = math.random(2, 4)
    local flake = Instance.new("Frame")
    flake.Size = UDim2.fromOffset(sz, sz)
    flake.BackgroundColor3 = (i % 3 == 0) and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(186, 230, 253)
    flake.BackgroundTransparency = math.random(30, 68) / 100
    flake.BorderSizePixel = 0
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(1, 0)
    corner.Parent = flake
    local x = math.random()
    local y = math.random()
    flake.Position = UDim2.fromScale(x, y)
    flake.Parent = snowFrame
    snowflakes[i] = {
        obj = flake,
        x = x,
        y = y,
        speedY = math.random(12, 26) / 1000,
        driftX = math.random(-5, 5) / 10000,
        phase = math.random() * 6.28,
    }
end

local blackLbl = Instance.new("TextLabel")
blackLbl.Size = UDim2.new(1, 0, 0, 64)
blackLbl.Position = UDim2.new(0, 0, 0.5, -32)
blackLbl.BackgroundTransparency = 1
blackLbl.Font = Enum.Font.GothamBlack
blackLbl.TextSize = 32
blackLbl.TextColor3 = Color3.fromRGB(56, 189, 248) -- Original cyan-blue
blackLbl.TextStrokeColor3 = Color3.fromRGB(255, 255, 255) -- Subtle white rim
blackLbl.TextStrokeTransparency = 0.78
blackLbl.Text = ""
blackLbl.ZIndex = 2
blackLbl.Parent = blackFrame

-- White outer glow halo so cyan-blue text pops sharply on pure black
local blackGlow = Instance.new("UIStroke")
blackGlow.Color = Color3.fromRGB(255, 255, 255)
blackGlow.Thickness = 1.4
blackGlow.Transparency = 0.58
blackGlow.Parent = blackLbl

-- Cyan-blue base with crisp white highlight shimmer sweeping across
local blackGrad = Instance.new("UIGradient")
blackGrad.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0.0, Color3.fromRGB(56, 189, 248)),
    ColorSequenceKeypoint.new(0.42, Color3.fromRGB(56, 189, 248)),
    ColorSequenceKeypoint.new(0.50, Color3.fromRGB(255, 255, 255)),
    ColorSequenceKeypoint.new(0.58, Color3.fromRGB(56, 189, 248)),
    ColorSequenceKeypoint.new(1.0, Color3.fromRGB(56, 189, 248)),
})
blackGrad.Offset = Vector2.new(-1, 0)
blackGrad.Parent = blackLbl

local function applyDisableRendering(isDisabled)
    local flag = (isDisabled == true)
    blackGui.Enabled = flag
    pcall(function()
        RunService:Set3dRenderingEnabled(not flag)
    end)
end

applyDisableRendering(getgenv().KaitunState.DisableRendering)

-- Single combined low-frequency loop (typing + white shimmer + pooled snow)
task.spawn(function()
    local targetText = "Kaitun Lizzarx..."
    local textLen = #targetText
    local cursorOn = true
    local gradOffset = -1.0
    local tickNum = 0

    local function stepWait(dt)
        local t = 0
        while t < dt and blackGui.Parent and blackGui.Enabled do
            tickNum = tickNum + 1
            gradOffset = gradOffset + 0.055
            if gradOffset > 1.2 then gradOffset = -1.2 end
            blackGrad.Offset = Vector2.new(gradOffset, 0)

            -- Update pooled snowflakes in-place (zero allocation, ~20 Hz)
            for i = 1, SNOW_COUNT do
                local f = snowflakes[i]
                f.y = f.y + f.speedY
                f.x = f.x + f.driftX + math.sin(tickNum * 0.08 + f.phase) * 0.0005
                if f.y > 1.02 then
                    f.y = -0.02
                    f.x = math.random()
                elseif f.x < -0.02 then
                    f.x = 1.02
                elseif f.x > 1.02 then
                    f.x = -0.02
                end
                f.obj.Position = UDim2.fromScale(f.x, f.y)
            end

            local slice = math.min(0.05, dt - t)
            task.wait(slice)
            t = t + slice
        end
    end

    while blackGui.Parent do
        if not blackGui.Enabled then
            task.wait(0.4)
        else
            -- Type forward
            for i = 1, textLen do
                if not blackGui.Parent or not blackGui.Enabled then break end
                blackLbl.Text = string.sub(targetText, 1, i) .. "|"
                stepWait(0.11)
            end
            -- Hold with blinking cursor + white shimmer sweep
            for _ = 1, 6 do
                if not blackGui.Parent or not blackGui.Enabled then break end
                cursorOn = not cursorOn
                blackLbl.Text = targetText .. (cursorOn and "|" or " ")
                stepWait(0.28)
            end
            -- Erase backward
            for i = textLen - 1, 0, -1 do
                if not blackGui.Parent or not blackGui.Enabled then break end
                local sub = string.sub(targetText, 1, i)
                blackLbl.Text = (i == 0) and "|" or (sub .. "|")
                stepWait(0.07)
            end
            -- Brief pause before re-typing
            for _ = 1, 2 do
                if not blackGui.Parent or not blackGui.Enabled then break end
                cursorOn = not cursorOn
                blackLbl.Text = cursorOn and "|" or ""
                stepWait(0.22)
            end
        end
    end
end)

-- ============================================================================
-- 3. SHOWING TAB CARDS (CORE HERO + MELEE MASTERY, ECONOMY & STASH GRID)
-- ============================================================================
local cLevel  = ui:AddCoreStatus("Level", "Checking...", false)
local cRace   = ui:AddCoreStatus("Race / V3", "Checking...", false)
local cLever  = ui:AddCoreStatus("Pull Lever", "Checking...", false)
local cIndra  = ui:AddCoreStatus("rip_indra", "Stage 0", false)
local cMirror = ui:AddCoreStatus("Mirror Fractal", "Missing (x0)", false)
local cValk   = ui:AddCoreStatus("Valkyrie Helm", "Missing", false)

local iBeli         = ui:AddItemStatus("Beli: $0", true)
local iFrags        = ui:AddItemStatus("Fragments: 0", true)
local iBonesSession = ui:AddItemStatus("Bones: 0 | 00:00", true)

local iGodhuman     = ui:AddItemStatus("Godhuman: Missing (0/9)", false)
local iV1Melees     = ui:AddItemStatus("V1 Base: 0/4 (400)", false)
local iSuperhuman   = ui:AddItemStatus("Superhuman: 0/400", false)

local iDeathStep    = ui:AddItemStatus("Death Step: 0/400", false)
local iSharkman     = ui:AddItemStatus("Sharkman: 0/400", false)
local iElectricClaw = ui:AddItemStatus("Electric Claw: 0/400", false)

local iDragonTalon  = ui:AddItemStatus("Dragon Talon: 0/400", false)
local iSkull        = ui:AddItemStatus("Skull Guitar: Missing", false)
local iCDK          = ui:AddItemStatus("CDK: Missing", false)

local iSpikey       = ui:AddItemStatus("Spikey Trident: Missing", false)
local iHallow       = ui:AddItemStatus("Hallow Scythe: Missing", false)
local iKabucha      = ui:AddItemStatus("Kabucha: Missing", false)

local sessionStart = os.clock()

-- ============================================================================
-- 4. HEADLESS FLAG INTERFACE (VERIFIED FROM flags_manifest.md)
-- ============================================================================
-- Group A: Boss / Rare volatile items -> HOLD HOP + enable Banana's native "Tween Safe if have Items"
local TWEEN_SAFE_ITEMS = {
    "God's Chalice",
    "Sweet Chalice",
    "Fist of Darkness",
}

-- Group B: Key / Flower / Essence volatile items -> HOLD HOP ONLY (do NOT trigger "Tween Safe if have Items")
local HOLD_HOP_ONLY_ITEMS = {
    "Library Key",
    "Water Key",
    "Hidden Key",
    "Flower 1",
    "Flower 2",
    "Flower 3",
    "Fire Essence",
}

local VOLATILE_ITEMS = {}
local TWEEN_SAFE_LOOKUP = {}
local HOLD_HOP_ONLY_LOOKUP = {}
local VOLATILE_LOOKUP = {}

for _, name in ipairs(TWEEN_SAFE_ITEMS) do
    TWEEN_SAFE_LOOKUP[name] = true
    VOLATILE_LOOKUP[name] = true
    table.insert(VOLATILE_ITEMS, name)
end
for _, name in ipairs(HOLD_HOP_ONLY_ITEMS) do
    HOLD_HOP_ONLY_LOOKUP[name] = true
    VOLATILE_LOOKUP[name] = true
    table.insert(VOLATILE_ITEMS, name)
end

local BANANA_HOP_TOGGLES = {
    "Auto rejoin Disconnect",
    "Hop Find Katakuri",
    "Hop Find Dough King",
    "Hop Find Darkbeard",
    "Hop Server [Trial Or Pull Lever]",
    "Hop Server [ Haki color or Legendary Sword]",
    "Hop Server Find Boss",
    "Hop Server Find Boss Cursed Captain",
    "Auto Get Cyborg Hop Collect Chest",
    "Hop Server [ Next Night or Near Full Moon > 2m ]",
    "Hop Find Tyrant (Risk)",
    "Hop Find Less Eyes for Tyrant",
    "Teleport To Fruit [ Hop Server ]",
    "Auto Chest Hop",
    "Farm Observation [ Hop Server ]",
    "Random Hop (No Web API)",
    "Auto Yoru Mini (Hop Server)",
    "Hop Sever Raid",
    "Hop Server Secret Quest Side",
    "Hop Server Secret Quest Boss",
    "Hop Server Elite Hunter\"",
}

local MODE_SHUTDOWN_TOGGLES = {
    "Start Farm",
    "Auto Quest [Katakuri/Bone/Tyrant]",
    "Auto Farm Mastery 600 Melees",
    "Auto Farm Mastery 600 Sword In Inventory",
    "Farm Mastery",
    "Farm Material",
    "Auto Secret Quest",
    "Auto Secret Quest Side",
    "Auto Secret Quest Boss",
    "Auto CDK",
    "Auto Soul Guitar",
    "Auto Tushita",
    "Auto Yama",
    "Auto Saber",
    "Auto TTK",
    "Auto New World",
    "Auto Third World",
    "Auto Summon Rip Indra",
    "Attack Rip Indra",
    "Auto Touch Pad Haki",
    "Summon Dough King",
    "Attack Dough King",
    "Hop Find Dough King",
    "Hop Find Katakuri",
    "Auto Find Mirage",
    "Auto Pull Lever",
    "Auto Turn On V3 Near Door",
    "Hop Server [Trial Or Pull Lever]",
    "Auto Upgrade Race V2-V3",
    "Auto Trade Bone",
    "Buy Blox Fruit Sniper Shop",
    "Auto Stats",
    "Kill Mob",
    "Auto Attack All Mob and Boss",
    "Black Leg",
    "Electro",
    "Fishman Karate",
    "Dragon Breath",
    "SuperHuman",
    "Death Step",
    "Sharkman Karate",
    "Electric Claw",
    "Dragon Talon",
    "God Human",
}

local function isBananaOptionsReady()
    local opts = getgenv().Options
    return type(opts) == "table"
        and type(opts["Start Farm"]) == "table"
        and type(opts["Select Method Farm"]) == "table"
        and type(opts["Distance Farm Aura"]) == "table"
end

local function getBananaSetting(flagName)
    local st = getgenv().Settings
    if type(st) == "table" and st[flagName] ~= nil then
        return st[flagName]
    end
    local opts = getgenv().Options
    local opt = type(opts) == "table" and opts[flagName] or nil
    if type(opt) == "table" then
        return opt.value
    end
    return nil
end

local function setBananaToggle(flagName, targetBool)
    local opts = getgenv().Options
    local opt = type(opts) == "table" and opts[flagName] or nil
    if type(opt) ~= "table" then return false end
    local desired = (targetBool == true)
    local st = getgenv().Settings
    local hasSavedKey = (type(st) == "table" and st[flagName] ~= nil)
    if opt.value == desired and ((not hasSavedKey) or st[flagName] == desired) then
        return true
    end
    local fc = opt.FunctionCreate
    if type(fc) == "table" and type(fc.SetStage) == "function" then
        local ok = pcall(fc.SetStage, desired)
        if hasSavedKey then
            st[flagName] = desired
        end
        return ok
    end
    return false
end

local function setBananaValue(flagName, val)
    local opts = getgenv().Options
    local opt = type(opts) == "table" and opts[flagName] or nil
    if type(opt) ~= "table" then return false end
    local fc = opt.FunctionCreate
    if type(fc) == "table" and type(fc.SetValue) == "function" then
        local ok = pcall(fc.SetValue, val)
        if type(getgenv().Settings) == "table" then
            getgenv().Settings[flagName] = val
        end
        return ok
    end
    return false
end

local function triggerBananaButton(flagName)
    local opts = getgenv().Options
    local opt = type(opts) == "table" and opts[flagName] or nil
    if type(opt) == "table" and type(opt.callback) == "function" then
        return pcall(opt.callback)
    end
    return false
end

local function stopBananaTween()
    triggerBananaButton("Stop Tween")
end

-- ============================================================================
-- 5. AUTHORITATIVE INVENTORY, STASH & 9-STYLE MELEE MASTERY VERIFICATION
-- ============================================================================
local FIGHTING_STYLES = {
    { id = "Black Leg",       display = "Dark Step",       shopFlag = "Black Leg",       aliases = { "Black Leg", "Dark Step" },             v1 = true  },
    { id = "Electro",         display = "Electric",        shopFlag = "Electro",         aliases = { "Electro", "Electric" },                v1 = true  },
    { id = "Fishman Karate",  display = "Water Kung Fu",   shopFlag = "Fishman Karate",  aliases = { "Fishman Karate", "Water Kung Fu" },    v1 = true  },
    { id = "Dragon Claw",     display = "Dragon Breath",   shopFlag = "Dragon Breath",   aliases = { "Dragon Claw", "Dragon Breath" },       v1 = true  },
    { id = "Superhuman",      display = "Superhuman",      shopFlag = "SuperHuman",      aliases = { "Superhuman" },                         v1 = false },
    { id = "Death Step",      display = "Death Step",      shopFlag = "Death Step",      aliases = { "Death Step" },                         v1 = false },
    { id = "Sharkman Karate", display = "Sharkman Karate", shopFlag = "Sharkman Karate", aliases = { "Sharkman Karate" },                    v1 = false },
    { id = "Electric Claw",   display = "Electric Claw",   shopFlag = "Electric Claw",   aliases = { "Electric Claw" },                      v1 = false },
    { id = "Dragon Talon",    display = "Dragon Talon",    shopFlag = "Dragon Talon",    aliases = { "Dragon Talon" },                       v1 = false },
}

local STYLE_ALIAS_TO_CANONICAL = {}
for _, st in ipairs(FIGHTING_STYLES) do
    for _, al in ipairs(st.aliases) do
        STYLE_ALIAS_TO_CANONICAL[al] = st.id
    end
end
STYLE_ALIAS_TO_CANONICAL["Godhuman"] = "Godhuman"

local ItemReplicationSvc = nil
local ItemIdToMeta = nil

local function initItemReplicationMap()
    if ItemReplicationSvc and ItemIdToMeta then return true end
    local okIRS, irs = pcall(function()
        local mod = ReplicatedStorage:FindFirstChild("ItemReplicationService")
        return mod and require(mod) or nil
    end)
    local okCfg, cfg = pcall(function()
        local ic = ReplicatedStorage:FindFirstChild("ItemConfig")
        local data = ic and ic:FindFirstChild("Data")
        local inv = data and data:FindFirstChild("Inventory")
        return inv and require(inv) or nil
    end)
    if okIRS and type(irs) == "table" and type(irs.GetItems) == "function" and okCfg and type(cfg) == "table" then
        local map = {}
        for k, v in pairs(cfg) do
            if type(v) == "table" and type(v.Id) == "string" then
                local raw = string.gsub(v.Id, "^%-%-%s*", "")
                local nm, cat, numStr = string.match(raw, "^(.-)%s*%[([^%]]+)%-(%d+)%]$")
                local itemId = tonumber(numStr) or tonumber(k)
                if itemId and nm and nm ~= "" then
                    map[itemId] = { Name = nm, Category = cat or "Unknown" }
                end
            end
        end
        ItemReplicationSvc = irs
        ItemIdToMeta = map
        return true
    end
    return false
end

local function computeMaxGrindLevel()
    local maxReq = 0
    pcall(function()
        local qMod = ReplicatedStorage:FindFirstChild("Quests")
        if qMod and qMod:IsA("ModuleScript") then
            local quests = require(qMod)
            if type(quests) == "table" then
                for _, qGroup in pairs(quests) do
                    if type(qGroup) == "table" then
                        for _, q in pairs(qGroup) do
                            if type(q) == "table" and tonumber(q.LevelReq) and tonumber(q.LevelReq) > maxReq then
                                maxReq = tonumber(q.LevelReq)
                            end
                        end
                    end
                end
            end
        end
    end)
    if maxReq >= 2000 then
        return maxReq + 100 -- e.g. SubmergedQuest3 (2700) -> 2800 regular grind cap
    end
    return 2800
end

local MAX_GRIND_LEVEL = computeMaxGrindLevel()

local function scanLiveVolatileTools()
    local foundMap = {}
    local list = {}
    for _, container in ipairs({ lp:FindFirstChild("Backpack"), lp.Character }) do
        if container then
            for _, inst in ipairs(container:GetChildren()) do
                if VOLATILE_LOOKUP[inst.Name] and not foundMap[inst.Name] then
                    foundMap[inst.Name] = true
                    table.insert(list, inst.Name)
                end
            end
        end
    end
    table.sort(list)
    return list, foundMap
end

local function readAuthoritativeSnapshot()
    local snap = {
        Items = {},     -- [Name] = { Owned = bool, Count = number, Mastery = number }
        Melees = {},    -- [CanonicalId] = { Owned = bool, Mastery = number, Equipped = bool }
        EquippedMelee = nil,
        EquippedMeleeMastery = 0,
        VolatileList = {},
    }

    local function recordItem(name, owned, count, mastery)
        if not name or name == "" then return end
        local cur = snap.Items[name]
        if not cur then
            cur = { Owned = false, Count = 0, Mastery = 0 }
            snap.Items[name] = cur
        end
        if owned then
            cur.Owned = true
            cur.Count = math.max(cur.Count, tonumber(count) or 1)
        end
        if tonumber(mastery) then
            cur.Mastery = math.max(cur.Mastery, tonumber(mastery))
        end
    end

    -- 1) Primary v30+ Replication Service (NO cache, strict IsOwned / IsEquipped gate)
    if initItemReplicationMap() then
        local okGet, rawList = pcall(function() return ItemReplicationSvc:GetItems() end)
        if okGet and type(rawList) == "table" then
            local byId = {}
            for _, rec in pairs(rawList) do
                if type(rec) == "table" and rec.ItemId and rec.Key then
                    local slot = byId[rec.ItemId]
                    if not slot then
                        slot = {}
                        byId[rec.ItemId] = slot
                    end
                    slot[rec.Key] = rec.Value
                end
            end
            for itemId, props in pairs(byId) do
                local meta = ItemIdToMeta[itemId]
                if meta then
                    local isOwned = (props.IsOwned == true) or (props.IsEquipped == true)
                    local qty = tonumber(props.Quantity) or (isOwned and 1 or 0)
                    local mas = tonumber(props.Mastery) or 0
                    if meta.Category == "Material" then
                        if isOwned and qty > 0 then
                            recordItem(meta.Name, true, qty, 0)
                        end
                    else
                        if isOwned then
                            recordItem(meta.Name, true, math.max(qty, 1), mas)
                        end
                    end
                    local canon = STYLE_ALIAS_TO_CANONICAL[meta.Name]
                    if canon and isOwned then
                        local mEntry = snap.Melees[canon] or { Owned = false, Mastery = 0, Equipped = false }
                        mEntry.Owned = true
                        mEntry.Mastery = math.max(mEntry.Mastery, mas)
                        if props.IsEquipped == true then mEntry.Equipped = true end
                        snap.Melees[canon] = mEntry
                    end
                end
            end
        end
    end

    -- 2) Authoritative Server Craft Stash Cross-Verification (RF/GetCraftPlayerData -> EtcItems)
    pcall(function()
        local net = ReplicatedStorage:FindFirstChild("Modules") and ReplicatedStorage.Modules:FindFirstChild("Net")
        local rf = net and net:FindFirstChild("RF/GetCraftPlayerData")
        if rf and rf:IsA("RemoteFunction") then
            local okC, craftData = pcall(function() return rf:InvokeServer() end)
            if okC and type(craftData) == "table" and type(craftData.EtcItems) == "table" then
                -- Mirror Fractal & Bones strictly match server Stash count (0 = Missing!)
                for _, matName in ipairs({ "Mirror Fractal", "Bones", "Fish Tail", "Magma Ore", "Mystic Droplet", "Dragon Scale", "Conjured Cocoa", "Dark Fragment", "Alucard Fragment" }) do
                    local serverCnt = tonumber(craftData.EtcItems[matName]) or 0
                    if serverCnt > 0 then
                        snap.Items[matName] = { Owned = true, Count = serverCnt, Mastery = 0 }
                    else
                        snap.Items[matName] = { Owned = false, Count = 0, Mastery = 0 }
                    end
                end
            end
        end
    end)

    -- 3) Legacy getInventory fallback (if non-nil on older Sea 1/2 servers) & getInventoryWeapons
    local okWep, weps = pcall(function() return CommF:InvokeServer("getInventoryWeapons") end)
    if okWep and type(weps) == "table" then
        for _, it in ipairs(weps) do
            if type(it) == "table" and type(it.Name) == "string" then
                recordItem(it.Name, true, tonumber(it.Count) or 1, tonumber(it.Mastery) or 0)
            end
        end
    end

    local okInv, inv = pcall(function() return CommF:InvokeServer("getInventory") end)
    if okInv and type(inv) == "table" then
        for _, it in ipairs(inv) do
            if type(it) == "table" and type(it.Name) == "string" then
                local cnt = tonumber(it.Count) or 1
                if cnt > 0 then
                    recordItem(it.Name, true, cnt, tonumber(it.Mastery) or 0)
                end
            end
        end
    end

    -- 4) Live Backpack & Character Tools (real-time equipped Mastery + Volatile Items)
    local volList, volMap = scanLiveVolatileTools()
    for itemName, _ in pairs(snap.Items) do
        if VOLATILE_LOOKUP[itemName] and snap.Items[itemName].Owned and snap.Items[itemName].Count > 0 and not volMap[itemName] then
            volMap[itemName] = true
            table.insert(volList, itemName)
        end
    end
    table.sort(volList)
    snap.VolatileList = volList

    for _, container in ipairs({ lp:FindFirstChild("Backpack"), lp.Character }) do
        if container then
            for _, tool in ipairs(container:GetChildren()) do
                if tool:IsA("Tool") then
                    local lvlObj = tool:FindFirstChild("Level")
                    local liveMas = lvlObj and tonumber(lvlObj.Value) or 0
                    recordItem(tool.Name, true, 1, liveMas)

                    local canon = STYLE_ALIAS_TO_CANONICAL[tool.Name]
                    if tool.ToolTip == "Melee" or canon then
                        local key = canon or tool.Name
                        local mEntry = snap.Melees[key] or { Owned = false, Mastery = 0, Equipped = false }
                        mEntry.Owned = true
                        mEntry.Mastery = math.max(mEntry.Mastery, liveMas)
                        mEntry.Equipped = true
                        snap.Melees[key] = mEntry

                        snap.EquippedMelee = tool.Name
                        snap.EquippedMeleeMastery = liveMas
                    end
                end
            end
        end
    end

    return snap
end

-- ============================================================================
-- 5.5 STRICT 6-STAGE PREREQUISITE GATE PIPELINE CONSTANTS
-- ============================================================================
local LEVEL_GATES = {
    Sea2         = 700,
    Sea3         = 1500,
    AutoBone     = 1975, -- Reborn Skeleton quest minimum at Haunted Castle
    Tushita      = 2000, -- Tushita questline minimum when rip_indra active
    AutoKatakuri = 2075, -- Cake Land quest minimum
    CDK          = 2200, -- Cursed Dual Katana minimum
    SoulGuitar   = 2300, -- Skull Guitar puzzle minimum
}

local STYLE_GATE_SPECS = {
    ["Black Leg"]       = { beli = 150000,  frags = 0,    sea = nil, v1 = true  },
    ["Electro"]         = { beli = 500000,  frags = 0,    sea = nil, v1 = true  },
    ["Fishman Karate"]  = { beli = 750000,  frags = 0,    sea = nil, v1 = true  },
    ["Dragon Claw"]     = { beli = 0,       frags = 1500, sea = nil, v1 = true  },
    ["Superhuman"]      = { beli = 3000000, frags = 0,    sea = nil, v1 = false, reqAllV1At = 300 },
    ["Death Step"]      = { beli = 2500000, frags = 5000, sea = 2,   v1 = false, reqStyle = "Black Leg",      reqMas = 400 },
    ["Sharkman Karate"] = { beli = 2500000, frags = 5000, sea = 2,   v1 = false, reqStyle = "Fishman Karate", reqMas = 400 },
    ["Electric Claw"]   = { beli = 3000000, frags = 5000, sea = 3,   v1 = false, reqStyle = "Electro",        reqMas = 400 },
    ["Dragon Talon"]    = { beli = 3000000, frags = 5000, sea = 3,   v1 = false, reqStyle = "Dragon Claw",    reqMas = 400, reqEssence = true },
}

-- ============================================================================
-- 6. SEA HELPERS, SAFE GUARD & EXCLUSIVE MODE SWITCHER SetFarmMode(mode)
-- ============================================================================
local function isSea1()
    return game.PlaceId == 2753915549 or game.PlaceId == 85211729168715
end

local function isSea2()
    return game.PlaceId == 4442272183 or game.PlaceId == 79091703265657
end

local function isSea3()
    return game.PlaceId == 7449423635 or game.PlaceId == 100117331123089
end

local Runtime = {
    Level = 1,
    MaxGrindLevel = MAX_GRIND_LEVEL,
    Beli = 0,
    Fragments = 0,
    Bones = 0,
    Race = "Unknown",
    IsV3 = false,
    PulledLever = false,
    V4Stage = 0,
    MirrorCount = 0,
    HasValk = false,
    HasGodhuman = false,
    GodhumanMastery = 0,
    StylesReadyCount = 0,
    EquippedMelee = nil,
    EquippedMeleeCanonical = nil,
    EquippedMeleeMastery = 0,
    FocusMeleeName = "Melee",
    FocusMeleeMastery = 0,
    NextIncompleteStyle = nil,
    DragonBreathOwned = false,
    DragonBreathMastery = 0,
    HoldingFireEssence = false,
    HoldingLibraryKey = false,
    HoldingWaterKey = false,
    DeathStepDoorOpen = false,
    SharkmanGivenKey = false,
    GateBlockReason = "",
    GateStageName = "",
    HasSkullGuitar = false,
    SkullMastery = 0,
    HasCDK = false,
    CDKMastery = 0,
    HasSpikeyTrident = false,
    HasHallowScythe = false,
    HasKabucha = false,
    HasDragonTalon = false,
    MissingMaterial = nil,
    GodhumanStep = "",
    VolatileItems = {},
    HopAlertMessage = "",
    CurrentMode = "INIT",
    BaseKaitunActive = false,
    ModeReason = "Bootstrapping",
    EquipAttemptStyleId = nil,
    EquipAttemptStart = 0,
    StyleEquipCooldowns = {},
    DragonTalonAttemptStart = 0,
    DragonTalonRetryAfter = 0,
    LastSeaTravelCallAt = 0,
}

local modeSwitchLock = false
local renderExclusiveCoreStatus

local function hasTweenSafeItem(volList)
    for _, itemName in ipairs(volList or {}) do
        if TWEEN_SAFE_LOOKUP[itemName] then
            return true
        end
    end
    return false
end

local function enforceVolatileSafeGuard()
    local volList = scanLiveVolatileTools()
    if #Runtime.VolatileItems > #volList then
        volList = Runtime.VolatileItems
    else
        Runtime.VolatileItems = volList
    end
    local hasVolatile = (#volList > 0)
    local needTweenSafe = hasTweenSafeItem(volList)
    if hasVolatile then
        getgenv().AUTO_REEXEC_KAITUN = getgenv().KaitunState.AutoExecute
        if isBananaOptionsReady() then
            for _, hopFlag in ipairs(BANANA_HOP_TOGGLES) do
                setBananaToggle(hopFlag, false)
            end
            if needTweenSafe then
                setBananaToggle("Tween Safe if have Items", true)
            else
                setBananaToggle("Tween Safe if have Items", false)
            end
        end
    end
    return hasVolatile, volList
end

local function canProceedWithServerChange(actionName)
    local hasVolatile, volList = enforceVolatileSafeGuard()
    if hasVolatile then
        local names = table.concat(volList, ", ")
        Runtime.HopAlertMessage = string.format("HOLD %s (Volatile: %s)", tostring(actionName), names)
        warn("[KaitunLevel][SAFE GUARD] Blocked " .. tostring(actionName) .. " — holding volatile items: " .. names)
        return false
    end
    Runtime.HopAlertMessage = ""
    return true
end

local DEFAULT_SNIPER_FRUITS = {
    ["Kitsune-Kitsune"] = true,
    ["Dragon-Dragon"] = true,
    ["Lightning-Lightning"] = true,
    ["Rumble-Rumble"] = true,
    ["Control-Control"] = true,
    ["Venom-Venom"] = true,
    ["Portal-Portal"] = true,
    ["Buddha-Buddha"] = true,
}

local DEFAULT_SELECT_STATS = {
    ["Melee"] = true,
    ["Defense"] = true,
}

local function ensureMultiToggleDefaults()
    if type(getgenv().Settings) ~= "table" then return end
    if type(getgenv().Settings["Blox Fruit Sniper Shop"]) ~= "table" then
        getgenv().Settings["Blox Fruit Sniper Shop"] = DEFAULT_SNIPER_FRUITS
    end
    if type(getgenv().Settings["Select Stats"]) ~= "table" then
        getgenv().Settings["Select Stats"] = DEFAULT_SELECT_STATS
    end
end

local function shouldAutoTradeBoneForFragments()
    if Runtime.Bones < 50 then return false end
    -- Never waste Bone rolls while already holding Fire Essence waiting to turn in
    if Runtime.HoldingFireEssence then return false end
    -- Missing Fragments for any Godhuman prerequisite / unlock
    if (not Runtime.DragonBreathOwned) and Runtime.Fragments < 1500 then
        return true
    end
    if (not Runtime.HasGodhuman) and Runtime.Fragments < 5000 then
        return true
    end
    return false
end

local function applyKaitunProgressionFlags()
    local st = getgenv().KaitunState
    local hasVolatile = (#Runtime.VolatileItems > 0)

    ensureMultiToggleDefaults()
    setBananaToggle("Auto Stats", true)
    setBananaToggle("Auto New World", isSea1())
    setBananaToggle("Auto Third World", isSea2())
    setBananaToggle("Auto Store Fruit", true)
    setBananaToggle("Buy Blox Fruit Sniper Shop", (st.AutoBuyFruits == true) and (type(getgenv().Settings) == "table" and type(getgenv().Settings["Blox Fruit Sniper Shop"]) == "table"))

    local wantRace = (st.AutoRaceV3 == true) and (not Runtime.IsV3) and (isSea2() or isSea3())
    setBananaToggle("Auto Upgrade Race V2-V3", wantRace)

    local wantIndra = (st.AutoRipIndra == true) and isSea3()
    setBananaToggle("Auto Summon Rip Indra", wantIndra)
    setBananaToggle("Attack Rip Indra", wantIndra)
    setBananaToggle("Auto Touch Pad Haki", wantIndra)

    local wantTushita = (st.AutoItems == true) and isSea3() and (Runtime.Level >= LEVEL_GATES.Tushita) and (not Runtime.HasCDK)
    setBananaToggle("Auto Tushita", wantTushita)

    local wantDough = (st.AutoDoughKing == true) and isSea3() and (Runtime.Level >= LEVEL_GATES.AutoKatakuri) and (Runtime.V4Stage >= 1) and (Runtime.MirrorCount == 0)
    setBananaToggle("Summon Dough King", wantDough)
    setBananaToggle("Attack Dough King", wantDough)

    local wantMirage = (st.AutoMirageLever == true) and isSea3() and (not Runtime.PulledLever) and (Runtime.V4Stage >= 2) and (Runtime.MirrorCount > 0)
    setBananaToggle("Auto Find Mirage", wantMirage)
    setBananaToggle("Auto Pull Lever", wantMirage)
    setBananaToggle("Auto Turn On V3 Near Door", (st.AutoMirageLever == true) and isSea3() and (not Runtime.PulledLever))

    local wantCDK = (st.AutoItems == true) and isSea3() and (not Runtime.HasCDK) and (Runtime.Level >= LEVEL_GATES.CDK)
    local wantSG  = (st.AutoItems == true) and isSea3() and (not Runtime.HasSkullGuitar) and (Runtime.Level >= LEVEL_GATES.SoulGuitar)
    setBananaToggle("Auto CDK", wantCDK)
    setBananaToggle("Auto Soul Guitar", wantSG)

    if hasVolatile then
        for _, hopFlag in ipairs(BANANA_HOP_TOGGLES) do
            setBananaToggle(hopFlag, false)
        end
    end
end

local function SetFarmMode(targetMode, reason)
    if not isBananaOptionsReady() then
        return false
    end
    if modeSwitchLock then
        return false
    end

    -- HARD LEVEL GATE SAFETY NET: Never permit AutoBone (<1975) or AutoKatakuri (<2075)
    if targetMode == "AutoBone" and Runtime.Level < LEVEL_GATES.AutoBone then
        local lockMsg = string.format("AutoBone locked: Lv %d < %d", Runtime.Level, LEVEL_GATES.AutoBone)
        targetMode = "AuraFarm"
        reason = reason and (reason .. " | " .. lockMsg) or lockMsg
    elseif targetMode == "AutoKatakuri" and Runtime.Level < LEVEL_GATES.AutoKatakuri then
        local lockMsg = string.format("AutoKatakuri locked: Lv %d < %d", Runtime.Level, LEVEL_GATES.AutoKatakuri)
        targetMode = "AuraFarm"
        reason = reason and (reason .. " | " .. lockMsg) or lockMsg
    end

    -- Gentle drift correction if already in targetMode
    if Runtime.CurrentMode == targetMode then
        Runtime.ModeReason = reason or Runtime.ModeReason
        setBananaToggle("Auto Load Script", false)
        enforceVolatileSafeGuard()
        if targetMode == "OFF" then
            if getBananaSetting("Start Farm") == true then
                setBananaToggle("Start Farm", false)
                stopBananaTween()
            end
        elseif targetMode == "EquipMelee" then
            local shopFlag = Runtime.NextIncompleteStyle and Runtime.NextIncompleteStyle.shopFlag
            if getBananaSetting("Start Farm") == true then setBananaToggle("Start Farm", false) end
            if getBananaSetting("Farm Material") == true then setBananaToggle("Farm Material", false) end
            if shopFlag then setBananaToggle(shopFlag, true) end
        elseif targetMode == "UnlockDragonTalon" then
            if getBananaSetting("Start Farm") == true then setBananaToggle("Start Farm", false) end
            if getBananaSetting("Farm Material") == true then setBananaToggle("Farm Material", false) end
            setBananaToggle("Dragon Talon", true)
        elseif targetMode == "UnlockGodhuman" then
            if getBananaSetting("Start Farm") == true then setBananaToggle("Start Farm", false) end
            if getBananaSetting("Farm Material") == true then setBananaToggle("Farm Material", false) end
            setBananaToggle("God Human", true)
        elseif targetMode == "TravelSea2" then
            if (os.clock() - Runtime.LastSeaTravelCallAt) >= 15 and canProceedWithServerChange("Travel Sea 2") then
                Runtime.LastSeaTravelCallAt = os.clock()
                getgenv().__KAITUN_TELEPORT_RESUME = true
                triggerBananaButton("Teleport New World")
            end
        elseif targetMode == "TravelSea3" then
            if (os.clock() - Runtime.LastSeaTravelCallAt) >= 15 and canProceedWithServerChange("Travel Sea 3") then
                Runtime.LastSeaTravelCallAt = os.clock()
                getgenv().__KAITUN_TELEPORT_RESUME = true
                setBananaToggle("Auto Third World", true)
                triggerBananaButton("Teleport Thid Sea")
            end
        elseif targetMode == "AuraFarm" then
            if getBananaSetting("Select Method Farm") ~= "Aura Farm" then
                setBananaValue("Select Method Farm", "Aura Farm")
            end
            if tonumber(getBananaSetting("Distance Farm Aura")) ~= 300 then
                setBananaValue("Distance Farm Aura", 300)
            end
            if getBananaSetting("Select Weapon") ~= "Melee" then
                setBananaValue("Select Weapon", "Melee")
            end
            local wantTradeBone = shouldAutoTradeBoneForFragments()
            if getBananaSetting("Auto Trade Bone") ~= wantTradeBone then
                setBananaToggle("Auto Trade Bone", wantTradeBone)
            end
            if getBananaSetting("Start Farm") ~= true then
                setBananaToggle("Start Farm", true)
            end
        elseif targetMode == "AutoBone" then
            if getBananaSetting("Select Weapon") ~= "Melee" then
                setBananaValue("Select Weapon", "Melee")
            end
            if getBananaSetting("Select Method Farm") ~= "Farm Bones" then
                setBananaValue("Select Method Farm", "Farm Bones")
            end
            if getBananaSetting("Auto Quest [Katakuri/Bone/Tyrant]") ~= true then
                setBananaToggle("Auto Quest [Katakuri/Bone/Tyrant]", true)
            end
            if getBananaSetting("Auto Trade Bone") ~= true then
                setBananaToggle("Auto Trade Bone", true)
            end
            if getBananaSetting("Start Farm") ~= true then
                setBananaToggle("Start Farm", true)
            end
        elseif targetMode == "AutoKatakuri" then
            if getBananaSetting("Select Weapon") ~= "Melee" then
                setBananaValue("Select Weapon", "Melee")
            end
            if getBananaSetting("Select Method Farm") ~= "Farm Katakuri" then
                setBananaValue("Select Method Farm", "Farm Katakuri")
            end
            if getBananaSetting("Auto Quest [Katakuri/Bone/Tyrant]") ~= true then
                setBananaToggle("Auto Quest [Katakuri/Bone/Tyrant]", true)
            end
            if getBananaSetting("Start Farm") ~= true then
                setBananaToggle("Start Farm", true)
            end
        elseif targetMode == "FarmMaterial" then
            local matName = Runtime.MissingMaterial and Runtime.MissingMaterial.name or nil
            if getBananaSetting("Select Weapon") ~= "Melee" then
                setBananaValue("Select Weapon", "Melee")
            end
            if matName and getBananaSetting("Select Material") ~= matName then
                setBananaValue("Select Material", matName)
            end
            if getBananaSetting("Farm Material") ~= true then
                setBananaToggle("Farm Material", true)
            end
            if getBananaSetting("Start Farm") == true then
                setBananaToggle("Start Farm", false)
            end
        elseif targetMode == "Kaitun" then
            applyKaitunProgressionFlags()
            local shouldLevelFarm = (getgenv().KaitunState.IdleFarmLevel == true) and (Runtime.Level < Runtime.MaxGrindLevel)
            if getBananaSetting("Select Method Farm") ~= "Level Farm" then
                setBananaValue("Select Method Farm", "Level Farm")
            end
            if getBananaSetting("Start Farm") ~= shouldLevelFarm then
                setBananaToggle("Start Farm", shouldLevelFarm)
            end
        end
        return true
    end

    modeSwitchLock = true
    local okSwitch, errSwitch = pcall(function()
        -- STEP 1: HARD DISABLE PREVIOUS MODE FIRST
        for _, flag in ipairs(MODE_SHUTDOWN_TOGGLES) do
            setBananaToggle(flag, false)
        end
        stopBananaTween()

        -- STEP 2: MANDATORY MUTUAL EXCLUSION SETTLE DELAY (0.5s - 1.0s)
        task.wait(0.8)

        enforceVolatileSafeGuard()

        if targetMode == "OFF" or not getgenv().KaitunState.EnableKaitun then
            Runtime.BaseKaitunActive = false
            Runtime.CurrentMode = "OFF"
            Runtime.ModeReason = reason or "Master Switch OFF"
            stopBananaTween()
            return
        end

        -- Common headless combat baseline
        setBananaToggle("Auto Load Script", false)
        setBananaValue("Select Weapon", "Melee")
        setBananaToggle("Auto Turn On Buso", true)
        setBananaToggle("Bring Mob", true)
        setBananaToggle("Attack No Animation ", true)
        setBananaToggle("Boost Fps", true)
        setBananaToggle("Remove Notifications", true)
        setBananaToggle("Tween Safe if have Items", hasTweenSafeItem(Runtime.VolatileItems))

        -- STEP 3: SET NEW MODE PARAMETERS -> STEP 4: ENABLE MAIN TOGGLE
        if targetMode == "EquipMelee" then
            Runtime.BaseKaitunActive = false
            local stTarget = Runtime.NextIncompleteStyle
            Runtime.EquipAttemptStyleId = stTarget and stTarget.id or nil
            Runtime.EquipAttemptStart = os.clock()
            if stTarget and stTarget.shopFlag then
                setBananaToggle(stTarget.shopFlag, true)
            end

        elseif targetMode == "UnlockDragonTalon" then
            Runtime.BaseKaitunActive = false
            Runtime.DragonTalonAttemptStart = os.clock()
            setBananaToggle("Dragon Talon", true)

        elseif targetMode == "UnlockGodhuman" then
            Runtime.BaseKaitunActive = false
            setBananaToggle("God Human", true)

        elseif targetMode == "TravelSea2" then
            Runtime.BaseKaitunActive = false
            if canProceedWithServerChange("Travel Sea 2") then
                Runtime.LastSeaTravelCallAt = os.clock()
                getgenv().__KAITUN_TELEPORT_RESUME = true
                triggerBananaButton("Teleport New World")
            end

        elseif targetMode == "TravelSea3" then
            Runtime.BaseKaitunActive = false
            if canProceedWithServerChange("Travel Sea 3") then
                Runtime.LastSeaTravelCallAt = os.clock()
                getgenv().__KAITUN_TELEPORT_RESUME = true
                setBananaToggle("Auto Third World", true)
                triggerBananaButton("Teleport Thid Sea")
            end

        elseif targetMode == "AuraFarm" then
            Runtime.BaseKaitunActive = false
            setBananaToggle("Auto Quest [Katakuri/Bone/Tyrant]", false)
            setBananaValue("Distance Farm Aura", 300)
            setBananaValue("Select Method Farm", "Aura Farm")
            setBananaToggle("Auto Trade Bone", shouldAutoTradeBoneForFragments())
            task.wait(0.15)
            setBananaToggle("Start Farm", true)

        elseif targetMode == "AutoBone" then
            Runtime.BaseKaitunActive = false
            setBananaValue("Select Method Farm", "Farm Bones")
            setBananaToggle("Auto Quest [Katakuri/Bone/Tyrant]", true)
            setBananaToggle("Auto Trade Bone", true)
            task.wait(0.15)
            setBananaToggle("Start Farm", true)

        elseif targetMode == "AutoKatakuri" then
            Runtime.BaseKaitunActive = false
            setBananaValue("Select Method Farm", "Farm Katakuri")
            setBananaToggle("Auto Quest [Katakuri/Bone/Tyrant]", true)
            setBananaToggle("Ignore Summon and Attack Katakuri", false)
            setBananaToggle("Summon Dough King", getgenv().KaitunState.AutoDoughKing == true)
            setBananaToggle("Attack Dough King", true)
            task.wait(0.15)
            setBananaToggle("Start Farm", true)

        elseif targetMode == "FarmMaterial" then
            Runtime.BaseKaitunActive = false
            local matName = Runtime.MissingMaterial and Runtime.MissingMaterial.name or "Dragon Scale"
            setBananaToggle("Start Farm", false)
            setBananaToggle("Auto Quest [Katakuri/Bone/Tyrant]", false)
            setBananaValue("Select Material", matName)
            task.wait(0.15)
            setBananaToggle("Farm Material", true)

        elseif targetMode == "Kaitun" then
            Runtime.BaseKaitunActive = true
            setBananaValue("Select Method Farm", "Level Farm")
            setBananaToggle("Auto Quest [Katakuri/Bone/Tyrant]", false)
            applyKaitunProgressionFlags()
            task.wait(0.15)
            local shouldLevelFarm = (getgenv().KaitunState.IdleFarmLevel == true) and (Runtime.Level < Runtime.MaxGrindLevel)
            setBananaToggle("Start Farm", shouldLevelFarm)
        end

        Runtime.CurrentMode = targetMode
        Runtime.ModeReason = reason or targetMode
    end)

    if not okSwitch then
        warn("[KaitunLevel] SetFarmMode error:", tostring(errSwitch))
    end
    modeSwitchLock = false
    if renderExclusiveCoreStatus then
        pcall(renderExclusiveCoreStatus)
    end
    return okSwitch
end

getgenv().SetFarmMode = SetFarmMode

-- ============================================================================
-- 7. MANUAL TAB CONTROLS (ALL ENGLISH • ENABLE KAITUN #1 • DISABLE RENDERING ON)
-- ============================================================================
-- #1 TOP OF MANUAL TAB: Master Enable Kaitun (Always ON at startup; forces hard stop when OFF)
ui:AddManualToggle(
    "Enable Kaitun (Master Switch)",
    "Always ON at startup. Turn OFF to immediately halt all Banana farming & movement.",
    getgenv().KaitunState.EnableKaitun,
    function(v)
        getgenv().KaitunState.EnableKaitun = v
        if not v then
            SetFarmMode("OFF", "Manual Master Switch OFF")
        end
    end
)

-- #2 Always-On Disable Rendering (Black Screen)
ui:AddManualToggle(
    "Disable Rendering (Black Screen)",
    "Always ON by default. Disables 3D GPU rendering with 'Kaitun Lizzarx' overlay.",
    getgenv().KaitunState.DisableRendering,
    function(v)
        getgenv().KaitunState.DisableRendering = v
        applyDisableRendering(v)
    end
)

-- #3 Automatic Sea 3 Godhuman Material-First & Mode Router (100% Autonomous)
ui:AddManualToggle(
    "Auto Mastery & Mode Router (Sea 3)",
    "Autonomous order: Dragon Talon (Bones) -> Godhuman Materials -> Mastery (Aura/Kata/Bone).",
    getgenv().KaitunState.AutoMasteryRouter,
    function(v)
        getgenv().KaitunState.AutoMasteryRouter = v
    end
)

ui:AddManualToggle(
    "Auto Godhuman & Style Rotation",
    "Rotates incomplete Melee styles (< 400 Mastery) and unlocks Godhuman when ready.",
    getgenv().KaitunState.AutoGodhuman,
    function(v)
        getgenv().KaitunState.AutoGodhuman = v
    end
)

ui:AddManualToggle(
    "Auto rip_indra (Priority #1)",
    "Enables Auto Summon Rip Indra, Auto Touch Pad Haki & Attack Rip Indra in Kaitun mode.",
    getgenv().KaitunState.AutoRipIndra,
    function(v)
        getgenv().KaitunState.AutoRipIndra = v
    end
)

ui:AddManualToggle(
    "Auto Dough King (If Missing Mirror)",
    "Enables Summon & Attack Dough King when rip_indra Stage >= 1 and Mirror Fractal == 0.",
    getgenv().KaitunState.AutoDoughKing,
    function(v)
        getgenv().KaitunState.AutoDoughKing = v
    end
)

ui:AddManualToggle(
    "Auto Mirage & Pull Lever",
    "Enables Auto Find Mirage, Auto Pull Lever & Auto Turn On V3 Near Door when eligible.",
    getgenv().KaitunState.AutoMirageLever,
    function(v)
        getgenv().KaitunState.AutoMirageLever = v
    end
)

ui:AddManualToggle(
    "Auto Race V2 / V3",
    "Enables Banana Auto Upgrade Race V2-V3 (Alchemist & Wenlocktoad).",
    getgenv().KaitunState.AutoRaceV3,
    function(v)
        getgenv().KaitunState.AutoRaceV3 = v
    end
)

ui:AddManualToggle(
    "Volatile Item SafeZone & Hop Guard",
    "Holds all server hops and enables Tween Safe when holding Chalice, Keys, Flowers, or Fist.",
    getgenv().KaitunState.SafeZoneChalice,
    function(v)
        getgenv().KaitunState.SafeZoneChalice = v
    end
)

ui:AddManualToggle(
    "Auto CDK & Skull Guitar (Kaitun Mode)",
    "Enables Auto CDK (Lv 2200+) and Auto Soul Guitar (Lv 2300+) in Kaitun mode.",
    getgenv().KaitunState.AutoItems,
    function(v)
        getgenv().KaitunState.AutoItems = v
    end
)

ui:AddManualToggle(
    "Base Kaitun Level Farm (When Idle)",
    "Allows 'Level Farm' in Kaitun mode while Level < Max Grind Cap.",
    getgenv().KaitunState.IdleFarmLevel,
    function(v)
        getgenv().KaitunState.IdleFarmLevel = v
    end
)

ui:AddManualToggle(
    "Auto Buy Fruit Sniper",
    "Enables Banana Fruit Sniper Shop & Auto Store Fruit.",
    getgenv().KaitunState.AutoBuyFruits,
    function(v)
        getgenv().KaitunState.AutoBuyFruits = v
    end
)

ui:AddManualToggle(
    "Auto Execute on Teleport",
    "Re-executes Kaitun Level automatically across sea travels & server hops.",
    getgenv().KaitunState.AutoExecute,
    function(v)
        getgenv().KaitunState.AutoExecute = v
        getgenv().AUTO_REEXEC_KAITUN = v
    end
)

ui:AddManualToggle(
    "Discord Webhook (Every 5 Minutes)",
    "Posts live Kaitun Level status & active mode summary to Discord.",
    getgenv().KaitunState.WebhookEnabled,
    function(v)
        getgenv().KaitunState.WebhookEnabled = v
    end
)

ui:AddManualToggle(
    "Island & Event Tracker ESP",
    "Displays live distance & Mirage Day/Night ETA markers in Sea 2 & Sea 3.",
    getgenv().KaitunState.Tracker,
    function(v)
        getgenv().KaitunState.Tracker = v
    end
)

ui:AddInputAction("Join JobId", "Paste target JobId here...", "Join", function(jobId)
    local clean = string.gsub(tostring(jobId or ""), "%s+", "")
    if clean == "" then return end
    if not canProceedWithServerChange("Join JobId") then
        return
    end
    if isBananaOptionsReady() then
        setBananaValue("Input JobId Normal And JobId BananaCat", clean)
        task.wait(0.1)
        triggerBananaButton("Join JobId")
    end
end)

-- ============================================================================
-- 8. FORMATTING HELPERS & EXCLUSIVE CORE STATUS RENDERER
-- ============================================================================
local function formatCompactNumber(n)
    local num = tonumber(n) or 0
    if num >= 1e9 then
        return string.format("%.2fB", num / 1e9)
    elseif num >= 1e6 then
        return string.format("%.2fM", num / 1e6)
    elseif num >= 1e3 then
        return string.format("%.1fK", num / 1e3)
    end
    return tostring(math.floor(num))
end

renderExclusiveCoreStatus = function()
    local st = getgenv().KaitunState
    local hasVolatile = (#Runtime.VolatileItems > 0)

    local goalPart
    local baseStr = Runtime.BaseKaitunActive and "ON" or "OFF"
    local mode = Runtime.CurrentMode
    local primaryText
    local isAutonomousGH = st.AutoMasteryRouter and (Runtime.Level >= 1500) and (not Runtime.HasGodhuman)

    if not st.EnableKaitun or mode == "OFF" then
        primaryText = string.format("Lv. %d/%d | Mode: STOPPED (Master OFF) | Base Kaitun: OFF", Runtime.Level, Runtime.MaxGrindLevel)
    elseif isAutonomousGH then
        local heldName = Runtime.EquippedMelee or Runtime.FocusMeleeName or "Melee"
        local heldMas = Runtime.EquippedMelee and Runtime.EquippedMeleeMastery or Runtime.FocusMeleeMastery or 0
        local holdStr = string.format("%s (%d/400)", tostring(heldName), tonumber(heldMas) or 0)
        local modeDesc = (mode == "AuraFarm" and "AuraFarm")
            or (mode == "UnlockDragonTalon" and "Unlocking Dragon Talon")
            or (mode == "UnlockGodhuman" and "Unlocking Godhuman")
            or (mode == "TravelSea2" and "Travel -> Sea 2")
            or (mode == "TravelSea3" and "Travel -> Sea 3")
            or tostring(mode)
        local stageTag = (Runtime.GateStageName ~= "" and Runtime.GateStageName) or "Godhuman"
        local gateSuffix = (Runtime.GateBlockReason ~= "") and (" | " .. Runtime.GateBlockReason) or ""

        if mode == "EquipMelee" and Runtime.NextIncompleteStyle then
            primaryText = string.format(
                "Godhuman [Mastery Cap <400] | Switching %s -> %s (%d/400)%s | Base Kaitun: %s",
                holdStr,
                Runtime.NextIncompleteStyle.display,
                Runtime.NextIncompleteStyle.mastery,
                gateSuffix,
                baseStr
            )
        elseif mode == "FarmMaterial" and Runtime.MissingMaterial then
            local mm = Runtime.MissingMaterial
            primaryText = string.format(
                "Godhuman [%s] | Farming: %s (%d/%d) | Holding: %s%s | Base Kaitun: %s",
                stageTag,
                mm.name,
                mm.have,
                mm.required,
                holdStr,
                gateSuffix,
                baseStr
            )
        else
            primaryText = string.format(
                "Godhuman [%s] | Mode: %s | Holding: %s%s | Base Kaitun: %s",
                stageTag,
                modeDesc,
                holdStr,
                gateSuffix,
                baseStr
            )
        end
    else
        if not Runtime.HasGodhuman then
            goalPart = string.format(
                "Godhuman (%s %d/400 • %d/9)",
                tostring(Runtime.FocusMeleeName),
                tonumber(Runtime.FocusMeleeMastery) or 0,
                tonumber(Runtime.StylesReadyCount) or 0
            )
        elseif isSea3() and not Runtime.PulledLever then
            if Runtime.V4Stage == 0 then
                goalPart = "Pull Lever (Need rip_indra Stage 1+)"
            elseif Runtime.MirrorCount == 0 then
                goalPart = "Pull Lever (Need Mirror Fractal x0)"
            else
                goalPart = string.format("Pull Lever (Mirage Ready • Stage %d)", Runtime.V4Stage)
            end
        else
            goalPart = string.format(
                "Lv. %d/%d (GH Mas %d)",
                Runtime.Level,
                Runtime.MaxGrindLevel,
                Runtime.GodhumanMastery
            )
        end

        local modePart
        if mode == "AuraFarm" then
            local dist = tonumber(getBananaSetting("Distance Farm Aura")) or 300
            modePart = string.format("Aura Farm (Distance: %d)", dist)
        elseif mode == "AutoBone" then
            modePart = string.format("AutoBone (Bones: %d)", Runtime.Bones)
        elseif mode == "AutoKatakuri" then
            modePart = string.format("AutoKatakuri (Mirror: x%d)", Runtime.MirrorCount)
        elseif mode == "FarmMaterial" then
            local mm = Runtime.MissingMaterial
            modePart = mm and string.format("FarmMaterial (%s %d/%d)", mm.name, mm.have, mm.required) or "FarmMaterial"
        elseif mode == "Kaitun" then
            modePart = "Kaitun (Level / Progression)"
        else
            modePart = tostring(mode)
        end
        primaryText = string.format("%s | Active: %s | Base Kaitun: %s", goalPart, modePart, baseStr)
    end

    local tone = "normal"

    if not st.EnableKaitun or mode == "OFF" then
        tone = "danger"
    elseif hasVolatile or Runtime.HopAlertMessage ~= "" then
        local volStr = hasVolatile and table.concat(Runtime.VolatileItems, ", ") or Runtime.HopAlertMessage
        primaryText = string.format("[HOLD HOP: %s] %s", volStr, primaryText)
        tone = "warn"
    elseif mode ~= "Kaitun" and mode ~= "INIT" then
        tone = "ok"
    end

    ui:SetHeroTitle(primaryText, tone)

    -- Live verified internal flags readout from getgenv().Settings
    if not isBananaOptionsReady() then
        ui:SetActiveFlags("Active Flags: Loading Banana Cat Hub V2 headless Options...")
        return
    end

    local flagParts = {
        "Start Farm=" .. (getBananaSetting("Start Farm") == true and "ON" or "OFF"),
        string.format("Method=%q", tostring(getBananaSetting("Select Method Farm") or "None")),
        "AuraDist=" .. tostring(getBananaSetting("Distance Farm Aura") or 300),
        "Weapon=" .. tostring(getBananaSetting("Select Weapon") or "Melee"),
    }

    if getBananaSetting("Farm Material") == true then
        table.insert(flagParts, "FarmMaterial=" .. tostring(getBananaSetting("Select Material") or "?"))
    end
    if getBananaSetting("Auto Quest [Katakuri/Bone/Tyrant]") == true then
        table.insert(flagParts, "AutoQuest=ON")
    end
    if getBananaSetting("Auto Trade Bone") == true then
        table.insert(flagParts, "TradeBone=ON")
    end
    if getBananaSetting("Attack Rip Indra") == true then
        table.insert(flagParts, "RipIndra=ON")
    end
    if getBananaSetting("Attack Dough King") == true then
        table.insert(flagParts, "DoughKing=ON")
    end
    if getBananaSetting("Auto Pull Lever") == true then
        table.insert(flagParts, "PullLever=ON")
    end
    if getBananaSetting("Auto CDK") == true then
        table.insert(flagParts, "AutoCDK=ON")
    end
    if getBananaSetting("Auto Soul Guitar") == true then
        table.insert(flagParts, "AutoSG=ON")
    end
    if hasVolatile then
        table.insert(flagParts, "HopGuard=HOLD")
    end

    ui:SetActiveFlags("Active Flags: " .. table.concat(flagParts, " • "))
end

-- ============================================================================
-- 9. ROUTING ENGINE & LIVE TELEMETRY LOOP
-- ============================================================================
-- Sea-grouped Godhuman materials (Sea 3 materials first when in Sea 3; Sea 2 materials grouped together)
local GODHUMAN_MATERIALS = {
    { name = "Dragon Scale",   required = 10, sea = 3 },
    { name = "Fish Tail",      required = 20, sea = 3 },
    { name = "Mystic Droplet", required = 10, sea = 2 },
    { name = "Magma Ore",      required = 20, sea = 2 },
}

local function getCurrentSeaNumber()
    if isSea3() then return 3 end
    if isSea2() then return 2 end
    if isSea1() then return 1 end
    return 0
end

local function selectNextMissingGodhumanMaterial(itemsTable)
    local curSea = getCurrentSeaNumber()
    local fallbackCrossSea = nil
    for _, mat in ipairs(GODHUMAN_MATERIALS) do
        local mItem = itemsTable[mat.name]
        local have = (mItem and mItem.Owned and tonumber(mItem.Count)) or 0
        if have < mat.required then
            local entry = { name = mat.name, have = have, required = mat.required, sea = mat.sea }
            if mat.sea == curSea then
                return entry
            elseif not fallbackCrossSea then
                fallbackCrossSea = entry
            end
        end
    end
    return fallbackCrossSea
end

local function selectPriorityIncompleteStyle(styleMasteries, beli, frags)
    local now = os.clock()
    local function isAvailable(id)
        local cd = Runtime.StyleEquipCooldowns[id]
        return (not cd) or (now >= cd)
    end

    local blockNotes = {}
    local function addBlockNote(msg)
        if msg and msg ~= "" then
            for _, existing in ipairs(blockNotes) do
                if existing == msg then return end
            end
            table.insert(blockNotes, msg)
        end
    end

    -- Pass 1 (Mastery Cap Gate <400): Already owned fighting styles with Mastery < 400
    -- Strictly prioritizes V1 Base styles (Dark Step, Electric, Water Kung Fu, Dragon Breath) BEFORE V2 styles!
    for _, stInfo in ipairs(FIGHTING_STYLES) do
        if stInfo.v1 then
            local sm = styleMasteries[stInfo.id]
            if sm and sm.Owned and sm.Mastery < 400 and isAvailable(stInfo.id) then
                return { id = stInfo.id, display = stInfo.display, mastery = sm.Mastery, shopFlag = stInfo.shopFlag, owned = true }, ""
            end
        end
    end
    for _, stInfo in ipairs(FIGHTING_STYLES) do
        if not stInfo.v1 then
            local sm = styleMasteries[stInfo.id]
            if sm and sm.Owned and sm.Mastery < 400 and isAvailable(stInfo.id) then
                return { id = stInfo.id, display = stInfo.display, mastery = sm.Mastery, shopFlag = stInfo.shopFlag, owned = true }, ""
            end
        end
    end

    -- Pass 2 (Resource Gate — V1 Unlocks): Unowned V1 fighting styles affordable right now
    for _, stInfo in ipairs(FIGHTING_STYLES) do
        if stInfo.v1 then
            local sm = styleMasteries[stInfo.id]
            local spec = STYLE_GATE_SPECS[stInfo.id]
            if sm and (not sm.Owned) and spec then
                local okBeli = (beli >= spec.beli)
                local okFrags = (frags >= spec.frags)
                if okBeli and okFrags then
                    if isAvailable(stInfo.id) then
                        return { id = stInfo.id, display = stInfo.display, mastery = 0, shopFlag = stInfo.shopFlag, owned = false }, ""
                    end
                else
                    if not okFrags and spec.frags > 0 then
                        addBlockNote(string.format("Need %s (%d/%dF)", stInfo.display, frags, spec.frags))
                    elseif not okBeli and spec.beli > 0 then
                        addBlockNote(string.format("Need %s ($%s/$%s)", stInfo.display, formatCompactNumber(beli), formatCompactNumber(spec.beli)))
                    end
                end
            end
        end
    end

    -- Pass 3 (Prerequisite + Sea + Resource Gate — V2 Unlocks)
    local allV1At300 = true
    for _, id in ipairs({ "Black Leg", "Electro", "Fishman Karate", "Dragon Claw" }) do
        local sm = styleMasteries[id]
        if not (sm and sm.Owned and sm.Mastery >= 300) then
            allV1At300 = false
            break
        end
    end

    -- 3a) Superhuman: All 4 V1 >= 300 Mastery + 3M Beli
    if not (styleMasteries["Superhuman"] and styleMasteries["Superhuman"].Owned) then
        if allV1At300 then
            if beli >= 3000000 then
                if isAvailable("Superhuman") then
                    return { id = "Superhuman", display = "Superhuman", mastery = 0, shopFlag = "SuperHuman", owned = false }, ""
                end
            else
                addBlockNote(string.format("Need Superhuman ($%s/$3.00M)", formatCompactNumber(beli)))
            end
        end
    end

    -- 3b) Electric Claw: Electric >= 400 + Sea 3 (Floating Turtle) + 3M Beli + 5,000F
    if not (styleMasteries["Electric Claw"] and styleMasteries["Electric Claw"].Owned) then
        local eMas = (styleMasteries["Electro"] and styleMasteries["Electro"].Owned and styleMasteries["Electro"].Mastery) or 0
        if eMas >= 400 then
            if beli >= 3000000 and frags >= 5000 then
                if isAvailable("Electric Claw") then
                    return { id = "Electric Claw", display = "Electric Claw", mastery = 0, shopFlag = "Electric Claw", owned = false, reqSea = 3 }, ""
                end
            else
                if frags < 5000 then addBlockNote(string.format("Need Electric Claw (%d/5000F)", frags)) end
                if beli < 3000000 then addBlockNote(string.format("Need Electric Claw ($%s/$3.00M)", formatCompactNumber(beli))) end
            end
        end
    end

    -- 3c) Death Step: Dark Step >= 400 + Library Key / Door Open (Sea 2) + 2.5M Beli + 5,000F
    if not (styleMasteries["Death Step"] and styleMasteries["Death Step"].Owned) then
        local dsReqMas = (styleMasteries["Black Leg"] and styleMasteries["Black Leg"].Owned and styleMasteries["Black Leg"].Mastery) or 0
        if dsReqMas >= 400 then
            local hasKeyOrDoor = Runtime.DeathStepDoorOpen or Runtime.HoldingLibraryKey
            if hasKeyOrDoor then
                if beli >= 2500000 and frags >= 5000 then
                    if isAvailable("Death Step") then
                        return { id = "Death Step", display = "Death Step", mastery = 0, shopFlag = "Death Step", owned = false, reqSea = 2 }, ""
                    end
                else
                    if frags < 5000 then addBlockNote(string.format("Need Death Step (%d/5000F)", frags)) end
                    if beli < 2500000 then addBlockNote(string.format("Need Death Step ($%s/$2.50M)", formatCompactNumber(beli))) end
                end
            else
                addBlockNote("Death Step locked: Need Library Key (Sea 2)")
            end
        end
    end

    -- 3d) Sharkman Karate: Water Kung Fu >= 400 + Water Key / Given (Sea 2) + 2.5M Beli + 5,000F
    if not (styleMasteries["Sharkman Karate"] and styleMasteries["Sharkman Karate"].Owned) then
        local wkMas = (styleMasteries["Fishman Karate"] and styleMasteries["Fishman Karate"].Owned and styleMasteries["Fishman Karate"].Mastery) or 0
        if wkMas >= 400 then
            local hasKeyOrGiven = Runtime.SharkmanGivenKey or Runtime.HoldingWaterKey
            if hasKeyOrGiven then
                if beli >= 2500000 and frags >= 5000 then
                    if isAvailable("Sharkman Karate") then
                        return { id = "Sharkman Karate", display = "Sharkman Karate", mastery = 0, shopFlag = "Sharkman Karate", owned = false, reqSea = 2 }, ""
                    end
                else
                    if frags < 5000 then addBlockNote(string.format("Need Sharkman (%d/5000F)", frags)) end
                    if beli < 2500000 then addBlockNote(string.format("Need Sharkman ($%s/$2.50M)", formatCompactNumber(beli))) end
                end
            else
                addBlockNote("Sharkman locked: Need Water Key (Sea 2)")
            end
        end
    end

    return nil, table.concat(blockNotes, " • ")
end

local function updateModeTimeouts()
    local now = os.clock()
    if Runtime.CurrentMode == "EquipMelee" and Runtime.EquipAttemptStyleId then
        if Runtime.EquippedMeleeCanonical == Runtime.EquipAttemptStyleId then
            Runtime.EquipAttemptStyleId = nil
        elseif (now - Runtime.EquipAttemptStart) > 45 then
            Runtime.StyleEquipCooldowns[Runtime.EquipAttemptStyleId] = now + 180
            warn("[KaitunLevel] EquipMelee timeout for " .. tostring(Runtime.EquipAttemptStyleId) .. " — cooling down 180s.")
            Runtime.EquipAttemptStyleId = nil
        end
    elseif Runtime.CurrentMode == "UnlockDragonTalon" then
        if Runtime.HasDragonTalon then
            Runtime.DragonTalonRetryAfter = 0
        elseif (not Runtime.HoldingFireEssence) and (now - Runtime.DragonTalonAttemptStart) > 45 then
            Runtime.DragonTalonRetryAfter = now + 180
        end
    end
end

-- GATE 5: Mastery Cap Gate (< 400)
local function checkMasteryCapGate()
    local st = getgenv().KaitunState
    if not st.AutoGodhuman or Runtime.HasGodhuman then return false, nil end
    local target = Runtime.NextIncompleteStyle
    if not target then return false, nil end

    -- Force immediate rotation whenever no melee is held OR equipped melee Mastery >= 400!
    if (not Runtime.EquippedMelee) or (Runtime.EquippedMeleeMastery >= 400 and Runtime.EquippedMeleeCanonical ~= target.id) then
        return true, target
    end
    return false, nil
end

-- STRICT 6-STAGE PREREQUISITE GATE PIPELINE
-- Order: 1. Sea Gate -> 2. Level Gate -> 3. Resource Gate -> 4. Prerequisite Gate -> 5. Mastery Cap Gate -> 6. Fallback Gate
local function evaluateFireEssenceDragonTalonGates()
    if Runtime.HasDragonTalon then
        return false, nil, nil
    end

    local reasons = {}

    -- Prerequisite Gate: Must own Dragon Breath AND have Dragon Breath >= 400 Mastery
    if not Runtime.DragonBreathOwned then
        if Runtime.Fragments < 1500 then
            table.insert(reasons, string.format("Need Dragon Breath (%d/1500F)", Runtime.Fragments))
        else
            table.insert(reasons, "Need Buy Dragon Breath (1500F Ready)")
        end
    elseif Runtime.DragonBreathMastery < 400 then
        table.insert(reasons, string.format("Need Dragon Breath 400 Mas (%d/400)", Runtime.DragonBreathMastery))
    end

    -- Level Gate: Haunted Castle Reborn Skeleton quest requires Level >= 1975
    local levelOk = (Runtime.Level >= LEVEL_GATES.AutoBone)
    if not levelOk then
        table.insert(reasons, string.format("AutoBone locked: Lv %d < %d", Runtime.Level, LEVEL_GATES.AutoBone))
    end

    -- Resource Gate orientation for Dragon Talon purchase ($3M + 5,000F)
    local hasTalonCurrency = (Runtime.Fragments >= 5000 and Runtime.Beli >= 3000000)
    local currencyNote = nil
    if not hasTalonCurrency then
        local cParts = {}
        if Runtime.Fragments < 5000 then
            table.insert(cParts, string.format("Need Fragments (%d/5000F)", Runtime.Fragments))
        end
        if Runtime.Beli < 3000000 then
            table.insert(cParts, string.format("Need Beli ($%s/$3.00M)", formatCompactNumber(Runtime.Beli)))
        end
        currencyNote = table.concat(cParts, ", ")
    end

    -- Only enter Fire Essence / Dragon Talon branch if Level >= 1975 AND Dragon Breath Owned >= 400 Mastery!
    if (not Runtime.DragonBreathOwned) or (Runtime.DragonBreathMastery < 400) or (not levelOk) then
        return false, nil, table.concat(reasons, " | ")
    end

    -- Sea Gate: Dragon Talon / Uzoth / Death King are in Sea 3
    if not isSea3() then
        if canProceedWithServerChange("Travel Sea 3 for Dragon Talon") then
            return true, "TravelSea3", "Step 1: Travel Sea 3 (Fire Essence / Dragon Talon)"
        end
        return false, nil, "Hold Sea 3 Travel (Volatile Item)"
    end

    -- Ready to turn in Fire Essence / buy Dragon Talon at Uzoth ONLY when resources are met (or holding Fire Essence to hand to Uzoth)
    if Runtime.HoldingFireEssence then
        if hasTalonCurrency then
            return true, "UnlockDragonTalon", "Step 1: Turning in Fire Essence & Buying Dragon Talon"
        else
            -- Hand Fire Essence to Uzoth once (unlocks permanent access), then avoid idling if currency is missing
            if os.clock() >= Runtime.DragonTalonRetryAfter then
                return true, "UnlockDragonTalon", "Step 1: Handing Fire Essence to Uzoth (" .. tostring(currencyNote) .. ")"
            end
            return false, nil, "Fire Essence given | " .. tostring(currencyNote)
        end
    end

    if hasTalonCurrency and os.clock() >= Runtime.DragonTalonRetryAfter then
        return true, "UnlockDragonTalon", "Step 1: Checking Uzoth Dragon Talon Unlock"
    end

    -- Eligible to hunt Fire Essence via AutoBone (Lv >= 1975 + Dragon Breath >= 400 + Sea 3); also earns Bones/Fragments/Beli
    local huntNote = currencyNote and ("Hunting Fire Essence • " .. currencyNote) or "Hunting Fire Essence (AutoBone + Trade)"
    return true, "AutoBone", huntNote
end

local function chooseDesiredMode()
    local st = getgenv().KaitunState
    Runtime.GateBlockReason = ""
    Runtime.GateStageName = ""

    if not st.EnableKaitun then
        return "OFF", "Master Switch OFF"
    end

    --Autonomous 6-Gate Godhuman Pipeline (Sea 3 Progression Lv >= 1500)
    if st.AutoMasteryRouter and (Runtime.Level >= LEVEL_GATES.Sea3) and (not Runtime.HasGodhuman) then
        local gateNotes = {}
        local seenNotes = {}
        local function pushGateNote(n)
            if not n or n == "" then return end
            for part in string.gmatch(n, "([^|•]+)") do
                local clean = string.gsub(string.gsub(part, "^%s+", ""), "%s+$", "")
                if clean ~= "" and not seenNotes[clean] then
                    seenNotes[clean] = true
                    table.insert(gateNotes, clean)
                end
            end
        end

        -- ====================================================================
        -- GATE 5 (PRE-TICK ENFORCEMENT): MASTERY CAP GATE (< 400)
        -- Immediately rotate off any equipped melee at >= 400 Mastery (e.g., Water Kung Fu 588/400)
        -- ====================================================================
        local mustRotateMelee, rotateTarget = checkMasteryCapGate()
        if mustRotateMelee and rotateTarget then
            pushGateNote(Runtime.StyleUnlockBlockNote)
            -- Sea Gate check for V2 shop NPCs that live in a specific Sea (e.g. Death Step/Sharkman in Sea 2, Electric Claw in Sea 3)
            local curSea = getCurrentSeaNumber()
            if (not rotateTarget.owned) and rotateTarget.reqSea and rotateTarget.reqSea ~= curSea then
                if rotateTarget.reqSea == 2 and canProceedWithServerChange("Travel Sea 2 to buy " .. rotateTarget.display) then
                    Runtime.GateStageName = "Sea Gate -> Buy " .. rotateTarget.display
                    return "TravelSea2", "Sea Gate: Travel Sea 2 -> Buy " .. rotateTarget.display
                elseif rotateTarget.reqSea == 3 and canProceedWithServerChange("Travel Sea 3 to buy " .. rotateTarget.display) then
                    Runtime.GateStageName = "Sea Gate -> Buy " .. rotateTarget.display
                    return "TravelSea3", "Sea Gate: Travel Sea 3 -> Buy " .. rotateTarget.display
                end
            else
                Runtime.GateStageName = "Mastery Cap <400"
                Runtime.GateBlockReason = table.concat(gateNotes, " | ")
                return "EquipMelee", string.format("Rotate >=400 Melee -> %s (%d/400)", rotateTarget.display, rotateTarget.mastery)
            end
        end

        -- ====================================================================
        -- STEP 1: FIRE ESSENCE & DRAGON TALON (GATED BY SEA + LV >= 1975 + DRAGON BREATH >= 400 + RESOURCES)
        -- ====================================================================
        if not Runtime.HasDragonTalon then
            local feEligible, feMode, feNote = evaluateFireEssenceDragonTalonGates()
            if feEligible and feMode then
                Runtime.GateStageName = "Step 1: Fire Essence"
                Runtime.GateBlockReason = feNote or ""
                return feMode, feNote
            else
                pushGateNote(feNote)
            end
        end

        pushGateNote(Runtime.StyleUnlockBlockNote)

        -- ====================================================================
        -- STEP 2: GODHUMAN MATERIALS (SEA GATE + MASTERY CAP <400 DISCIPLINE)
        -- Only run cross-sea / dedicated FarmMaterial when either:
        --   a) Holding an incomplete <400 Melee (so every material kill grants Mastery XP), OR
        --   b) Dragon Talon is already unlocked / current Sea matches material while grinding
        -- ====================================================================
        local holdingUnder400 = Runtime.EquippedMelee and (Runtime.EquippedMeleeMastery < 400)
        if Runtime.MissingMaterial and Runtime.HasDragonTalon and holdingUnder400 then
            local mm = Runtime.MissingMaterial
            local curSea = getCurrentSeaNumber()
            -- Sea Gate: never run FarmMaterial for a Sea 2 item while in Sea 3 (or vice versa) without Sea Travel first!
            if mm.sea ~= curSea then
                -- Only cross-sea travel for materials once Sea 3 materials are done & level/prereqs justify leaving Sea 3, or Dragon Talon is done
                if Runtime.HasDragonTalon then
                    if mm.sea == 2 and canProceedWithServerChange("Travel Sea 2 for " .. mm.name) then
                        Runtime.GateStageName = "Step 2: Sea Gate (Sea 2)"
                        Runtime.GateBlockReason = table.concat(gateNotes, " | ")
                        return "TravelSea2", string.format("Sea Gate: Travel Sea 2 -> %s (%d/%d)", mm.name, mm.have, mm.required)
                    elseif mm.sea == 3 and canProceedWithServerChange("Travel Sea 3 for " .. mm.name) then
                        Runtime.GateStageName = "Step 2: Sea Gate (Sea 3)"
                        Runtime.GateBlockReason = table.concat(gateNotes, " | ")
                        return "TravelSea3", string.format("Sea Gate: Travel Sea 3 -> %s (%d/%d)", mm.name, mm.have, mm.required)
                    end
                end
            else
                Runtime.GateStageName = "Step 2: Material"
                Runtime.GateBlockReason = table.concat(gateNotes, " | ")
                return "FarmMaterial", string.format("Step 2: Material %s (%d/%d)", mm.name, mm.have, mm.required)
            end
        end

        -- Sea Gate: Ensure we are back in Sea 3 for high-EXP Level / Mastery / Endgame farming
        if not isSea3() then
            if canProceedWithServerChange("Return to Sea 3") then
                Runtime.GateStageName = "Sea Gate -> Sea 3"
                return "TravelSea3", "Sea Gate: Return to Sea 3"
            end
        end

        -- ====================================================================
        -- STEP 3 & GATE 6 (FALLBACK GATE): MASTERY / LEVEL / CURRENCY GRIND
        -- Strictly respects Level Gates: AutoBone >= 1975, AutoKatakuri >= 2075; otherwise AuraFarm (300)
        -- ====================================================================
        if Runtime.StylesReadyCount < 9 then
            Runtime.GateStageName = string.format("Mastery %d/9", Runtime.StylesReadyCount)
            Runtime.GateBlockReason = table.concat(gateNotes, " | ")

            if Runtime.Level < Runtime.MaxGrindLevel then
                return "AuraFarm", string.format("AuraFarm (Lv %d/%d)", Runtime.Level, Runtime.MaxGrindLevel)
            end

            -- Level >= MaxGrindLevel (2800): check Level Gates for Katakuri (2075) & AutoBone (1975)
            if (Runtime.MirrorCount == 0 or (not Runtime.HasSpikeyTrident)) and isSea3() and Runtime.Level >= LEVEL_GATES.AutoKatakuri then
                return "AutoKatakuri", "Step 3: Max Lv -> AutoKatakuri"
            elseif isSea3() and Runtime.Level >= LEVEL_GATES.AutoBone then
                return "AutoBone", "Step 3: Max Lv -> AutoBone"
            else
                return "AuraFarm", "Fallback Gate -> AuraFarm"
            end
        end

        -- Check if any cross-sea Godhuman material is still missing before Step 4
        if Runtime.MissingMaterial then
            local mm = Runtime.MissingMaterial
            local curSea = getCurrentSeaNumber()
            if mm.sea ~= curSea then
                if mm.sea == 2 and canProceedWithServerChange("Travel Sea 2 for " .. mm.name) then
                    Runtime.GateStageName = "Step 2: Sea Gate (Sea 2)"
                    return "TravelSea2", string.format("Sea Gate: Travel Sea 2 -> %s (%d/%d)", mm.name, mm.have, mm.required)
                elseif mm.sea == 3 and canProceedWithServerChange("Travel Sea 3 for " .. mm.name) then
                    Runtime.GateStageName = "Step 2: Sea Gate (Sea 3)"
                    return "TravelSea3", string.format("Sea Gate: Travel Sea 3 -> %s (%d/%d)", mm.name, mm.have, mm.required)
                end
            else
                Runtime.GateStageName = "Step 2: Material"
                return "FarmMaterial", string.format("Step 2: Material %s (%d/%d)", mm.name, mm.have, mm.required)
            end
        end

        -- ====================================================================
        -- STEP 4: BUY GODHUMAN (RESOURCE GATE: $5M BELI + 5,000 FRAGMENTS)
        -- ====================================================================
        if Runtime.Beli < 5000000 or Runtime.Fragments < 5000 then
            local missCur = {}
            if Runtime.Beli < 5000000 then
                table.insert(missCur, string.format("Need Beli ($%s/$5.00M)", formatCompactNumber(Runtime.Beli)))
            end
            if Runtime.Fragments < 5000 then
                table.insert(missCur, string.format("Need Fragments (%d/5000F)", Runtime.Fragments))
            end
            Runtime.GateStageName = "Step 4: Resource Gate"
            Runtime.GateBlockReason = table.concat(missCur, " • ")
            if isSea3() and Runtime.Level >= LEVEL_GATES.AutoBone then
                return "AutoBone", "Step 4: Farming Beli/Fragments (AutoBone)"
            end
            return "AuraFarm", "Step 4: Fallback AuraFarm for Beli/Level"
        end

        Runtime.GateStageName = "Step 4: Buy Godhuman"
        return "UnlockGodhuman", "Step 4: Buying Godhuman at Ancient Monk"
    end

    return "Kaitun", "Standard Kaitun Progression"
end

task.spawn(function()
    while isSessionAlive(ui) do
        pcall(function()
            -- Keep all Banana GUIs strictly hidden every cycle
            for _, root in ipairs({ (gethui and gethui()), CoreGui, lp:FindFirstChild("PlayerGui") }) do
                if root then
                    for _, sg in ipairs(root:GetChildren()) do
                        inspectAndGuardGui(sg)
                    end
                end
            end

            local data = lp:FindFirstChild("Data")
            local lvl = data and data:FindFirstChild("Level") and tonumber(data.Level.Value) or 0
            local race = data and data:FindFirstChild("Race") and tostring(data.Race.Value) or "Unknown"
            local beli = data and data:FindFirstChild("Beli") and tonumber(data.Beli.Value) or 0
            local frags = data and data:FindFirstChild("Fragments") and tonumber(data.Fragments.Value) or 0

            local okDoor, door = pcall(function() return CommF:InvokeServer("CheckTempleDoor") end)
            local pulled = (okDoor and door == true)

            local okV3, v3Res = pcall(function() return CommF:InvokeServer("Wenlocktoad", "1") end)
            local isV3 = (okV3 and v3Res == -2)

            local okV4, stageRes = pcall(function() return CommF:InvokeServer("RaceV4Progress", "Check") end)
            local stage = (okV4 and tonumber(stageRes)) or 0

            local snap = readAuthoritativeSnapshot()
            Runtime.VolatileItems = snap.VolatileList
            enforceVolatileSafeGuard()

            local okGH, ghRemote = pcall(function() return CommF:InvokeServer("BuyGodhuman", true) end)
            local ghEntry = snap.Melees["Godhuman"] or snap.Items["Godhuman"]
            local hasGH = (ghEntry and ghEntry.Owned == true) or (okGH and (ghRemote == 1 or ghRemote == true))
            local ghMas = (ghEntry and tonumber(ghEntry.Mastery)) or 0
            if snap.EquippedMelee == "Godhuman" then
                ghMas = math.max(ghMas, snap.EquippedMeleeMastery)
            end

            -- Evaluate all 9 required fighting styles for Godhuman
            local readyCount = 0
            local v1ReadyCount = 0
            local lowestV1Text = nil
            local nextIncomplete = nil
            local styleMasteries = {}

            for _, stInfo in ipairs(FIGHTING_STYLES) do
                local mData = snap.Melees[stInfo.id]
                local mas = (mData and mData.Owned and tonumber(mData.Mastery)) or 0
                local owned = (mData and mData.Owned == true) or false
                styleMasteries[stInfo.id] = { Owned = owned, Mastery = mas, Display = stInfo.display }

                if owned and mas >= 400 then
                    readyCount = readyCount + 1
                    if stInfo.v1 then
                        v1ReadyCount = v1ReadyCount + 1
                    end
                else
                    if stInfo.v1 and not lowestV1Text then
                        lowestV1Text = string.format("%s: %d/400", stInfo.display, mas)
                    end
                    if not nextIncomplete and owned then
                        nextIncomplete = { id = stInfo.id, display = stInfo.display, mastery = mas, shopFlag = stInfo.shopFlag }
                    end
                end
            end

            if not nextIncomplete then
                for _, stInfo in ipairs(FIGHTING_STYLES) do
                    local sm = styleMasteries[stInfo.id]
                    if not sm.Owned or sm.Mastery < 400 then
                        nextIncomplete = { id = stInfo.id, display = stInfo.display, mastery = sm.Mastery, shopFlag = stInfo.shopFlag }
                        break
                    end
                end
            end

            local focusName = snap.EquippedMelee or (nextIncomplete and nextIncomplete.display) or "Melee"
            local focusMas = snap.EquippedMelee and snap.EquippedMeleeMastery or (nextIncomplete and nextIncomplete.mastery) or 0
            if snap.EquippedMelee and snap.EquippedMeleeMastery >= 400 and nextIncomplete then
                focusName = nextIncomplete.display
                focusMas = nextIncomplete.mastery
            end

            local mirrorItem = snap.Items["Mirror Fractal"]
            local mirrorCnt = (mirrorItem and mirrorItem.Owned and tonumber(mirrorItem.Count)) or 0

            local bonesItem = snap.Items["Bones"]
            local bonesCnt = (bonesItem and bonesItem.Owned and tonumber(bonesItem.Count)) or 0

            local valkOwned = (snap.Items["Valkyrie Helm"] and snap.Items["Valkyrie Helm"].Owned == true) or false
            local sgItem    = snap.Items["Skull Guitar"]
            local cdkItem   = snap.Items["Cursed Dual Katana"]
            local spikeyOwned = (snap.Items["Spikey Trident"] and snap.Items["Spikey Trident"].Owned == true) or false
            local hallowOwned = (snap.Items["Hallow Scythe"] and snap.Items["Hallow Scythe"].Owned == true) or false
            local kabuchaOwned = (snap.Items["Kabucha"] and snap.Items["Kabucha"].Owned == true) or false

            local dtData = snap.Melees["Dragon Talon"]
            local hasDT = (dtData and dtData.Owned == true) or false
            Runtime.HasDragonTalon = hasDT
            Runtime.DragonBreathOwned = (styleMasteries["Dragon Claw"] and styleMasteries["Dragon Claw"].Owned == true) or false
            Runtime.DragonBreathMastery = (styleMasteries["Dragon Claw"] and styleMasteries["Dragon Claw"].Mastery) or 0

            local hasFE, hasLibKey, hasWaterKey = false, false, false
            for _, vName in ipairs(snap.VolatileList) do
                if vName == "Fire Essence" then
                    hasFE = true
                elseif vName == "Library Key" then
                    hasLibKey = true
                elseif vName == "Water Key" or vName == "Hidden Key" then
                    if vName == "Water Key" then hasWaterKey = true end
                end
            end
            if snap.Items["Water Key"] and snap.Items["Water Key"].Owned then hasWaterKey = true end
            if snap.Items["Library Key"] and snap.Items["Library Key"].Owned then hasLibKey = true end
            Runtime.HoldingFireEssence = hasFE
            Runtime.HoldingLibraryKey = hasLibKey
            Runtime.HoldingWaterKey = hasWaterKey

            -- Read-only player data flags for Death Step door & Sharkman Water Key turn-in (if exposed under lp.Data)
            pcall(function()
                if data then
                    local dsFlag = data:FindFirstChild("DeathStepDoor") or data:FindFirstChild("UnlockDeathStep")
                    if dsFlag and (dsFlag.Value == true or tonumber(dsFlag.Value) == 1) then
                        Runtime.DeathStepDoorOpen = true
                    end
                    local skFlag = data:FindFirstChild("WaterKeyGiven") or data:FindFirstChild("UnlockSharkman")
                    if skFlag and (skFlag.Value == true or tonumber(skFlag.Value) == 1) then
                        Runtime.SharkmanGivenKey = true
                    end
                end
            end)

            local styleBlockNote = ""
            nextIncomplete, styleBlockNote = selectPriorityIncompleteStyle(styleMasteries, beli, frags)
            Runtime.StyleUnlockBlockNote = styleBlockNote
            if snap.EquippedMelee then
                focusName = snap.EquippedMelee
                focusMas = snap.EquippedMeleeMastery
            elseif nextIncomplete then
                focusName = nextIncomplete.display
                focusMas = nextIncomplete.mastery
            end

            Runtime.MissingMaterial = selectNextMissingGodhumanMaterial(snap.Items)

            Runtime.Level = lvl
            Runtime.Beli = beli
            Runtime.Fragments = frags
            Runtime.Bones = bonesCnt
            Runtime.Race = race
            Runtime.IsV3 = isV3
            Runtime.PulledLever = pulled
            Runtime.V4Stage = stage
            Runtime.MirrorCount = mirrorCnt
            Runtime.HasValk = valkOwned
            Runtime.HasGodhuman = hasGH
            Runtime.GodhumanMastery = ghMas
            Runtime.StylesReadyCount = hasGH and 9 or readyCount
            Runtime.EquippedMelee = snap.EquippedMelee
            Runtime.EquippedMeleeCanonical = snap.EquippedMelee and (STYLE_ALIAS_TO_CANONICAL[snap.EquippedMelee] or snap.EquippedMelee) or nil
            Runtime.EquippedMeleeMastery = snap.EquippedMeleeMastery
            Runtime.FocusMeleeName = focusName
            Runtime.FocusMeleeMastery = focusMas
            Runtime.NextIncompleteStyle = nextIncomplete
            Runtime.HasSkullGuitar = (sgItem and sgItem.Owned == true) or false
            Runtime.SkullMastery = (sgItem and tonumber(sgItem.Mastery)) or 0
            Runtime.HasCDK = (cdkItem and cdkItem.Owned == true) or false
            Runtime.CDKMastery = (cdkItem and tonumber(cdkItem.Mastery)) or 0
            Runtime.HasSpikeyTrident = spikeyOwned
            Runtime.HasHallowScythe = hallowOwned
            Runtime.HasKabucha = kabuchaOwned

            -- Update Top 6 Core Status Cards (Strict Green/Red Verification)
            cLevel:Set(lvl >= Runtime.MaxGrindLevel, string.format("Lv. %d / %d", lvl, Runtime.MaxGrindLevel))
            cRace:Set(isV3, race .. (isV3 and " (V3)" or " (V1/V2)"))
            cLever:Set(pulled, pulled and "PULLED" or "NOT PULLED")
            cIndra:Set(stage > 0, "Stage " .. tostring(stage))
            cMirror:Set(mirrorCnt > 0, mirrorCnt > 0 and ("Owned x" .. tostring(mirrorCnt)) or "Missing (x0)")
            cValk:Set(valkOwned, valkOwned and "Owned" or "Missing")

            -- Update Economy, Melee Mastery & Weapons Grid
            local elapsed = math.floor(os.clock() - sessionStart)
            local mins = math.floor(elapsed / 60)
            local secs = elapsed % 60

            iBeli:Set(beli >= 5000000, "Beli: $" .. formatCompactNumber(beli))
            iFrags:Set(frags >= 5000, "Fragments: " .. formatCompactNumber(frags))
            iBonesSession:Set(true, string.format("Bones: %d | %02d:%02d", bonesCnt, mins, secs))

            if hasGH then
                iGodhuman:Set(true, string.format("Godhuman: %d Mas", ghMas))
            else
                iGodhuman:Set(false, string.format("Godhuman: %d/9 Ready", readyCount))
            end

            if v1ReadyCount >= 4 or hasGH then
                iV1Melees:Set(true, "V1 Base: 4/4 (400+)")
            else
                iV1Melees:Set(false, lowestV1Text or string.format("V1 Base: %d/4 (400)", v1ReadyCount))
            end

            local function updateStyleCard(card, canonicalId, labelPrefix)
                local sm = styleMasteries[canonicalId]
                local m = (sm and sm.Mastery) or 0
                local ok = (sm and sm.Owned and m >= 400) or false
                if sm and sm.Owned then
                    card:Set(ok, string.format("%s: %d/400", labelPrefix, m))
                else
                    card:Set(false, labelPrefix .. ": Missing")
                end
            end

            updateStyleCard(iSuperhuman,   "Superhuman",      "Superhuman")
            updateStyleCard(iDeathStep,    "Death Step",      "Death Step")
            updateStyleCard(iSharkman,     "Sharkman Karate", "Sharkman")
            updateStyleCard(iElectricClaw, "Electric Claw",   "Electric Claw")
            updateStyleCard(iDragonTalon,  "Dragon Talon",    "Dragon Talon")

            iSkull:Set(Runtime.HasSkullGuitar, Runtime.HasSkullGuitar and string.format("Skull Guitar (%d)", Runtime.SkullMastery) or "Skull Guitar: Missing")
            iCDK:Set(Runtime.HasCDK, Runtime.HasCDK and string.format("CDK (%d)", Runtime.CDKMastery) or "CDK: Missing")
            iSpikey:Set(spikeyOwned, spikeyOwned and "Spikey Trident: Owned" or "Spikey Trident: Missing")
            iHallow:Set(hallowOwned, hallowOwned and "Hallow Scythe: Owned" or "Hallow Scythe: Missing")
            iKabucha:Set(kabuchaOwned, kabuchaOwned and "Kabucha: Owned" or "Kabucha: Missing")

            -- Execute Autonomous State-Machine Routing
            if isBananaOptionsReady() then
                updateModeTimeouts()
                local desiredMode, desiredReason = chooseDesiredMode()
                SetFarmMode(desiredMode, desiredReason)
            end

            renderExclusiveCoreStatus()
        end)
        task.wait(3)
    end
end)

-- ============================================================================
-- 10. DISCORD WEBHOOK REPORTER (EVERY 5 MINUTES • ENGLISH)
-- ============================================================================
task.spawn(function()
    local req = request or http_request or (syn and syn.request)
    if not req then return end
    while isSessionAlive(ui) do
        task.wait(300)
        if getgenv().KaitunState and getgenv().KaitunState.WebhookEnabled and getgenv().KaitunState.WebhookUrl ~= "" then
            pcall(function()
                local payload = HttpService:JSONEncode({
                    username = "Kaitun Level",
                    embeds = {{
                        title = "Kaitun Level • " .. lp.Name,
                        color = 3719160,
                        fields = {
                            { name = "Level", value = string.format("%d / %d", Runtime.Level, Runtime.MaxGrindLevel), inline = true },
                            { name = "Race", value = tostring(Runtime.Race) .. (Runtime.IsV3 and " (V3)" or " (V1/V2)"), inline = true },
                            { name = "Pull Lever", value = Runtime.PulledLever and "PULLED" or "NOT PULLED", inline = true },
                            { name = "rip_indra", value = "Stage " .. tostring(Runtime.V4Stage), inline = true },
                            { name = "Mirror Fractal", value = "x" .. tostring(Runtime.MirrorCount), inline = true },
                            { name = "Godhuman", value = Runtime.HasGodhuman and ("Owned (Mas " .. tostring(Runtime.GodhumanMastery) .. ")") or (tostring(Runtime.StylesReadyCount) .. "/9 Styles"), inline = true },
                            { name = "Economy", value = string.format("Beli: $%s | Frags: %s | Bones: %d", formatCompactNumber(Runtime.Beli), formatCompactNumber(Runtime.Fragments), Runtime.Bones), inline = false },
                            { name = "Active Mode", value = string.format("%s (Base Kaitun: %s)", tostring(Runtime.CurrentMode), Runtime.BaseKaitunActive and "ON" or "OFF"), inline = false },
                        }
                    }}
                })
                req({
                    Url = getgenv().KaitunState.WebhookUrl,
                    Method = "POST",
                    Headers = { ["Content-Type"] = "application/json" },
                    Body = payload
                })
            end)
        end
    end
end)

-- ============================================================================
-- 11. READ-ONLY ISLAND & EVENT TRACKER ESP (ENGLISH • ZERO MOVEMENT CALLS)
-- ============================================================================
task.spawn(function()
    local oldFolder = workspace:FindFirstChild("_KaitunTrackerESP")
    if oldFolder then oldFolder:Destroy() end

    local folder = Instance.new("Folder")
    folder.Name = "_KaitunTrackerESP"
    folder.Parent = workspace

    local SEA2_LOCS = {
        { name = "Secret Lab (Cyborg)", pos = Vector3.new(-5560, 237, -5950), col = Color3.fromRGB(0, 225, 255) },
        { name = "Cafe",                pos = Vector3.new(-380, 73, 297),     col = Color3.fromRGB(255, 210, 90) },
        { name = "Alchemist (Race V2)", pos = Vector3.new(-2448, 73, -3210),  col = Color3.fromRGB(100, 240, 140) },
        { name = "Dark Arena",          pos = Vector3.new(3780, 13, -3498),   col = Color3.fromRGB(240, 100, 120) },
    }
    local SEA3_LOCS = {
        { name = "Temple of Time",    pos = Vector3.new(28286, 14896, 102), col = Color3.fromRGB(255, 215, 100) },
        { name = "Castle on the Sea", pos = Vector3.new(-5075, 315, -3150), col = Color3.fromRGB(90, 195, 255) },
        { name = "Tiki Outpost",      pos = Vector3.new(-16200, 10, 440),   col = Color3.fromRGB(130, 240, 160) },
    }
    local EVENT_ISLANDS = {
        { key = "Mirage Island",      alt = "MysticIsland",      col = Color3.fromRGB(0, 255, 220) },
        { key = "Kitsune Island",     alt = "KitsuneIsland",     col = Color3.fromRGB(170, 130, 255) },
        { key = "Prehistoric Island", alt = "PrehistoricIsland", col = Color3.fromRGB(255, 140, 70) },
        { key = "Frozen Dimension",   alt = "FrozenDimension",   col = Color3.fromRGB(140, 220, 255) },
    }

    local markers = {}
    local mirageFirstSeen = nil

    local function getWorldPosition(obj)
        if not obj then return nil end
        if obj:IsA("BasePart") then
            return obj.Position
        end
        if obj:IsA("Model") then
            if obj.PrimaryPart then
                return obj.PrimaryPart.Position
            end
            local part = obj:FindFirstChildWhichIsA("BasePart", true)
            if part then
                return part.Position
            end
        end
        return nil
    end

    local function setMarker(id, title, pos, col)
        local m = markers[id]
        if not m then
            local p = Instance.new("Part")
            p.Name = id
            p.Anchored = true
            p.CanCollide = false
            p.Transparency = 1
            p.Size = Vector3.new(1, 1, 1)
            p.Parent = folder
            local bb = Instance.new("BillboardGui", p)
            bb.Size = UDim2.fromOffset(220, 46)
            bb.AlwaysOnTop = true
            local lbl = Instance.new("TextLabel", bb)
            lbl.Size = UDim2.fromScale(1, 1)
            lbl.BackgroundTransparency = 1
            lbl.Font = Enum.Font.GothamBold
            lbl.TextSize = 13
            lbl.TextStrokeTransparency = 0.2
            m = { part = p, lbl = lbl, title = title }
            markers[id] = m
        end
        m.part.Position = pos
        m.lbl.TextColor3 = col
    end

    local function clearMarkers()
        for k, m in pairs(markers) do
            if m.part then m.part:Destroy() end
            markers[k] = nil
        end
    end

    local renderConn
    renderConn = RunService.RenderStepped:Connect(function()
        if not ui.ScreenGui or not ui.ScreenGui.Parent then
            clearMarkers()
            if folder and folder.Parent then folder:Destroy() end
            renderConn:Disconnect()
            return
        end
        if not (getgenv().KaitunState and getgenv().KaitunState.Tracker) then
            if next(markers) ~= nil then clearMarkers() end
            return
        end
        local hrp = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
        if not hrp then return end
        for k, m in pairs(markers) do
            local d = math.floor((hrp.Position - m.part.Position).Magnitude)
            if k == "Mirage Island" then
                local eta = math.ceil(d / 350)
                local etaStr = eta >= 60 and string.format("%dm%02ds", math.floor(eta / 60), eta % 60) or (eta .. "s")
                local rem = mirageFirstSeen and math.max(0, 900 - math.floor(os.clock() - mirageFirstSeen)) or 900
                local remStr = string.format("%02d:%02d", math.floor(rem / 60), rem % 60)
                local ct = Lighting.ClockTime
                local isNight = (ct >= 18 or ct < 5)
                local timeStr
                if isNight then
                    timeStr = "NIGHT (OK)"
                else
                    local toNight = math.max(0, math.ceil((18 - ct) * 60))
                    local tnStr = toNight >= 60 and string.format("%dm%02ds", math.floor(toNight / 60), toNight % 60) or (toNight .. "s")
                    timeStr = "DAY (Night in " .. tnStr .. ")"
                end
                m.lbl.Text = string.format("%s\n[%d studs | ETA: %s | ~%s | %s]", m.title, d, etaStr, remStr, timeStr)
            else
                m.lbl.Text = string.format("%s\n[%d studs]", m.title, d)
            end
        end
    end)

    while isSessionAlive(ui) do
        task.wait(2)
        if getgenv().KaitunState and getgenv().KaitunState.Tracker then
            if isSea2() then
                for _, loc in ipairs(SEA2_LOCS) do setMarker(loc.name, loc.name, loc.pos, loc.col) end
            elseif isSea3() then
                for _, loc in ipairs(SEA3_LOCS) do setMarker(loc.name, loc.name, loc.pos, loc.col) end
                local wo = workspace:FindFirstChild("_WorldOrigin")
                local locs = wo and wo:FindFirstChild("Locations")
                local map = workspace:FindFirstChild("Map")
                for _, ev in ipairs(EVENT_ISLANDS) do
                    local obj = (locs and locs:FindFirstChild(ev.key)) or (map and map:FindFirstChild(ev.alt))
                    local pos = getWorldPosition(obj)
                    if pos then
                        if ev.key == "Mirage Island" and not mirageFirstSeen then
                            mirageFirstSeen = os.clock()
                        end
                        setMarker(ev.key, ev.key, pos, ev.col)
                    elseif markers[ev.key] then
                        if ev.key == "Mirage Island" then mirageFirstSeen = nil end
                        markers[ev.key].part:Destroy()
                        markers[ev.key] = nil
                    end
                end
            end
        end
    end
end)

-- ============================================================================
-- 12. HEADLESS LAUNCH OR ATTACH TO BANANA CAT HUB V2 (ROUTE: "mainbf")
-- ============================================================================
if getgenv().ENABLE_BANANA_KAITUN ~= false then
    installZeroFrameBananaBlocker()

    if isBananaOptionsReady() then
        -- Already loaded in current VM: lock GUIs hidden and immediately synchronize state machine
        for _, root in ipairs({ (gethui and gethui()), CoreGui, lp:FindFirstChild("PlayerGui") }) do
            if root then
                for _, sg in ipairs(root:GetChildren()) do
                    inspectAndGuardGui(sg)
                end
            end
        end
    elseif not getgenv().__BANANA_V2_HEADLESS_LAUNCHED then
        getgenv().__BANANA_V2_HEADLESS_LAUNCHED = true
        getgenv().__BANANA_SCRIPT_ROUTE = "mainbf"

        task.spawn(function()
            local okB, errB = pcall(function()
                return loadstring(game:HttpGet("https://banana-hub.xyz/loader/banana.lua"))()
            end)
            if not okB then
                warn("[KaitunLevel] Banana Cat Hub V2 loader error:", tostring(errB))
            end
        end)
    end
end
