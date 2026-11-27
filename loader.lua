-- FOX Macro for TDX — GitHub Loader
local REPO_BASE = "https://raw.githubusercontent.com/Zer0mistakes/fox-tdx-macro/main/src/"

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

local config = fetch("config.lua")
local engine = fetch("engine.lua")(config)
local ui = fetch("ui.lua")(config, engine)

ui.Init()
