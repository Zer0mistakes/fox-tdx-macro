-- FOX Macro for TDX — Configuration, State & Cleanup
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local VirtualInputManager = game:GetService("VirtualInputManager")
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")
local CoreGui = game:GetService("CoreGui")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")
local env = (getgenv and getgenv()) or _G

-- ================= ОЧИСТКА ОТ ПРОШЛОГО ЗАПУСКА =================
local runToken = {}
env.FoxMacroRunToken = runToken
env.FoxMacroRecording = false
env.FoxMacroQueue = {}
env.FoxMacroEventQueue = {}
env.FoxMacroOnRemote = nil
env.FoxMacroOnRemoteV2 = nil

if type(env.FoxMacroConns) == "table" then
    for _, conn in ipairs(env.FoxMacroConns) do
        pcall(function() conn:Disconnect() end)
    end
end
env.FoxMacroConns = {}

if isfile and delfile then
    for _, tmp in ipairs({ "FoxMacros/tdx_logic_inspect.txt", "FoxMacros/tdx_wrappers_inspect.txt" }) do
        if isfile(tmp) then pcall(delfile, tmp) end
    end
end

local function trackConn(conn)
    table.insert(env.FoxMacroConns, conn)
    return conn
end

local function getUiParent()
    if gethui then
        local ok, res = pcall(gethui)
        if ok and res then return res end
    end
    local ok = pcall(function() return CoreGui.Name end)
    if ok then return CoreGui end
    return PlayerGui
end

local UiParent = getUiParent()

for _, name in ipairs({ "FoxMacro_Main", "FoxMacro_Log", "FoxMacro_NL", "FoxMacro_Dock" }) do
    local old = UiParent:FindFirstChild(name) or PlayerGui:FindFirstChild(name)
    if old then old:Destroy() end
end

-- ================= КОНФИГ =================
local CONFIG = {
    Folder = "FoxMacros",
    SameTowerGapMin = 0.28,
    SameTowerGapMax = 0.42,
    SwitchTowerGapMin = 0.40,
    SwitchTowerGapMax = 0.85,
    PostPlaceGapMin = 0.22,
    PostPlaceGapMax = 0.48,
    PlaceMaxWaitSec = 14.0,
    PlaceRetryInterval = 0.16,
    UpgradeMaxWaitSec = 10.0,
    UpgradeRetryInterval = 0.35,
    AbilityUiWaitSec = 1.25,
    MaxLogLines = 400,

    -- Параметры умной 360° спирали постановки (в студах)
    SpiralMinRadius = 0.03,
    SpiralMaxRadius = 1.35,
    SpiralCandidateCount = 36,

    RemoteBlacklist = {
        "Ping", "Heartbeat", "Camera", "Look", "Mouse", "Chat",
        "Analytics", "Telemetry", "CharacterSound", "Replication", "UpdatePos",
        "SkipWaveVoteCast"
    },

    TowerTargetRemotes = {
        "towerupgraderequest",
        "toweruseabilityrequest",
        "selltower",
        "towersell",
        "changequerytype",
        "towerretarget",
        "settarget",
        "retarg"
    }
}

-- ================= СОСТОЯНИЕ =================
local State = {
    SelectedMacro = nil,
    Recording = false,
    Playing = false,
    StartTime = 0,
    Actions = {},
    PendingPlaces = {},
    UsedRecHashes = {},
    Settings = {
        NativeHudAbilities = true,
        HumanCoordJitter = true,
        HumanTimingJitter = true,
        AutoSpeed = false,
        AutoReturnLobby = false
    }
}

-- ================= ФАЙЛЫ МАКРОСОВ =================
local function ensureFolder()
    if isfolder and makefolder and not isfolder(CONFIG.Folder) then
        makefolder(CONFIG.Folder)
    end
end

local function sanitizeName(str)
    str = string.gsub(str or "", "[^%w_%-%s]", "")
    str = string.gsub(str, "^%s*(.-)%s*$", "%1")
    str = string.gsub(str, "%s+", "_")
    return str
end

local function getMacroPath(name)
    return CONFIG.Folder .. "/" .. name .. ".json"
end

local function getMacroList()
    ensureFolder()
    local list = {}
    if not listfiles then return list end
    local ok, files = pcall(listfiles, CONFIG.Folder)
    if not ok or type(files) ~= "table" then return list end

    for _, fullPath in ipairs(files) do
        local fileName = string.match(fullPath, "([^/\\]+)$")
        if fileName and string.sub(fileName, -5) == ".json" then
            table.insert(list, string.sub(fileName, 1, -6))
        end
    end
    table.sort(list)
    return list
end

return {
    Services = {
        HttpService = HttpService,
        Players = Players,
        ReplicatedStorage = ReplicatedStorage,
        VirtualInputManager = VirtualInputManager,
        GuiService = GuiService,
        UserInputService = UserInputService,
        CoreGui = CoreGui,
        TweenService = TweenService,
        RunService = RunService
    },
    LocalPlayer = LocalPlayer,
    PlayerGui = PlayerGui,
    UiParent = UiParent,
    env = env,
    runToken = runToken,
    CONFIG = CONFIG,
    State = State,
    trackConn = trackConn,
    getUiParent = getUiParent,
    ensureFolder = ensureFolder,
    sanitizeName = sanitizeName,
    getMacroPath = getMacroPath,
    getMacroList = getMacroList,
    LoaderSnippet = 'loadstring(game:HttpGet("https://raw.githubusercontent.com/Zer0mistakes/fox-tdx-macro/main/loader.lua"))()'
}
