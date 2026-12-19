--[[
    Kaitun Level — Personal Blox Fruits Kaitun Controller (Integrated with Banana kaitunbf)
    Priority Order:
      1. Chalice Protection (SafeZone)
      2. rip_indra + Sealed King (Priority #1: Stage 0 -> Stage 3)
      3. Race V3 (Wenlocktoad)
      4. Dough King (ONLY if rip_indra Stage >= 1 AND missing Mirror Fractal)
      5. Mirage Island + Blue Gear + Pull Lever
      6. Items & Haki via Banana kaitunbf (including Kabucha, Skull Guitar, CDK, Godhuman)
      7. Idle Fallback -> Farm Level via Banana kaitunbf
]]

repeat task.wait() until game:IsLoaded() and game.Players.LocalPlayer

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TeleportService = game:GetService("TeleportService")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local HttpService = game:GetService("HttpService")

local lp = Players.LocalPlayer
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local CommF = Remotes:WaitForChild("CommF_")
local CommE = Remotes:FindFirstChild("CommE")

local DEFAULT_UI_URL = "https://raw.githubusercontent.com/koli0463/kaitun-level/main/KaitunUI.lua"
local DEFAULT_MAIN_URL = "https://raw.githubusercontent.com/koli0463/kaitun-level/main/KaitunLevel.lua"

-- FPS Cap 30
if setfpscap then
    pcall(setfpscap, 30)
end

-- Valid 24-char Banana Hub Key (never read unrelated verified_key.txt from other hubs)
local DEFAULT_BANANA_KEY = "64f00fbe7611e284be4acb47"
if type(getgenv().Key) ~= "string" or not string.match(getgenv().Key, "^%x+$") or #getgenv().Key ~= 24 then
    getgenv().Key = DEFAULT_BANANA_KEY
end

-- Auto-select Team if not spawned yet (helps fresh Level 1 accounts start immediately)
if lp.Team == nil then
    pcall(function()
        CommF:InvokeServer("SetTeam", "Pirates")
    end)
end

-- Persist KaitunLevel across server hops / sea teleports
if getgenv().AUTO_REEXEC_KAITUN ~= false and not getgenv().__KAITUN_QOT_SET then
    local qot = queue_on_teleport or (syn and syn.queue_on_teleport)
    if qot then
        getgenv().__KAITUN_QOT_SET = true
        pcall(function()
            qot(string.format(
                'getgenv().Key = %q; loadstring(game:HttpGet(%q))()',
                tostring(getgenv().Key),
                DEFAULT_MAIN_URL
            ))
        end)
    end
end

-- Load KaitunUI Library
local RAW_UI_URL = getgenv().KAITUN_UI_URL or DEFAULT_UI_URL
local KaitunUI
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

-- State flags controlled by Manual tab
getgenv().KaitunState = getgenv().KaitunState or {
    AutoRipIndra = true,
    AutoDoughKing = true, -- Conditional: ONLY when Stage >= 1 and Mirror Fractal == 0
    AutoMirageLever = true,
    AutoRaceV3 = true,
    SafeZoneChalice = true,
    SmartHop = false,     -- Optional aggressive hop override (Banana AutoHop handles normal hops)
    IdleFarmLevel = true,
    AutoBuyFruits = true,
    AutoExecute = true,
    WebhookEnabled = true,
    WebhookUrl = "https://discord.com/api/webhooks/1356613915450019851/VbTXE0iVdFW-IucmT4ysRITBzzonfcon4V5QQY5AKQmk8hEI3JkI6pSPErNqT-_BbM58",
    Tracker = false,
    AutoGodhuman = true,
    DisableRendering = false,
    AuraFarm = false,
}

-- Create UI Window ("Kaitun Level")
local ui = KaitunUI.CreateWindow({
    Title = "Kaitun Level",
    LogoImage = getgenv().KAITUN_LOGO_ID or "",
})

-- 1) TOP HERO SECTION (~30% center prominence): Core Status
local cLevel  = ui:AddCoreStatus("Level", "Loading...", false)
local cRace   = ui:AddCoreStatus("Race / V3", "Loading...", false)
local cLever  = ui:AddCoreStatus("Pull Lever", "Checking...", false)
local cIndra  = ui:AddCoreStatus("rip_indra", "Stage ?", false)
local cMirror = ui:AddCoreStatus("Mirror Fractal", "Checking...", false)
local cValk   = ui:AddCoreStatus("Valkyrie Helm", "Checking...", false)

-- 2) BOTTOM SECTION: Items, Melee & Session Stats
local iBeli     = ui:AddItemStatus("Beli: $0", true)
local iFrags    = ui:AddItemStatus("Fragments: 0", true)
local iSession  = ui:AddItemStatus("Session: 00:00", true)
local iGodhuman = ui:AddItemStatus("Godhuman", false)
local iSkull    = ui:AddItemStatus("Skull Guitar", false)
local iCDK      = ui:AddItemStatus("CDK", false)
local iKabucha  = ui:AddItemStatus("Kabucha", false)
local iHallow   = ui:AddItemStatus("Hallow Scythe", false)
local iSpikey   = ui:AddItemStatus("Spikey Trident", false)

local sessionStart = os.clock()

-- 3) MANUAL TAB TOGGLES
ui:AddManualToggle("Auto rip_indra (Ưu tiên #1)", "Đánh rip_indra & tự kích hoạt Sealed King", getgenv().KaitunState.AutoRipIndra, function(v)
    getgenv().KaitunState.AutoRipIndra = v
end)
ui:AddManualToggle("Auto Dough King (Nếu thiếu Mirror)", "Chỉ kích hoạt khi đã xong rip_indra nhưng thiếu Mirror Fractal", getgenv().KaitunState.AutoDoughKing, function(v)
    getgenv().KaitunState.AutoDoughKing = v
end)
ui:AddManualToggle("Auto Mirage & Pull Lever", "Tự bay Mirage lấy Blue Gear & gạt cần Temple", getgenv().KaitunState.AutoMirageLever, function(v)
    getgenv().KaitunState.AutoMirageLever = v
end)
ui:AddManualToggle("Auto Race V3", "Tự nhận & trả nhiệm vụ Wenlocktoad lên V3", getgenv().KaitunState.AutoRaceV3, function(v)
    getgenv().KaitunState.AutoRaceV3 = v
end)
ui:AddManualToggle("SafeZone Khi Có Chalice", "Tự về Castle SafeZone ngay khi nhặt được Chalice", getgenv().KaitunState.SafeZoneChalice, function(v)
    getgenv().KaitunState.SafeZoneChalice = v
end)
ui:AddManualToggle("Force Priority Hop (Sea 3)", "Ép nhảy server tìm rip_indra / Mirage ngay lập tức", getgenv().KaitunState.SmartHop, function(v)
    getgenv().KaitunState.SmartHop = v
end)
ui:AddManualToggle("Banana Kaitun (Items & Idle Level)", "Chạy Banana kaitunbf cày Items + Farm Level khi nhàn rỗi", getgenv().KaitunState.IdleFarmLevel, function(v)
    getgenv().KaitunState.IdleFarmLevel = v
end)
ui:AddManualToggle("Auto Buy Fruit (Shop & Mirage)", "Tự mua Lightning/Rumble, Kitsune, Dragon, Control, Venom", getgenv().KaitunState.AutoBuyFruits, function(v)
    getgenv().KaitunState.AutoBuyFruits = v
end)
ui:AddManualToggle("Auto Execute (Khi Hop / Đổi Sea)", "Tự chạy lại Kaitun Level sau khi teleport", getgenv().KaitunState.AutoExecute, function(v)
    getgenv().KaitunState.AutoExecute = v
    getgenv().AUTO_REEXEC_KAITUN = v
end)
ui:AddManualToggle("Discord Webhook (5 phút/lần)", "Gửi báo cáo trạng thái Kaitun về Discord Webhook", getgenv().KaitunState.WebhookEnabled, function(v)
    getgenv().KaitunState.WebhookEnabled = v
end)
ui:AddManualToggle("Tracker", "ESP khoảng cách Mirage, đảo Event Sea 3 & Location Sea 2/3", getgenv().KaitunState.Tracker, function(v)
    getgenv().KaitunState.Tracker = v
end)
ui:AddManualToggle("Auto Godhuman", "Tự cày Mastery Melee & tự mua Godhuman ngay khi đủ điều kiện", getgenv().KaitunState.AutoGodhuman, function(v)
    getgenv().KaitunState.AutoGodhuman = v
    if type(getgenv().Config) == "table" then
        getgenv().Config.AutoGodhuman = v
        if type(getgenv().Config.GetItems) == "table" and type(getgenv().Config.GetItems.Melee) == "table" then
            getgenv().Config.GetItems.Melee["Godhuman"] = v
        end
    end
end)

-- Black Screen + Disable 3D Rendering Overlay ("Kaitun Lizzarx")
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

local blackLbl = Instance.new("TextLabel")
blackLbl.Size = UDim2.new(1, 0, 0, 60)
blackLbl.Position = UDim2.new(0, 0, 0.5, -30)
blackLbl.BackgroundTransparency = 1
blackLbl.Font = Enum.Font.GothamBold
blackLbl.TextSize = 28
blackLbl.TextColor3 = Color3.fromRGB(56, 189, 248)
blackLbl.Text = "Kaitun Lizzarx"
blackLbl.Parent = blackFrame

local function applyDisableRendering(enabled)
    blackGui.Enabled = enabled
    pcall(function()
        game:GetService("RunService"):Set3dRenderingEnabled(not enabled)
    end)
end

ui:AddManualToggle("Disable Rendering (Black Screen)", "Tắt render 3D + màn hình đen 'Kaitun Lizzarx' giảm tải CPU/GPU", getgenv().KaitunState.DisableRendering, function(v)
    getgenv().KaitunState.DisableRendering = v
    applyDisableRendering(v)
end)
applyDisableRendering(getgenv().KaitunState.DisableRendering)

ui:AddManualToggle("Aura Farm (Radius 300)", "Tự gom quái thường trong bán kính 300 studs để Kaitun đánh kèm", getgenv().KaitunState.AuraFarm, function(v)
    getgenv().KaitunState.AuraFarm = v
    if type(getgenv().Config) == "table" then
        getgenv().Config["Kill Mob"] = v
        getgenv().Config["Distance Farm Aura"] = 300
    end
end)

-- Real Mob Aura (Bring nearby non-boss mobs within 300 studs to current combat spot)
task.spawn(function()
    while ui.ScreenGui and ui.ScreenGui.Parent do
        if getgenv().KaitunState and getgenv().KaitunState.AuraFarm then
            pcall(function()
                local char = lp.Character
                local hrp = char and char:FindFirstChild("HumanoidRootPart")
                local enemies = workspace:FindFirstChild("Enemies")
                if not hrp or not enemies then return end

                local anchorCF = nil
                local bestDist = 300
                for _, m in ipairs(enemies:GetChildren()) do
                    local mHrp = m:FindFirstChild("HumanoidRootPart")
                    local mHum = m:FindFirstChildOfClass("Humanoid")
                    if mHrp and mHum and mHum.Health > 0 then
                        local d = (mHrp.Position - hrp.Position).Magnitude
                        if d < bestDist then
                            bestDist = d
                            anchorCF = mHrp.CFrame
                        end
                    end
                end
                if not anchorCF then return end

                for _, m in ipairs(enemies:GetChildren()) do
                    local mHrp = m:FindFirstChild("HumanoidRootPart")
                    local mHum = m:FindFirstChildOfClass("Humanoid")
                    if mHrp and mHum and mHum.Health > 0 and mHum.MaxHealth < 250000 then
                        if (mHrp.Position - hrp.Position).Magnitude <= 300 then
                            mHrp.CFrame = anchorCF
                            mHrp.CanCollide = false
                        end
                    end
                end
            end)
        end
        task.wait(0.25)
    end
end)
ui:AddInputAction("Join JobId", "Dán JobId vào đây...", "Join", function(jobId)
    local clean = string.gsub(tostring(jobId or ""), "%s+", "")
    if clean ~= "" then
        TeleportService:TeleportToPlaceInstance(game.PlaceId, clean, lp)
    end
end)

-- Inventory Helper (with PlayerGui fallback for v30.1.7-Sea3 getInventory == nil)
local TRACKED_ITEMS = {
    ["Mirror Fractal"] = true,
    ["Valkyrie Helm"] = true,
    ["Skull Guitar"] = true,
    ["Cursed Dual Katana"] = true,
    ["Kabucha"] = true,
    ["Hallow Scythe"] = true,
    ["Spikey Trident"] = true,
    ["Buddy Sword"] = true,
}

local cachedOwned = {}

local function getOwnedItems()
    local owned = {}
    for k, v in pairs(cachedOwned) do
        owned[k] = v
    end

    local okWep, weps = pcall(function() return CommF:InvokeServer("getInventoryWeapons") end)
    if okWep and type(weps) == "table" then
        for _, item in ipairs(weps) do
            if type(item) == "table" and item.Name then
                owned[item.Name] = tonumber(item.Count) or 1
            end
        end
    end

    local okInv, inv = pcall(function() return CommF:InvokeServer("getInventory") end)
    if okInv and type(inv) == "table" then
        for _, item in ipairs(inv) do
            if type(item) == "table" and item.Name then
                owned[item.Name] = tonumber(item.Count) or 1
            end
        end
    else
        local pg = lp:FindFirstChild("PlayerGui")
        if pg then
            for _, obj in ipairs(pg:GetDescendants()) do
                if TRACKED_ITEMS[obj.Name] then
                    local cnt = 1
                    for _, ch in ipairs(obj:GetDescendants()) do
                        if ch:IsA("TextLabel") and tonumber(ch.Text) then
                            cnt = tonumber(ch.Text)
                            break
                        end
                    end
                    owned[obj.Name] = math.max(owned[obj.Name] or 0, cnt)
                end
            end
        end
    end

    for _, container in ipairs({lp:FindFirstChild("Backpack"), lp.Character}) do
        if container then
            for _, tool in ipairs(container:GetChildren()) do
                owned[tool.Name] = math.max(owned[tool.Name] or 0, 1)
            end
        end
    end

    if (owned["Mirror Fractal"] or 0) == 0 and getgc then
        pcall(function()
            for _, t in ipairs(getgc(true)) do
                if type(t) == "table" then
                    local mv = rawget(t, "Mirror Fractal")
                    if type(mv) == "number" and mv > 0 then
                        owned["Mirror Fractal"] = mv
                        break
                    elseif mv == true then
                        owned["Mirror Fractal"] = 1
                    end
                end
            end
        end)
    end

    cachedOwned = owned
    return owned
end

local function isSea2()
    return game.PlaceId == 4442272183 or game.PlaceId == 79091703265657
end

local function isSea3()
    return game.PlaceId == 7449423635 or game.PlaceId == 100117331123089
end

local function findBoss(bossName)
    local enemies = workspace:FindFirstChild("Enemies")
    if enemies and enemies:FindFirstChild(bossName) then
        return enemies:FindFirstChild(bossName)
    end
    return ReplicatedStorage:FindFirstChild(bossName)
end

local function findMirage()
    local wo = workspace:FindFirstChild("_WorldOrigin")
    local locs = wo and wo:FindFirstChild("Locations")
    if locs and locs:FindFirstChild("Mirage Island") then
        return locs:FindFirstChild("Mirage Island")
    end
    local map = workspace:FindFirstChild("Map")
    return map and (map:FindFirstChild("MysticIsland") or map:FindFirstChild("Mirage Island"))
end

local function tweenTo(targetCF, speed)
    local char = lp.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if not hrp then return end
    local dist = (hrp.Position - targetCF.Position).Magnitude
    if dist < 15 then
        hrp.CFrame = targetCF
        return
    end
    local bv = Instance.new("BodyVelocity")
    bv.Name = "_KaitunBV"
    bv.MaxForce = Vector3.new(1e5, 1e5, 1e5)
    bv.Velocity = Vector3.zero
    bv.Parent = hrp
    local tw = TweenService:Create(
        hrp,
        TweenInfo.new(dist / (speed or 320), Enum.EasingStyle.Linear),
        { CFrame = targetCF }
    )
    tw:Play()
    tw.Completed:Wait()
    if bv and bv.Parent then bv:Destroy() end
end

local function hopServer()
    local sb = ReplicatedStorage:FindFirstChild("__ServerBrowser")
    local ok, body = pcall(function()
        return game:HttpGet("https://games.roblox.com/v1/games/" .. tostring(game.PlaceId) .. "/servers/Public?sortOrder=Asc&limit=100")
    end)
    if not ok or type(body) ~= "string" then return end
    local okDec, decoded = pcall(function() return HttpService:JSONDecode(body) end)
    if not okDec or type(decoded) ~= "table" then return end
    local list = {}
    for _, s in ipairs(decoded.data or {}) do
        if s.id ~= game.JobId and (s.playing or 0) < (s.maxPlayers or 12) - 1 then
            table.insert(list, s.id)
        end
    end
    if #list > 0 then
        local targetId = list[math.random(1, #list)]
        if sb and sb:IsA("RemoteFunction") then
            pcall(function() sb:InvokeServer("teleport", targetId) end)
        end
        pcall(function() TeleportService:TeleportToPlaceInstance(game.PlaceId, targetId, lp) end)
    end
end

-- Shared runtime snapshot
local Runtime = {
    Level = 1,
    Race = "Unknown",
    IsV3 = false,
    PulledLever = false,
    V4Stage = 0,
    MirrorCount = 0,
    HasValk = false,
    HasGodhuman = false,
    ActiveTask = "Starting...",
    BananaMission = "",
    MirageSeenAt = nil,
}

-- Live Status & Priority Automation Loop
task.spawn(function()
    while ui.ScreenGui and ui.ScreenGui.Parent do
        pcall(function()
            local data = lp:FindFirstChild("Data")
            local lvl = data and data:FindFirstChild("Level") and tonumber(data.Level.Value) or 0
            local race = data and data:FindFirstChild("Race") and tostring(data.Race.Value) or "Unknown"
            local beli = data and data:FindFirstChild("Beli") and tonumber(data.Beli.Value) or 0

            local frags = data and data:FindFirstChild("Fragments") and tonumber(data.Fragments.Value) or 0

            local okDoor, door = pcall(function() return CommF:InvokeServer("CheckTempleDoor") end)
            local pulled = okDoor and door == true

            local okV3, v3Res = pcall(function() return CommF:InvokeServer("Wenlocktoad", "1") end)
            local isV3 = okV3 and v3Res == -2

            -- Auto Race V2 & V3 remote progression in Sea 2 (without hijacking Banana's Sea travel)
            if getgenv().KaitunState.AutoRaceV3 and not isV3 and isSea2() and lvl >= 850 and beli >= 500000 then
                local okAlc, alcRes = pcall(function() return CommF:InvokeServer("Alchemist", "1") end)
                if okAlc and alcRes ~= -2 then
                    pcall(function() CommF:InvokeServer("Alchemist", "2") end)
                    pcall(function() CommF:InvokeServer("Alchemist", "3") end)
                elseif beli >= 2000000 then
                    pcall(function()
                        if v3Res == 0 then
                            CommF:InvokeServer("Wenlocktoad", "2")
                        elseif v3Res == 1 or v3Res == 2 then
                            CommF:InvokeServer("Wenlocktoad", "3")
                        end
                    end)
                end
            end

            local okV4, stageRes = pcall(function() return CommF:InvokeServer("RaceV4Progress", "Check") end)
            local stage = (okV4 and tonumber(stageRes)) or 0

            -- Auto advance Sealed King stage (0/1 -> 2) in Sea 3 whenever rip_indra is defeated
            if getgenv().KaitunState.AutoRipIndra and isSea3() and not pulled then
                if stage == 0 or stage == 1 then
                    pcall(function() CommF:InvokeServer("RaceV4Progress", "Begin") end)
                    local okRe, s2 = pcall(function() return CommF:InvokeServer("RaceV4Progress", "Check") end)
                    if okRe and tonumber(s2) then stage = tonumber(s2) end
                end
            end

            -- Detect current Melee & Mastery + Auto Buy Godhuman when eligible
            local curMelee, curMas = nil, 0
            for _, c in ipairs({lp:FindFirstChild("Backpack"), lp.Character}) do
                if c then
                    for _, t in ipairs(c:GetChildren()) do
                        if t:IsA("Tool") and t.ToolTip == "Melee" then
                            curMelee = t.Name
                            curMas = t:FindFirstChild("Level") and tonumber(t.Level.Value) or 0
                            break
                        end
                    end
                end
                if curMelee then break end
            end

            local okGH, ghRes = pcall(function() return CommF:InvokeServer("BuyGodhuman", true) end)
            local hasGodhuman = (okGH and (ghRes == 1 or ghRes == true)) or curMelee == "Godhuman"

            if getgenv().KaitunState.AutoGodhuman and not hasGodhuman and lvl >= 1500 and beli >= 5000000 and frags >= 5000 then
                if ghRes ~= 2 and ghRes ~= 3 then
                    local okBuyGH, buyRes = pcall(function() return CommF:InvokeServer("BuyGodhuman") end)
                    if okBuyGH and (buyRes == 1 or buyRes == true) then
                        hasGodhuman = true
                    end
                end
            end

            local owned = getOwnedItems()
            local mirrorCnt = owned["Mirror Fractal"] or 0
            local hasValk = (owned["Valkyrie Helm"] or 0) > 0

            local elapsed = math.floor(os.clock() - sessionStart)
            local mins = math.floor(elapsed / 60)
            local secs = elapsed % 60
            iBeli:Set(true, "Beli: $" .. tostring(beli))
            iFrags:Set(true, "Frags: " .. tostring(frags))
            iSession:Set(true, string.format("Session: %02d:%02d", mins, secs))

            Runtime.Level = lvl
            Runtime.Race = race
            Runtime.IsV3 = isV3
            Runtime.PulledLever = pulled
            Runtime.V4Stage = stage
            Runtime.MirrorCount = mirrorCnt
            Runtime.HasValk = hasValk
            Runtime.HasGodhuman = hasGodhuman

            -- Determine current priority task label
            local taskLabel = "BANANA KAITUN (ITEMS / IDLE LEVEL)"
            if isSea3() and not pulled then
                if stage == 0 then
                    if findBoss("rip_indra True Form") then
                        taskLabel = "PRIORITY #1: RIP_INDRA SPAWNED!"
                    else
                        taskLabel = "WAITING / HUNTING RIP_INDRA (STAGE 0)"
                    end
                elseif mirrorCnt == 0 and getgenv().KaitunState.AutoDoughKing then
                    if findBoss("Dough King") then
                        taskLabel = "PRIORITY: DOUGH KING (MIRROR FRACTAL)"
                    else
                        taskLabel = "NEED MIRROR FRACTAL (DOUGH KING)"
                    end
                elseif findMirage() and getgenv().KaitunState.AutoMirageLever then
                    taskLabel = "PRIORITY: MIRAGE ISLAND & BLUE GEAR!"
                else
                    taskLabel = "READY FOR MIRAGE / PULL LEVER"
                end
            elseif pulled then
                taskLabel = "PULL LEVER DONE • BANANA KAITUN ACTIVE"
            end

            Runtime.ActiveTask = taskLabel
            local displayStatus = (Runtime.BananaMission ~= "" and Runtime.BananaMission) or taskLabel
            ui:SetHeroTitle("CORE STATUS • " .. displayStatus)

            cLevel:Set(lvl >= 2550, "Lv. " .. tostring(lvl))
            cRace:Set(isV3, race .. (isV3 and " (V3)" or " (V1/V2)"))
            cLever:Set(pulled, pulled and "ĐÃ GẠT" or "CHƯA GẠT")
            cIndra:Set(stage > 0, "Stage " .. tostring(stage))
            cMirror:Set(mirrorCnt > 0, mirrorCnt > 0 and ("Có x" .. mirrorCnt) or "Thiếu")
            cValk:Set(hasValk, hasValk and "Đã có" or "Thiếu")

            local ghOwned = hasGodhuman or (owned["Godhuman"] or 0) > 0
            local ghText = ghOwned and "Godhuman"
                or (curMelee and string.format("GH (%s %d)", curMelee, curMas) or "Godhuman")
            iGodhuman:Set(ghOwned, ghText)
            iSkull:Set((owned["Skull Guitar"] or 0) > 0)
            iCDK:Set((owned["Cursed Dual Katana"] or 0) > 0)
            iKabucha:Set((owned["Kabucha"] or 0) > 0)
            iHallow:Set((owned["Hallow Scythe"] or 0) > 0)
            iSpikey:Set((owned["Spikey Trident"] or 0) > 0)

            -- Mirage Blue Gear & Temple Lever execution when Mirage spawns and prerequisites are met
            if isSea3() and not pulled and stage >= 2 and mirrorCnt > 0 and getgenv().KaitunState.AutoMirageLever then
                local mirage = findMirage()
                if mirage then
                    local map = workspace:FindFirstChild("Map")
                    local mystic = map and map:FindFirstChild("MysticIsland")
                    if mystic then
                        -- Look for Blue Gear MeshPart on MysticIsland
                        for _, part in ipairs(mystic:GetDescendants()) do
                            if part:IsA("MeshPart") and part.Transparency < 1 and part.Size.Magnitude < 15 then
                                tweenTo(part.CFrame, 300)
                                break
                            end
                        end
                        -- Look at Moon & activate Race V3 ability
                        local cam = workspace.CurrentCamera
                        if cam and Lighting.GetMoonDirection then
                            local moonDir = Lighting:GetMoonDirection()
                            cam.CFrame = CFrame.lookAt(cam.CFrame.Position, cam.CFrame.Position + moonDir * 100)
                            if CommE then
                                pcall(function() CommE:FireServer("ActivateAbility") end)
                            end
                        end
                    else
                        local cf = mirage:IsA("BasePart") and mirage.CFrame or (mirage:IsA("Model") and mirage:GetPivot())
                        if cf then tweenTo(cf + Vector3.new(0, 250, 0), 300) end
                    end
                end
            end

            -- Smart Mirage-Only Day/Night Hop in Sea 3
            -- ONLY hops when Mirage IS present and cannot reach Night/Blue Gear in time.
            -- When NO Mirage is present, stay put so Banana's own finder handles hopping cleanly.
            local mirageNow = isSea3() and findMirage() or nil
            if mirageNow then
                if not Runtime.MirageSeenAt then Runtime.MirageSeenAt = os.clock() end
                if getgenv().KaitunState.SmartHop and not pulled then
                    local hasChalice = (lp.Character and (lp.Character:FindFirstChild("God's Chalice") or lp.Character:FindFirstChild("Sweet Chalice")))
                        or (lp:FindFirstChild("Backpack") and (lp.Backpack:FindFirstChild("God's Chalice") or lp.Backpack:FindFirstChild("Sweet Chalice")))
                    local cf = mirageNow:IsA("BasePart") and mirageNow.CFrame or (mirageNow:IsA("Model") and mirageNow:GetPivot())
                    local hrp = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
                    if not hasChalice and cf and hrp then
                        local dist = (hrp.Position - cf.Position).Magnitude
                        local eta = dist / 350
                        local mirageRem = math.max(0, 900 - (os.clock() - Runtime.MirageSeenAt))
                        local ct = Lighting.ClockTime
                        local isDay = (ct >= 5 and ct < 18)
                        local timeToNight = isDay and ((18 - ct) * 60) or 0
                        local needed = math.max(eta, timeToNight) + 30
                        if isDay and needed > mirageRem then
                            warn(string.format("[KaitunLevel] Mirage in DAY & won't make Night in time (ETA: %.0fs, ToNight: %.0fs, Rem: %.0fs). Hopping...", eta, timeToNight, mirageRem))
                            hopServer()
                        end
                    end
                end
            else
                Runtime.MirageSeenAt = nil
            end
        end)
        task.wait(4)
    end
end)

-- SafeZone Chalice Guard (Highest Priority)
task.spawn(function()
    local safeCF = CFrame.new(-5075, 315, -3150)
    while task.wait(0.8) do
        if getgenv().KaitunState and getgenv().KaitunState.SafeZoneChalice then
            local char = lp.Character
            local bp = lp:FindFirstChild("Backpack")
            local hasChalice = (char and (char:FindFirstChild("God's Chalice") or char:FindFirstChild("Sweet Chalice")))
                or (bp and (bp:FindFirstChild("God's Chalice") or bp:FindFirstChild("Sweet Chalice")))
            if hasChalice and char and char:FindFirstChild("HumanoidRootPart") then
                ui:SetHeroTitle("CORE STATUS • CHALICE SAFEZONE ACTIVE!")
                char.HumanoidRootPart.CFrame = safeCF
            end
        end
    end
end)

-- Auto Buy Target Fruits (Normal Shop & Mirage Stock)
task.spawn(function()
    local TARGET_FRUITS = { "lightning", "rumble", "kitsune", "dragon", "control", "venom" }
    local function isTargetFruit(name)
        local low = string.lower(tostring(name or ""))
        for _, kw in ipairs(TARGET_FRUITS) do
            if string.find(low, kw, 1, true) then
                return true
            end
        end
        return false
    end

    while task.wait(15) do
        if getgenv().KaitunState and getgenv().KaitunState.AutoBuyFruits then
            pcall(function()
                local data = lp:FindFirstChild("Data")
                local beli = data and data:FindFirstChild("Beli") and tonumber(data.Beli.Value) or 0
                local currentFruit = data and data:FindFirstChild("DevilFruit") and tostring(data.DevilFruit.Value) or ""

                for _, isMirage in ipairs({ false, true }) do
                    local okStock, stock = pcall(function()
                        return CommF:InvokeServer("GetFruits", isMirage)
                    end)
                    if okStock and type(stock) == "table" then
                        for _, fruit in ipairs(stock) do
                            if type(fruit) == "table" and fruit.OnSale and isTargetFruit(fruit.Name) then
                                local price = tonumber(fruit.Price) or 0
                                if beli >= price and currentFruit ~= fruit.Name then
                                    local okBuy, resBuy = pcall(function()
                                        return CommF:InvokeServer("PurchaseRawFruit", fruit.Name, isMirage)
                                    end)
                                    print("[AutoBuyFruit]", isMirage and "Mirage" or "Normal", fruit.Name, "ok:", okBuy, resBuy)
                                    beli = beli - price
                                    currentFruit = fruit.Name
                                end
                            end
                        end
                    end
                end
            end)
        end
    end
end)

-- Discord Webhook Reporter (every 5 minutes)
task.spawn(function()
    local req = request or http_request or (syn and syn.request)
    if not req then return end
    while task.wait(300) do
        if getgenv().KaitunState and getgenv().KaitunState.WebhookEnabled and getgenv().KaitunState.WebhookUrl ~= "" then
            pcall(function()
                local data = lp:FindFirstChild("Data")
                local beli = data and data:FindFirstChild("Beli") and data.Beli.Value or 0
                local frags = data and data:FindFirstChild("Fragments") and data.Fragments.Value or 0
                local payload = HttpService:JSONEncode({
                    username = "Kaitun Level",
                    embeds = {{
                        title = "Kaitun Status • " .. lp.Name,
                        color = 3719160,
                        fields = {
                            { name = "Level", value = tostring(Runtime.Level), inline = true },
                            { name = "Race", value = tostring(Runtime.Race) .. (Runtime.IsV3 and " (V3)" or ""), inline = true },
                            { name = "Pull Lever", value = Runtime.PulledLever and "ĐÃ GẠT" or "CHƯA GẠT", inline = true },
                            { name = "rip_indra", value = "Stage " .. tostring(Runtime.V4Stage), inline = true },
                            { name = "Mirror Fractal", value = "x" .. tostring(Runtime.MirrorCount), inline = true },
                            { name = "Valkyrie Helm", value = Runtime.HasValk and "Có" or "Thiếu", inline = true },
                            { name = "Beli / Frags", value = "$" .. tostring(beli) .. " / " .. tostring(frags), inline = false },
                            { name = "Task", value = tostring(Runtime.ActiveTask), inline = false },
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

-- Tracker ESP (Mirage, Sea 3 Event Islands, Sea 2 & Sea 3 Key Locations)
task.spawn(function()
    local RunService = game:GetService("RunService")
    local folder = Instance.new("Folder")
    folder.Name = "_KaitunTrackerESP"
    folder.Parent = workspace

    local SEA2_LOCS = {
        { name = "Secret Lab (Cyborg)", pos = Vector3.new(-5560, 237, -5950), col = Color3.fromRGB(0, 225, 255) },
        { name = "Cafe",                pos = Vector3.new(-380, 73, 297),     col = Color3.fromRGB(255, 210, 90) },
        { name = "Alchemist (V2)",      pos = Vector3.new(-2448, 73, -3210),  col = Color3.fromRGB(100, 240, 140) },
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
            bb.Size = UDim2.fromOffset(210, 46)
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

    RunService.RenderStepped:Connect(function()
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
                    timeStr = "DAY (Tối sau " .. tnStr .. ")"
                end
                m.lbl.Text = string.format("%s\n[%d studs | ETA @350: %s | ~%s | %s]", m.title, d, etaStr, remStr, timeStr)
            else
                m.lbl.Text = string.format("%s\n[%d studs]", m.title, d)
            end
        end
    end)

    while task.wait(2) do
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
                    if obj then
                        if ev.key == "Mirage Island" and not mirageFirstSeen then
                            mirageFirstSeen = os.clock()
                        end
                        local cf = obj:IsA("BasePart") and obj.CFrame or (obj:IsA("Model") and obj:GetPivot())
                        if cf then setMarker(ev.key, ev.key, cf.Position, ev.col) end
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

-- Deploy Banana kaitunbf (Enabled by default unless getgenv().ENABLE_BANANA_KAITUN == false)
if getgenv().ENABLE_BANANA_KAITUN ~= false and not getgenv().__BANANA_KAITUN_LAUNCHED then
    getgenv().__BANANA_KAITUN_LAUNCHED = true
    getgenv().__BANANA_SCRIPT_ROUTE = "kaitunbf"

    local bananaConfig = {
        ScriptName = "kaitunLevel",
        Team = "Pirates",
        FastTween = true,
        AutoHop = true,
        HopWhenIdle = true,
        FpsBoost = true,
        FpsCap = 30,
        BlockAcc = false,
        BlackScreen = false,
        FarmBoneForx2EXP = false,
        AutoGodhuman = (getgenv().KaitunState.AutoGodhuman ~= false),
        ["Distance Farm Aura"] = 300,
        ["Kill Mob"] = (getgenv().KaitunState.AuraFarm == true),
        ["Bring Mob"] = true,
        WebhookEnabled = true,
        WebhookUrl = "https://discord.com/api/webhooks/1356613915450019851/VbTXE0iVdFW-IucmT4ysRITBzzonfcon4V5QQY5AKQmk8hEI3JkI6pSPErNqT-_BbM58",
        WebhookIntervalMinutes = 5,
        GetItems = {
            Melee = {
                ["Superhuman"] = true,
                ["Death Step"] = true,
                ["Sharkman Karate"] = true,
                ["Electric Claw"] = true,
                ["Dragon Talon"] = true,
                ["Godhuman"] = (getgenv().KaitunState.AutoGodhuman ~= false)
            },
            Sword = {
                ["Saber"] = true,
                ["Gravity Blade"] = true,
                ["Rengoku"] = true,
                ["Soul Cane"] = true,
                ["Bisento"] = true,
                ["Midnight Blade"] = true,
                ["Buddy Sword"] = true,
                ["Spikey Trident"] = true,
                ["Hallow Scythe"] = true,
                ["Cursed Dual Katana"] = true
            },
            Gun = {
                ["Serpent Bow"] = true,
                ["Kabucha"] = true,
                ["Skull Guitar"] = true
            },
            Accessory = {
                ["Ghoul Mask"] = true,
                ["Pilot Helmet"] = true,
                ["Lei"] = true
            },
            Race = {
                ["Race V2"] = true
            }
        },
        BuyHaki = {
            ["Enhancement"] = true,
            ["Skyjump"] = true,
            ["Flash Step"] = true,
            ["Observation"] = true,
            ["Legendary Haki"] = true
        }
    }

    Config = bananaConfig
    getgenv().Config = bananaConfig

    task.spawn(function()
        local okB, errB = pcall(function()
            return loadstring(game:HttpGet("https://banana-hub.xyz/loader/banana.lua"))()
        end)
        if not okB then
            warn("[KaitunLevel] Banana kaitunbf error:", tostring(errB))
        end
    end)

    -- Auto-hide Banana's default Kaitun UI & scrape its Active Mission status
    task.spawn(function()
        local CoreGui = game:GetService("CoreGui")
        local bananaGui = nil
        for _ = 1, 30 do
            task.wait(1)
            for _, root in ipairs({(gethui and gethui()), CoreGui, lp:FindFirstChild("PlayerGui")}) do
                if root then
                    for _, sg in ipairs(root:GetChildren()) do
                        if sg:IsA("ScreenGui") and sg.Name ~= "KaitunLevelUI" then
                            for _, desc in ipairs(sg:GetDescendants()) do
                                if desc:IsA("TextLabel") and string.find(desc.Text or "", "Banana Cat") then
                                    sg.Enabled = false
                                    bananaGui = sg
                                    break
                                end
                            end
                        end
                        if bananaGui then break end
                    end
                end
                if bananaGui then break end
            end
            if bananaGui then break end
        end

        while bananaGui and bananaGui.Parent do
            pcall(function()
                if bananaGui.Enabled then bananaGui.Enabled = false end
                local foundMission = ""
                for _, desc in ipairs(bananaGui:GetDescendants()) do
                    if desc:IsA("TextLabel") then
                        local clean = string.gsub(desc.Text or "", "<[^>]+>", "")
                        if clean == "Active mission" and desc.Parent then
                            for _, sib in ipairs(desc.Parent:GetChildren()) do
                                if sib:IsA("TextLabel") and sib ~= desc then
                                    local st = string.gsub(sib.Text or "", "<[^>]+>", "")
                                    if #st > 3 and not string.find(st, "^Quest:") and #st > #foundMission then
                                        foundMission = st
                                    end
                                end
                            end
                        end
                    end
                end
                if foundMission == "" then
                    for _, desc in ipairs(bananaGui:GetDescendants()) do
                        if desc:IsA("TextLabel") then
                            local t = string.gsub(desc.Text or "", "<[^>]+>", "")
                            if string.find(t, "Farming") or string.find(t, "Getting") or string.find(t, "Mastery")
                                or string.find(t, "Waiting") or string.find(t, "Idle") or string.find(t, "Buying") then
                                if #t > #foundMission and #t < 95 then
                                    foundMission = t
                                end
                            end
                        end
                    end
                end
                if foundMission ~= "" then
                    Runtime.BananaMission = foundMission
                end
            end)
            task.wait(2)
        end
    end)
end
