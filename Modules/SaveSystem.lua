local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local SaveSystem = {}
SaveSystem.__index = SaveSystem
local function JsonEncode(t) return HttpService:JSONEncode(t) end
local function JsonDecode(s) return HttpService:JSONDecode(s) end
local function CopyValue(value, seen)
    if type(value) ~= "table" then return value end
    seen = seen or {}
    if seen[value] then return seen[value] end
    local copy = {}
    seen[value] = copy
    for key, item in pairs(value) do copy[key] = CopyValue(item, seen) end
    return copy
end
function SaveSystem.new(folderName, localPlayer)
    local self = setmetatable({}, SaveSystem)
    self.FolderName = folderName or "Quantum Onyx Next"
    self.Settings = {}
    self.Keys = {}
    self.Controls = {}
    self.ActiveProfile = "[Auto]"
    self.LocalPlayer = localPlayer
    self._fileName = nil
    return self
end
function SaveSystem:RegisterKey(key)
    if key then self.Keys[key] = true end
end
function SaveSystem:RegisterControl(key, control)
    if not key then return end
    self.Keys[key] = true
    self.Controls[key] = control
end
function SaveSystem:GetPlayerName()
    local lp = self.LocalPlayer or Players.LocalPlayer
    local name = lp and lp.Name
    if not name or name == "" then
        name = "User_" .. tostring(lp and lp.UserId or "0")
    end
    return name:gsub("[^%w]", "")
end
function SaveSystem:GetGameId()
    local gid = 0
    pcall(function() gid = game.GameId end)
    if not gid or gid == 0 then
        pcall(function() gid = game.PlaceId end)
    end
    return tostring(gid or 0)
end
function SaveSystem:GetFileName(customName)
    local playerName = self:GetPlayerName()
    local gameId = self:GetGameId()
    if customName and type(customName) == "string" and customName ~= "" then
        local base = customName:gsub("[^%w%s]", ""):gsub("%s+", "_")
        return playerName .. "-" .. base .. "-" .. gameId .. ".json"
    end
    if not self._fileName then
        local gameName
        local ok, name = pcall(function() return game.Name end)
        if ok and type(name) == "string" and name ~= "" then gameName = name end
        gameName = (gameName and gameName:gsub("[^%w%s]", ""):gsub("%s+", "_"))
        if not gameName or gameName == "" then gameName = gameId end
        self._fileName = playerName .. "-" .. gameName .. "-" .. gameId .. ".json"
    end
    return self._fileName
end
local WRITE_DELAY = 0.35
local function ensureFolder(name)
    if type(isfolder) ~= "function" or type(name) ~= "string" or name == "" then return false end
    local path = ""
    for part in string.gmatch(name, "[^/\\]+") do
        path = path == "" and part or (path .. "/" .. part)
        if not isfolder(path) then
            if type(makefolder) ~= "function" then return false end
            local ok = pcall(makefolder, path)
            if not ok and not isfolder(path) then return false end
        end
    end
    return path ~= ""
end
function SaveSystem:ResolveWriter()
    local env = (type(getgenv) == "function" and getgenv()) or nil
    if type(writefile) == "function" then return writefile end
    if env and type(env.writefile) == "function" then return env.writefile end
    if type(WriteFile) == "function" then return WriteFile end
    return nil
end
function SaveSystem:Flush()
    if not self._dirty then return true end
    self:SyncAuto()
    local writer = self:ResolveWriter()
    if not writer then
        self.LastError = "executor exposes no writefile"
        warn("[Save Manager] " .. self.LastError .. " - settings cannot be stored at all")
        return false
    end
    local encoded
    local encOk, encodeErr = pcall(function() encoded = JsonEncode(self.Settings) end)
    if not encOk or type(encoded) ~= "string" then
        self.LastError = "encode failed: " .. tostring(encodeErr or encoded)
        self._dirty = true
        warn("[Save Manager] " .. self.LastError)
        return false
    end
    local name = self:GetFileName()
    local target = self.FolderName .. "/" .. name
    if not ensureFolder(self.FolderName) then target = name end
    self._dirty = false
    local ok, err = pcall(writer, target, encoded)
    if not ok and target ~= name then
        local ok2, err2 = pcall(writer, name, encoded)
        if ok2 then ok, err, target = true, nil, name end
        err = err2 or err
    end
    if not ok then
        self._dirty = true
        self.LastError = "write failed: " .. tostring(err)
        warn("[Save Manager] " .. self.LastError .. " (path " .. tostring(target) .. ")")
        return false
    end
    self.Path = target
    self.LastError = nil
    self.LastWriteSize = #encoded
    return true
end
function SaveSystem:ReadBack()
    local reader = (type(readfile) == "function" and readfile) or nil
    if not reader then return nil end
    for _, path in ipairs({ self.Path or "", self.FolderName .. "/" .. self:GetFileName(), self:GetFileName() }) do
        if path ~= "" then
            local ok, content = pcall(reader, path)
            if ok and type(content) == "string" and #content > 0 then return content, path end
        end
    end
    return nil
end
function SaveSystem:DebugInfo()
    local content, path = self:ReadBack()
    if not content and self.AdoptedFile then
        local ok, raw = pcall(readfile, self.AdoptedFile)
        if ok and type(raw) == "string" then content, path = raw, self.AdoptedFile end
    end
    return {
        Folder = self.FolderName,
        File = self:GetFileName(),
        Path = path or self.Path or "not written yet",
        Exists = content ~= nil,
        Bytes = content and #content or 0,
        UIScale = self.Settings and self.Settings._opt_UIScale,
        Dirty = self._dirty and true or false,
        LastError = self.LastError,
        Writer = self:ResolveWriter() ~= nil,
    }
end
function SaveSystem:Save(key, value)
    if key ~= nil then self.Settings[key] = value end
    self._dirty = true
    if self._queued then return end
    self._queued = true
    task.delay(WRITE_DELAY, function()
        self._queued = false
        self:Flush()
    end)
end
function SaveSystem:Remove(key)
    if key == nil then return end
    self.Settings[key] = nil
    self._dirty = true
    self:Save()
    self:Flush()
end
function SaveSystem:ListFiles()
    if type(listfiles) ~= "function" or type(isfolder) ~= "function" or not isfolder(self.FolderName) then return {} end
    local ok, files = pcall(listfiles, self.FolderName)
    if not ok or type(files) ~= "table" then return {} end
    return files
end
function SaveSystem:AdoptAnyFile()
    local playerName = self:GetPlayerName()
    local best, bestPath, bestTime = nil, nil, -1
    for _, path in ipairs(self:ListFiles()) do
        local name = tostring(path):match("[^/\\]+$") or ""
        if name:sub(-5) == ".json" and name:sub(1, #playerName + 1) == playerName .. "-" then
            local readOk, raw = pcall(readfile, path)
            if readOk and type(raw) == "string" and #raw > 2 then
                local decoded
                pcall(function() decoded = JsonDecode(raw) end)
                if type(decoded) == "table" then
                    local scale = tonumber(decoded._opt_UIScale)
                    local score = (scale and 100 or 0) + math.min(#raw / 1000, 50)
                    if score > bestTime then
                        best, bestPath, bestTime = decoded, path, score
                    end
                end
            end
        end
    end
    return best, bestPath
end
function SaveSystem:Load()
    self._queued = false
    self._dirty = false
    self.AutoPending = false
    ensureFolder(self.FolderName)
    local primary = self.FolderName .. "/" .. self:GetFileName()
    local ok, content
    local reader = (type(readfile) == "function" and readfile) or nil
    if reader then
        ok, content = pcall(reader, primary)
        if not ok or not content then
            ok, content = pcall(reader, self:GetFileName())
        end
    end
    if not ok or not content then
        local pName, gId = self:GetPlayerName(), self:GetGameId()
        for _, legacy in ipairs({
            self.FolderName .. "/" .. pName .. "-" .. gId .. ".json",
            self.FolderName .. "/" .. pName .. ".json",
        }) do
            local legOk, legContent = pcall(readfile, legacy)
            if legOk and legContent then content, ok = legContent, true break end
        end
    end
    if ok and content then
        local decoded
        pcall(function() decoded = JsonDecode(content) end)
        if type(decoded) == "table" then
            self.Settings = decoded
            self._dirty = false
            self.LoadedFromDisk = true
            self.AdoptedFile = nil
            return decoded
        end
    end
    local adopted, adoptedPath = self:AdoptAnyFile()
    if adopted and type(adopted) == "table" then
        self.Settings = adopted
        self._dirty = false
        self.LoadedFromDisk = true
        self.AdoptedFile = adoptedPath
        return adopted
    end
    self.LoadedFromDisk = false
    return self.Settings
end
function SaveSystem:Get(key, default)
    if key == "_saveSlots" then self:SyncAuto() end
    local val = self.Settings[key]
    if val == nil then return default end
    return val
end
function SaveSystem:GetSnapshot()
    local snapshot = {}
    for k, v in pairs(self.Settings) do
        if k:sub(1, 1) ~= "_" and self.Keys[k] then snapshot[k] = CopyValue(v) end
    end
    for k, control in pairs(self.Controls) do
        if snapshot[k] == nil and control.Get then
            local ok, val = pcall(control.Get)
            if ok and val ~= nil then snapshot[k] = CopyValue(val) end
        end
    end
    return snapshot
end
function SaveSystem:ApplySnapshot(data, fireCallbacks)
    if type(data) ~= "table" then return false end
    fireCallbacks = fireCallbacks ~= false
    for k, v in pairs(data) do
        if k:sub(1, 1) ~= "_" then
            self.Settings[k] = CopyValue(v)
            local control = self.Controls[k]
            if control and control.Set then
                pcall(control.Set, CopyValue(v), fireCallbacks)
            end
        end
    end
    self:Save()
    return true
end
function SaveSystem:ResetToDefaults(fireCallbacks)
    fireCallbacks = fireCallbacks ~= false
    for key, control in pairs(self.Controls) do
        if control.Default ~= nil and control.Set then
            pcall(control.Set, control.Default, fireCallbacks)
        end
    end
    self:Save()
end
function SaveSystem:ElementSave(key, value)
    local auto = true
    if self.IsAutoSave then
        auto = self:IsAutoSave()
    else
        auto = self:Get("_opt_AutoSave", true)
    end
    if not auto then return end
    self:Save(key, value)
    self.AutoPending = true
end
function SaveSystem:SyncAuto()
    if not self.AutoPending then return end
    self.AutoPending = false
    local slots = self:Get("_saveSlots", {})
    local autoIdx
    for i, s in ipairs(slots) do
        if s.name == "[Auto]" then autoIdx = i break end
    end
    local snapshot = self:GetSnapshot()
    if autoIdx then
        slots[autoIdx].data = snapshot
        slots[autoIdx].updated = os.date("%Y-%m-%d %H:%M")
    else
        table.insert(slots, 1, {
            name = "[Auto]", data = snapshot,
            created = os.date("%Y-%m-%d %H:%M"), updated = os.date("%Y-%m-%d %H:%M"),
        })
    end
    self.Settings._saveSlots = slots
end
function SaveSystem:ClearAll()
    self.Settings = {}
    self._dirty = false
    self.AutoPending = false
    if ensureFolder(self.FolderName) then
        pcall(writefile, self.FolderName .. "/" .. self:GetFileName(), "{}")
    end
end
function SaveSystem:PruneStaleKeys()
    if not next(self.Keys) then return end
    local changed = false
    for k in pairs(self.Settings) do
        if k:sub(1, 1) ~= "_" and not self.Keys[k] then
            self.Settings[k] = nil
            changed = true
        end
    end
    if changed then self:Save() end
end
function SaveSystem:GetSaves()
    local slots = self:Get("_saveSlots", {})
    local out = {}
    for _, s in ipairs(slots) do
        if type(s) == "table" and s.name then
            local count = 0
            for _ in pairs(s.data or {}) do count = count + (1) end
            table.insert(out, {
                Name = s.name,
                Date = s.updated or s.created or "Unknown",
                Data = CopyValue(s.data or {}),
                Count = count,
            })
        end
    end
    return out
end
function SaveSystem:NextName(base)
    local taken = {}
    for _, slot in ipairs(self:Get("_saveSlots", {})) do taken[slot.name] = true end
    if type(base) ~= "string" or base == "" then base = "Save" end
    if base ~= "Save" and not taken[base] then return base end
    local n = base == "Save" and 1 or 2
    local name = base == "Save" and "Save 1" or base .. " (2)"
    while taken[name] do
        n = n + (1)
        name = base == "Save" and "Save " .. n or base .. " (" .. n .. ")"
    end
    return name
end
function SaveSystem:CreateSave(name)
    local slots = self:Get("_saveSlots", {})
    if type(name) ~= "string" or name == "" then name = self:NextName("Save") end
    local now = os.date("%Y-%m-%d %H:%M")
    for _, s in ipairs(slots) do
        if s.name == name then
            s.data = self:GetSnapshot()
            s.updated = now
            self:Save("_saveSlots", slots)
            return name
        end
    end
    table.insert(slots, 1, { name = name, data = self:GetSnapshot(), created = now, updated = now })
    self:Save("_saveSlots", slots)
    return name
end
function SaveSystem:LoadSlot(name)
    for _, s in ipairs(self:Get("_saveSlots", {})) do
        if s.name == name then
            self.ActiveProfile = name
            return self:ApplySnapshot(s.data or {}, true)
        end
    end
    return false
end
function SaveSystem:DeleteSlot(name)
    local slots = self:Get("_saveSlots", {})
    local kept = {}
    for _, s in ipairs(slots) do
        if s.name ~= name then table.insert(kept, s) end
    end
    if self.ActiveProfile == name then self.ActiveProfile = "[Auto]" end
    self:Save("_saveSlots", kept)
    return #kept ~= #slots
end
local CODE_PREFIX = "QH-Config:"
local LEGACY_PREFIX = "QOCFG1:"
function SaveSystem:ExportSave(name)
    for _, s in ipairs(self:Get("_saveSlots", {})) do
        if s.name == name then
            return CODE_PREFIX .. '{"name":' .. JsonEncode(name) .. ',"data":' .. JsonEncode(s.data or {}) .. "}"
        end
    end
    return nil
end
function SaveSystem:ImportSave(code)
    if type(code) ~= "string" then return nil, "empty" end
    code = code:gsub("^%s+", ""):gsub("%s+$", "")
    if code == "" then return nil, "empty" end
    local body = code:match("^" .. CODE_PREFIX .. "(.+)$")
    if not body then
        body = code:match("^" .. LEGACY_PREFIX .. "(.+)$")
    end
    if not body then return nil, "unrecognised" end
    local ok, decoded = pcall(JsonDecode, body)
    if not ok or type(decoded) ~= "table" then return nil, "invalid" end
    local payload = decoded.data or decoded.d
    if type(payload) ~= "table" then return nil, "invalid" end
    local data = {}
    for k, v in pairs(payload) do
        if type(k) == "string" and k:sub(1, 1) ~= "_" then data[k] = v end
    end
    local slots = self:Get("_saveSlots", {})
    local decodedName = decoded.name or decoded.n
    local base = type(decodedName) == "string" and decodedName or ""
    local cut = utf8.offset(base, 33)
    if cut then base = base:sub(1, cut - 1) end
    if base == "" or base == "[Auto]" then base = "Imported" end
    local name = self:NextName(base)
    local now = os.date("%Y-%m-%d %H:%M")
    table.insert(slots, 1, { name = name, data = data, created = now, updated = now })
    self:Save("_saveSlots", slots)
    return name
end
SaveSystem.Set = SaveSystem.ElementSave
SaveSystem.set = SaveSystem.ElementSave
return SaveSystem
