-- FOX Macro for TDX — Core Engine (Recording, Replay, Smart Placement, Auto-Verified Upgrades, HUD Abilities)
return function(C)
    local S = C.Services
    local HttpService = S.HttpService
    local ReplicatedStorage = S.ReplicatedStorage
    local VirtualInputManager = S.VirtualInputManager
    local GuiService = S.GuiService
    local LocalPlayer = C.LocalPlayer
    local PlayerGui = C.PlayerGui
    local env = C.env
    local runToken = C.runToken
    local CONFIG = C.CONFIG
    local State = C.State

    local Engine = {
        IgnoredGuis = {},
        Callbacks = {}
    }

    local function emitLog(text, color)
        if Engine.Callbacks.OnLog then
            Engine.Callbacks.OnLog(text, color)
        end
    end

    local function emitStatus(text)
        if Engine.Callbacks.OnStatus then
            Engine.Callbacks.OnStatus(text)
        end
    end

    local function emitStateChange()
        if Engine.Callbacks.OnStateChange then
            Engine.Callbacks.OnStateChange()
        end
    end

    local function emitMacroListChanged()
        if Engine.Callbacks.OnMacroListChanged then
            Engine.Callbacks.OnMacroListChanged()
        end
    end

    -- ================= МОДУЛИ TDX ДЛЯ ПРОВЕРКИ ПОЗИЦИИ И ДЕНЕГ =================
    local PlacementHandler, ResourceManager
    pcall(function()
        local common = ReplicatedStorage:WaitForChild("TDX_Shared", 3):WaitForChild("Common", 3)
        PlacementHandler = require(common:WaitForChild("PlacementHandler", 3))
        ResourceManager = require(common:WaitForChild("ResourceManager", 3))
    end)

    local towerConfigCache = {}
    local function getTowerConfigSafe(towerName)
        if not towerName or not ResourceManager then return nil end
        if towerConfigCache[towerName] ~= nil then
            return towerConfigCache[towerName] or nil
        end
        local ok, cfg = pcall(ResourceManager.GetTowerConfig, towerName)
        towerConfigCache[towerName] = (ok and cfg) or false
        return (ok and cfg) or nil
    end

    local function getPlayerCash()
        local okAttr, attr = pcall(function() return LocalPlayer:GetAttribute("Cash") end)
        if okAttr and type(attr) == "number" then
            return attr
        end
        local ls = LocalPlayer:FindFirstChild("leaderstats")
        if ls then
            for _, statName in ipairs({ "Cash", "Money", "Gold", "Coins", "Credits" }) do
                local stat = ls:FindFirstChild(statName)
                if stat and (stat:IsA("IntValue") or stat:IsA("NumberValue")) then
                    return stat.Value
                end
            end
        end
        return nil
    end

    local function isPositionValidLocal(pos, towerName, placedRecords)
        local cfg = getTowerConfigSafe(towerName)
        local minSpacing = (cfg and type(cfg.Radius) == "number") and (cfg.Radius * 1.65) or 1.25

        -- Мягкий локальный фильтр (0.72), чтобы не отклонять плотные валидные слоты; точную коллизию проверяет PlacementHandler
        if placedRecords then
            for _, rec in ipairs(placedRecords) do
                local rSum = (rec.radius and cfg and cfg.Radius) and (rec.radius + cfg.Radius) or minSpacing
                local dx = pos.X - rec.pos.X
                local dz = pos.Z - rec.pos.Z
                if (dx * dx + dz * dz) < (rSum * rSum * 0.72) then
                    return false
                end
            end
        end

        if PlacementHandler and type(PlacementHandler.Check) == "function" and cfg then
            local ok, valid = pcall(PlacementHandler.Check, pos, cfg)
            if ok and valid == false then
                return false
            end
        end

        return true
    end

    -- ================= ПАМЯТЬ БАШЕН И АВТООПРЕДЕЛЕНИЕ УРОВНЯ =================
    local function getTorsoFromTowerObj(obj)
        local curAnim = rawget(obj, "CurrentAnimation")
        if type(curAnim) == "table" then
            local ch = rawget(curAnim, "Character")
            if type(ch) == "table" then
                local torso = rawget(ch, "Torso")
                if typeof(torso) == "Instance" then
                    return torso
                end
            end
        end

        for _, fieldName in ipairs({ "AnimationsFlattened", "Animations" }) do
            local anims = rawget(obj, fieldName)
            if type(anims) == "table" then
                for _, anim in pairs(anims) do
                    if type(anim) == "table" then
                        local ch = rawget(anim, "Character")
                        if type(ch) == "table" then
                            local torso = rawget(ch, "Torso")
                            if typeof(torso) == "Instance" then
                                return torso
                            end
                        end
                    end
                end
            end
        end
        return nil
    end

    local function isValidHash(num, usedSet, rejectCountVal)
        if type(num) ~= "number" or num <= 0 or num ~= math.floor(num) then return false end
        if num == LocalPlayer.UserId then return false end
        if rejectCountVal and num == rejectCountVal then return false end
        if usedSet and usedSet[num] then return false end
        return true
    end

    local function findTowerHashInMemory(placePos, usedSet, rejectCountVal)
        if not placePos or not getgc then return nil, nil end

        local bestHash, bestObj, bestDist = nil, nil, 4.5
        local ok, gc = pcall(getgc, true)
        if not ok or type(gc) ~= "table" then return nil, nil end

        for _, obj in ipairs(gc) do
            if type(obj) == "table" and rawget(obj, "EntityClass") == "Tower" then
                local hash = rawget(obj, "Hash")
                if isValidHash(hash, usedSet, rejectCountVal) then
                    local torso = getTorsoFromTowerObj(obj)
                    if torso and torso:IsA("BasePart") then
                        local dist = (torso.Position - placePos).Magnitude
                        if dist < bestDist then
                            bestDist = dist
                            bestHash = hash
                            bestObj = obj
                        end
                    end
                end
            end
        end

        return bestHash, bestObj
    end

    -- Кэшируемый детектор полей уровня башни (заполняется либо быстрым поиском, либо авто-диффом на первом апгрейде)
    local detectedAccessor = nil

    local function readByAccessor(towerObj, acc, path)
        if type(towerObj) ~= "table" or not acc then return nil end
        local target = acc.subKey and rawget(towerObj, acc.subKey) or towerObj
        if type(target) ~= "table" then return nil end

        local spec = acc.pathFields[path]
        if type(spec) == "string" then
            local v = rawget(target, spec)
            if type(v) == "number" then return v end
        elseif type(spec) == "table" and spec.nestedKey then
            local sub = rawget(target, spec.nestedKey)
            if type(sub) == "table" and type(sub[path]) == "number" then
                return sub[path]
            end
        end
        return nil
    end

    local function extractLevelFromTable(tbl, path)
        if type(tbl) ~= "table" then return nil end

        local pathKey = "Path" .. tostring(path)
        local namedPrefix = (path == 1 and "Top") or (path == 2 and "Bottom") or nil

        local fieldCandidates = {
            pathKey .. "Level",
            pathKey,
            pathKey .. "Upgrades"
        }
        if namedPrefix then
            table.insert(fieldCandidates, namedPrefix .. "PathLevel")
            table.insert(fieldCandidates, namedPrefix .. "Path")
        end

        for _, k in ipairs(fieldCandidates) do
            local v = rawget(tbl, k)
            if type(v) == "number" then
                return v
            end
        end

        for _, tblKey in ipairs({ "Levels", "PathLevels", "Upgrades", "UpgradeLevels" }) do
            local sub = rawget(tbl, tblKey)
            if type(sub) == "table" and type(sub[path]) == "number" then
                return sub[path]
            end
        end

        for _, fnName in ipairs({ "GetLevelOnPath", "GetPathLevel", "GetLevel" }) do
            local okFn, fn = pcall(function() return tbl[fnName] end)
            if okFn and type(fn) == "function" then
                local okLvl, lvl = pcall(fn, tbl, path)
                if okLvl and type(lvl) == "number" then
                    return lvl
                end
            end
        end

        return nil
    end

    local function getTowerPathLevel(towerObj, path)
        if type(towerObj) ~= "table" or type(path) ~= "number" then return nil end

        if detectedAccessor then
            local v = readByAccessor(towerObj, detectedAccessor, path)
            if type(v) == "number" then
                return v
            end
        end

        local lh = rawget(towerObj, "LevelHandler")
        local lvl = extractLevelFromTable(lh, path)
        if lvl ~= nil then return lvl end

        lvl = extractLevelFromTable(towerObj, path)
        if lvl ~= nil then return lvl end

        for k, v in pairs(towerObj) do
            if type(k) == "string" and type(v) == "table" and v ~= lh then
                local low = string.lower(k)
                if string.find(low, "level", 1, true)
                    or string.find(low, "upgrade", 1, true)
                    or string.find(low, "path", 1, true)
                    or string.find(low, "stat", 1, true)
                    or string.find(low, "data", 1, true)
                    or string.find(low, "handler", 1, true)
                then
                    lvl = extractLevelFromTable(v, path)
                    if lvl ~= nil then return lvl end
                end
            end
        end

        return nil
    end

    local IGNORED_SUBTABLES = {
        CurrentAnimation = true,
        AnimationsFlattened = true,
        Animations = true,
        Parent = true
    }

    local function snapshotZeroFields(towerObj)
        local snap = {}
        if type(towerObj) ~= "table" then return snap end

        local function scanTable(tbl, subKey)
            for k, v in pairs(tbl) do
                if type(k) == "string" and not IGNORED_SUBTABLES[k] then
                    if v == 0 then
                        table.insert(snap, { subKey = subKey, fieldKey = k })
                    elseif type(v) == "table" then
                        if v[1] == 0 and v[2] == 0 then
                            table.insert(snap, { subKey = subKey, nestedKey = k })
                        elseif not subKey then
                            scanTable(v, k)
                        end
                    end
                end
            end
        end

        scanTable(towerObj, nil)
        return snap
    end

    local function inferCounterpartKey(key, path)
        if type(key) ~= "string" then return nil end
        local other = (path == 1) and "2" or "1"
        local cur = tostring(path)
        if string.find(key, cur, 1, true) then
            local swapped = string.gsub(key, cur, other, 1)
            if swapped ~= key then return swapped end
        end
        if path == 1 and string.find(key, "Top", 1, true) then
            return string.gsub(key, "Top", "Bottom", 1)
        elseif path == 2 and string.find(key, "Bottom", 1, true) then
            return string.gsub(key, "Bottom", "Top", 1)
        elseif path == 1 and string.find(key, "top", 1, true) then
            return string.gsub(key, "top", "bottom", 1)
        elseif path == 2 and string.find(key, "bottom", 1, true) then
            return string.gsub(key, "bottom", "top", 1)
        end
        return nil
    end

    local function discoverFieldFromDiff(towerObj, snap, path)
        if type(towerObj) ~= "table" or type(snap) ~= "table" then return false end

        local bestEntry, bestVal = nil, nil
        for _, entry in ipairs(snap) do
            local target = entry.subKey and rawget(towerObj, entry.subKey) or towerObj
            if type(target) == "table" then
                if entry.nestedKey then
                    local sub = rawget(target, entry.nestedKey)
                    local val = type(sub) == "table" and sub[path] or nil
                    if type(val) == "number" and val >= 1 and val <= 5 and val == math.floor(val) then
                        bestEntry = entry
                        bestVal = val
                        break
                    end
                elseif entry.fieldKey then
                    local val = rawget(target, entry.fieldKey)
                    if type(val) == "number" and val >= 1 and val <= 5 and val == math.floor(val) then
                        local low = string.lower(entry.fieldKey)
                        local priority = string.find(low, "level", 1, true)
                            or string.find(low, "path", 1, true)
                            or string.find(low, "upgrade", 1, true)
                        bestEntry = entry
                        bestVal = val
                        if priority then break end
                    end
                end
            end
        end

        if not bestEntry then return false end

        local target = bestEntry.subKey and rawget(towerObj, bestEntry.subKey) or towerObj
        local pathFields = {}
        local desc = bestEntry.subKey and (bestEntry.subKey .. ".") or ""

        if bestEntry.nestedKey then
            pathFields[1] = { nestedKey = bestEntry.nestedKey }
            pathFields[2] = { nestedKey = bestEntry.nestedKey }
            desc = desc .. bestEntry.nestedKey .. "[path]"
        else
            pathFields[path] = bestEntry.fieldKey
            local otherPath = (path == 1) and 2 or 1
            local otherKey = inferCounterpartKey(bestEntry.fieldKey, path)
            if otherKey and type(rawget(target, otherKey)) == "number" then
                pathFields[otherPath] = otherKey
            end
            desc = desc .. bestEntry.fieldKey
        end

        detectedAccessor = {
            subKey = bestEntry.subKey,
            pathFields = pathFields
        }

        emitLog(string.format("[AUTO] Обнаружено поле уровня: %s (сейчас L%d)", desc, bestVal), Color3.fromRGB(115, 220, 255))
        return true
    end

    local function formatTowerKeysSummary(towerObj)
        local keys = {}
        local subParts = {}
        for k, v in pairs(towerObj) do
            local ks = tostring(k)
            table.insert(keys, ks)
            if type(v) == "table" and type(k) == "string" and not IGNORED_SUBTABLES[k] then
                local low = string.lower(k)
                if string.find(low, "level", 1, true)
                    or string.find(low, "upgrade", 1, true)
                    or string.find(low, "path", 1, true)
                    or string.find(low, "handler", 1, true)
                then
                    local sk = {}
                    for subKey in pairs(v) do
                        table.insert(sk, tostring(subKey))
                    end
                    table.sort(sk)
                    table.insert(subParts, ks .. ": {" .. table.concat(sk, ", ") .. "}")
                end
            end
        end
        table.sort(keys)
        local msg = "Tower keys: " .. table.concat(keys, ", ")
        if #subParts > 0 then
            table.sort(subParts)
            msg = msg .. " | Subtables: " .. table.concat(subParts, "; ")
        end
        return msg
    end

    -- ================= СЕРИАЛИЗАЦИЯ =================
    local function serializeValue(v)
        local t = typeof(v)
        if t == "nil" then
            return { __type = "nil" }
        elseif t == "Vector3" then
            return { __type = "Vector3", x = v.X, y = v.Y, z = v.Z }
        elseif t == "Vector2" then
            return { __type = "Vector2", x = v.X, y = v.Y }
        elseif t == "CFrame" then
            return { __type = "CFrame", c = { v:GetComponents() } }
        elseif t == "Instance" then
            return { __type = "Instance", path = v:GetFullName() }
        elseif t == "EnumItem" then
            return { __type = "EnumItem", enumType = tostring(v.EnumType), name = v.Name }
        elseif t == "table" then
            local out = {}
            for k, val in pairs(v) do
                out[k] = serializeValue(val)
            end
            return out
        elseif t == "number" or t == "string" or t == "boolean" then
            return v
        end
        return { __type = "unsupported", raw = tostring(v) }
    end

    local function resolveInstance(fullName)
        local parts = string.split(fullName, ".")
        local current = game
        for i, name in ipairs(parts) do
            if i == 1 then
                local ok, svc = pcall(function() return game:GetService(name) end)
                current = (ok and svc) or current:FindFirstChild(name)
            else
                current = current and current:FindFirstChild(name)
            end
            if not current then return nil end
        end
        return current
    end

    local function deserializeValue(v, offsetVec)
        if type(v) == "table" then
            if v.__type == "nil" then
                return nil
            elseif v.__type == "Vector3" then
                local ox = offsetVec and offsetVec.X or 0
                local oz = offsetVec and offsetVec.Z or 0
                return Vector3.new(v.x + ox, v.y, v.z + oz)
            elseif v.__type == "Vector2" then
                return Vector2.new(v.x, v.y)
            elseif v.__type == "CFrame" then
                return CFrame.new(table.unpack(v.c))
            elseif v.__type == "Instance" then
                return resolveInstance(v.path)
            elseif v.__type == "EnumItem" then
                local ok, e = pcall(function() return Enum[v.enumType][v.name] end)
                return ok and e or nil
            elseif v.__type == "unsupported" then
                return nil
            else
                local out = {}
                for k, val in pairs(v) do
                    out[k] = deserializeValue(val, offsetVec)
                end
                return out
            end
        end
        return v
    end

    local function formatArgsPreview(list, count)
        if type(list) ~= "table" then return "" end
        local n = count or #list
        local parts = {}
        for i = 1, math.min(n, 5) do
            local a = list[i]
            if type(a) == "table" then
                if a.__type == "Vector3" then
                    table.insert(parts, string.format("Vec3(%.2f,%.1f,%.2f)", a.x, a.y, a.z))
                elseif a.__type == "nil" then
                    table.insert(parts, "nil")
                elseif a.__type == "Instance" then
                    table.insert(parts, string.match(a.path, "([^.]+)$") or "Inst")
                else
                    table.insert(parts, "{tbl}")
                end
            elseif typeof(a) == "Vector3" then
                table.insert(parts, string.format("Vec3(%.2f,%.1f,%.2f)", a.X, a.Y, a.Z))
            elseif typeof(a) == "Instance" then
                table.insert(parts, a.Name)
            elseif type(a) == "string" then
                table.insert(parts, '"' .. a .. '"')
            elseif type(a) == "number" and a ~= math.floor(a) then
                table.insert(parts, string.format("%.2f", a))
            else
                table.insert(parts, tostring(a))
            end
        end
        if n > 5 then table.insert(parts, "...") end
        return table.concat(parts, ", ")
    end

    local function isPlaceRemote(name)
        return string.find(string.lower(name or ""), "placetower", 1, true) ~= nil
    end

    local function isAbilityRemote(name)
        return string.find(string.lower(name or ""), "toweruseabilityrequest", 1, true) ~= nil
    end

    local function isUpgradeRemote(name)
        return string.find(string.lower(name or ""), "towerupgraderequest", 1, true) ~= nil
    end

    local function isTowerTargetRemote(name)
        local lower = string.lower(name or "")
        for _, pat in ipairs(CONFIG.TowerTargetRemotes) do
            if string.find(lower, pat, 1, true) then
                return true
            end
        end
        return false
    end

    local function extractPlaceMeta(argsList, count)
        local towerName, placePos = nil, nil
        for i = 1, (count or #argsList) do
            local a = argsList[i]
            if not towerName and type(a) == "string" then
                towerName = a
            elseif not placePos and typeof(a) == "Vector3" then
                placePos = a
            elseif not placePos and type(a) == "table" and a.__type == "Vector3" then
                placePos = Vector3.new(a.x, a.y, a.z)
            end
        end
        return towerName, placePos
    end

    -- ================= ШТАТНЫЙ UI КЛИКЕР И СПОСОБНОСТИ =================
    local function isIgnoredGui(inst)
        for _, g in ipairs(Engine.IgnoredGuis) do
            if inst == g then return true end
        end
        return false
    end

    local function isActuallyVisible(obj)
        if not obj or not obj:IsA("GuiObject") or not obj.Visible then return false end
        if obj.AbsoluteSize.X <= 1 or obj.AbsoluteSize.Y <= 1 then return false end
        local p = obj.Parent
        while p and p ~= game do
            if isIgnoredGui(p) then return false end
            if p:IsA("GuiObject") and not p.Visible then return false end
            if p:IsA("ScreenGui") and not p.Enabled then return false end
            p = p.Parent
        end
        return true
    end

    local function findGameButton(keyword)
        local kw = string.lower(keyword)
        for _, desc in ipairs(PlayerGui:GetDescendants()) do
            if (desc:IsA("TextButton") or desc:IsA("ImageButton")) and isActuallyVisible(desc) then
                local nameMatch = string.find(string.lower(desc.Name), kw, 1, true)
                local textMatch = desc:IsA("TextButton") and string.find(string.lower(desc.Text), kw, 1, true)
                if nameMatch or textMatch then return desc end
            end
        end
        return nil
    end

    local function clickGuiObject(obj)
        if not isActuallyVisible(obj) then return false end
        local inset = GuiService:GetGuiInset()
        local pos = obj.AbsolutePosition
        local size = obj.AbsoluteSize
        local x = pos.X + size.X * (0.35 + math.random() * 0.3) + inset.X
        local y = pos.Y + size.Y * (0.35 + math.random() * 0.3) + inset.Y

        VirtualInputManager:SendMouseMoveEvent(x, y, game)
        task.wait(0.04 + math.random() * 0.04)
        VirtualInputManager:SendMouseButtonEvent(x, y, 0, true, game, 1)
        task.wait(0.03 + math.random() * 0.03)
        VirtualInputManager:SendMouseButtonEvent(x, y, 0, false, game, 1)
        return true
    end

    local hotbarObjCache = {}
    local hotbarCacheAt = 0

    local function hasMethodRaw(obj, methodName)
        if type(rawget(obj, methodName)) == "function" then
            return true
        end
        local mt = getmetatable(obj)
        if type(mt) == "table" then
            local idx = rawget(mt, "__index")
            if type(idx) == "table" and type(rawget(idx, methodName)) == "function" then
                return true
            end
        end
        return false
    end

    local function refreshHotbarCache(force)
        local now = os.clock()
        if not force and #hotbarObjCache > 0 and (now - hotbarCacheAt) < 4.0 then
            return
        end
        hotbarObjCache = {}
        hotbarCacheAt = now
        if type(getgc) ~= "function" then return end

        local ok, gc = pcall(getgc, true)
        if not ok or type(gc) ~= "table" then return end

        for _, obj in ipairs(gc) do
            if type(obj) == "table" then
                local frame = rawget(obj, "Frame")
                if typeof(frame) == "Instance"
                    and hasMethodRaw(obj, "Activated")
                    and hasMethodRaw(obj, "SetIsHighestLevel")
                then
                    local full = frame:GetFullName()
                    if not string.find(full, "Template", 1, true)
                        and not string.find(full, "Sample", 1, true)
                    then
                        table.insert(hotbarObjCache, obj)
                    end
                end
            end
        end
    end

    local function collectHotbarItemInstances()
        refreshHotbarCache(false)
        local items = {}

        for i = #hotbarObjCache, 1, -1 do
            local obj = hotbarObjCache[i]
            local frame = rawget(obj, "Frame")
            if typeof(frame) ~= "Instance" or frame.Parent == nil then
                table.remove(hotbarObjCache, i)
            elseif isActuallyVisible(frame) then
                local closestTower = rawget(obj, "ClosestTower")
                local closestHash = (type(closestTower) == "table") and rawget(closestTower, "Hash") or nil
                local groupFrame = frame.Parent
                local towerFolder = groupFrame and groupFrame.Parent
                table.insert(items, {
                    obj = obj,
                    frame = frame,
                    towerName = towerFolder and towerFolder.Name or "",
                    groupName = groupFrame and groupFrame.Name or "",
                    levelName = frame.Name,
                    closestHash = closestHash,
                    isCoolingDown = rawget(obj, "IsCoolingDown") == true,
                    availableCount = rawget(obj, "AvailableCount") or 0,
                    cannotAfford = rawget(obj, "CannotAfford") == true,
                    sortX = frame.AbsolutePosition.X
                })
            end
        end

        if #items == 0 and (os.clock() - hotbarCacheAt) > 1.0 then
            refreshHotbarCache(true)
        end

        return items
    end

    local function triggerNativeHudAbility(targetHash, towerNameHint, abilityIndex)
        local items = collectHotbarItemInstances()
        if #items == 0 then
            return false, "no_hotbar_instances"
        end

        local ready = {}
        for _, it in ipairs(items) do
            if not it.isCoolingDown and it.availableCount > 0 and not it.cannotAfford then
                table.insert(ready, it)
            end
        end

        if #ready == 0 then
            return false, "all_items_cooling_down"
        end

        local exactCandidates = {}
        for _, it in ipairs(ready) do
            if targetHash and it.closestHash == targetHash then
                table.insert(exactCandidates, it)
            end
        end

        local chosen = nil
        if #exactCandidates > 0 then
            table.sort(exactCandidates, function(a, b) return a.sortX < b.sortX end)
            local idx = (type(abilityIndex) == "number" and abilityIndex >= 1) and abilityIndex or 1
            chosen = exactCandidates[idx] or exactCandidates[1]
        elseif towerNameHint then
            local towerCandidates = {}
            local lowHint = string.lower(towerNameHint)
            for _, it in ipairs(ready) do
                if string.lower(it.towerName) == lowHint then
                    table.insert(towerCandidates, it)
                end
            end
            if #towerCandidates > 0 then
                table.sort(towerCandidates, function(a, b) return a.sortX < b.sortX end)
                local idx = (type(abilityIndex) == "number" and abilityIndex >= 1) and abilityIndex or 1
                chosen = towerCandidates[idx] or towerCandidates[1]
            end
        end

        if not chosen then
            return false, string.format("waiting_hud:%s(#%s)", tostring(towerNameHint), tostring(targetHash))
        end

        local callOk, callErr = pcall(function()
            chosen.obj:Activated()
        end)

        if callOk then
            local label = string.format(
                "%s.%s.%s (#%s, avail=%d)",
                chosen.towerName,
                chosen.groupName,
                chosen.levelName,
                tostring(chosen.closestHash),
                chosen.availableCount
            )
            return true, label
        end

        return false, "activated_err:" .. tostring(callErr)
    end

    -- ================= ОЧЕРЕДЬ ЗАПИСИ И ХУК =================
    local function isRemoteAllowed(remoteName)
        local lower = string.lower(remoteName)
        for _, bad in ipairs(CONFIG.RemoteBlacklist) do
            if string.find(lower, string.lower(bad), 1, true) then
                return false
            end
        end
        return true
    end

    local function processCapturedRemote(remote, method, clockTime, argsPack, resultsPack)
        if not State.Recording then return end
        local ok, err = pcall(function()
            if typeof(remote) ~= "Instance" then return end
            local rName = remote.Name
            if not isRemoteAllowed(rName) then return end

            local serializedArgs = {}
            local count = argsPack.n or #argsPack
            for i = 1, count do
                serializedArgs[i] = serializeValue(argsPack[i])
            end

            local relTime = math.max(0, clockTime - State.StartTime)
            local action = {
                Time = tonumber(string.format("%.3f", relTime)),
                Method = method,
                RemotePath = remote:GetFullName(),
                RemoteName = rName,
                ArgCount = count,
                Args = serializedArgs
            }

            local retNote = ""
            if isPlaceRemote(rName) then
                local towerName, placePos = extractPlaceMeta(argsPack, count)
                local countVal = (resultsPack and type(resultsPack[1]) == "number") and resultsPack[1] or nil

                local hash = findTowerHashInMemory(placePos, State.UsedRecHashes, countVal)
                if hash then
                    action.RecordedTowerId = hash
                    State.UsedRecHashes[hash] = true
                    retNote = " -> Hash #" .. tostring(hash)
                else
                    table.insert(State.PendingPlaces, {
                        action = action,
                        time = clockTime,
                        towerName = towerName,
                        placePos = placePos,
                        countVal = countVal,
                        resolved = false
                    })
                    retNote = " (ищем Hash...)"
                end
            end

            table.insert(State.Actions, action)
            emitLog(
                string.format("+%.1fs · REC %s(%s)%s", relTime, rName, formatArgsPreview(serializedArgs, count), retNote),
                Color3.fromRGB(130, 235, 145)
            )
        end)
        if not ok then
            emitLog("Ошибка записи: " .. tostring(err), Color3.fromRGB(255, 100, 100))
        end
    end

    task.spawn(function()
        while env.FoxMacroRunToken == runToken do
            local rq = env.FoxMacroQueue
            if rq and #rq > 0 then
                while #rq > 0 do
                    local item = table.remove(rq, 1)
                    if State.Recording then
                        processCapturedRemote(item[1], item[2], item[3], item[4], item[5])
                    end
                end
            end

            if State.Recording and #State.PendingPlaces > 0 then
                local now = os.clock()
                for i = #State.PendingPlaces, 1, -1 do
                    local p = State.PendingPlaces[i]
                    if p.resolved or (now - p.time) > 2.5 then
                        if not p.resolved then
                            emitLog(
                                string.format("   ⚠ Не удалось найти Hash для %s", tostring(p.towerName)),
                                Color3.fromRGB(255, 185, 85)
                            )
                        end
                        table.remove(State.PendingPlaces, i)
                    else
                        local hash = findTowerHashInMemory(p.placePos, State.UsedRecHashes, p.countVal)
                        if hash then
                            p.resolved = true
                            p.action.RecordedTowerId = hash
                            State.UsedRecHashes[hash] = true
                            emitLog(
                                string.format("   ↳ пойман Hash #%d (%s)", hash, tostring(p.towerName)),
                                Color3.fromRGB(110, 210, 255)
                            )
                            table.remove(State.PendingPlaces, i)
                        end
                    end
                end
            end

            task.wait(0.03)
        end
    end)

    local function pushToQueue(self, method, t, args, results)
        if not env.FoxMacroRecording then return end
        local q = env.FoxMacroQueue
        if q then
            q[#q + 1] = { self, method, t, args, results }
        end
    end

    local function ensureRecorderHook()
        if env.FoxMacroHookV2Installed then
            env.FoxMacroOnRemoteV2 = pushToQueue
            return true
        end
        if env.FoxMacroHookV3Installed then
            return true
        end
        if not hookmetamethod or not getnamecallmethod or not newcclosure then
            emitLog("Экзекьютор не поддерживает hookmetamethod/newcclosure.", Color3.fromRGB(255, 95, 95))
            return false
        end

        env.FoxMacroHookV3Installed = true

        local _getnamecallmethod = getnamecallmethod
        local _checkcaller = checkcaller
        local _clock = os.clock
        local _pack = table.pack
        local _unpack = table.unpack

        local oldNamecall
        oldNamecall = hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
            local method = _getnamecallmethod()
            if method == "FireServer" or method == "InvokeServer" then
                if not (_checkcaller and _checkcaller()) then
                    if env.FoxMacroRecording then
                        local args = _pack(...)
                        local t = _clock()
                        if method == "InvokeServer" then
                            local results = _pack(oldNamecall(self, ...))
                            local q = env.FoxMacroQueue
                            if q then
                                q[#q + 1] = { self, method, t, args, results }
                            end
                            return _unpack(results, 1, results.n)
                        else
                            local q = env.FoxMacroQueue
                            if q then
                                q[#q + 1] = { self, method, t, args, nil }
                            end
                        end
                    end
                end
            end
            return oldNamecall(self, ...)
        end))

        emitLog("Хук записи установлен (безопасная очередь).", Color3.fromRGB(120, 195, 255))
        return true
    end

    -- ================= УПРАВЛЕНИЕ МАКРОСАМИ И ВОСПРОИЗВЕДЕНИЕМ =================
    local function buildSmartSpiralOffsets()
        if not State.Settings.HumanCoordJitter then
            return { Vector3.new(0, 0, 0) }
        end

        local offsets = {}
        -- 1. Микро-сдвиг (0.02-0.05) — не ломает плотную застройку и радиус баффов
        local microAng = math.random() * math.pi * 2
        local microRad = 0.02 + math.random() * 0.03
        table.insert(offsets, Vector3.new(math.cos(microAng) * microRad, 0, math.sin(microAng) * microRad))

        -- 2. Точная оригинальная точка из записи — приоритетный резерв перед расширением спирали
        table.insert(offsets, Vector3.new(0, 0, 0))

        -- 3. Плавная 360° спираль от 0.08 до SpiralMaxRadius на случай реальной коллизии
        local goldenAngle = 2.399963229728653
        local baseAngle = math.random() * math.pi * 2
        local count = CONFIG.SpiralCandidateCount
        local startRad = math.max(CONFIG.SpiralMinRadius, 0.08)

        for i = 1, count do
            local t = (i - 1) / math.max(1, count - 1)
            local rad = startRad + (CONFIG.SpiralMaxRadius - startRad) * (t * t)
            rad = rad * (0.92 + math.random() * 0.16)
            local ang = baseAngle + (i - 1) * goldenAngle + (math.random() - 0.5) * 0.25
            table.insert(offsets, Vector3.new(math.cos(ang) * rad, 0, math.sin(ang) * rad))
        end

        return offsets
    end

    function Engine.RefreshMacroList()
        local macros = C.getMacroList()
        if State.SelectedMacro and not table.find(macros, State.SelectedMacro) then
            State.SelectedMacro = nil
        end
        if not State.SelectedMacro and #macros > 0 then
            State.SelectedMacro = macros[1]
        end
        emitMacroListChanged()
        emitStatus(State.Recording and "Recording..." or (State.Playing and "Playing..." or "Idle"))
        return macros
    end

    function Engine.SelectMacro(mName)
        if State.Recording or State.Playing then
            emitLog("Сначала останови запись или воспроизведение.", Color3.fromRGB(255, 190, 90))
            return false
        end
        State.SelectedMacro = mName
        emitMacroListChanged()
        emitStatus("Idle")
        emitLog("Выбран макрос: " .. tostring(mName), Color3.fromRGB(120, 195, 255))
        return true
    end

    function Engine.CreateMacro(rawName)
        local clean = C.sanitizeName(rawName)
        if clean == "" then
            emitLog("Введи название макроса перед созданием.", Color3.fromRGB(255, 185, 85))
            return false, nil
        end
        C.ensureFolder()
        local path = C.getMacroPath(clean)
        if isfile and isfile(path) then
            emitLog("Макрос '" .. clean .. "' уже существует.", Color3.fromRGB(255, 185, 85))
            return false, nil
        end
        writefile(path, HttpService:JSONEncode({}))
        State.SelectedMacro = clean
        Engine.RefreshMacroList()
        emitLog("Создан макрос: " .. clean .. ".json", Color3.fromRGB(130, 235, 145))
        return true, clean
    end

    function Engine.DeleteSelectedMacro()
        if not State.SelectedMacro then return false end
        if State.Recording or State.Playing then
            emitLog("Нельзя удалить активный макрос.", Color3.fromRGB(255, 100, 100))
            return false
        end
        local path = C.getMacroPath(State.SelectedMacro)
        if delfile and isfile and isfile(path) then
            delfile(path)
            emitLog("Удалён макрос: " .. State.SelectedMacro, Color3.fromRGB(255, 140, 120))
            State.SelectedMacro = nil
            Engine.RefreshMacroList()
            return true
        end
        return false
    end

    function Engine.StopRecording()
        State.Recording = false
        env.FoxMacroRecording = false
        env.FoxMacroOnRemoteV2 = nil
        State.PendingPlaces = {}

        if State.SelectedMacro then
            C.ensureFolder()
            writefile(C.getMacroPath(State.SelectedMacro), HttpService:JSONEncode(State.Actions))
            emitLog(
                string.format("Сохранено %d действий в %s.json", #State.Actions, State.SelectedMacro),
                Color3.fromRGB(120, 215, 255)
            )
        end
        emitStateChange()
        emitStatus("Saved (" .. #State.Actions .. ")")
    end

    function Engine.StartRecording()
        if State.Playing then
            emitLog("Сначала останови воспроизведение.", Color3.fromRGB(255, 185, 85))
            return false
        end
        if not State.SelectedMacro then
            emitLog("Создай или выбери макрос перед записью.", Color3.fromRGB(255, 185, 85))
            return false
        end
        if not ensureRecorderHook() then return false end

        State.Actions = {}
        State.PendingPlaces = {}
        State.UsedRecHashes = {}
        env.FoxMacroQueue = {}
        env.FoxMacroEventQueue = {}
        State.StartTime = os.clock()
        State.Recording = true
        env.FoxMacroRecording = true

        emitStateChange()
        emitStatus("Recording...")
        emitLog("Запись -> " .. State.SelectedMacro .. ". Играй матч как обычно!", Color3.fromRGB(255, 210, 95))
        return true
    end

    function Engine.StopPlayback()
        State.Playing = false
        emitStateChange()
        emitStatus("Idle")
        emitLog("Воспроизведение остановлено.", Color3.fromRGB(255, 185, 85))
    end

    local function sendRemoteCall(remote, method, args, count)
        return pcall(function()
            if method == "FireServer" then
                remote:FireServer(table.unpack(args, 1, count))
                return true
            elseif method == "InvokeServer" then
                return remote:InvokeServer(table.unpack(args, 1, count))
            end
            return true
        end)
    end

    local function sendUpgradeStep(remote, method, baseArgs, count, stepAmount)
        local callArgs = {}
        for i = 1, count do
            callArgs[i] = baseArgs[i]
        end
        callArgs[3] = stepAmount
        return sendRemoteCall(remote, method, callArgs, count)
    end

    function Engine.StartPlayback()
        if State.Recording then
            emitLog("Сначала останови запись.", Color3.fromRGB(255, 185, 85))
            return false
        end
        if not State.SelectedMacro then
            emitLog("Выбери макрос во вкладке Files.", Color3.fromRGB(255, 185, 85))
            return false
        end

        local path = C.getMacroPath(State.SelectedMacro)
        if not (isfile and isfile(path)) then
            emitLog("Файл не найден: " .. path, Color3.fromRGB(255, 100, 100))
            return false
        end

        local ok, actions = pcall(function() return HttpService:JSONDecode(readfile(path)) end)
        if not ok or type(actions) ~= "table" or #actions == 0 then
            emitLog("Макрос пустой или повреждён.", Color3.fromRGB(255, 100, 100))
            return false
        end

        State.Playing = true
        hotbarObjCache = {}
        hotbarCacheAt = 0
        env.FoxMacroEventQueue = {}
        emitStateChange()
        emitStatus("Playing (0/" .. #actions .. ")")
        emitLog(string.format("Старт %s (%d действий).", State.SelectedMacro, #actions), Color3.fromRGB(120, 200, 255))

        if State.Settings.AutoSpeed then
            task.spawn(function()
                task.wait(2)
                local speedBtn = findGameButton("1.5") or findGameButton("speed")
                if speedBtn and State.Playing then
                    clickGuiObject(speedBtn)
                    emitLog("Нажата кнопка скорости: " .. speedBtn.Name, Color3.fromRGB(170, 210, 255))
                end
            end)
        end

        task.spawn(function()
            local playStart = os.clock()
            local lastActionTime = 0
            local lastTargetTowerId = nil
            local lastWasPlace = false
            local towerIdMap = {}
            local towerTypeMap = {}
            local towerObjMap = {}
            local expectedLevels = {}
            local lastTowerUpgradeAt = {}
            local pendingUpgrades = {}
            local lastPendingFlushAt = 0
            local autoDiscoveryDone = false
            local usedLiveHashes = {}
            local placedRecords = {}

            local function flushPendingUpgrades()
                if #pendingUpgrades == 0 then return end
                local now = os.clock()
                if (now - lastPendingFlushAt) < 0.60 then return end
                lastPendingFlushAt = now

                for i = #pendingUpgrades, 1, -1 do
                    local p = pendingUpgrades[i]
                    local curLvl = getTowerPathLevel(p.towerObj, p.path)
                    if type(curLvl) == "number" and curLvl >= p.targetLvl then
                        emitLog(
                            string.format("[CATCH-UP] Башня #%d путь %d докачана до L%d", p.liveId, p.path, curLvl),
                            Color3.fromRGB(130, 235, 145)
                        )
                        table.remove(pendingUpgrades, i)
                    elseif p.attempts >= 15 then
                        emitLog(
                            string.format("[CATCH-UP] Отмена докачки #%d путь %d (%s/%d)", p.liveId, p.path, tostring(curLvl), p.targetLvl),
                            Color3.fromRGB(255, 140, 100)
                        )
                        table.remove(pendingUpgrades, i)
                    elseif (now - (lastTowerUpgradeAt[p.liveId] or 0)) >= 0.35 then
                        local stepAmt = (type(curLvl) == "number" and p.attempts == 0) and (p.targetLvl - curLvl) or 1
                        sendUpgradeStep(p.remote, p.method, p.baseArgs, p.count, stepAmt)
                        lastTowerUpgradeAt[p.liveId] = os.clock()
                        p.attempts += 1
                    end
                end
            end

            for idx, act in ipairs(actions) do
                if not State.Playing or env.FoxMacroRunToken ~= runToken then return end
                if not isRemoteAllowed(act.RemoteName) then continue end

                local place = isPlaceRemote(act.RemoteName)
                local ability = isAbilityRemote(act.RemoteName)
                local upgrade = isUpgradeRemote(act.RemoteName)
                local towerTarget = isTowerTargetRemote(act.RemoteName)

                local jitterShift = State.Settings.HumanTimingJitter and ((math.random() - 0.35) * 0.45) or 0
                local targetTime = math.max(0, (act.Time or 0) + jitterShift)

                while (os.clock() - playStart) < targetTime do
                    if not State.Playing or env.FoxMacroRunToken ~= runToken then return end
                    flushPendingUpgrades()
                    task.wait(0.04)
                end

                local execStart = os.clock()

                if State.Settings.HumanTimingJitter and lastActionTime > 0 and not place then
                    local minGap = 0
                    if lastWasPlace then
                        minGap = CONFIG.PostPlaceGapMin + math.random() * (CONFIG.PostPlaceGapMax - CONFIG.PostPlaceGapMin)
                    elseif towerTarget and type(act.Args[1]) == "number" then
                        local nextLiveId = towerIdMap[act.Args[1]]
                        if nextLiveId and nextLiveId ~= lastTargetTowerId then
                            minGap = CONFIG.SwitchTowerGapMin + math.random() * (CONFIG.SwitchTowerGapMax - CONFIG.SwitchTowerGapMin)
                        else
                            minGap = CONFIG.SameTowerGapMin + math.random() * (CONFIG.SameTowerGapMax - CONFIG.SameTowerGapMin)
                        end
                    end

                    local sinceLast = os.clock() - lastActionTime
                    if minGap > 0 and sinceLast < minGap then
                        task.wait(minGap - sinceLast)
                    end
                end

                local remote = resolveInstance(act.RemotePath)
                if remote then
                    local count = act.ArgCount or #act.Args

                    local function buildArgs(offsetVec)
                        local unpacked = {}
                        for i = 1, count do
                            unpacked[i] = deserializeValue(act.Args[i], offsetVec)
                        end
                        return unpacked
                    end

                    if place then
                        local waitDeadline = os.clock() + CONFIG.PlaceMaxWaitSec
                        local attempt = 0
                        local placedSuccess = false
                        local candidateOffsets = buildSmartSpiralOffsets()
                        local cursor = 1
                        local baseTowerName = extractPlaceMeta(act.Args, count)

                        while os.clock() < waitDeadline do
                            if not State.Playing then return end
                            attempt += 1

                            local chosenOffset = nil
                            local scanned = 0
                            while scanned < #candidateOffsets do
                                local cand = candidateOffsets[cursor]
                                cursor = (cursor % #candidateOffsets) + 1
                                scanned += 1

                                local testArgs = buildArgs(cand)
                                local _, testPos = extractPlaceMeta(testArgs, count)
                                if testPos and isPositionValidLocal(testPos, baseTowerName, placedRecords) then
                                    chosenOffset = cand
                                    break
                                end
                            end

                            if not chosenOffset then
                                chosenOffset = candidateOffsets[cursor]
                                cursor = (cursor % #candidateOffsets) + 1
                            end

                            local unpacked = buildArgs(chosenOffset)
                            if type(unpacked[1]) == "number" then
                                unpacked[1] = os.clock()
                            end

                            local towerName, placePos = extractPlaceMeta(unpacked, count)

                            local callOk, resPack = pcall(function()
                                if act.Method == "FireServer" then
                                    remote:FireServer(table.unpack(unpacked, 1, count))
                                    return nil
                                else
                                    return table.pack(remote:InvokeServer(table.unpack(unpacked, 1, count)))
                                end
                            end)

                            if not callOk then
                                emitLog(string.format("[%d/%d] ERR %s: %s", idx, #actions, act.RemoteName, tostring(resPack)), Color3.fromRGB(255, 100, 100))
                                break
                            end

                            local retVal = resPack and resPack[1]
                            local countVal = (type(retVal) == "number") and retVal or nil
                            local serverAccepted = (act.Method == "FireServer") or (retVal ~= nil and retVal ~= false)

                            if serverAccepted then
                                local liveHash, liveObj = nil, nil
                                local hashWaitStart = os.clock()
                                while not liveHash and (os.clock() - hashWaitStart) < 1.2 do
                                    liveHash, liveObj = findTowerHashInMemory(placePos, usedLiveHashes, countVal)
                                    if not liveHash then task.wait(0.12) end
                                end

                                if placePos then
                                    local cfg = getTowerConfigSafe(towerName)
                                    table.insert(placedRecords, {
                                        pos = placePos,
                                        radius = cfg and cfg.Radius or nil
                                    })
                                end

                                local note = ""
                                if liveHash then
                                    usedLiveHashes[liveHash] = true
                                    lastTargetTowerId = liveHash
                                    expectedLevels[liveHash] = { [1] = 0, [2] = 0 }
                                    if liveObj then
                                        towerObjMap[liveHash] = liveObj
                                    end
                                    if towerName then
                                        towerTypeMap[liveHash] = towerName
                                    end
                                    if act.RecordedTowerId then
                                        towerIdMap[act.RecordedTowerId] = liveHash
                                        note = string.format(" (#%d -> #%d)", act.RecordedTowerId, liveHash)
                                    else
                                        note = string.format(" (live #%d)", liveHash)
                                    end
                                    local shiftDist = chosenOffset.Magnitude
                                    if shiftDist > 0.01 then
                                        note = note .. string.format(" [сдвиг %.2f]", shiftDist)
                                    end
                                    if attempt > 1 then
                                        note = note .. string.format(" [попытка #%d]", attempt)
                                    end
                                else
                                    note = " (Hash не найден)"
                                end

                                emitLog(
                                    string.format("[%d/%d] PLAY %s(%s)%s", idx, #actions, act.RemoteName, formatArgsPreview(unpacked, count), note),
                                    liveHash and Color3.fromRGB(130, 235, 145) or Color3.fromRGB(255, 195, 90)
                                )
                                placedSuccess = true
                                break
                            else
                                if attempt % 6 == 0 and State.Settings.HumanCoordJitter then
                                    candidateOffsets = buildSmartSpiralOffsets()
                                    cursor = 1
                                end
                                task.wait(CONFIG.PlaceRetryInterval)
                            end
                        end

                        if not placedSuccess then
                            emitLog(
                                string.format("[%d/%d] FAIL PlaceTower (%s) после %.1fs", idx, #actions, tostring(baseTowerName), CONFIG.PlaceMaxWaitSec),
                                Color3.fromRGB(255, 110, 110)
                            )
                        end
                        lastWasPlace = true
                    else
                        local unpacked = buildArgs(nil)
                        local skipCall = false
                        local remapNote = ""

                        if towerTarget and type(unpacked[1]) == "number" then
                            local oldId = unpacked[1]
                            local newId = towerIdMap[oldId]
                            if newId then
                                unpacked[1] = newId
                                lastTargetTowerId = newId
                                remapNote = string.format(" [ID #%d -> #%d]", oldId, newId)
                            else
                                skipCall = true
                                emitLog(
                                    string.format("[%d/%d] SKIP %s (башня #%d не поставлена)", idx, #actions, act.RemoteName, oldId),
                                    Color3.fromRGB(255, 185, 85)
                                )
                            end
                        end

                        if not skipCall then
                            if ability and State.Settings.NativeHudAbilities then
                                local tHint = towerTypeMap[unpacked[1]]
                                local abIdx = (type(unpacked[2]) == "number") and unpacked[2] or 1
                                local uiOk, uiInfo = false, ""
                                local waitEnd = os.clock() + CONFIG.AbilityUiWaitSec

                                while os.clock() < waitEnd do
                                    uiOk, uiInfo = triggerNativeHudAbility(unpacked[1], tHint, abIdx)
                                    if uiOk then break end
                                    task.wait(0.2)
                                end

                                if uiOk then
                                    emitLog(
                                        string.format("[%d/%d] UI ABILITY [%s]%s", idx, #actions, tostring(uiInfo), remapNote),
                                        Color3.fromRGB(115, 220, 255)
                                    )
                                else
                                    emitLog(
                                        string.format("[%d/%d] SKIP ABILITY (%s)%s", idx, #actions, tostring(uiInfo), remapNote),
                                        Color3.fromRGB(255, 195, 110)
                                    )
                                end
                            elseif upgrade then
                                local liveId = unpacked[1]
                                local upPath = unpacked[2]
                                local reqCount = (type(unpacked[3]) == "number" and unpacked[3] >= 1) and unpacked[3] or 1
                                local towerObj = towerObjMap[liveId]

                                -- Обязательный анти-спам интервал для одной башни
                                local sinceUp = os.clock() - (lastTowerUpgradeAt[liveId] or 0)
                                if sinceUp < 0.32 then
                                    task.wait(0.32 - sinceUp)
                                end

                                expectedLevels[liveId] = expectedLevels[liveId] or { [1] = 0, [2] = 0 }
                                if type(upPath) == "number" then
                                    expectedLevels[liveId][upPath] = math.min(5, (expectedLevels[liveId][upPath] or 0) + reqCount)
                                end
                                local targetLvl = (type(upPath) == "number") and expectedLevels[liveId][upPath] or reqCount

                                local startLvl = (towerObj and type(upPath) == "number") and getTowerPathLevel(towerObj, upPath) or nil
                                local curLvl = startLvl
                                local upAttempt = 0
                                local callErrMsg = nil

                                -- Автоопределение поля уровня башни на первом апгрейде через diff нулевых полей
                                if towerObj and type(upPath) == "number" and startLvl == nil and not autoDiscoveryDone then
                                    local snap = snapshotZeroFields(towerObj)
                                    if #snap > 0 then
                                        upAttempt = 1
                                        local callOk, res = sendUpgradeStep(remote, act.Method, unpacked, count, reqCount)
                                        lastTowerUpgradeAt[liveId] = os.clock()
                                        if not callOk then
                                            callErrMsg = tostring(res)
                                            emitLog(string.format("[%d/%d] ERR %s: %s", idx, #actions, act.RemoteName, callErrMsg), Color3.fromRGB(255, 100, 100))
                                        else
                                            task.wait(CONFIG.UpgradeRetryInterval or 0.35)
                                            autoDiscoveryDone = true
                                            if discoverFieldFromDiff(towerObj, snap, upPath) then
                                                startLvl = 0
                                                curLvl = getTowerPathLevel(towerObj, upPath) or 0
                                            else
                                                local summary = formatTowerKeysSummary(towerObj)
                                                emitLog("[DEBUG] " .. summary, Color3.fromRGB(160, 200, 255))
                                                pcall(function()
                                                    if writefile then
                                                        C.ensureFolder()
                                                        writefile(CONFIG.Folder .. "/tower_debug.txt", summary)
                                                    end
                                                end)
                                            end
                                        end
                                    end
                                end

                                if not callErrMsg then
                                    if type(curLvl) == "number" then
                                        -- Надёжный верифицированный цикл докачки с автосбросом таймаута при прогрессе
                                        local lastProgressAt = os.clock()
                                        local maxWait = CONFIG.UpgradeMaxWaitSec or 10.0

                                        while curLvl < targetLvl and (os.clock() - lastProgressAt) < maxWait and State.Playing do
                                            upAttempt += 1
                                            local remaining = targetLvl - curLvl
                                            local stepAmt = (upAttempt >= 2 and remaining > 1) and 1 or remaining

                                            local callOk, res = sendUpgradeStep(remote, act.Method, unpacked, count, stepAmt)
                                            lastTowerUpgradeAt[liveId] = os.clock()

                                            if not callOk then
                                                callErrMsg = tostring(res)
                                                emitLog(string.format("[%d/%d] ERR %s: %s", idx, #actions, act.RemoteName, callErrMsg), Color3.fromRGB(255, 100, 100))
                                                break
                                            end

                                            task.wait(CONFIG.UpgradeRetryInterval or 0.35)
                                            local newLvl = getTowerPathLevel(towerObj, upPath)
                                            if type(newLvl) == "number" and newLvl > curLvl then
                                                curLvl = newLvl
                                                lastProgressAt = os.clock()
                                            end
                                        end

                                        if not callErrMsg then
                                            if curLvl >= targetLvl then
                                                local extra = upAttempt > 1 and string.format(" [попытка #%d]", upAttempt) or ""
                                                emitLog(
                                                    string.format("[%d/%d] PLAY %s(%s) [L%d->L%d]%s%s", idx, #actions, act.RemoteName, formatArgsPreview(unpacked, count), startLvl or 0, curLvl, extra, remapNote),
                                                    Color3.fromRGB(130, 235, 145)
                                                )
                                            else
                                                emitLog(
                                                    string.format("[%d/%d] WAIT %s(%s) [L%d->L%d/%d, в очередь]%s", idx, #actions, act.RemoteName, formatArgsPreview(unpacked, count), startLvl or 0, curLvl, targetLvl, remapNote),
                                                    Color3.fromRGB(255, 185, 85)
                                                )
                                                table.insert(pendingUpgrades, {
                                                    liveId = liveId,
                                                    path = upPath,
                                                    targetLvl = targetLvl,
                                                    towerObj = towerObj,
                                                    remote = remote,
                                                    method = act.Method,
                                                    baseArgs = unpacked,
                                                    count = count,
                                                    attempts = 0
                                                })
                                            end
                                        end
                                    else
                                        -- Резервная проверка по списанию Cash, если память башни не читается
                                        local startCash = getPlayerCash()
                                        local cashDeadline = os.clock() + (CONFIG.UpgradeMaxWaitSec or 10.0)
                                        local spentCash = false
                                        local cashAttempt = upAttempt

                                        if cashAttempt == 0 then
                                            cashAttempt = 1
                                            local callOk, res = sendUpgradeStep(remote, act.Method, unpacked, count, reqCount)
                                            lastTowerUpgradeAt[liveId] = os.clock()
                                            if not callOk then
                                                callErrMsg = tostring(res)
                                                emitLog(string.format("[%d/%d] ERR %s: %s", idx, #actions, act.RemoteName, callErrMsg), Color3.fromRGB(255, 100, 100))
                                            else
                                                task.wait(CONFIG.UpgradeRetryInterval or 0.35)
                                            end
                                        end

                                        if not callErrMsg and startCash ~= nil then
                                            local curCash = getPlayerCash()
                                            if curCash ~= nil and curCash < startCash then
                                                spentCash = true
                                            else
                                                while os.clock() < cashDeadline and State.Playing do
                                                    cashAttempt += 1
                                                    local stepAmt = (cashAttempt >= 2 and reqCount > 1) and 1 or reqCount
                                                    local callOk, res = sendUpgradeStep(remote, act.Method, unpacked, count, stepAmt)
                                                    lastTowerUpgradeAt[liveId] = os.clock()
                                                    if not callOk then
                                                        callErrMsg = tostring(res)
                                                        emitLog(string.format("[%d/%d] ERR %s: %s", idx, #actions, act.RemoteName, callErrMsg), Color3.fromRGB(255, 100, 100))
                                                        break
                                                    end
                                                    task.wait(CONFIG.UpgradeRetryInterval or 0.35)
                                                    curCash = getPlayerCash()
                                                    if curCash ~= nil and curCash < startCash then
                                                        spentCash = true
                                                        break
                                                    end
                                                end
                                            end
                                        end

                                        if not callErrMsg then
                                            local extra = (cashAttempt > 1 and spentCash) and string.format(" [cash-ok #%d]", cashAttempt) or ""
                                            emitLog(
                                                string.format("[%d/%d] PLAY %s(%s)%s%s", idx, #actions, act.RemoteName, formatArgsPreview(unpacked, count), extra, remapNote),
                                                (startCash == nil or spentCash) and Color3.fromRGB(130, 235, 145) or Color3.fromRGB(255, 185, 85)
                                            )
                                        end
                                    end
                                end
                            else
                                local callOk, res = sendRemoteCall(remote, act.Method, unpacked, count)
                                if callOk then
                                    emitLog(
                                        string.format("[%d/%d] PLAY %s(%s)%s", idx, #actions, act.RemoteName, formatArgsPreview(unpacked, count), remapNote),
                                        Color3.fromRGB(130, 235, 145)
                                    )
                                else
                                    emitLog(string.format("[%d/%d] ERR %s: %s", idx, #actions, act.RemoteName, tostring(res)), Color3.fromRGB(255, 100, 100))
                                end
                            end
                        end
                        lastWasPlace = false
                    end
                else
                    emitLog("Ремоут не найден: " .. tostring(act.RemotePath), Color3.fromRGB(255, 175, 85))
                end

                local spent = os.clock() - execStart
                if spent > 0.35 then
                    playStart += (spent - 0.15)
                end

                lastActionTime = os.clock()
                emitStatus(string.format("Playing (%d/%d)", idx, #actions))
            end

            -- Финальная докачка отложенных апгрейдов (до 4 сек), если они ещё остались в очереди
            local drainEnd = os.clock() + 4.0
            while #pendingUpgrades > 0 and os.clock() < drainEnd and State.Playing do
                flushPendingUpgrades()
                task.wait(0.25)
            end

            emitLog("Макрос полностью выполнен!", Color3.fromRGB(120, 235, 170))
            if State.Settings.AutoReturnLobby then
                task.spawn(function()
                    while State.Playing do
                        task.wait(3)
                        local btn = findGameButton("return to lobby") or findGameButton("play again")
                        if btn then
                            clickGuiObject(btn)
                            emitLog("Нажат выход в лобби: " .. btn.Name, Color3.fromRGB(120, 200, 255))
                            break
                        end
                    end
                    Engine.StopPlayback()
                end)
            else
                Engine.StopPlayback()
            end
        end)
        return true
    end

    return Engine
end
