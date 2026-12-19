return function(Dependencies)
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
        for k,i in pairs(value) do copy[k] = CopyValue(i, seen) end
        return copy
    end
    function SaveSystem.new(FolderName1, LocalPlayer1)
        local self = setmetatable({}, SaveSystem)
        self.FolderName = FolderName1 or "Quantum Onyx Next"
        self.Settings = {}
        self.Keys = {}
        self.Controls = {}
        self.ActiveProfile = "[Auto]"
        self.LocalPlayer = LocalPlayer1
        self._fileName = nil
        return self
    end
    function SaveSystem:RegisterKey(key)
        if key then self.Keys[key] = true end
    end
    function SaveSystem:RegisterControl(key, Control)
        if not key then return end
        self.Keys[key] = true
        self.Controls[key] = Control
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
    function SaveSystem:GetFileName(CustomName)
        local PlayerName = tostring(self:GetPlayerName() or "User")
        local GameId1 = tostring(self:GetGameId() or 0)
        if CustomName and type(CustomName) == "string" and CustomName ~= "" then
            local base = CustomName:gsub("[^%w%s]", ""):gsub("%s+", "_")
            return PlayerName .. "-" .. base .. "-" .. GameId1 .. ".json"
        end
        if not self._fileName then
            local GameName
            local NoException, name = pcall(function() return game.Name end)
            if NoException and type(name) == "string" and name ~= "" then GameName = name end
            GameName = (GameName and GameName:gsub("[^%w%s]", ""):gsub("%s+", "_"))
            if not GameName or GameName == "" then GameName = GameId1 end
            self._fileName = PlayerName .. "-" .. GameName .. "-" .. GameId1 .. ".json"
        end
        return self._fileName
    end
    local WRITE_DELAY = 0.35
    local function EnsureFolder(name)
        if type(isfolder) ~= "function" or type(name) ~= "string" or name == "" then return false end
        local path = ""
        for p in string.gmatch(name, "[^/\\]+") do
            path = path == "" and p or (path .. "/" .. p)
            if not isfolder(path) then
                if type(makefolder) ~= "function" then return false end
                local NoException = pcall(makefolder, path)
                if not NoException and not isfolder(path) then return false end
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
        local Writer1 = self:ResolveWriter()
        if not Writer1 then
            self.LastError = "executor exposes no writefile"
            warn("[Save Manager] " .. self.LastError .. " - settings cannot be stored at all")
            return false
        end
        local Encoded
        local encok, EncodeErr = pcall(function() Encoded = JsonEncode(self.Settings) end)
        if not encok or type(Encoded) ~= "string" then
            self.LastError = "encode failed: " .. tostring(EncodeErr or Encoded)
            self._dirty = true
            warn("[Save Manager] " .. self.LastError)
            return false
        end
        local name = self:GetFileName()
        local Target = self.FolderName .. "/" .. name
        if not EnsureFolder(self.FolderName) then Target = name end
        self._dirty = false
        local NoException, WriteFailure = pcall(Writer1, Target, Encoded)
        if not NoException and Target ~= name then
            local RetryNoException, RetryFailure = pcall(Writer1, name, Encoded)
            if RetryNoException then NoException, WriteFailure, Target = true, nil, name end
            WriteFailure = RetryFailure or WriteFailure
        end
        if not NoException then
            self._dirty = true
            self.LastError = "write failed: " .. tostring(WriteFailure)
            warn("[Save Manager] " .. self.LastError .. " (path " .. tostring(Target) .. ")")
            return false
        end
        self.Path = Target
        self.LastError = nil
        self.LastWriteSize = #Encoded
        return true
    end
    function SaveSystem:ReadBack()
        local Reader = (type(readfile) == "function" and readfile) or nil
        if not Reader then return nil end
        for _,p in ipairs({ self.Path or "", self.FolderName .. "/" .. self:GetFileName(), self:GetFileName() }) do
            if p ~= "" then
                local NoException, Content = pcall(Reader, p)
                if NoException and type(Content) == "string" and #Content > 0 then return Content, p end
            end
        end
        return nil
    end
    function SaveSystem:DebugInfo()
        local Content, path = self:ReadBack()
        if not Content and self.AdoptedFile then
            local NoException, raw = pcall(readfile, self.AdoptedFile)
            if NoException and type(raw) == "string" then Content, path = raw, self.AdoptedFile end
        end
        return {
            Folder = self.FolderName,
            File = self:GetFileName(),
            path = path or self.Path or "not written yet",
            Exists = Content ~= nil,
            Bytes = Content and #Content or 0,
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
        local NoException, files = pcall(listfiles, self.FolderName)
        if not NoException or type(files) ~= "table" then return {} end
        return files
    end
    function SaveSystem:AdoptAnyFile()
        local PlayerName = self:GetPlayerName()
        local best, BestPath, BestTime = nil, nil, -1
        for _,p in ipairs(self:ListFiles()) do
            local name = tostring(p):match("[^/\\]+$") or ""
            if name:sub(-5) == ".json" and name:sub(1, #PlayerName + 1) == PlayerName .. "-" then
                local ReadOk, raw = pcall(readfile, p)
                if ReadOk and type(raw) == "string" and #raw > 2 then
                    local Decoded
                    pcall(function() Decoded = JsonDecode(raw) end)
                    if type(Decoded) == "table" then
                        local scale = tonumber(Decoded._opt_UIScale)
                        local score = (scale and 100 or 0) + math.min(#raw / 1000, 50)
                        if score > BestTime then
                            best, BestPath, BestTime = Decoded, p, score
                        end
                    end
                end
            end
        end
        return best, BestPath
    end
    function SaveSystem:Load()
    
        self._queued = false
        self._dirty = false
        EnsureFolder(self.FolderName)
        local Primary = self.FolderName .. "/" .. self:GetFileName()
        local NoException, Content
        local Reader = (type(readfile) == "function" and readfile) or nil
        if Reader then
            NoException, Content = pcall(Reader, Primary)
            if not NoException or not Content then
                NoException, Content = pcall(Reader, self:GetFileName())
            end
        end
        if not NoException or not Content then
            local pname, gid1 = self:GetPlayerName(), self:GetGameId()
            for _,l in ipairs({
                self.FolderName .. "/" .. pname .. "-" .. gid1 .. ".json",
                self.FolderName .. "/" .. pname .. ".json",
            }) do
                local LegacyRead, LegContent = pcall(readfile, l)
                if LegacyRead and LegContent then Content, NoException = LegContent, true break end
            end
        end
        if NoException and Content then
            local Decoded
            pcall(function() Decoded = JsonDecode(Content) end)
            if type(Decoded) == "table" then
                self.Settings = Decoded
                self._dirty = false
                self.LoadedFromDisk = true
                self.AdoptedFile = nil
                return Decoded
            end
        end
        local Adopted, AdoptedPath = self:AdoptAnyFile()
        if Adopted and type(Adopted) == "table" then
            self.Settings = Adopted
            self._dirty = false
            self.LoadedFromDisk = true
            self.AdoptedFile = AdoptedPath
            return Adopted
        end
        self.LoadedFromDisk = false
        return self.Settings
    end
    function SaveSystem:Get(key, Default1)
        local val = self.Settings[key]
        if val == nil then return Default1 end
        return val
    end
    function SaveSystem:GetSnapshot()
        local Snapshot = {}
        for k,v in pairs(self.Settings) do
            if k:sub(1, 1) ~= "_" and self.Keys[k] then Snapshot[k] = CopyValue(v) end
        end
        for k,c in pairs(self.Controls) do
            if Snapshot[k] == nil and c.Get then
                local NoException, val = pcall(c.Get)
                if NoException and val ~= nil then Snapshot[k] = CopyValue(val) end
            end
        end
        return Snapshot
    end
    function SaveSystem:ApplySnapshot(data, FireCallbacks)
        if type(data) ~= "table" then return false end
        FireCallbacks = FireCallbacks ~= false
        for k,v in pairs(data) do
            if k:sub(1, 1) ~= "_" then
                self.Settings[k] = CopyValue(v)
                local Control = self.Controls[k]
                if Control and Control.Set then
                    pcall(Control.Set, CopyValue(v), FireCallbacks)
                end
            end
        end
        self:Save()
        return true
    end
    function SaveSystem:ResetToDefaults(FireCallbacks)
        FireCallbacks = FireCallbacks ~= false
        for _,c in pairs(self.Controls) do
            if c.Default ~= nil and c.Set then
                pcall(c.Set, c.Default, FireCallbacks)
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
        local slots = self:Get("_saveSlots", {})
        local AutoIdx
        for i,s in ipairs(slots) do
            if s.name == "[Auto]" then AutoIdx = i break end
        end
        local Snapshot = self:GetSnapshot()
        if AutoIdx then
            slots[AutoIdx].data = Snapshot
            slots[AutoIdx].updated = os.date("%Y-%m-%d %H:%M")
        else
            table.insert(slots, 1, {
                name = "[Auto]", data = Snapshot,
                created = os.date("%Y-%m-%d %H:%M"), updated = os.date("%Y-%m-%d %H:%M"),
            })
        end
        self:Save("_saveSlots", slots)
    end
    function SaveSystem:ClearAll()
        self.Settings = {}
        self._dirty = false
        if EnsureFolder(self.FolderName) then
            pcall(writefile, self.FolderName .. "/" .. self:GetFileName(), "{}")
        end
    end
    function SaveSystem:PruneStaleKeys()
        if not next(self.Keys) then return end
        local Changed = false
        for k in pairs(self.Settings) do
            if k:sub(1, 1) ~= "_" and not self.Keys[k] then
                self.Settings[k] = nil
                Changed = true
            end
        end
        if Changed then self:Save() end
    end
    function SaveSystem:GetSaves()
        local slots = self:Get("_saveSlots", {})
        local out = {}
        for _,s in ipairs(slots) do
            if type(s) == "table" and s.name then
                local count = 0
                for _ in pairs(s.data or {}) do count = count + (1) end
                table.insert(out, {
                    Name = s.name,
                    Date = s.updated or s.created or "Unknown",
                    data = CopyValue(s.data or {}),
                    count = count,
                })
            end
        end
        return out
    end
    function SaveSystem:NextName(base)
        local taken = {}
        for _,s in ipairs(self:Get("_saveSlots", {})) do taken[s.name] = true end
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
        for _,s in ipairs(slots) do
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
        for _,s in ipairs(self:Get("_saveSlots", {})) do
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
        for _,s in ipairs(slots) do
            if s.name ~= name then table.insert(kept, s) end
        end
        if self.ActiveProfile == name then self.ActiveProfile = "[Auto]" end
        self:Save("_saveSlots", kept)
        return #kept ~= #slots
    end
    
    local CODE_PREFIX = "QH-Config:"
    local LEGACY_PREFIX = "QOCFG1:"
    function SaveSystem:ExportSave(name)
        for _,s in ipairs(self:Get("_saveSlots", {})) do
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
        local NoException, Decoded = pcall(JsonDecode, body)
        if not NoException or type(Decoded) ~= "table" then return nil, "invalid" end
        local Payload = Decoded.data or Decoded.d
        if type(Payload) ~= "table" then return nil, "invalid" end
        local data = {}
        for k,v in pairs(Payload) do
            if type(k) == "string" and k:sub(1, 1) ~= "_" then data[k] = v end
        end
        local slots = self:Get("_saveSlots", {})
        local DecodedName = Decoded.name or Decoded.n
        local base = type(DecodedName) == "string" and DecodedName or ""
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
end
