--[[
    Kaitun Level — Personal Blox Fruits Kaitun Controller
    Priority Order:
      1. Chalice Protection (SafeZone)
      2. rip_indra + Sealed King (Priority #1)
      3. Race V3 (Wenlocktoad)
      4. Dough King (ONLY if rip_indra Stage >= 1 AND missing Mirror Fractal)
      5. Mirage Island + Blue Gear + Pull Lever
      6. Items & Haki (including Kabucha, Skull Guitar, CDK, Godhuman)
      7. Idle Fallback -> Farm Level
]]

repeat task.wait() until game:IsLoaded() and game.Players.LocalPlayer

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TeleportService = game:GetService("TeleportService")
local HttpService = game:GetService("HttpService")

local lp = Players.LocalPlayer
local CommF = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("CommF_")

-- FPS Cap 30
if setfpscap then
    pcall(setfpscap, 30)
end

-- Load KaitunUI Library (replace RAW_UI_URL with your GitHub raw link after pushing)
local RAW_UI_URL = getgenv().KAITUN_UI_URL or ""
local KaitunUI
if RAW_UI_URL ~= "" then
    KaitunUI = loadstring(game:HttpGet(RAW_UI_URL))()
elseif isfile and isfile("KaitunUI.lua") then
    KaitunUI = loadfile("KaitunUI.lua")()
else
    warn("[KaitunLevel] Please set getgenv().KAITUN_UI_URL to your GitHub raw KaitunUI.lua URL.")
    return
end

-- State flags controlled by Manual tab
getgenv().KaitunState = {
    AutoRipIndra = true,
    AutoDoughKing = true, -- Conditional: only when Stage >= 1 and Mirror Fractal == 0
    AutoMirageLever = true,
    AutoRaceV3 = true,
    SafeZoneChalice = true,
    SmartHop = true,
    IdleFarmLevel = true,
}

-- Create UI Window ("Kaitun Level")
local ui = KaitunUI.CreateWindow({
    Title = "Kaitun Level",
    LogoImage = getgenv().KAITUN_LOGO_ID or "", -- Optional: rbxassetid:// of your Blue Dragon image
})

-- 1) TOP HERO SECTION (~30% center prominence): Core Status
local cLevel  = ui:AddCoreStatus("Level", "Loading...", false)
local cRace   = ui:AddCoreStatus("Race / V3", "Loading...", false)
local cLever  = ui:AddCoreStatus("Pull Lever", "Checking...", false)
local cIndra  = ui:AddCoreStatus("rip_indra", "Stage ?", false)
local cMirror = ui:AddCoreStatus("Mirror Fractal", "Checking...", false)
local cValk   = ui:AddCoreStatus("Valkyrie Helm", "Checking...", false)

-- 2) BOTTOM SECTION: Items & Melee Checks
local iGodhuman = ui:AddItemStatus("Godhuman", false)
local iSkull    = ui:AddItemStatus("Skull Guitar", false)
local iCDK      = ui:AddItemStatus("CDK", false)
local iKabucha  = ui:AddItemStatus("Kabucha", false)
local iHallow   = ui:AddItemStatus("Hallow Scythe", false)
local iSpikey   = ui:AddItemStatus("Spikey Trident", false)

-- 3) MANUAL TAB TOGGLES
ui:AddManualToggle("Auto rip_indra (Ưu tiên #1)", "Đánh rip_indra & nói chuyện Sealed King", true, function(v)
    getgenv().KaitunState.AutoRipIndra = v
end)
ui:AddManualToggle("Auto Dough King (Nếu thiếu Mirror)", "Chỉ chạy khi đã xong rip_indra nhưng thiếu Mirror Fractal", true, function(v)
    getgenv().KaitunState.AutoDoughKing = v
end)
ui:AddManualToggle("Auto Mirage & Pull Lever", "Tìm Mirage Island, nhặt Blue Gear & gạt cần", true, function(v)
    getgenv().KaitunState.AutoMirageLever = v
end)
ui:AddManualToggle("Auto Race V3", "Tự làm nhiệm vụ Wenlocktoad lên V3", true, function(v)
    getgenv().KaitunState.AutoRaceV3 = v
end)
ui:AddManualToggle("SafeZone Khi Có Chalice", "Tự về Castle SafeZone ngay khi nhặt được Chalice", true, function(v)
    getgenv().KaitunState.SafeZoneChalice = v
end)
ui:AddManualToggle("Tích hợp Smart Hop", "Tự nhảy server tìm boss / Mirage theo ưu tiên", true, function(v)
    getgenv().KaitunState.SmartHop = v
end)
ui:AddManualToggle("Farm Level Khi Nhàn Rỗi", "Chỉ farm level khi không có mục tiêu ưu tiên nào", true, function(v)
    getgenv().KaitunState.IdleFarmLevel = v
end)

-- Inventory Helper (with PlayerGui fallback for v30.1.7-Sea3 getInventory == nil)
local function getOwnedItems()
    local owned = {}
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
                if obj:IsA("Frame") or obj:IsA("ImageButton") or obj:IsA("TextButton") then
                    if obj.Name == "Mirror Fractal" or obj.Name == "Valkyrie Helm"
                        or obj.Name == "Skull Guitar" or obj.Name == "Cursed Dual Katana"
                        or obj.Name == "Kabucha" or obj.Name == "Hallow Scythe"
                        or obj.Name == "Spikey Trident" then
                        owned[obj.Name] = owned[obj.Name] or 1
                    end
                end
            end
        end
    end
    -- Also check Backpack & Character
    for _, container in ipairs({lp:FindFirstChild("Backpack"), lp.Character}) do
        if container then
            for _, tool in ipairs(container:GetChildren()) do
                owned[tool.Name] = owned[tool.Name] or 1
            end
        end
    end
    return owned
end

-- Live Status Updater Loop
task.spawn(function()
    while ui.ScreenGui and ui.ScreenGui.Parent do
        pcall(function()
            local data = lp:FindFirstChild("Data")
            local lvl = data and data:FindFirstChild("Level") and tonumber(data.Level.Value) or 0
            local race = data and data:FindFirstChild("Race") and tostring(data.Race.Value) or "Unknown"

            local okV3, v3Res = pcall(function() return CommF:InvokeServer("Wenlocktoad", "1") end)
            local isV3 = okV3 and v3Res == -2

            local okDoor, door = pcall(function() return CommF:InvokeServer("CheckTempleDoor") end)
            local pulled = okDoor and door == true

            local okV4, stageRes = pcall(function() return CommF:InvokeServer("RaceV4Progress", "Check") end)
            local stage = (okV4 and tonumber(stageRes)) or 0

            local okGH, ghRes = pcall(function() return CommF:InvokeServer("BuyGodhuman", true) end)
            local hasGodhuman = (okGH and ghRes == 1)

            local owned = getOwnedItems()
            local mirrorCnt = owned["Mirror Fractal"] or 0
            local hasValk = (owned["Valkyrie Helm"] or 0) > 0

            cLevel:Set(lvl >= 2550, "Lv. " .. tostring(lvl))
            cRace:Set(isV3, race .. (isV3 and " (V3)" or " (V1/V2)"))
            cLever:Set(pulled, pulled and "ĐÃ GẠT" or "CHƯA GẠT")
            cIndra:Set(stage > 0, "Stage " .. tostring(stage))
            cMirror:Set(mirrorCnt > 0, mirrorCnt > 0 and ("Có x" .. mirrorCnt) or "Thiếu")
            cValk:Set(hasValk, hasValk and "Đã có" or "Thiếu")

            iGodhuman:Set(hasGodhuman or (owned["Godhuman"] or 0) > 0)
            iSkull:Set((owned["Skull Guitar"] or 0) > 0)
            iCDK:Set((owned["Cursed Dual Katana"] or 0) > 0)
            iKabucha:Set((owned["Kabucha"] or 0) > 0)
            iHallow:Set((owned["Hallow Scythe"] or 0) > 0)
            iSpikey:Set((owned["Spikey Trident"] or 0) > 0)
        end)
        task.wait(5)
    end
end)

-- SafeZone Chalice Guard
task.spawn(function()
    local safeCF = CFrame.new(-5075, 315, -3150)
    while task.wait(0.8) do
        if getgenv().KaitunState.SafeZoneChalice then
            local char = lp.Character
            local bp = lp:FindFirstChild("Backpack")
            local hasChalice = (char and char:FindFirstChild("God's Chalice")) or (bp and bp:FindFirstChild("God's Chalice"))
            if hasChalice and char and char:FindFirstChild("HumanoidRootPart") then
                char.HumanoidRootPart.CFrame = safeCF
            end
        end
    end
end)

-- Banana kaitunbf Config (Idle Level + Items + Kabucha + FpsCap 30)
if getgenv().ENABLE_BANANA_KAITUN then
    getgenv().__BANANA_SCRIPT_ROUTE = "kaitunbf"
    Config = {
        Team = "Pirates",
        FastTween = true,
        AutoHop = true,
        HopWhenIdle = true,
        FpsBoost = true,
        FpsCap = 30,
        BlockAcc = false,
        BlackScreen = false,
        FarmBoneForx2EXP = false,
        WebhookEnabled = false,
        WebhookUrl = "",
        WebhookIntervalMinutes = 5,
        GetItems = {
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
    loadstring(game:HttpGet("https://banana-hub.xyz/loader/banana.lua"))()
end
