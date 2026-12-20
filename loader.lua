--[[
    Kaitun Level — Ready-to-Use Loader (Banana Cat Hub V2 Headless Wrapper)
    Repo: https://github.com/koli0463/kaitun-level (branch: main)
]]

getgenv().Key = getgenv().Key or "64f00fbe7611e284be4acb47"
getgenv().AUTO_REEXEC_KAITUN = true
getgenv().KaitunState = getgenv().KaitunState or {
    EnableKaitun      = true,  -- Always ON at startup; OFF forces hard stop
    DisableRendering  = true,  -- Always ON at startup (Black Screen)
    AutoMasteryRouter = true,  -- Sea 3: Lv<2800 -> AuraFarm(300) | Lv>=2800 -> AutoKatakuri/AutoBone
    ForceAuraFarm     = false,
    ForceAutoBone     = false,
    ForceAutoKatakuri = false,
    AutoRipIndra      = true,
    AutoDoughKing     = true,
    AutoMirageLever   = true,
    AutoRaceV3        = true,
    SafeZoneChalice   = true,
    AutoGodhuman      = true,
    AutoItems         = true,
    IdleFarmLevel     = true,
    AutoBuyFruits     = true,
    AutoExecute       = true,
    WebhookEnabled    = true,
    WebhookUrl        = "https://discord.com/api/webhooks/1356613915450019851/VbTXE0iVdFW-IucmT4ysRITBzzonfcon4V5QQY5AKQmk8hEI3JkI6pSPErNqT-_BbM58",
    Tracker           = false,
}

loadstring(game:HttpGet("https://raw.githubusercontent.com/koli0463/kaitun-level/main/KaitunLevel.lua"))()
