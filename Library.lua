if not (function()
	if game == nil or game.ClassName ~= "DataModel" then return false end
	if typeof and typeof(game.Players) ~= "Instance" then return false end
	return (type and pcall and rawget and rawset) ~= nil
end)() then
	warn("[QuantumOnyx] unsupported environment")
	return
end
local ModuleBaseUrl = "https://raw.githubusercontent.com/flazhy/Library/main/Modules/"
local function FetchModule(name1, Dependencies)
    local CacheKey = tostring(os.time()) .. tostring(math.random(100000, 999999))
    local Source = game:HttpGet(ModuleBaseUrl .. name1 .. ".lua?v=" .. CacheKey)
    local CompileModule = loadstring(Source)
    if type(CompileModule) ~= "function" then error("[QuantumOnyx] Module compile failed: " .. name1, 0) end
    local ModuleFactory = CompileModule()
    if type(ModuleFactory) ~= "function" then error("[QuantumOnyx] Module factory missing: " .. name1, 0) end
    local ModuleLoaded, ModuleValue = pcall(ModuleFactory, Dependencies)
    if not ModuleLoaded then error("[QuantumOnyx] Module init failed: " .. name1 .. ": " .. tostring(ModuleValue), 0) end
    if type(ModuleValue) ~= "table" then error("[QuantumOnyx] Module returned no table: " .. name1, 0) end
    if name1 == "Helpers" and type(ModuleValue.h) ~= "function" then error("[QuantumOnyx] Helpers module has no h function", 0) end
    return ModuleValue
end
local motor = FetchModule("Motor", {})
local Theme1 = FetchModule("Theme", {})
local Helpers = FetchModule("Helpers", {Theme = Theme1})

local function FlagFor(code)
    local text = tostring(code or "")
    if #text ~= 2 or not text:match("^%a%a$") then return nil end
    local upper = string.upper(text)
    local Symbols = {}
    for i = 1, 2 do
        Symbols[i] = utf8.char(0x1F1E6 + (string.byte(upper, i) - 65))
    end
    return table.concat(Symbols)
end
local kit = FetchModule("Kit", {Motor = motor, Theme = Theme1, Helpers = Helpers})
local ayaha = FetchModule("Ayaha", {})
local ActivePanel = FetchModule("ActivePanel", {Motor = motor, Theme = Theme1, Helpers = Helpers, Kit = kit})
local VirtualList = FetchModule("VirtualList", {Helpers = Helpers})
local home = FetchModule("Home", {Motor = motor, Theme = Theme1, Helpers = Helpers, Kit = kit, Ayaha = ayaha, ActivePanel = ActivePanel})
local media = FetchModule("Media", {})
local SaveSystem = FetchModule("SaveSystem", {})
local Notification = FetchModule("Notification", {Motor = motor, Theme = Theme1, Helpers = Helpers, Kit = kit})
local Players = game:GetService("Players")
local uis = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")
local TextService = game:GetService("TextService")
local CoreGui = (gethui and gethui()) or game:GetService("CoreGui")
local h, c2 = Helpers.h, Helpers.C
local Corner, Stroke = Helpers.corner, Helpers.stroke
local white = Color3.new(1, 1, 1)
local dummy
dummy = setmetatable({}, { __index = function() return function() return dummy end end })
local function LookupEnum(enum, name)
    local NoException, item = pcall(function() return enum[name] end)
    return NoException and item or nil
end
local function ToInput(value)
    if typeof(value) == "EnumItem" then return value end
    if type(value) ~= "string" then return nil end
    return LookupEnum(Enum.KeyCode, value) or LookupEnum(Enum.UserInputType, value)
end
local function CheckCondition(cond)
    if cond == nil then return true end
    if type(cond) == "function" then
        local NoException, res = pcall(cond)
        return NoException and res
    end
    if type(cond) == "table" and type(cond.fn) == "function" then
        local NoException, res = pcall(cond.fn)
        return NoException and res
    end
    return not not cond
end
local IconMapping = {
    ["cat-quantum"] = "rbxassetid://82115431450716",
    ["home-quantum"] = "rbxassetid://130439434919073",
    ["swords-quantum"] = "rbxassetid://88173691221304",
    ["rabbit-quantum"] = "rbxassetid://138575837887336",
    ["ship-quantum"] = "rbxassetid://115481449706054",
    ["visual-quantum"] = "rbxassetid://102173201308116",
    ["info-quantum"] = "rbxassetid://88050097561287",
    ["misc-quantum"] = "rbxassetid://137985950260873",
    ["cart-quantum"] = "rbxassetid://137995400175306",
    ["cherry-quantum"] = "rbxassetid://122029349593217",
    ["map-quantum"] = "rbxassetid://125480398387209",
    ["raid-quantum"] = "rbxassetid://104575804564229",
    ["user-quantum"] = "rbxassetid://83474083071373",
    ["settings-quantum"] = "rbxassetid://81151604784579",
    ["bio-quantum"] = "rbxassetid://132316362727024",
    ["craft-quantum"] = "rbxassetid://118197342073112",
}
local RemoteIconMapping, PendingSectionIcons = {}, {}
local ICON_JSON_URL = "https://raw.githubusercontent.com/flazhy/QuantumOnyx/main/Util/LibraryModule/icons.json"
local RemoteIconsLoaded, RemoteIconsLoading = false, false
local RequestUtils = {}
function RequestUtils:AddUnique(Requesters, seen1, Requester)
    if type(Requester) == "function" and not seen1[Requester] then
        seen1[Requester] = true
        Requesters[#Requesters + 1] = Requester
    end
end
local function FetchIconJson()
    local env
    pcall(function() env = getgenv and getgenv() or nil end)
    local Requesters1, seen = {}, {}
    RequestUtils:AddUnique(Requesters1, seen, syn and syn.request)
    RequestUtils:AddUnique(Requesters1, seen, http_request)
    RequestUtils:AddUnique(Requesters1, seen, type(http) == "table" and http.request)
    RequestUtils:AddUnique(Requesters1, seen, request)
    RequestUtils:AddUnique(Requesters1, seen, httprequest)
    RequestUtils:AddUnique(Requesters1, seen, env and env.request)
    RequestUtils:AddUnique(Requesters1, seen, env and env.http_request)
    RequestUtils:AddUnique(Requesters1, seen, env and env.httprequest)
    for _,s in ipairs(Requesters1) do
        local NoException, Response = pcall(s, {
            Url = ICON_JSON_URL, Method = "GET", Headers = { ["Accept"] = "application/json" },
        })
        if NoException then
            if type(Response) == "string" and Response ~= "" then return Response end
            if type(Response) == "table" then
                local Status1 = tonumber(Response.StatusCode or Response.Status or Response.status_code)
                local body = Response.Body or Response.body
                if (not Status1 or (Status1 >= 200 and Status1 < 300)) and type(body) == "string" and body ~= "" then
                    return body
                end
            end
        end
    end
    local Fetchers = {
        function() return game:HttpGet(ICON_JSON_URL) end,
        function() return HttpService:GetAsync(ICON_JSON_URL) end,
        function()
            local Response = HttpService:RequestAsync({
                Url = ICON_JSON_URL, Method = "GET", Headers = { ["Accept"] = "application/json" },
            })
            return type(Response) == "table" and Response.Success and Response.Body or nil
        end,
    }
    for _,f in ipairs(Fetchers) do
        local NoException, body = pcall(f)
        if NoException and type(body) == "string" and body ~= "" then return body end
    end
    return nil
end
local function LoadRemoteIcons()
    if RemoteIconsLoaded or RemoteIconsLoading then return end
    RemoteIconsLoading = true
    task.spawn(function()
        local body = FetchIconJson()
        local NoException, Decoded = pcall(function() return HttpService:JSONDecode(body or "") end)
        local icons = NoException and type(Decoded) == "table" and (Decoded.icons or Decoded) or nil
        local Loaded = false
        if type(icons) == "table" then
            for n,a in pairs(icons) do
                local key = type(n) == "string" and string.lower(n) or nil
                local id = type(a) == "number" and ("rbxassetid://" .. tostring(a)) or a
                if key and type(id) == "string" and id:match("^rbxassetid://%d+$") then
                    RemoteIconMapping[key] = id
                    Loaded = true
                end
            end
        end
        if Loaded then
            RemoteIconsLoaded = true
            for _,p in ipairs(PendingSectionIcons) do
                local image = p.Image
                local Remote = RemoteIconMapping[p.Name]
                if Remote and image and image.Parent then image.Image = Remote end
            end
            table.clear(PendingSectionIcons)
        end
        RemoteIconsLoading = false
    end)
end

local Themes = Theme1.Themes
local ActiveTheme = Themes.Purple
local pal = setmetatable({}, { __index = function(_, key) return ActiveTheme[key] end })
local function SetActiveTheme(name)
    if Themes[name] then ActiveTheme = Themes[name] end
end
local TranslationData = {
    Languages = {
        ["English"] = "en", ["Filipino"] = "fil", ["Indonesian"] = "id", ["Spanish"] = "es",
        ["French"] = "fr", ["German"] = "de", ["Japanese"] = "ja", ["Korean"] = "ko",
        ["Vietnamese"] = "vi", ["Thai"] = "th", ["Russian"] = "ru", ["Portuguese"] = "pt",
        ["Turkish"] = "tr", ["Hindi"] = "hi", ["Chinese Simplified"] = "zh-cn",
        ["Chinese Traditional"] = "zh-tw", ["Arabic"] = "ar", ["Italian"] = "it",
        ["Polish"] = "pl", ["Dutch"] = "nl", ["Ukrainian"] = "uk", ["Malay"] = "ms",
        ["Bengali"] = "bn", ["Urdu"] = "ur", ["Persian"] = "fa", ["Romanian"] = "ro",
        ["Czech"] = "cs", ["Greek"] = "el", ["Swedish"] = "sv", ["Hungarian"] = "hu",
        ["Danish"] = "da", ["Finnish"] = "fi", ["Norwegian"] = "no", ["Hebrew"] = "he",
        ["Slovak"] = "sk", ["Bulgarian"] = "bg", ["Croatian"] = "hr", ["Serbian"] = "sr",
        ["Lithuanian"] = "lt", ["Latvian"] = "lv", ["Slovenian"] = "sl",
    },
    RegisteredElements = setmetatable({}, { __mode = "k" }),
    ObservedElements = setmetatable({}, { __mode = "k" }),
    Cache = {},
    Current = "en",
    Waiting = {},
    Queued = {},
    Working = false,
}
local TRANSLATE_URL = "https://translate.googleapis.com/translate_a/single?client=gtx&sl=auto&tl=%s&dt=t&q=%s"
local BATCH_LINES, BATCH_CHARS = 12, 900
local COALESCE, BATCH_GAP = 0.05, 0.01
local RETRY_FIRST, RETRY_LONGEST, RETRY_LIMIT = 2, 30, 6
local function Templatize(text)
    local Values1, parts, at = {}, {}, 1
    while at <= #text do
        local first, last = text:find("%d+", at)
        if not first then
            parts[#parts + 1] = text:sub(at)
            break
        end
        while text:sub(last + 1, last + 1):match("[,%.]") and text:sub(last + 2, last + 2):match("%d") do
            local _, Longer = text:find("%d+", last + 2)
            last = Longer
        end
        parts[#parts + 1] = text:sub(at, first - 1)
        Values1[#Values1 + 1] = text:sub(first, last)
        parts[#parts + 1] = "QONXNUM" .. (#Values1 - 1) .. "XQ"
        at = last + 1
    end
    return table.concat(parts), Values1
end
local function PlaceholderCount(text)
    local count = 0
    for _ in text:gmatch("QONXNUM%d+XQ") do count = count + (1) end
    return count
end
local function fill1(Template, Values1)
    local used = 0
    local Filled = Template:gsub("QONXNUM(%d+)XQ", function(index)
        local value = Values1[tonumber(index) + 1]
        if value then used = used + (1) end
        return value
    end)
    if used ~= #Values1 then return nil end
    return Filled
end
local function CacheKey(lang, Template)
    return lang .. ":" .. Template
end
local function store(lang, Template, Translated)
    local good = type(Translated) == "string" and Translated ~= "" and PlaceholderCount(Translated) == PlaceholderCount(Template)
    if good then
        TranslationData.Cache[CacheKey(lang, Template)] = Translated
        return true
    end
    TranslationData.Cache[CacheKey(lang, Template)] = nil
    return false
end
local pump
local function Enqueue(Template)
    local data = TranslationData
    if data.Queued[Template] then return end
    if not Template:find("%a%a") or Template:match("^%s*QONXNUM%d+XQ%s*[mM][sS]%s*$") then
        data.Cache[CacheKey(data.Current, Template)] = false
        return
    end
    data.Queued[Template] = true
    data.Waiting[#data.Waiting + 1] = Template
    pump()
end
local function sync(Instance1, entry)
    local data = TranslationData
    local now = Instance1.Text
    if now ~= entry.shown and now ~= entry.original then
        if now == "" or now:find("<%a[^>]*>") then
            entry.original, entry.shown = now, now
            entry.template, entry.values = Templatize(now)
            return
        end
        entry.original = now
        entry.template, entry.values = Templatize(now)
    end
    local goal = entry.original
    if goal == "" or goal:find("<%a[^>]*>") then entry.shown = goal; return end
    if data.Current ~= "en" then
        local hit = data.Cache[CacheKey(data.Current, entry.template)]
        if hit then
            goal = fill1(hit, entry.values) or entry.original
        elseif hit == nil then
            Enqueue(entry.template)
        end
    end
    entry.shown = goal
    if goal ~= now then
        entry.writing = true
        pcall(function() Instance1.Text = goal end)
        entry.writing = false
    end
end
local function RegisterTranslatable(Instance1, text)
    if not Instance1 then return end
    if type(text) ~= "string" or text == "" or text:find("<%a[^>]*>") then
        TranslationData.RegisteredElements[Instance1] = nil
        return
    end
    local Template, Values = Templatize(text)
    local entry = { original = text, shown = text, Template = Template, values = Values1 }
    TranslationData.RegisteredElements[Instance1] = entry
    if not TranslationData.ObservedElements[Instance1] then
        TranslationData.ObservedElements[Instance1] = true
        Instance1:GetPropertyChangedSignal("Text"):Connect(function()
            local Current1 = TranslationData.RegisteredElements[Instance1]
            if Current1 and not Current1.writing then sync(Instance1, Current1) end
        end)
    end
    if TranslationData.Current ~= "en" then sync(Instance1, entry) end
end
local function Tlabel(text, opts)
    local lbl = Helpers.label(text, opts)
    RegisterTranslatable(lbl, text)
    return lbl
end
local function TranslatedText(label, text)
    local entry = TranslationData.RegisteredElements[label]
    if entry and entry.original == text then return end
    if entry then entry.writing = true end
    label.Text = text
    if entry then entry.writing = false end
    RegisterTranslatable(label, text)
end
local function SplitLines(text)
    local lines = {}
    for l in (text .. "\n"):gmatch("(.-)\n") do lines[#lines + 1] = l end
    return lines
end
local function DecodeTranslation(body)
    if type(body) ~= "string" or body == "" then return nil end
    local NoException, Decoded = pcall(function() return HttpService:JSONDecode(body) end)
    if not NoException or type(Decoded) ~= "table" or type(Decoded[1]) ~= "table" then return nil end
    local Pieces = {}
    for _,s in ipairs(Decoded[1]) do
        if type(s) == "table" and type(s[1]) == "string" then Pieces[#Pieces + 1] = s[1] end
    end
    local Joined = table.concat(Pieces)
    return Joined ~= "" and Joined or nil
end
local function Request(lang, lines)
    local env = getgenv and getgenv() or nil
    local Requesters1, seen = {}, {}
    local REAL_HTTP = (syn and syn.request) or http_request or (type(http) == "table" and http.request) or request or httprequest
    RequestUtils:AddUnique(Requesters1, seen, REAL_HTTP)
    RequestUtils:AddUnique(Requesters1, seen, env and env.request)
    RequestUtils:AddUnique(Requesters1, seen, env and env.http_request)
    RequestUtils:AddUnique(Requesters1, seen, env and env.httprequest)
    local function ReadUrl(url)
        local Fetchers = {}
        for _,r in ipairs(Requesters1) do
            local send, RequestUrl = r, url
            Fetchers[#Fetchers + 1] = function()
                local Response = send({ Url = RequestUrl, Method = "GET", Headers = { ["Accept"] = "application/json" } })
                if type(Response) == "string" then return Response end
                if type(Response) ~= "table" then return nil end
                local Status1 = tonumber(Response.StatusCode or Response.Status or Response.status_code)
                if Status1 and (Status1 < 200 or Status1 >= 300) then return nil end
                return Response.Body or Response.body
            end
        end
        Fetchers[#Fetchers + 1] = function() return game:HttpGet(url) end
        Fetchers[#Fetchers + 1] = function() return HttpService:GetAsync(url) end
        Fetchers[#Fetchers + 1] = function()
            local Response = HttpService:RequestAsync({ Url = url, Method = "GET", Headers = { ["Accept"] = "application/json" } })
            if type(Response) == "table" and Response.Success then return Response.Body end
            return nil
        end
        for _,f in ipairs(Fetchers) do
            local NoException, body = pcall(f)
            if NoException and type(body) == "string" and body ~= "" then return body end
        end
        return nil
    end
    local query = HttpService:UrlEncode(table.concat(lines, "\n"))
    local urls = {
        string.format(TRANSLATE_URL, lang, query),
        string.format("https://translate.google.com/translate_a/single?client=gtx&sl=auto&tl=%s&dt=t&q=%s", lang, query),
    }
    for _,u in ipairs(urls) do
        local Translated = DecodeTranslation(ReadUrl(u))
        if Translated then return Translated end
    end
    local MemoryLang = ({ fil = "tl", ["zh-cn"] = "zh-CN", ["zh-tw"] = "zh-TW" })[lang] or lang
    local LinesTranslated = {}
    for i,l in ipairs(lines) do
        local MemoryUrl = "https://api.mymemory.translated.net/get?q=" .. HttpService:UrlEncode(l)
            .. "&langpair=en%7C" .. HttpService:UrlEncode(MemoryLang)
        local body = ReadUrl(MemoryUrl)
        local NoException, Decoded = pcall(function() return HttpService:JSONDecode(body or "") end)
        local Translated = NoException and Decoded and Decoded.responseData and Decoded.responseData.translatedText
        if type(Translated) ~= "string" or Translated == "" then return nil end
        Translated = Translated:gsub("&quot;", '"'):gsub("&#39;", "'"):gsub("&#x27;", "'")
            :gsub("&lt;", "<"):gsub("&gt;", ">"):gsub("&amp;", "&")
        LinesTranslated[i] = Translated
    end
    return #LinesTranslated > 0 and table.concat(LinesTranslated, "\n") or nil
end
local function Translate(lang, lines)
    local Joined = Request(lang, lines)
    if not Joined then
        if #lines <= 1 then return false end
        local Middle = math.floor(#lines / 2)
        local left = Translate(lang, { table.unpack(lines, 1, Middle) })
        local right = Translate(lang, { table.unpack(lines, Middle + 1) })
        return left and right
    end
    if #lines == 1 then
        return store(lang, lines[1], (Joined:gsub("\n$", "")))
    end
    local Result = SplitLines(Joined)
    if #Result > #lines and Result[#Result] == "" then Result[#Result] = nil end
    if #Result == #lines then
        local valid = true
        for i,t in ipairs(lines) do
            if not store(lang, t, Result[i]) then valid = false end
        end
        if valid then return true end
    end
    local Middle = math.floor(#lines / 2)
    return Translate(lang, { table.unpack(lines, 1, Middle) }) and Translate(lang, { table.unpack(lines, Middle + 1) })
end
local function TakeBatch(lang)
    local data = TranslationData
    local batch, chars = {}, 0
    for _,t in ipairs(data.Waiting) do
        if data.Cache[CacheKey(lang, t)] == nil then
            if #batch > 0 and (t:find("\n", 1, true) or #batch >= BATCH_LINES or chars + #t + 1 > BATCH_CHARS) then
                break
            end
            batch[#batch + 1] = t
            chars = chars + #t + 1
            if t:find("\n", 1, true) then break end
        end
    end
    return batch
end
local function prune(lang)
    local data = TranslationData
    local keep = {}
    data.Queued = {}
    for _,t in ipairs(data.Waiting) do
        if data.Cache[CacheKey(lang, t)] == nil then
            keep[#keep + 1] = t
            data.Queued[t] = true
        end
    end
    data.Waiting = keep
end
local function Refresh()
    for i,e in pairs(TranslationData.RegisteredElements) do sync(i, e) end
end
pump = function()
    local data = TranslationData
    if data.Working or data.Current == "en" or #data.Waiting == 0 then return end
    data.Working = true
    task.delay(COALESCE, function()
        local Failures, pause, GaveUp = 0, RETRY_FIRST, false
        while data.Current ~= "en" and #data.Waiting > 0 do
            local lang = data.Current
            local batch = TakeBatch(lang)
            if #batch == 0 then
                prune(lang)
                break
            end
            if Translate(lang, batch) then
                Failures, pause = 0, RETRY_FIRST
                if data.Current == lang then prune(lang) end
                Refresh()
                task.wait(BATCH_GAP)
            else
                Failures = Failures + (1)
                if Failures >= RETRY_LIMIT then
                    GaveUp = true
                    break
                end
                task.wait(pause)
                pause = math.min(pause * 2, RETRY_LONGEST)
            end
        end
        data.Working = false
        if GaveUp then
            local RetryLanguage = data.Current
            if data.Notify then data.Notify("Translation requests failed. Check that your executor allows HTTP requests, then the library will retry automatically.") end
            task.delay(RETRY_LONGEST, function()
                if data.Current ~= RetryLanguage or data.Working or #data.Waiting == 0 then return end
                data.Waiting, data.Queued = {}, {}
                Refresh()
                pump()
            end)
        else
            if data.Current ~= "en" and #data.Waiting == 0 and data.Notify then
                data.Notify("Interface translation applied.")
            end
            pump()
        end
    end)
end
local function OnScreen(Instance1)
    local node = Instance1
    while node and node:IsA("GuiObject") do
        if not node.Visible then return false end
        node = node.Parent
    end
    return node ~= nil
end
local function ApplyTranslation(LangCode)
    local data = TranslationData
    data.Current = LangCode
    data.Waiting, data.Queued = {}, {}
    local shown, Hidden = {}, {}
    for i,e in pairs(data.RegisteredElements) do
        local list = OnScreen(i) and shown or Hidden
        list[#list + 1] = { i, e }
    end
    for _,l in ipairs({ shown, Hidden }) do
        for _,p in ipairs(l) do sync(p[1], p[2]) end
    end
end
local QuantumOnyx = {}
QuantumOnyx.__index = QuantumOnyx
function QuantumOnyx.new(opts)
    opts = opts or {}
    LoadRemoteIcons()
    local self = setmetatable({}, QuantumOnyx)
    local SaveFolder = opts.FolderName or "Quantum Onyx Next"
    self.RootFolder = opts.RootFolder or SaveFolder:match("^(.*)/[^/]+$") or SaveFolder
    self.Save = SaveSystem.new(SaveFolder, Players.LocalPlayer)
    self.Themes = Themes
    self.ThemeName = opts.Theme or "Purple"
    SetActiveTheme(self.ThemeName)
    self.Notifications = Notification.new(CoreGui, function(name) return self:ThemeColor(name) end)

    do
        local SavedList
        pcall(function() SavedList = self.Save:Get("_opt_NoticeList", false) end)
        self.Notifications.Enabled = SavedList == true
    end
    self.Windows = {}
    return self
end
function QuantumOnyx:ThemeColor(name)
    local theme = self.Themes[self.ThemeName] or ActiveTheme
    return theme[name] or theme.Accent
end
function QuantumOnyx:Notify(cfg, extra)
    return self.Notifications:Notify(cfg, extra)
end
function QuantumOnyx:GetNotifications()
    return self.Notifications.Log or {}
end
function QuantumOnyx:ClearNotifications()
    self.Notifications:ClearLog()
end
local WindowMT, tabmt, SectionMT, MenuMT = {}, {}, {}, {}
WindowMT.__index = WindowMT
tabmt.__index = tabmt
SectionMT.__index = SectionMT
MenuMT.__index = MenuMT
function WindowMT:Theme()
    return self.Library.Themes[self.ThemeName] or ActiveTheme
end
function WindowMT:ThemeColor(name)
    local theme = self:Theme()
    return theme[name] or theme.Accent
end
function WindowMT:IsDeveloperBuild()
    local v = string.lower(tostring(self.Version))
    return v == "developer" or v == "v.developer" or string.find(v, "developer", 1, true) ~= nil
end
function WindowMT:SetSubtitle()
    local th = self:Theme()
    local Accent1, good, mute = Helpers.ToHex(th.AccentLight), Helpers.ToHex(th.Good), Helpers.ToHex(th.Mute)
    local Version1 = self:IsDeveloperBuild() and "v.Developer" or self.Version
    local day = os.date("%A")
    local WithDay = self.SubtitleDay ~= false
    self.SubtitleFull = string.format("%s · %s · %s", self.Subtitle, Version1, day)
    self.SubtitleShort = string.format("%s · %s", self.Subtitle, Version1)
    self.SubtitlePlain = WithDay and self.SubtitleFull or self.SubtitleShort
    local rich = string.format('<font color="%s">%s</font> <font color="%s">·</font> <font color="%s">%s</font>', Accent1, self.Subtitle, mute, good, Version1)
    if WithDay then rich = string.format('%s <font color="%s">·</font> <font color="%s">%s</font>', rich, mute, mute, day) end
    self.SubtitleLabel.Text = rich
end
function WindowMT:ApplyTheme(name)
    local to = self.Library.Themes[name]
    if not to then return end
    local from = self:Theme()
    self.ThemeName = name
    self.Library.ThemeName = name
    SetActiveTheme(name)
    self.Save:Save("_activeTheme", name)
    if from ~= to then
        motor.Finish(self.ScreenGui)
        Theme1.remap(self.ScreenGui, from, to)
        local Toasts = self.Library.Notifications.GUI
        if Toasts then Theme1.remap(Toasts, from, to) end
    end
    self.Library.Notifications:Retheme()
    if self.SubtitleLabel then self:SetSubtitle() end
    for _,f in ipairs(self.ThemeHooks) do pcall(f, to) end
    if from ~= to and not self.Lite and self.UIVisible and self.Curtain then
        if self.OpenScan then motor.CancelAll(self.OpenScan); self.OpenScan.Visible = false end
        motor.CancelAll(self.Curtain)
        self.Curtain.BackgroundTransparency = 0.4
        self.Curtain.Visible = true
        motor.Tween(self.Curtain, { BackgroundTransparency = 1 }, 0.5, "Sine.Out", function()
            self.Curtain.Visible = false
        end)
    end
end
function WindowMT:RegisterLayoutRefresh(fn)
    table.insert(self.LayoutRefreshRegistry, fn)
end
function WindowMT:RefreshAllLayouts()
    for _,f in ipairs(self.LayoutRefreshRegistry) do pcall(f) end
end
function WindowMT:ScheduleRefreshAllLayouts()
    if self._layoutScheduled then return end
    self._layoutScheduled = true
    task.defer(function()
        self._layoutScheduled = false
        self:RefreshAllLayouts()
    end)
end
function WindowMT:UnscaledLayout(size)
    local scale = self.UIScale.Scale
    if scale == 0 then return size end
    return size / scale
end
function WindowMT:GetViewport()
    local cam = workspace.CurrentCamera
    local vp = cam and cam.ViewportSize
    if not vp or vp.X < 50 or vp.Y < 50 then return Vector2.new(1280, 720) end
    return vp
end
function WindowMT:GetArea()
    local vp = self:GetViewport()
    local gui = self.ScreenGui
    local area = gui and gui.AbsoluteSize
    if area and area.X >= 50 and area.Y >= 50 then return area end
    return vp
end
function WindowMT:FitScale()
    local area = self:GetArea()
    return math.min((area.X - 24) / self.BaseW, (area.Y - 24) / self.BaseH)
end
function WindowMT:FitScaleFor(w, hgt)
    local area = self:GetArea()
    local fitx = math.max(1, area.X - 24) / math.max(w, 1)
    local fity = math.max(1, area.Y - 24) / math.max(hgt, 1)
    return math.min(fitx, fity)
end
function WindowMT:ComputeMetrics(pref)
    local area = self:GetArea()
    pref = math.clamp(tonumber(pref) or self.PreferredScale or self.DesignScale or self.UIScaleDefault, self.FitScaleMin, self.UIScaleMax)
    local w, hgt = self.DesignW, self.DesignH
    local fit = self:FitScaleFor(w, hgt)
    local scale = math.min(pref, fit)
    self.FittedScale = fit
    self.RequestedScale = pref
    self.LimitingFit = fit
    if scale + 0.0005 < pref then
        self.ScaleClampedBy = fit
        self.ScaleWanted = pref
    else
        self.ScaleClampedBy = nil
        self.ScaleWanted = nil
    end
    return w, hgt, math.max(scale, 0.05)
end
function WindowMT:AddResizeHook(fn)
    table.insert(self.ResizeHooks, fn)
end
function WindowMT:ApplyMetrics(w, hgt, scale)
    self.BaseW, self.BaseH = w, hgt
    self.ContentW = w - self.Pad * 2
    self.ContentH = hgt - self.HeaderH - 8 - self.Pad
    motor.CancelAll(self.UIScale)
    self.UIScale.Scale = scale
    self.CurrentEffectiveScale = scale
    if self.ToggleUIScale then self.ToggleUIScale.Scale = math.max(scale, 0.85) end
    local NotifRoot = self.Library.Notifications.GUI and self.Library.Notifications.GUI.Parent
    if NotifRoot then
        local NotifScale = NotifRoot:FindFirstChildOfClass("UIScale")
        if not NotifScale then
            NotifScale = h("UIScale", { Name = "LibraryUIScale" }, NotifRoot)
        end
        NotifScale.Scale = math.max(scale, 0.8)
    end
    if self.TopFrame then self:LayoutHeader() end
    if self.Body and not self.Minimized then self.Body.Size = UDim2.fromOffset(w, hgt) end
    if self.MainContainer then self.MainContainer.Size = UDim2.fromOffset(self.ContentW, self.ContentH) end
    for _,t in ipairs(self.Tabs) do t:LayoutAll() end
    for _,f in ipairs(self.ResizeHooks) do pcall(f, w, hgt) end
    self:ClampBody()
    self:SweepStaleOverlays()
    if self.ClampToggle then self.ClampToggle() end
    self:ScheduleRefreshAllLayouts()
end
function WindowMT:SetUIScalePreview(scale)
    local w, hgt, Effective = self:ComputeMetrics(scale)
    self:ApplyMetrics(w, hgt, Effective)
    return Effective
end
function WindowMT:ScaleFromStored()
    local Stored = tonumber(self.Save:Get("_opt_UIScale", nil))
    if Stored then return math.clamp(Stored, self.UIScaleMin, self.UIScaleMax) end
    return self.UIScaleDefault
end
function WindowMT:CommitUIScaleSoon(value)
    local Wanted = math.clamp(tonumber(value) or self.UIScaleDefault, self.UIScaleMin, self.UIScaleMax)
    self.PendingScale = Wanted
    if self.CommitScaleJob then return end
    self.CommitScaleJob = task.delay(0.6, function()
        self.CommitScaleJob = nil
        if self.PendingScale == nil then return end
        local v = self.PendingScale
        self.PendingScale = nil
        self:ApplyUIScale(v)
    end)
end
function WindowMT:ApplyUIScale(scale, Silent)
    local Wanted = math.clamp(tonumber(scale) or self.UIScaleDefault, self.UIScaleMin, self.UIScaleMax)
    local Effective = self:SetUIScalePreview(Wanted)
    self.DesignScale = Wanted
    self.PreferredScale = Wanted
    if not Silent then
        self.Save:Save("_opt_UIScale", Wanted)
        local wrote = self.Save:Flush()
        if not wrote then warn("[QuantumOnyx] scale could not be written: " .. tostring(self.Save.LastError)) end
    end
    return Effective
end
function WindowMT:ReconcileScale()
    self.ReconcileScale = nil
end
function WindowMT:UpdateAutoScale()
    local pref = self:ScaleFromStored()
    self.DesignScale = pref
    self.PreferredScale = pref
    return self:SetUIScalePreview(pref)
end
local TOPBAR_W = 244
local function MeasureText(text, size, font)
    local NoException, Bounds = pcall(function() return TextService:GetTextSize(text, size, font, Vector2.new(1000, size + 8)) end)
    if NoException and Bounds then return Bounds.X end
    return #text * size * 0.6
end
local SUBTITLE_FLOOR = 10
local tab_h, TAB_PAD, TAB_GAP, TAB_ICON = 34, 14, 7, 16

function WindowMT:TabsContentWidth(room)
    local total, count = 0, 0
    for _,t in ipairs(self.Tabs or {}) do
        local label = t.Label
        local textw = label and math.ceil(MeasureText(label.Text or "", label.TextSize or 15, label.Font)) or 46
        local inner = TAB_PAD * 2 + (t.Icon and (TAB_ICON + TAB_GAP) or 0) + textw
        total = total + inner + (count > 0 and 6 or 0)
        count = count + 1
    end
    if count == 0 then return math.min(room, 240) end
    total = total + 12
    return math.clamp(total, math.min(120, room), room)
end
function WindowMT:HeaderButtonsWidth()
    local total = 0
    local count = 0
    for _,b in ipairs({ self.CreditsBtn, self.SaveManagerBtn, self.SettingsBtn, self.NoticeBtn, self.SearchBarFrame }) do
        if b and b.Visible then
            count = count + 1
            total = total + (b.AbsoluteSize.X > 0 and b.AbsoluteSize.X or 32)
        end
    end
    return total + math.max(0, count - 1) * 8
end
function WindowMT:LayoutHeader()
    if not (self.TabContainer and self.StatsPills) then return end
    local Compact = self.BaseW < 840
    local title, sub = self.TitleLabel, self.SubtitleLabel
    local TitleSize, SubSize = Compact and 18 or 20, Compact and 13 or 14
    local lead, MaxBlock = self.Pad, Compact and 190 or 220
    local full, short = self.SubtitleFull or "", self.SubtitleShort or ""
    title.TextSize = TitleSize
    local TitleW = MeasureText(self.Title, TitleSize, title.Font)
    local function wide(text, size) return MeasureText(text, size, sub.Font) end
    local function BlockFor(text) return math.clamp(math.ceil(math.max(TitleW, wide(text, SubSize))) + 6, 120, MaxBlock) end
    local block, fit, WithDay1 = BlockFor(full), SubSize, true
    while fit > SubSize - 2 and wide(full, fit) > block - 4 do fit = fit - (1) end
    if wide(full, fit) > block - 4 then
        WithDay = false
        block, fit = BlockFor(short), SubSize
        while fit > SUBTITLE_FLOOR and wide(short, fit) > block - 4 do fit = fit - (1) end
    end
    if WithDay ~= (self.SubtitleDay ~= false) then
        self.SubtitleDay = WithDay
        self:SetSubtitle()
    end
    sub.TextSize = fit
    title.Size = UDim2.fromOffset(block, 24)
    sub.Size = UDim2.fromOffset(block, 17)

    local TitleW = math.max(TitleW, math.ceil(MeasureText(self.Title, TitleSize, title.Font)))
    local hardx = lead + math.min(TitleW, block) + 16
    local x = lead + block + 24

    local scale = math.max(self.UIScale and self.UIScale.Scale or 1, 0.01)
    if self.CreditsBtn then self.CreditsBtn.Visible = true end
    if self.SaveManagerBtn then self.SaveManagerBtn.Visible = true end
    local barw = self:HeaderButtonsWidth()
    if barw <= 0 then barw = TOPBAR_W end
    if self.TopBar and self.TopBar.AbsoluteSize.X > 0 then
        barw = math.max(barw, self.TopBar.AbsoluteSize.X / scale)
    end
    barw = barw + 20 + 8
    local RightEdge = self.BaseW - 12 - barw
    local need = self:TabsContentWidth(RightEdge - x)
    if need > (RightEdge - x) then
        local Reclaim = math.min(need - (RightEdge - x), math.max(0, block - 168))
        x = math.max(hardx, x - Reclaim)
    end
    local room = math.max(0, RightEdge - x)
    local width = math.min(need, room)
    self.TabX, self.TabW = x, width
    self.TabContainer.Position = UDim2.new(0, x, 0.5, 0)
    local goal = UDim2.fromOffset(width, 40)
    if self.TabSized and not self.Minimized and not self.Lite then
        local Current1 = self.TabContainer.Size.X.Offset
        if math.abs(Current1 - width) >= 2 then
            motor.Tween(self.TabContainer, { Size = goal }, 0.22, "Quint.Out")
        elseif Current1 ~= width then
            self.TabContainer.Size = goal
        end
    else
        motor.CancelAll(self.TabContainer)
        self.TabContainer.Size = goal
        self.TabSized = true
    end
    self.StatsPills.Position = UDim2.new(0, x, 0.5, 0)
    self.SearchX = x
    self.SearchW = math.max(160, width)
    if self.TabScroll then
        local sc2 = math.max(self.UIScale and self.UIScale.Scale or 1, 0.01)
        local Canvas = self.TabScroll.AbsoluteCanvasSize.X / sc2
        if Canvas > 0 and Canvas <= self.SearchW + 1 and math.abs(self.TabScroll.CanvasPosition.X) > 0.5 then
            motor.CancelAll(self.TabScroll)
            self.TabScroll.CanvasPosition = Vector2.new(0, 0)
        end
    end
    if self.SearchField then
        self.SearchField.Position = UDim2.new(0, self.SearchX, 0.5, 0)
        self.SearchField.Size = UDim2.fromOffset(self.SearchW, 40)
        if self.SearchBarFrame and self.StatsPills then self:RefreshHeader() end
    end
    if not self.Minimized then
        local mini = math.min(self.BaseW, math.max(420, x + 132 + 84 + 12))
        if mini ~= self.MiniW then self.MiniW = mini end
    end
end
function WindowMT:ResetPosition(Silent)
    if self.Save then self.Save:Remove("_opt_WinPos") end
    if self.Body then
        pcall(motor.CancelAll, self.Body)
        self.Body.Position = UDim2.new(0.5, 0, 0.5, 0)
    end
    if not Silent and self.Library and self.Library.Notify then
        self.Library:Notify({ Title = "Window Centred", Description = "Saved position cleared", Type = "info" }, { Time = 2 })
    end
end
function WindowMT:LayoutMinBar()
    if not (self.TopBar and self.StatsPills and self.TitleLabel) then return end
    self:RefreshHeader()
    local TitleW = math.ceil(MeasureText(self.Title or "", self.TitleLabel.TextSize, self.TitleLabel.Font))
    if self.SubtitleLabel then
        local subw = math.ceil(MeasureText(self.SubtitleLabel.Text or "", self.SubtitleLabel.TextSize, self.SubtitleLabel.Font))
        TitleW = math.max(TitleW, subw)
    end
    TitleW = math.clamp(TitleW, 80, 236)
    local lead = self.Pad
    local PillsW = 132
    if self.FitPills then self.FitPills() end
    if self.StatsPills and self.StatsPills.Size.X.Offset > 0 then
        PillsW = self.StatsPills.Size.X.Offset
    end

    local Visible1 = 0
    for _,b in ipairs({ self.MinimizeButton, self.CloseButton }) do
        if b and b.Visible then Visible1 = Visible1 + 1 end
    end
    local barw = Visible1 > 0 and (Visible1 * 32 + (Visible1 - 1) * 8 + 14) or 14

    if self.SearchBarFrame then self.SearchBarFrame.Visible = false end
    for _,b in ipairs({ self.CreditsBtn, self.SaveManagerBtn, self.SettingsBtn }) do
        if b then b.Visible = false end
    end
    if self.SubtitleLabel and self.TitleLabel then
        self.TitleLabel.Size = UDim2.fromOffset(math.min(TitleW, 236), 24)
        self.SubtitleLabel.Size = UDim2.fromOffset(math.min(TitleW, 236), 17)
    end
    self.StatsPills.Visible = true
    self.StatsPills.Position = UDim2.new(1, -(barw + PillsW + 14), 0, 29)
    self.MiniW = math.floor(lead + TitleW + 18 + PillsW + 14 + barw + 10)
end
function WindowMT:SweepStaleOverlays()
    local body = self.Body
    if not body then return end
    for _,c in ipairs(body:GetChildren()) do
        local name = c.Name
        if name == "Curtain" or name == "PageCurtain" or name == "AvatarIntro" then
            if c.Visible and c.BackgroundTransparency >= 0.99 and name ~= "AvatarIntro" then
                c.Visible = false
            end
        end
    end

    for _,n in ipairs({ "Curtain", "PageCurtain" }) do
        local node = body:FindFirstChild(n)
        if node then node.Active = false end
    end
end
function WindowMT:ClampBody()
    local body = self.Body
    if not body or not body.Parent then return end
    local vp = self:GetViewport()
    local s = self.UIScale.Scale
    local pos = body.Position
    local hw, hh = body.Size.X.Offset * s / 2, body.Size.Y.Offset * s / 2
    local cx = vp.X * pos.X.Scale + pos.X.Offset
    local cy = vp.Y * pos.Y.Scale + pos.Y.Offset
    local nx = math.clamp(cx, 120 - hw, vp.X - 120 + hw)
    local ny = math.clamp(cy, hh, math.max(hh, vp.Y - 48 + hh))
    if nx ~= cx or ny ~= cy then
        body.Position = UDim2.new(pos.X.Scale, pos.X.Offset + (nx - cx), pos.Y.Scale, pos.Y.Offset + (ny - cy))
    end
end
function WindowMT:MakeTopButton(name, icon, order, bare, Ripple1)
    local theme = self:Theme()
    local btn = h("TextButton", {
        Name = name, BackgroundColor3 = theme.Tile, BackgroundTransparency = bare and 1 or 0, BorderSizePixel = 0,
        AutoButtonColor = false, text = "", LayoutOrder = order or 0, size = UDim2.fromOffset(32, 32),
        Children = { Corner(Theme1.Radius.Tile) },
    }, self.TopBar)
    local ico = kit.icon(btn, icon, 16, theme.SubText, {
        Name = "Icon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
    })
    if Ripple1 then kit.ripple(btn) end
    return btn, ico
end
function WindowMT:MakeOverlay(TitleText, IconId1, DialogW, DialogH, OnClose, build, SubText1, o)
    o = o or {}
    local theme = self:Theme()
    local head1 = 72
    local Blocker = h("TextButton", {
        Name = "OverlayBlocker", Visible = false, Active = true, AutoButtonColor = false, text = "", BackgroundTransparency = 0.45,
        BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, size = UDim2.new(1, 0, 1, 0), ZIndex = 20,
        Children = { Corner(Theme1.Radius.Window) },
    }, self.Body)
    local function maxw()
        local scale = math.max(self.UIScale and self.UIScale.Scale or 1, 0.01)
        local ViewportW = math.max(240, (self:GetViewport().X - 32) / scale)
        return math.min(DialogW, math.max(self.BaseW - 32, 280), ViewportW)
    end
    local function maxh()
        local scale = math.max(self.UIScale and self.UIScale.Scale or 1, 0.01)
        local ViewportH = math.max(240, (self:GetViewport().Y - 32) / scale)
        return math.min(DialogH, math.max(self.BaseH - 24, 240), ViewportH)
    end
    local Dialog = h("Frame", {
        Name = "Overlay", Visible = false, Active = true, AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0.5, 0, 0.5, 0), BorderSizePixel = 0,
        size = UDim2.new(0, maxw(), 0, maxh()), ZIndex = 21,
        Children = { Corner(Theme1.Radius.Window) },
    }, self.Body)
    kit.tone(Dialog, theme.BodyLit, theme.Body, 90)
    local pop = h("UIScale", { Name = "Pop", scale = 1 }, Dialog)
    kit.iconTile(self, Dialog, IconId1, 40, { Position = UDim2.fromOffset(20, 16) }).ZIndex = 22
    kit.text(self, TitleText, "DialogTitle", {
        Position = UDim2.fromOffset(72, SubText1 and 15 or 25), size = UDim2.new(1, -128, 0, 24), Truncate = true,
        ZIndex = 22, Parent = Dialog,
    })
    if SubText1 then
        kit.text(self, SubText1, "DialogSub", {
            Position = UDim2.fromOffset(72, 39), size = UDim2.new(1, -128, 0, 16), Truncate = true,
            ZIndex = 22, Parent = Dialog,
        })
    end
    h("Frame", {
        Name = "Divider", BackgroundColor3 = theme.Line, BackgroundTransparency = 0.45, BorderSizePixel = 0,
        Position = UDim2.fromOffset(0, head1), size = UDim2.new(1, 0, 0, 1), ZIndex = 22,
    }, Dialog)
    local Scroll = h("ScrollingFrame", {
        Name = "Content", BackgroundTransparency = 1, BorderSizePixel = 0, Active = true,
        Position = UDim2.fromOffset(0, head1 + 1), size = UDim2.new(1, 0, 1, -(head1 + 1)), ZIndex = 22,
        ScrollBarThickness = o.HideScrollBar == true and 0 or 3,
        ScrollBarImageColor3 = theme.Line, ScrollBarImageTransparency = o.HideScrollBar == true and 1 or 0.2,
        ScrollingDirection = Enum.ScrollingDirection.Y, AutomaticCanvasSize = Enum.AutomaticSize.Y,
        CanvasSize = UDim2.new(), ElasticBehavior = Enum.ElasticBehavior.WhenScrollable,
        Children = {
            Helpers.listLayout(10, false, Enum.HorizontalAlignment.Center),
            Helpers.padding(16, 20, 20, 20),
        },
    }, Dialog)
    local CloseBtn = h("TextButton", {
        Name = "CloseBtn", BackgroundColor3 = theme.Tile, BorderSizePixel = 0, text = "", AutoButtonColor = false,
        AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -18, 0, 21), size = UDim2.fromOffset(30, 30), ZIndex = 23,
        Children = { Corner(Theme1.Radius.Chip) },
    }, Dialog)
    kit.icon(CloseBtn, kit.Icons.close, 14, theme.SubText, {
        Name = "Icon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 24,
    })
    if o.Ripple then kit.ripple(CloseBtn) end
    local IsOpen1 = false
    local built = build == nil
    local function StartH1() return math.min(o.StartH or math.huge, maxh()) end
    local goalh, Fitted = StartH1(), false
    local Layout1 = Scroll:FindFirstChildOfClass("UIListLayout")
    local function ContentHeight()
        local ratio = math.max(self.UIScale.Scale, 0.01)
        local abs, off = Dialog.AbsoluteSize.Y, Dialog.Size.Y.Offset
        if abs > 0 and off > 0 then ratio = abs / off end
        return Layout1.AbsoluteContentSize.Y / ratio
    end
    local function fit()
        local Content1 = ContentHeight()
        if Content1 <= 0 then return end
        goalh = math.clamp(math.ceil(Content1) + head1 + 1 + 16 + 20 + 2, math.min(maxh(), o.MinH or 280), maxh())
        local goal = UDim2.new(0, maxw(), 0, goalh)
        if Fitted and IsOpen1 then
            motor.Tween(Dialog, { Size = goal }, 0.22, "Quint.Out")
        else
            Dialog.Size = goal
        end
        Fitted = true
    end
    Layout1:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(fit)
    self:AddResizeHook(function()
        motor.CancelAll(Dialog)
        if not IsOpen1 then
            Blocker.Visible = false
            Dialog.Visible = false
        end
        if Fitted then
            fit()
        else
            goalh = StartH1()
            Dialog.Size = UDim2.new(0, maxw(), 0, goalh)
        end
    end)
    local function ViewportDialogPosition(YOffset)
        local Viewport = self:GetViewport()
        local scale = math.max(self.UIScale and self.UIScale.Scale or 1, 0.01)
        local BodyPosition = self.Body and self.Body.AbsolutePosition or Vector2.new(0, 0)
        local width = Dialog.Size.X.Offset * scale
        local Height1 = Dialog.Size.Y.Offset * scale
        local CenterX = math.clamp(Viewport.X / 2, math.min(width / 2 + 12, Viewport.X / 2), math.max(Viewport.X - width / 2 - 12, Viewport.X / 2))
        local CenterY = math.clamp(Viewport.Y / 2, math.min(Height1 / 2 + 12, Viewport.Y / 2), math.max(Viewport.Y - Height1 / 2 - 12, Viewport.Y / 2))
        return UDim2.fromOffset((CenterX - BodyPosition.X) / scale, (CenterY - BodyPosition.Y) / scale + (YOffset or 0))
    end
    local function open1()
        if not built then
            built = true
            build(Scroll)
        end
        IsOpen1 = true
        if self.Body and not self.Minimized then self.Body.ClipsDescendants = false end
        motor.CancelAll(Dialog)
        motor.CancelAll(pop)
        Dialog.Size = UDim2.new(0, maxw(), 0, goalh)
        Blocker.Position = UDim2.new(0, 0, 0, 0)
        Blocker.Size = UDim2.new(1, 0, 1, 0)
        Blocker.BackgroundTransparency = 1
        Blocker.Visible = true
        Dialog.Visible = true
        local TargetPosition = ViewportDialogPosition(0)
        Dialog.Position = ViewportDialogPosition(14)
        pop.Scale = 0.94
        motor.Tween(Blocker, { BackgroundTransparency = 0.45 }, 0.24, "Quad.Out")
        motor.Tween(Dialog, { Position = TargetPosition }, 0.34, "Quint.Out")
        motor.Tween(pop, { Scale = 1 }, 0.4, "Back.Out")
    end
    local function Close1()
        if not IsOpen1 then

            if Blocker.Visible then
                motor.CancelAll(Dialog)
                motor.CancelAll(pop)
                Blocker.BackgroundTransparency = 1
                Blocker.Visible = false
                Dialog.Visible = false
                Dialog.Position = UDim2.new(0.5, 0, 0.5, 0)
                pop.Scale = 1
            end
            return
        end
        IsOpen1 = false
        motor.CancelAll(Dialog)
        motor.CancelAll(pop)
        motor.Tween(Blocker, { BackgroundTransparency = 1 }, 0.2, "Quad.In")
        motor.Tween(pop, { Scale = 0.96 }, 0.2, "Quad.In")
        motor.Tween(Dialog, { Position = UDim2.new(0.5, 0, 0.5, 10) }, 0.2, "Quad.In", function()
            if not IsOpen1 then
                Dialog.Visible = false
                Blocker.Visible = false
                Dialog.Position = UDim2.new(0.5, 0, 0.5, 0)
                pop.Scale = 1
                if OnClose then OnClose() end
            end
        end)
    end
    local function IsOpen() return IsOpen1 end
    CloseBtn.Activated:Connect(Close1)
    Blocker.Activated:Connect(Close1)
    return Dialog, Scroll, Blocker, open1, Close1, IsOpen, CloseBtn
end
function WindowMT:MakeLazyOverlay(...)
    local args = table.pack(...)
    local real
    local function open1()
        if not real then real = table.pack(self:MakeOverlay(table.unpack(args, 1, args.n))) end
        real[4]()
    end
    local function Close1()
        if real then real[5]() end
    end
    local function IsOpen()
        return real ~= nil and real[6]() == true
    end
    return nil, nil, nil, open1, Close1, IsOpen, nil
end
function WindowMT:IsTabActive(Entry1)
    local Owner1 = self.SearchActiveFrame and self.PageOwner[self.SearchActiveFrame]
    return Owner1 == Entry1 or Owner1 ~= nil and Owner1.IsSubMenu and Owner1.Tab == Entry1
end
function WindowMT:PaintTab(entry, Active1, Instant, Duration)
    local th = self:Theme()
    local state = Active1 and "active" or "idle"
    if entry.Shown == state and not Instant then return end
    entry.Shown = state
    local goal = { TextColor3 = Active1 and th.Text or th.SubText }
    local ButtonGoal = {
        BackgroundColor3 = Active1 and th.AccentSoft or th.Card,
        BackgroundTransparency = Active1 and 0.62 or 1,
    }
    if Instant then
        motor.Set(entry.Label, goal)
        motor.Set(entry.Button, ButtonGoal)
    else
        motor.Tween(entry.Label, goal, Duration or 0.14, "Quad.Out")
        motor.Tween(entry.Button, ButtonGoal, Duration or 0.14, "Quad.Out")
    end
    entry.Button.ZIndex = Active1 and 3 or 4
end
function WindowMT:MoveIndicator(btn, Instant)
    local ind = self.TabIndicator
    if not ind or not btn then return end
    local Holder1 = btn:FindFirstChild("Rail") or btn
    local old = ind.Parent
    local OldBtn = old and old.Name == "Rail" and old.Parent or old
    local scale = math.max(self.UIScale.Scale, 0.01)
    local fromx, fromw
    if not Instant and old and old ~= Holder1 and OldBtn and OldBtn:IsA("GuiObject") then
        local src = (motor.IsTweening(ind) and ind.AbsoluteSize.X > 1) and ind or OldBtn
        fromx = (src.AbsolutePosition.X - btn.AbsolutePosition.X) / scale
        fromw = src.AbsoluteSize.X / scale
    end
    motor.CancelAll(ind)
    ind.Parent = Holder1
    ind.Visible = true
    if fromx and fromw and fromw > 0 then
        ind.Position = UDim2.new(0, fromx, 0, 0)
        ind.Size = UDim2.new(0, fromw, 1, 0)
        motor.Tween(ind, { Position = UDim2.new(0, 0, 0, 0), size = UDim2.new(1, 0, 1, 0) }, 0.3, "Quint.Out")
    else
        ind.Position = UDim2.new(0, 0, 0, 0)
        ind.Size = UDim2.new(1, 0, 1, 0)
    end
end
function WindowMT:RevealTab(TabButton, Instant)
    local bar = self.TabScroll
    if not bar or not TabButton then return end
    pcall(function()
        local sc = math.max(self.UIScale.Scale, 0.01)

        local pad = 0
        local Padding1 = bar:FindFirstChildOfClass("UIPadding")
        if Padding1 then
            pad = (Padding1.PaddingLeft.Offset + Padding1.PaddingRight.Offset) * sc
        end
        local view = (bar.AbsoluteSize.X - pad) / sc
        local Content1 = bar.AbsoluteCanvasSize.X / sc
        if Content1 <= 0 or view <= 0 then return end

        if Content1 <= view + 1 then
            if math.abs(bar.CanvasPosition.X) > 0.5 then
                motor.CancelAll(bar)
                if Instant then
                    bar.CanvasPosition = Vector2.new(0, 0)
                else
                    motor.Tween(bar, { CanvasPosition = Vector2.new(0, 0) }, 0.18, "Quad.Out")
                end
            end
            return
        end
        local cur = bar.CanvasPosition.X
        local MaxScroll = math.max(0, Content1 - view)

        local left = (TabButton.AbsolutePosition.X - bar.AbsolutePosition.X) / sc + cur
        local right = left + (TabButton.AbsoluteSize.X / sc)

        local Margin = math.min(10, math.max(0, (view - (right - left)) / 2))
        local start = math.clamp(left - Margin, 0, MaxScroll)
        local Finish1 = math.clamp(right + Margin - view, 0, MaxScroll)

        if left >= cur + 1 and right <= cur + view - 1 then return end
        local Target1
        if right > cur + view - 1 then

            Target1 = Finish1
            if start > Target1 then Target1 = start end
        elseif left < cur + 1 then

            Target1 = start
            if Finish1 < Target1 then Target1 = Finish1 end
        end
        if Target1 == nil then return end
        if math.abs(Target1 - cur) < 0.5 then return end
        motor.CancelAll(bar)
        if Instant then
            bar.CanvasPosition = Vector2.new(Target1, 0)
        else
            motor.Tween(bar, { CanvasPosition = Vector2.new(Target1, 0) }, 0.2, "Quad.Out")
        end
    end)
end
function WindowMT:FadePage()
    local Curtain1 = self.PageCurtain
    if not Curtain1 then return end
    motor.CancelAll(Curtain1)
    Curtain1.Visible = false
    Curtain1.BackgroundTransparency = 1
end
function WindowMT:PageOrder(page)
    local owner = self.PageOwner[page]
    if not owner then return 0 end
    local root = owner.IsSubMenu and owner.Tab or owner
    for i,_ in ipairs(self.Tabs) do
        if tab == root then
            for j,s in ipairs(root.SubMenus) do
                if s.ScrollFrame == page then return i + j / 100 end
            end
            return i
        end
    end
    return 0
end
function WindowMT:HideAllPages()
    for _,v in ipairs(self.Tabs) do
        v.ScrollFrame.Visible = false
        if v.SubBar then v.SubBar.Visible = false end
        for _,s in ipairs(v.SubMenus) do s.ScrollFrame.Visible = false end
    end
    self.SearchActiveFrame = nil
end
function WindowMT:HideOtherPages(keep, owner)
    for _,v in ipairs(self.Tabs) do
        if v.ScrollFrame ~= keep then v.ScrollFrame.Visible = false end
        for _,s in ipairs(v.SubMenus) do
            if s.ScrollFrame ~= keep then s.ScrollFrame.Visible = false end
        end
        if v.SubBar and v ~= owner then v.SubBar.Visible = false end
    end
end
function WindowMT:RefreshTitleAvatar()
    local Avatar = self.TitleAvatar
    if not Avatar then return end
    if not self.TitleAvatarAllowed then
        motor.CancelAll(Avatar)
        self.TitleAvatarPendingFade = false
        if self.TitleAvatarAssetLoaded and Avatar.Visible then
            motor.Tween(Avatar, { ImageTransparency = 1 }, 0.24, "Sine.Out", function()
                if not self.TitleAvatarAllowed and Avatar.Parent then
                    Avatar.Visible = false
                    Avatar.ImageTransparency = 0
                end
            end)
        else
            Avatar.Visible = false
            Avatar.ImageTransparency = 0
        end
        return
    end
    if not self.TitleAvatarAssetLoaded then
        motor.CancelAll(Avatar)
        Avatar.Visible = false
        Avatar.ImageTransparency = 0
        return
    end
    motor.CancelAll(Avatar)
    Avatar.Visible = true
    if self.TitleAvatarPendingFade then
        Avatar.ImageTransparency = 1
        self.TitleAvatarPendingFade = false
        motor.Tween(Avatar, { ImageTransparency = 0 }, 0.24, "Sine.Out")
    else
        Avatar.ImageTransparency = 0
    end
end
function WindowMT:ActivateScroll(page, TabButton, _, SkipAnim)
    if not SkipAnim and self.SearchActiveFrame == page and page.Visible then return end
    local Target1 = self.PageOwner[page]
    if not Target1 then
        for _,v in ipairs(self.Tabs) do
            if v.Button == TabButton then Target1 = v break end
        end
    end
    local PrevPage = self.SearchActiveFrame
    local prev = PrevPage and self.PageOwner[PrevPage]
    local TargetRoot = Target1 and Target1.IsSubMenu and Target1.Tab or Target1
    local PrevRoot = prev and (prev.IsSubMenu and prev.Tab or prev)
    self.TitleAvatarAllowed = TargetRoot ~= nil and TargetRoot.Title ~= "Home"
    self.TitleAvatarPendingFade = self.TitleAvatarAllowed and (PrevRoot == nil or PrevRoot.Title == "Home")
    self:RefreshTitleAvatar()
    if PrevPage ~= page and self.OpenDropdown then self.OpenDropdown() end
    if PrevPage and PrevPage ~= page then PrevPage.Visible = false end
    self:HideOtherPages(page, TargetRoot)
    if prev and prev ~= Target1 then
        if PrevRoot ~= TargetRoot and PrevRoot then
            self:PaintTab(PrevRoot, false, SkipAnim)
            if self.OnPageHidden then pcall(self.OnPageHidden, self, PrevRoot) end
        end
    end
    if TargetRoot then
        self:PaintTab(TargetRoot, true, SkipAnim)
        TargetRoot.LastPage = page
        if TargetRoot.SubBar then
            TargetRoot.SubBar.Visible = true
            TargetRoot:PaintChips(page, SkipAnim)
        end
    end
    self:MoveIndicator(TabButton, SkipAnim)
    local base = self.PageBase[page] or 0
    local slide = not SkipAnim
    local lite = self.Lite == true
    local dir = 1
    if PrevPage and PrevPage ~= page and self:PageOrder(page) < self:PageOrder(PrevPage) then dir = -1 end

    local Settled = math.abs(page.Position.X.Offset) <= 1
    if slide and not Settled then
        motor.CancelAll(page)
        page.Position = UDim2.new(0, dir * (lite and 16 or 48), 0, base)
    elseif not slide then
        motor.CancelAll(page)
        page.Position = UDim2.new(0, 0, 0, base)
    end
    page.Visible = true
    if slide then
        motor.Tween(page, { Position = UDim2.new(0, 0, 0, base) }, lite and 0.24 or 0.5, "Quint.Out")
    end
    self:RevealTab(TabButton, SkipAnim)
    self.SearchActiveFrame = page
    if self.OnPageShown and PrevRoot ~= TargetRoot then pcall(self.OnPageShown, self, TargetRoot) end
end
function WindowMT:OpenPage(page, Button1)
    if self.Minimized and self.SetMinimized then self.SetMinimized(false) end
    if self.SearchMode then
        self:ActivateScroll(page, Button1)
        self.PreSearchFrame = page
        self:RefreshSectionVisibility()
    else
        if self.SearchBox.Text ~= "" then self.SearchBox.Text = "" end
        self:ActivateScroll(page, Button1)
    end
end
local PIN_REVEAL_TIME = 2.5
function WindowMT:RegisterSearchable(ElementFrame, title, menu, PinPosition)
    local tab = menu.Section.Tab
    local entry = {
        tabButton = tab.Button,
        scrollFrame = tab.ScrollFrame,
        SectionScroll = menu.Section.Scroll,
        sectionFrame = menu.Frame,
        ElementFrame = ElementFrame,
        tabTitle = tab.FullTitle or tab.Title,
        menuTitle = menu.Title,
        SubMenuSelect = menu.SubMenuSelect,
        title = title or "",
        favKey = (tab.FullTitle or tab.Title or "") .. "|" .. (menu.Title or "") .. "|" .. (title or ""),
    }
    table.insert(self.SearchRegistry, entry)
    self.Favorites.Entries[entry.favKey] = entry
    local function IsPinned1()
        for _,k in ipairs(self.Favorites.List) do
            if k == entry.favKey then return true end
        end
        return false
    end
    local chip, ChipIcon, ChipEdge
    local RowHover, ChipHover, token = false, false, 0
    local TouchOnly = uis.TouchEnabled and not uis.MouseEnabled
    local ChipTouchUntil = 0
    local TouchInput, TouchStart, TouchStartTime
    local LastTapTime, LastTapPosition = nil, nil
    if not self.HoveredRows then
        self.HoveredRows = {}
        local Lifted = 0
        self:Bind(uis.InputEnded, function(input)
            if input.UserInputType ~= Enum.UserInputType.Touch then return end
            Lifted = Lifted + (1)
            local mine = Lifted
            task.delay(PIN_REVEAL_TIME, function()
                if mine ~= Lifted then return end
                for h in pairs(self.HoveredRows) do h.ReleaseHover() end
            end)
        end)
    end
    local function PaintChip1(Instant)
        if not chip then return end
        local th = self:Theme()
        local Pinned = IsPinned1()
        local function apply(inst, goal)
            if Instant then motor.Set(inst, goal) else motor.Tween(inst, goal, 0.16, "Quad.Out") end
        end
        apply(chip, { BackgroundColor3 = Pinned and th.Accent or th.Well })
        apply(ChipIcon, { ImageColor3 = Pinned and th.OnAccent or th.SubText })
        apply(ChipEdge, { Color = Pinned and th.AccentLight or th.Line })
    end
    local TogglePin1, RefreshChip
    local function EnsureChip()
        if chip then return end
        local th = self:Theme()
        ChipEdge = Stroke(th.Line, 0, 1)
        ChipEdge.Name = "Edge"
        chip = h("TextButton", {
            Name = "_PinChip", BackgroundColor3 = th.Well, BorderSizePixel = 0, AutoButtonColor = false, text = "",
            AnchorPoint = Vector2.new(0.5, 0.5), Position = PinPosition or UDim2.new(0, 18, 0, 0), size = UDim2.fromOffset(24, 24),
            Visible = false, ZIndex = 60, Children = { Corner(0, 1), ChipEdge },
        }, ElementFrame)
        ChipIcon = kit.icon(chip, kit.Icons.pin, 12, th.SubText, {
            Name = "Icon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
            size = UDim2.fromScale(0.52, 0.52), ZIndex = 61,
        })
        chip.MouseEnter:Connect(function() ChipHover = true end)
        chip.MouseLeave:Connect(function()
            ChipHover = false
            if RefreshChip then RefreshChip() end
        end)
        chip.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.Touch then ChipTouchUntil = tick() + 0.6 end
        end)
        chip.Activated:Connect(function()
            if tick() < ChipTouchUntil or TouchOnly then return end
            TogglePin1()
        end)
        PaintChip1(true)
    end
    local SizeTween
    local function ResizeChip(goal, Duration, Easing, done)
        if SizeTween then SizeTween:Cancel() end
        SizeTween = motor.Tween(chip, { Size = goal }, Duration, Easing, done)
    end
    local function ShowChip()
        if TouchOnly then return end
        EnsureChip()
        if chip.Visible and chip.Size.X.Offset >= 24 then return end
        if not chip.Visible then
            PaintChip1(true)
            chip.Size = UDim2.fromOffset(8, 8)
        end
        chip.Visible = true
        ResizeChip(UDim2.fromOffset(24, 24), 0.24, "Back.Out")
    end
    local function HideChip()
        if not chip or not chip.Visible then return end
        ResizeChip(UDim2.fromOffset(6, 6), 0.12, "Quad.In", function()
            if chip and not (RowHover or ChipHover) then chip.Visible = false end
        end)
    end
    RefreshChip = function()
        token = token + (1)
        local mine = token
        if RowHover or ChipHover then
            ShowChip()
        elseif chip and chip.Visible then
            task.delay(0.14, function()
                if mine == token and not (RowHover or ChipHover) then HideChip() end
            end)
        end
    end
    TogglePin1 = function()
        local list = self.Favorites.List
        local idx
        for i,k in ipairs(list) do
            if k == entry.favKey then idx = i break end
        end
        if idx then
            table.remove(list, idx)
            self.Library:Notify({ Title = "Favorites", Description = "Removed " .. (entry.title or ""), icon = "pin" }, { Time = 2 })
        else
            table.insert(list, entry.favKey)
            self.Library:Notify({ Title = "Favorites", Description = "Pinned " .. (entry.title or ""), icon = "pin" }, { Time = 2 })
        end
        self.Save:Save("_favorites", list)
        if self.Favorites.Refresh then self.Favorites.Refresh() end
        ShowChip()
        PaintChip1()
        RefreshChip()
        local Radius1 = ElementFrame:FindFirstChildOfClass("UICorner")
        local pulse = h("Frame", {
            BackgroundColor3 = self:Theme().Accent, BackgroundTransparency = 0.6, BorderSizePixel = 0,
            size = UDim2.new(1, 0, 1, 0), ZIndex = 40,
            Children = { Corner(Radius1 and Radius1.CornerRadius.Offset or 8) },
        }, ElementFrame)
        motor.Tween(pulse, { BackgroundTransparency = 1 }, 0.5, "Quad.Out", function()
            if pulse then pulse:Destroy() end
        end)
    end
    entry.TogglePin = TogglePin1
    entry.IsPinned = IsPinned1
    if IsPinned1() and self.Favorites.Refresh then self.Favorites.Refresh() end
    function entry.ReleaseHover()
        RowHover, ChipHover = false, false
        self.HoveredRows[entry] = nil
        RefreshChip()
    end
    ElementFrame.MouseEnter:Connect(function()
        RowHover = true
        self.HoveredRows[entry] = true
        RefreshChip()
    end)
    ElementFrame.MouseLeave:Connect(function()
        RowHover = false
        self.HoveredRows[entry] = nil
        RefreshChip()
    end)
    local function FinishPinTouch(input)
        if input.UserInputType ~= Enum.UserInputType.Touch or not TouchInput or input.TouchId ~= TouchInput.TouchId then return end
        TouchInput = nil
        local now = tick()
        local point = Vector2.new(input.Position.X, input.Position.Y)
        if input.UserInputState == Enum.UserInputState.Cancel or now - TouchStartTime > 0.45 or (point - TouchStart).Magnitude > 14 then
            LastTapTime, LastTapPosition = nil, nil
            return
        end
        if LastTapTime and now - LastTapTime <= 0.38 and (point - LastTapPosition).Magnitude <= 28 then
            LastTapTime, LastTapPosition = nil, nil
            TogglePin1()
        else
            LastTapTime, LastTapPosition = now, point
        end
    end
    ElementFrame.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton2 then
            TogglePin1()
        elseif input.UserInputType == Enum.UserInputType.Touch then
            if TouchInput then
                TouchInput, LastTapTime, LastTapPosition = nil, nil, nil
                return
            end
            TouchInput = input
            TouchStart = Vector2.new(input.Position.X, input.Position.Y)
            TouchStartTime = tick()
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End or input.UserInputState == Enum.UserInputState.Cancel then
                    FinishPinTouch(input)
                end
            end)
        end
    end)
    ElementFrame.InputEnded:Connect(FinishPinTouch)
    return entry
end
function WindowMT:RegisterStatic(frame)
    table.insert(self.StaticElements, frame)
    if self.SearchMode then frame.Visible = false end
    return frame
end
function WindowMT:RefreshSectionVisibility()
    local cols, seen = {}, {}
    for _,v in ipairs(self.SearchRegistry) do
        if not seen[v.sectionScroll] then
            seen[v.sectionScroll] = true
            table.insert(cols, v.sectionScroll)
        end
    end

    local keep = self.SearchActiveFrame
    for _,c in ipairs(cols) do
        if col == keep then
            col.Visible = true
        else
        local ColVisible = false
        for _,x in ipairs(col:GetChildren()) do
            if x.Name == "Section" then
                local SectionVisible = false
                for _,v in ipairs(self.SearchRegistry) do
                    if v.sectionScroll == c and v.sectionFrame == x and v.elementFrame.Visible then
                        SectionVisible = true
                        break
                    end
                end
                x.Visible = SectionVisible
                if SectionVisible then ColVisible = true end
            end
        end
        c.Visible = ColVisible
        end
    end
end
function WindowMT:NavigateToSearchEntry(entry)
    if not entry then return end
    if entry.SubMenuSelect then entry.SubMenuSelect() end
    self:ActivateScroll(entry.scrollFrame, entry.tabButton, nil, true)
    if self.SearchMode then self.PreSearchFrame = entry.scrollFrame end
    entry.elementFrame.Visible = true
    entry.sectionFrame.Visible = true
    entry.sectionScroll.Visible = true
    self:RefreshSectionVisibility()
    task.defer(function()
        local el, sc = entry.elementFrame, entry.sectionScroll
        if not (el and el.Parent and sc and sc.Parent) then return end
        local scale = math.max(self.UIScale.Scale, 0.01)
        local page = entry.scrollFrame
        if page and page.Parent and page.AbsoluteSize.X > 0 and sc.AbsoluteSize.X > 0 then
            local left = (sc.AbsolutePosition.X - page.AbsolutePosition.X) / scale
            local width = sc.AbsoluteSize.X / scale
            local view = page.AbsoluteSize.X / scale
            local Current1 = page.CanvasPosition.X
            local goal = Current1
            if left < 0 then goal = math.max(0, Current1 + left)
            elseif left + width > view then goal = math.max(0, Current1 + left + width - view) end
            if goal ~= Current1 then motor.Tween(page, { CanvasPosition = Vector2.new(goal, page.CanvasPosition.Y) }, 0.32, "Quint.Out") end
        end
        local rel = (el.AbsolutePosition.Y - sc.AbsolutePosition.Y) / scale + sc.CanvasPosition.Y
        local TargetY = math.max(0, rel - 40)
        motor.Tween(sc, { CanvasPosition = Vector2.new(0, TargetY) }, 0.32, "Quint.Out")
        local theme = self:Theme()
        local Radius1 = el:FindFirstChildOfClass("UICorner")
        local flash = h("Frame", {
            BackgroundColor3 = theme.Accent, BackgroundTransparency = 0.6, BorderSizePixel = 0,
            size = UDim2.new(1, 0, 1, 0), ZIndex = 50,
            Children = { Corner(Radius1 and Radius1.CornerRadius.Offset or 8) },
        }, el)
        motor.Tween(flash, { BackgroundTransparency = 1 }, 0.9, "Quad.Out", function()
            if flash then flash:Destroy() end
        end)
    end)
end
function WindowMT:SetupToggle()
    local TogDrag = { on = false, moved = false, start = nil, origin = nil, input = nil }
    local IsMobile = uis.TouchEnabled and not uis.KeyboardEnabled
    local DragThreshold = IsMobile and 16 or 8
    local function ToggleSize()
        local ui = self.ToggleUIScale
        local scale = ui and ui.Scale > 0 and ui.Scale or 1
        return self.ToggleClose.Size.X.Offset * scale
    end
    local function ClampToggle()
        if not self.ToggleClose then return end
        local pos = self.ToggleClose.Position
        if pos.X.Scale ~= 0 or pos.Y.Scale ~= 0 then return end
        local vp = self:GetViewport()
        local TogSize = ToggleSize()
        local curx = pos.X.Offset
        local cury = pos.Y.Offset
        local ClampedX = math.clamp(curx, 4, math.max(4, vp.X - TogSize - 4))
        local ClampedY = math.clamp(cury, 4, math.max(4, vp.Y - TogSize - 4))
        if ClampedX ~= curx or ClampedY ~= cury then
            self.ToggleClose.Position = UDim2.fromOffset(ClampedX, ClampedY)
        end
    end
    self.ClampToggle = ClampToggle
    local function PinToggle()
        local abs = self.ToggleClose.AbsolutePosition
        self.ToggleClose.Position = UDim2.fromOffset(abs.X, abs.Y)
        ClampToggle()
    end
    local function OnDragBegin(input)
        if TogDrag.on then return end
        if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then return end
        TogDrag.on = true
        TogDrag.input = input
        TogDrag.moved = false
        TogDrag.start = Vector2.new(input.Position.X, input.Position.Y)
        PinToggle()
        TogDrag.origin = self.ToggleClose.Position
    end
    self.ToggleLogo.InputBegan:Connect(OnDragBegin)
    self:Bind(uis.InputChanged, function(input)
        if not TogDrag.on or not TogDrag.start or not TogDrag.origin or not TogDrag.input then return end
        if input == TogDrag.input or (TogDrag.input.UserInputType == Enum.UserInputType.MouseButton1 and input.UserInputType == Enum.UserInputType.MouseMovement) then
            local delta = Vector2.new(input.Position.X, input.Position.Y) - TogDrag.start
            if not TogDrag.moved and delta.Magnitude > DragThreshold then TogDrag.moved = true end
            if TogDrag.moved then
                local vp = self:GetViewport()
                local TogSize = ToggleSize()
                local newx = math.clamp(TogDrag.origin.X.Offset + delta.X, 4, math.max(4, vp.X - TogSize - 4))
                local newy = math.clamp(TogDrag.origin.Y.Offset + delta.Y, 4, math.max(4, vp.Y - TogSize - 4))
                self.ToggleClose.Position = UDim2.fromOffset(newx, newy)
            end
        end
    end)
    self:Bind(uis.InputEnded, function(input)
        if not TogDrag.on then return end
        if input == TogDrag.input or input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            TogDrag.on = false
            TogDrag.input = nil
            TogDrag.start = nil
            TogDrag.origin = nil
            ClampToggle()
            task.delay(0.12, function() TogDrag.moved = false end)
        end
    end)
    self.UIKeybindCode = Enum.KeyCode.RightControl
    self.UIKeybindListening = false
    self.Save:RegisterKey("_opt_UIKeybind")
    do
        local saved = self.Save:Get("_opt_UIKeybind", "RightControl")
        local code = LookupEnum(Enum.KeyCode, saved)
        if code then self.UIKeybindCode = code end
    end
    self:Bind(uis.InputBegan, function(input)
        if input.UserInputType ~= Enum.UserInputType.Keyboard then return end
        if input.KeyCode == Enum.KeyCode.Unknown then return end
        if self.UIKeybindListening then
            self.UIKeybindCode = input.KeyCode
            self.Save:Save("_opt_UIKeybind", input.KeyCode.Name)
            self.UIKeybindListening = false
            if self.KeybindValueLabel then self.KeybindValueLabel.Text = input.KeyCode.Name end
            return
        end
        if uis:GetFocusedTextBox() then return end
        if input.KeyCode == self.UIKeybindCode then
            self:ToggleUI()
        end
    end)
    local LastTogglePressTime = 0
    local function OnToggleLogoActivated()
        if TogDrag.moved then return end
        local now = tick()
        if now - LastTogglePressTime < 0.22 then return end
        LastTogglePressTime = now
        local pulse = self.TogglePulseScale
        if pulse then
            motor.CancelAll(pulse)
            pulse.Scale = 1
            motor.Tween(pulse, { Scale = 0.90 }, 0.10, "Quad.Out", function()
                if pulse.Parent and not self.Cleaned then motor.Tween(pulse, { Scale = 1 }, 0.20, "Back.Out") end
            end)
        end
        self:ToggleUI()
    end
    self.ToggleLogo.Activated:Connect(OnToggleLogoActivated)
end
function WindowMT:ToggleUI(ForceState)
    local WantVisible = ForceState
    if WantVisible == nil then WantVisible = not self.UIVisible end
    if WantVisible == self.UIVisible then return end
    self.ToggleTransitionToken = (self.ToggleTransitionToken or 0) + 1
    local TransitionToken = self.ToggleTransitionToken
    self.UIVisible = WantVisible
    if not WantVisible and self.StopIntro then self:StopIntro() end
    if not WantVisible and self.OpenScan then
        motor.CancelAll(self.OpenScan)
        self.OpenScan.Visible = false
    end
    if not WantVisible and self.OpenDropdown then self.OpenDropdown() end
    self.ToggleClose.Visible = true
    self.ToggleLogo.Visible = true
    if WantVisible then
        if self.CloseBodyRestPosition then
            motor.CancelAll(self.Body)
            self.Body.Position = self.CloseBodyRestPosition
            self.CloseBodyRestPosition = nil
        end

        self.Body.Visible = false
        self:ClampBody()
        self:Reveal(true, TransitionToken)
    elseif self.Lite or self.Minimized or self.Minimizing then
        motor.CancelAll(self.Body)
        motor.CancelAll(self.Curtain)
        self.Curtain.Visible = false
        self.Body.Visible = false
    else
        motor.Finish(self.Body)
        self:SealIntro()
        local RestPosition = self.Body.Position
        self.CloseBodyRestPosition = RestPosition
        local EndPosition = UDim2.new(RestPosition.X.Scale, RestPosition.X.Offset,
            RestPosition.Y.Scale, RestPosition.Y.Offset + 16)
        motor.CancelAll(self.Curtain)
        self.Curtain.BackgroundTransparency = 1
        self.Curtain.Visible = true
        motor.Tween(self.Body, { Position = EndPosition }, 0.22, "Quint.In")
        motor.Tween(self.Curtain, { BackgroundTransparency = 0 }, 0.22, "Sine.In", function()
            if TransitionToken ~= self.ToggleTransitionToken then return end
            if not self.UIVisible then
                self.Body.Visible = false
                self.Body.Position = RestPosition
            end
            self.Curtain.Visible = false
        end)
    end
end
local function ReadableOn(color)
    if Theme1.contrast(Color3.new(1, 1, 1), color) >= 3 then return Color3.new(1, 1, 1) end
    return Color3.fromRGB(12, 12, 18)
end
local function DialogButton(Window, Parent, text, o)
    o = o or {}
    local th = Window:Theme()
    local kind = o.Kind or "primary"
    local size = o.Size or UDim2.new(1, 0, 0, 44)
    local name = o.Name or "ActionButton"
    local Radius1 = o.Radius or Theme1.Radius.Tile
    if kind == "quiet" then
        local fill = o.Fill or "Tile"
        local quiet = h("TextButton", {
            Name = name, BackgroundColor3 = th[fill], BorderSizePixel = 0, size = size, Position = o.Position,
            AnchorPoint = o.Anchor, text = text, Font = Enum.Font.GothamBold, TextSize = o.TextSize or 14,
            TextColor3 = th[o.TextRole or "SubText"], AutoButtonColor = false, LayoutOrder = o.Order or 0,
            Children = { Corner(Radius1) },
        }, Parent)
        RegisterTranslatable(quiet, text)
        return quiet
    end
    local slot = h("Frame", {
        Name = name .. "Slot", BackgroundTransparency = 1, BorderSizePixel = 0, size = size, Position = o.Position,
        AnchorPoint = o.Anchor, LayoutOrder = o.Order or 0,
    }, Parent)
    local face = h("Frame", {
        Name = "Face", BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, size = UDim2.fromScale(1, 1), ZIndex = 1,
        Children = { Corner(Radius1) },
    }, slot)
    if kind == "danger" then
        kit.tone(face, th.Bad, Theme1.mix(th.Bad, Color3.new(0, 0, 0), 0.25), 90)
    else
        kit.tone(face, th.Accent, th.AccentMid, 90)
    end
    local btn = h("TextButton", {
        Name = name, BackgroundTransparency = 1, BorderSizePixel = 0, size = UDim2.fromScale(1, 1), text = text,
        Font = Enum.Font.GothamBold, TextSize = o.TextSize or 14, AutoButtonColor = false, ZIndex = 2,
        TextColor3 = kind == "danger" and th.Text or th.OnAccent, Children = { Corner(Radius1) },
    }, slot)
    RegisterTranslatable(btn, text)
    return btn
end
local function RowButton(Window, Parent, text, o)
    local th = Window:Theme()
    local ink = o.Ink or "SubText"
    local btn = h("TextButton", {
        Name = o.Name, BackgroundColor3 = th.Well, BorderSizePixel = 0, AutoButtonColor = false, text = text,
        Font = Enum.Font.GothamBold, TextSize = 13, TextColor3 = th[ink], LayoutOrder = o.Order or 0,
        AnchorPoint = o.Anchor, Position = o.Position, size = UDim2.fromOffset(o.Width, 30),
        Children = { Corner(Theme1.Radius.Chip) },
    }, Parent)
    RegisterTranslatable(btn, text)
    local ctl = { Armed = false }
    local token, label = 0, text
    local function paint(Duration)
        local t = Window:Theme()
        local fill, color = t.Well, t[ink]
        if ctl.Armed then fill, color = Theme1.mix(t.Bad, Color3.new(0, 0, 0), 0.25), t.Text end
        motor.Tween(btn, { BackgroundColor3 = fill, TextColor3 = color }, Duration, "Quad.Out")
    end
    function ctl.Disarm()
        if not ctl.Armed then return end
        ctl.Armed = false
        token = token + (1)
        if btn.Parent then
            btn.Text = label
            paint(0.18)
        end
    end
    btn.Activated:Connect(function()
        if o.Confirm and not ctl.Armed then
            ctl.Armed, label = true, btn.Text
            token = token + (1)
            local mine = token
            btn.Text = o.Confirm
            paint(0.12)
            task.delay(3, function()
                if ctl.Armed and token == mine then ctl.Disarm() end
            end)
            return
        end
        ctl.Disarm()
        o.OnClick()
    end)
    return btn, ctl
end
function WindowMT:SetupWindowButtons()
    local r = Theme1.Radius
    local Minimized = false
    local MinTween = false
    local UnsubMini
    local function CloseOverlays()
        if self.OpenDropdown then self.OpenDropdown() end
        if self.CloseCredits and self.CreditsOpen and self.CreditsOpen() then self.CloseCredits() end
        if self.CloseSettings and self.SettingsOpen and self.SettingsOpen() then self.CloseSettings() end
        if self.CloseSaveManager and self.SaveManagerOpen and self.SaveManagerOpen() then self.CloseSaveManager() end
        if self.CloseNoticeCenter and self.NoticeCenterOpen and self.NoticeCenterOpen() then self.CloseNoticeCenter() end
        if self.SweepStaleOverlays then self:SweepStaleOverlays() end
    end
    local function FitPills1()
        local Widest = 0
        for _,l in ipairs({ self.FpsLabel, self.PingLabel }) do
            if l then
                local Sample = l == self.PingLabel and "9999 ms" or "999 FPS"
                local textw = math.max(
                    MeasureText(l.Text or "", l.TextSize or 12, l.Font),
                    MeasureText(Sample, l.TextSize or 12, l.Font))
                Widest = math.max(Widest, math.ceil(textw) + 20)
            end
        end
        Widest = math.clamp(Widest, 52, 88)
        for _,c in ipairs(self.StatsPills:GetChildren()) do
            if c:IsA("Frame") and c:GetAttribute("PillFor") then
                c.Size = UDim2.fromOffset(Widest, 24)
            end
        end
        self.StatsPills.Size = UDim2.fromOffset(Widest * 2 + (self.StatsPillsGap or 8), 24)
    end
    self.FitPills = FitPills1
    local function PaintPills(fps, ping)
        local th = self:Theme()
        self.FpsLabel.Text = string.format("%d FPS", math.floor(fps + 0.5))
        self.FpsLabel.TextColor3 = fps >= 50 and th.Good or (fps >= 30 and th.Warn or th.Bad)
        self.PingLabel.Text = string.format("%d ms", math.floor(ping + 0.5))
        self.PingLabel.TextColor3 = ping <= 80 and th.Good or (ping <= 160 and th.Warn or th.Bad)
        if self.Minimized then FitPills1() end
    end
    table.insert(self.ThemeHooks, function()
        if self.Minimized and self.Perf then PaintPills(self.Perf.fps, self.Perf.ping) end
    end)
    local function Finish(state)
        MinTween = false
        self.Minimizing = false
        if state then
            self.MainContainer.Visible = false
            if self.Body then self.Body.Size = UDim2.fromOffset(self.MiniW, self.HeaderH) end
        else
            self.Body.ClipsDescendants = false
        end
    end
    local function SetMinimized(WantMin)
        if WantMin == Minimized or MinTween then return end
        MinTween = true
        self.Minimizing = true
        Minimized = WantMin
        self.Minimized = WantMin
        self.MinimizeIcon.Image = WantMin and kit.Icons.maximize or kit.Icons.minus
        if self.HideSearchPanel then self.HideSearchPanel() end
        if WantMin then
            if self.Intro and self.Intro.Visible then self:StopIntro() end
            CloseOverlays()
            UnsubMini = self:SubscribePerf(PaintPills)
        elseif UnsubMini then
            UnsubMini()
            UnsubMini = nil
        end
        self:RefreshHeader()
        self:SweepStaleOverlays()
        if WantMin and self.LayoutMinBar then self:LayoutMinBar() end
        local scale = math.max(self.UIScale.Scale, 0.01)
        local sign = WantMin and -1 or 1
        local dx = (self.BaseW - self.MiniW) / 2 * scale * sign
        local dy = (self.BaseH - self.HeaderH) / 2 * scale * sign
        local p = self.Body.Position
        self.Body.ClipsDescendants = true
        if not WantMin then self.MainContainer.Visible = true end
        motor.Tween(self.Body, {
            Size = WantMin and UDim2.fromOffset(self.MiniW, self.HeaderH) or UDim2.fromOffset(self.BaseW, self.BaseH),
            Position = UDim2.new(p.X.Scale, p.X.Offset + dx, p.Y.Scale, p.Y.Offset + dy),
        }, WantMin and 0.3 or 0.34, "Quint.Out", function() Finish(WantMin) end)
        task.delay(0.45, function()
            if MinTween then Finish(WantMin) end
        end)
    end
    self.SetMinimized = function(a, b)
        local want = a
        if a == self then want = b end
        if want == nil then want = not Minimized end
        SetMinimized(want == true)
    end
    self.MinimizeButton.Activated:Connect(function()
        SetMinimized(not Minimized)
    end)
    local theme = self:Theme()
    local BlurOverlay = h("Frame", {
        Name = "BlurOverlay", BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.4,
        BorderSizePixel = 0, size = UDim2.new(1, 0, 1, 0), Visible = false, Active = true, ZIndex = 40,
        Children = {
            Corner(r.Window),
            h("TextButton", {
                Name = "ClickBlocker", BackgroundTransparency = 1, BorderSizePixel = 0,
                size = UDim2.new(1, 0, 1, 0), text = "", AutoButtonColor = false, Active = true, ZIndex = 40,
            }),
        },
    }, self.Body)
    local Dialog = h("Frame", {
        Name = "ConfirmDialog", BackgroundColor3 = theme.Body, BorderSizePixel = 0,
        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0),
        size = UDim2.fromOffset(340, 180), Visible = false, Active = true, ZIndex = 41,
        Children = { Corner(r.Window) },
    }, BlurOverlay)
    Tlabel("Are you sure?", {
        Anchor = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 28), size = UDim2.new(1, -48, 0, 22),
        Font = Enum.Font.GothamBold, TextSize = 17, color = theme.Text, Align = Enum.TextXAlignment.Center,
        ZIndex = 42, Parent = Dialog,
    })
    Tlabel("Close and destroy interface?", {
        Anchor = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 58), size = UDim2.new(1, -48, 0, 18),
        Font = Enum.Font.Gotham, TextSize = 13, color = theme.SubText, Align = Enum.TextXAlignment.Center,
        ZIndex = 42, Parent = Dialog,
    })
    local ConfirmBtn = DialogButton(self, Dialog, "Yes", {
        Kind = "danger", name = "ConfirmButton", Anchor = Vector2.new(0, 1), Position = UDim2.new(0, 24, 1, -24),
        size = UDim2.new(0.5, -30, 0, 40),
    })
    local CancelBtn = DialogButton(self, Dialog, "No", {
        Kind = "quiet", name = "CancelButton", Anchor = Vector2.new(1, 1), Position = UDim2.new(1, -24, 1, -24),
        size = UDim2.new(0.5, -30, 0, 40),
    })
    ConfirmBtn.Parent.ZIndex = 42
    CancelBtn.ZIndex = 42
    local function ShowConfirm(on)
        BlurOverlay.Visible = on
        Dialog.Visible = on
        if on then
            motor.CancelAll(Dialog)
            Dialog.Position = UDim2.new(0.5, 0, 0.5, 16)
            motor.Tween(Dialog, { Position = UDim2.new(0.5, 0, 0.5, 0) }, 0.26, "Quint.Out")
        end
    end
    self.CloseButton.Activated:Connect(function()
        if Minimized then SetMinimized(false) end
        CloseOverlays()
        ShowConfirm(true)
    end)
    ConfirmBtn.Activated:Connect(function()
        ShowConfirm(false)
        self:DestroyWithSticker()
    end)
    CancelBtn.Activated:Connect(function() ShowConfirm(false) end)
    self:InitOptions()
    local _, _, _, OpenCredits, CloseCredits, IsCreditsOpen = self:MakeLazyOverlay(
        "Credits", kit.Icons.users, 460, 440, nil, function(Scroll1) self:BuildCredits(Scroll1) end,
        "The people behind this script", { Ripple = true })
    self.OpenCredits, self.CloseCredits, self.CreditsOpen = OpenCredits, CloseCredits, IsCreditsOpen
    local _, _, _, OpenSettings, CloseSettings, IsSettingsOpen = self:MakeLazyOverlay(
        "Settings", kit.Icons.settings, 500, 480, nil, function(Scroll1) self:BuildSettings(Scroll1) end,
        "Interface, themes and performance")
    self.OpenSettings, self.CloseSettings, self.SettingsOpen = OpenSettings, CloseSettings, IsSettingsOpen
    local _, _, _, OpenNoticeCenter, CloseNoticeCenter, IsNoticeCenterOpen = self:MakeLazyOverlay(
        "Notifications", kit.Icons.bell, 520, 500, nil, function(Scroll1) self:BuildNotificationCenter(Scroll1) end,
        "Everything the script has told you")
    self.OpenNoticeCenter, self.CloseNoticeCenter, self.NoticeCenterOpen = OpenNoticeCenter, CloseNoticeCenter, IsNoticeCenterOpen
    local _, _, _, OpenSaveManager, CloseSaveManager, IsSaveManagerOpen = self:MakeLazyOverlay(
        "Save Manager", kit.Icons.save, 540, 500, nil, function(Scroll1) self:BuildSaveManager(Scroll1) end,
        "Keep and restore your configurations")
    self.OpenSaveManager, self.CloseSaveManager, self.SaveManagerOpen = OpenSaveManager, CloseSaveManager, IsSaveManagerOpen
    local function AfterExpand(fn)
        if Minimized then
            SetMinimized(false)
            task.delay(0.4, fn)
        else
            fn()
        end
    end
    local Panels = {
        Credits = { OpenCredits, CloseCredits, IsCreditsOpen },
        Settings = { OpenSettings, CloseSettings, IsSettingsOpen },
        saves = { OpenSaveManager, CloseSaveManager, IsSaveManagerOpen },
        Notices = { OpenNoticeCenter, CloseNoticeCenter, IsNoticeCenterOpen },
    }
    local function OpenPanel(key)
        if self.OpenDropdown then self.OpenDropdown() end
        for n,p in pairs(Panels) do
            if n ~= key and p[3]() then p[2]() end
        end
        Panels[key][1]()
        if key == "Notices" then
            task.delay(0.5, function()
                self.Library.Notifications:MarkAllRead()
            end)
        end
    end
    self.CreditsBtn.Activated:Connect(function()
        AfterExpand(function() OpenPanel("Credits") end)
    end)
    self.SettingsBtn.Activated:Connect(function()
        AfterExpand(function() OpenPanel("Settings") end)
    end)
    if self.NoticeBtn then
        self.NoticeBtn.Activated:Connect(function()
            AfterExpand(function() OpenPanel("Notices") end)
        end)
    end
    self.SaveManagerBtn.Activated:Connect(function()
        AfterExpand(function()
            OpenPanel("Saves")
            if self.RefreshSaveManager then self:RefreshSaveManager() end
        end)
    end)
end
function WindowMT:BuildNotificationCenter(Scroll1)
    local Window1 = self
    local theme = self:Theme()
    local r = Theme1.Radius
    local TextService = game:GetService("TextService")
    local order = 0
    local function NextOrder()
        order = order + 1
        return order
    end
    local Filter = "all"

    local ListOn = Window1.Save:Get("_opt_NoticeList", false) == true
    local paint
    local PaintChips

    local bar = kit.card(self, Scroll1, { Name = "NoticeBar", Height = 44, order = NextOrder() })
    local function BarButton(name, text, x, w, role, fn, FromRight)
        local btn = h("TextButton", {
            Name = name, BackgroundColor3 = role and theme.Accent or theme.Tile, BorderSizePixel = 0,
            AutoButtonColor = false, text = "",
            AnchorPoint = FromRight and Vector2.new(1, 0.5) or Vector2.new(0, 0.5),
            Position = FromRight and UDim2.new(1, -x, 0.5, 0) or UDim2.new(0, x, 0.5, 0),
            size = UDim2.fromOffset(w, 30), ZIndex = 4,
            Children = { Corner(r.Chip) },
        }, bar)
        Helpers.label(text, {
            Size = UDim2.fromScale(1, 1), Font = Enum.Font.GothamBold, TextSize = 12,
            color = role and theme.OnAccent or theme.SubText, Align = Enum.TextXAlignment.Center,
            Truncate = true, ZIndex = 5, Parent = btn,
        })
        kit.ripple(btn)
        btn.Activated:Connect(fn)
        return btn
    end
    local CountLabel = Helpers.label("", {
        Name = "NoticeCount", Position = UDim2.new(0, 14, 0, 0), size = UDim2.fromOffset(220, 44),
        Font = Enum.Font.GothamMedium, TextSize = 12, color = theme.Mute, Align = Enum.TextXAlignment.Left,
        Truncate = true, ZIndex = 4, Parent = bar,
    })
    BarButton("ClearAll", "CLEAR ALL", 14, 96, false, function()
        Window1.Library.Notifications:ClearLog()
    end, true)

    local EnableGroup = h("TextButton", {
        Name = "EnableList", BackgroundTransparency = 1, text = "", AutoButtonColor = false,
        AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -122, 0.5, 0),
        size = UDim2.fromOffset(84, 30), ZIndex = 5,
    }, bar)
    local ToggleLabel, box, edge, check
    local function PaintToggle(on, Animate1)
        local th = Window1:Theme()
        local goal = { TextColor3 = on and th.Text or th.SubText }
        if Animate1 == false then motor.Set(ToggleLabel, goal) else motor.Tween(ToggleLabel, goal, 0.16, "Quad.Out") end
        box.BackgroundColor3 = on and th.Accent or th.Track
        check.Visible = on
        edge.Color = on and th.Accent or th.Line
        edge.Transparency = on and 0 or 0.45
    end
    box = h("Frame", {
        Name = "Box", BackgroundColor3 = ListOn and theme.Accent or theme.Track, BorderSizePixel = 0,
        AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 2, 0.5, 0), size = UDim2.fromOffset(18, 18),
        ZIndex = 5, Children = { Corner(r.Small) },
    }, EnableGroup)
    edge = Stroke(ListOn and theme.Accent or theme.Line, ListOn and 0 or 0.45, 1)
    edge.Parent = box
    check = kit.icon(box, kit.Icons.check, 14, theme.OnAccent, {
        Name = "Check", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
        Visible = ListOn, ZIndex = 6,
    })
    ToggleLabel = Helpers.label("Enable", {
        Name = "Label", Position = UDim2.fromOffset(26, 0), size = UDim2.new(1, -26, 1, 0),
        Font = Enum.Font.GothamBold, TextSize = 12, color = theme.Text,
        Align = Enum.TextXAlignment.Left, Truncate = true, ZIndex = 5, Parent = EnableGroup,
    })
    PaintToggle(ListOn, false)
    EnableGroup.Activated:Connect(function()
        ListOn = not ListOn
        Window1.Save:ElementSave("_opt_NoticeList", ListOn)

        Window1.Library.Notifications:SetEnabled(ListOn)
        PaintToggle(ListOn)
        paint()
    end)
    Window1.Library.Notifications.Enabled = ListOn

    local Filters = { { "all", "All" }, { "success", "Success" }, { "warning", "Warning" }, { "error", "Error" }, { "info", "Info" } }
    local FilterBar = kit.card(self, Scroll1, { Name = "NoticeFilters", Height = 46, order = NextOrder() })
    local chips = {}
    local gap, chiph = 6, 28
    local Cursor = 12
    PaintChips = function()
        for k,c in pairs(chips) do
            local on = k == Filter
            motor.Tween(c.Frame, {
                BackgroundColor3 = on and theme.Accent or theme.Track,
            }, 0.18, "Quad.Out")
            motor.Tween(c.Label, {
                TextColor3 = on and theme.OnAccent or theme.SubText,
            }, 0.18, "Quad.Out")
        end
    end
    for _,e in ipairs(Filters) do
        local key, text = e[1], e[2]
        local w = math.max(52, math.floor(TextService:GetTextSize(text, 12, Enum.Font.GothamBold, Vector2.new(400, 40)).X) + 22)
        local chip = h("TextButton", {
            Name = "Chip_" .. key, BackgroundColor3 = theme.Track, BorderSizePixel = 0, AutoButtonColor = false,
            text = "", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, Cursor, 0.5, 0),
            size = UDim2.fromOffset(w, chiph), ZIndex = 4, Children = { Corner(r.Small) },
        }, FilterBar)
        local label = Helpers.label(text, {
            Size = UDim2.fromScale(1, 1), Font = Enum.Font.GothamBold, TextSize = 12, color = theme.SubText,
            Align = Enum.TextXAlignment.Center, Truncate = true, ZIndex = 5, Parent = chip,
        })
        kit.ripple(chip)
        chip.Activated:Connect(function()
            Filter = key
            PaintChips()
            paint()
        end)
        chips[key] = { Frame = chip, label = label }
        Cursor = Cursor + w + gap
    end
    PaintChips()

    local list = h("Frame", {
        Name = "NoticeList", BackgroundTransparency = 1, size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = NextOrder(),
        Children = { h("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }) },
    }, Scroll1)

    local EmptyLabel = Helpers.label("", {
        Name = "Empty", size = UDim2.new(1, 0, 0, 120), Font = Enum.Font.GothamMedium, TextSize = 13,
        color = theme.Mute, Align = Enum.TextXAlignment.Center, TextWrapped = true, ZIndex = 3,
        LayoutOrder = 1, Parent = list,
    })
    EmptyLabel.Visible = false

    local function TimeAgo(at)
        local delta = os.time() - (tonumber(at) or os.time())
        if delta < 5 then return "just now" end
        if delta < 60 then return delta .. "s ago" end
        if delta < 3600 then return math.floor(delta / 60) .. "m ago" end
        if delta < 86400 then return math.floor(delta / 3600) .. "h ago" end
        return math.floor(delta / 86400) .. "d ago"
    end

    local KIND_COLOR = { success = "Good", warning = "Warn", error = "Bad", info = "Accent" }
    local KIND_TEXT = { success = "Success", warning = "Warning", error = "Error", info = "Info" }

    paint = function()
        local log = Window1.Library.Notifications.Log or {}
        list.Visible = ListOn
        EmptyLabel.Visible = false
        if not ListOn then

            CountLabel.Text = #log == 1 and "1 notification" or (#log .. " notifications")
            EmptyLabel.Text = "The list is switched off. Tick \"Enable\" in the bar above to see your history."
            EmptyLabel.Position = UDim2.new(0, 0, 0, 46)
            EmptyLabel.Visible = true
            if Window1.NoticeBadgePaint then pcall(Window1.NoticeBadgePaint) end
            return
        end
        EmptyLabel.Position = UDim2.new(0, 0, 0, 0)
        EmptyLabel.Visible = false
        for _,c in ipairs(list:GetChildren()) do
            if c:IsA("GuiObject") and c ~= EmptyLabel then c:Destroy() end
        end
        local shown = 0
        for _,e in ipairs(log) do
            local kind = string.lower(tostring(e.Type or "info"))
            local pass = Filter == "all" or Filter == kind
            if pass then
                shown = shown + 1
                local row = kit.card(Window1, list, { Name = "NoticeRow", Height = 62, order = shown })
                        row.MouseEnter:Connect(function()
                    motor.Tween(row, { BackgroundColor3 = theme.Tile }, 0.14, "Quad.Out")
                end)
                row.MouseLeave:Connect(function()
                    motor.Tween(row, { BackgroundColor3 = theme.Card }, 0.18, "Quad.Out")
                end)
                local Accent1 = theme[KIND_COLOR[kind] or "Accent"]
                h("Frame", {
                    Name = "Edge", BackgroundColor3 = Accent1, BorderSizePixel = 0,
                    Position = UDim2.fromOffset(0, 10), size = UDim2.fromOffset(3, 42),
                    ZIndex = 3, Children = { Corner(0, 1) },
                }, row)
                kit.iconTile(Window1, row, e.Icon or kit.Icons.bell, 30, {
                    Position = UDim2.fromOffset(14, 16), fill = theme.Track, color = Accent1,
                })
                Helpers.label(e.Title or "", {
                    Name = "Title", Position = UDim2.fromOffset(56, 12), size = UDim2.new(1, -140, 0, 18),
                    Font = Enum.Font.GothamBold, TextSize = 13, color = theme.Text,
                    Align = Enum.TextXAlignment.Left, Truncate = true, ZIndex = 3, Parent = row,
                })
                Helpers.label(e.Description or "", {
                    Name = "Desc", Position = UDim2.fromOffset(56, 30), size = UDim2.new(1, -140, 0, 16),
                    Font = Enum.Font.Gotham, TextSize = 12, color = theme.Mute,
                    Align = Enum.TextXAlignment.Left, Truncate = true, ZIndex = 3, Parent = row,
                })
                Helpers.label(TimeAgo(e.At), {
                    Name = "Stamp", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, 12),
                    size = UDim2.fromOffset(70, 16), Font = Enum.Font.GothamMedium, TextSize = 11,
                    color = theme.Mute, Align = Enum.TextXAlignment.Right, Truncate = true, ZIndex = 3, Parent = row,
                })
                Helpers.label(KIND_TEXT[kind] or "Info", {
                    Name = "KindTag", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, 30),
                    size = UDim2.fromOffset(70, 16), Font = Enum.Font.GothamBold, TextSize = 11,
                    color = Accent1, Align = Enum.TextXAlignment.Right, Truncate = true, ZIndex = 3, Parent = row,
                })
            end
        end
        CountLabel.Text = #log == 1 and "1 notification" or (#log .. " notifications")
        EmptyLabel.Visible = shown == 0
        EmptyLabel.Text = #log == 0 and "Nothing here yet. Toasts you receive will stack up in this list." or "No notifications match this filter."
        if Window1.NoticeBadgePaint then pcall(Window1.NoticeBadgePaint) end
    end
    paint()

    if self.UnsubNoticeLog then self.UnsubNoticeLog() end
    self.UnsubNoticeLog = self.Library.Notifications:SubscribeLog(function()
        if not ListOn then

            local log = Window1.Library.Notifications.Log or {}
            CountLabel.Text = #log == 1 and "1 notification" or (#log .. " notifications")
            return
        end
        if self.NoticeCenterOpen and self.NoticeCenterOpen() then paint() end
    end)
end
function WindowMT:PanelOpen()
    if self.ActivePanel and self.ActivePanel.IsOpen and self.ActivePanel.IsOpen() then return true end
    for _,p in ipairs({ self.CreditsOpen, self.SettingsOpen, self.SaveManagerOpen, self.NoticeCenterOpen }) do
        if type(p) == "function" then
            local NoException, open = pcall(p)
            if NoException and open then return true end
        end
    end
    return false
end
function WindowMT:RefreshHeader()
    local mini, Searching = self.Minimized == true, self.SearchOpen == true
    local tabs, field = self.TabContainer, self.SearchField
    self.SearchBarFrame.Visible = not mini
    self.SettingsBtn.Visible = not mini
    if self.NoticeBtn then self.NoticeBtn.Visible = not mini end
    if not mini then
        if self.PendingHeaderReflow then
            self.PendingHeaderReflow = false
            task.defer(function() if self.LayoutHeader then self:LayoutHeader() end end)
        else
            self.CreditsBtn.Visible = true
            self.SaveManagerBtn.Visible = true
        end
    else
        self.SaveManagerBtn.Visible = false
        self.CreditsBtn.Visible = false
        if self.NoticeBtn then self.NoticeBtn.Visible = false end
        self.SettingsBtn.Visible = false
    end
    self.StatsPills.Visible = mini
    local function ShowTabs(on)
        if tabs.Visible == on then return end
        tabs.Visible = on
        if on then
            task.delay(0.05, function()
                local owner = self.SearchActiveFrame and self.PageOwner[self.SearchActiveFrame]
                if owner and tabs.Visible then self:RevealTab(owner.Button) end
            end)
        end
    end
    if not field then
        ShowTabs(not mini and not Searching)
        return
    end
    local show = Searching and not mini
    local x, w = self.SearchX or 252, self.SearchW or 380
    local rest, full = UDim2.new(0, x, 0.5, 0), UDim2.fromOffset(w, 40)
    motor.CancelAll(field)
    local icon, box = self.SearchFieldIcon, self.SearchBox
    if icon then motor.CancelAll(icon) end
    if mini or show == field.Visible then
        field.Visible = show
        field.Position, field.Size = rest, full
        ShowTabs(not mini and not show)
        if icon then icon.ImageTransparency = 0 end
        return
    end
    local lite = motor.Lite == true
    local Narrow = math.min(44, w)
    local Tucked, Pinched = UDim2.new(0, x + w - Narrow, 0.5, 0), UDim2.fromOffset(Narrow, 40)
    ShowTabs(true)
    if show then
        field.Position, field.Size, field.Visible = Tucked, Pinched, true
        if icon and not lite then
            icon.ImageTransparency = 1
            motor.Tween(icon, { ImageTransparency = 0 }, 0.18, "Sine.Out")
        end
        if box and not lite then
            local th = self:Theme()
            box.PlaceholderColor3 = th.Card
            motor.Tween(box, { PlaceholderColor3 = th.Mute }, 0.22, "Sine.Out")
        end
        motor.Tween(field, { Position = rest, size = full }, lite and 0.16 or 0.26, lite and "Quint.Out" or "Cubic.Out", function()
            if self.SearchOpen and not self.Minimized then ShowTabs(false) end
        end)
    else
        field.Position, field.Size = rest, full
        motor.Tween(field, { Position = Tucked, size = Pinched }, lite and 0.14 or 0.2, "Cubic.InOut", function()
            if not self.SearchOpen then
                field.Visible = false
                field.Position, field.Size = rest, full
            end
        end)
    end
end
local function ReadPing()
    local NoException, value = pcall(function()
        local item = game:GetService("Stats").Network.ServerStatsItem
        local ping = item and item:FindFirstChild("Data Ping")
        return ping and ping:GetValue()
    end)
    return NoException and tonumber(value) or nil
end
function WindowMT:SamplePerf()
    local perf = self.Perf
    local now = os.clock()
    local dt = now - perf.last
    if dt > 0.2 and perf.frames > 0 then perf.fps = math.clamp(perf.frames / dt, 1, 999) end
    perf.frames, perf.last = 0, now
    perf.ping = ReadPing() or perf.ping
    for s in pairs(perf.subs) do pcall(s.fn, perf.fps, perf.ping) end
end
function WindowMT:StopPerf()
    local perf = self.Perf
    if not perf then return end
    perf.token = perf.token + (1)
    if perf.beat then
        perf.beat:Disconnect()
        perf.beat = nil
    end
end
function WindowMT:SubscribePerf(fn)
    local perf = self.Perf
    local sub = { fn = fn }
    perf.subs[sub] = true
    perf.count = perf.count + (1)
    if perf.count == 1 and not self.Cleaned then
        perf.frames, perf.last = 0, os.clock()
        local function StartBeat()
            if not perf.beat and self.UIVisible then
                perf.frames, perf.last = 0, os.clock()
                perf.beat = RunService.Heartbeat:Connect(function()
                    perf.frames = perf.frames + 1
                end)
            end
        end
        StartBeat()
        perf.token = perf.token + (1)
        local token = perf.token
        task.spawn(function()
            while perf.token == token do
                task.wait(1)
                if perf.token ~= token then return end
                if self.UIVisible then

                    StartBeat()
                    self:SamplePerf()
                else

                    if perf.beat then
                        perf.beat:Disconnect()
                        perf.beat = nil
                    end
                    perf.frames, perf.last = 0, os.clock()
                end
            end
        end)
    end
    pcall(fn, perf.fps, perf.ping)
    return function()
        if not perf.subs[sub] then return end
        perf.subs[sub] = nil
        perf.count = perf.count - (1)
        if perf.count == 0 then self:StopPerf() end
    end
end
local RoleKey = { ServerOwner = "Warn", MainDeveloper = "AccentLight", Tester = "Good" }
local function RoleColor(th, role)
    local key = RoleKey[role]
    if key then return th[key] end
    if role == "WebDesigner" then return c1(100, 200, 255) end
    return th.AccentLight
end
function WindowMT:BuildCredits(Scroll1)
    local Credits = self.Config.Credits or {}
    local theme = self:Theme()
    if #Credits == 0 then
        Tlabel("No credits were provided.", {
            Size = UDim2.new(1, 0, 0, 40), Font = Enum.Font.GothamMedium, TextSize = 13, color = theme.Mute,
            Align = Enum.TextXAlignment.Center, Parent = Scroll1,
        })
        return
    end
    kit.sectionTitle(self, Scroll1, "Contributors", 0)
    for i,v in ipairs(Credits) do
        local role = v.Role or "Developer"
        local name = v.Name or "Unknown"
        local SocialUrl = v.Url or ""
        local right = SocialUrl ~= "" and 124 or 20
        local card1 = kit.card(self, Scroll1, { Name = "CreditCard", Height = 68, order = i })
        local Avatar = h("Frame", {
            Name = "Avatar", BackgroundColor3 = theme.Well, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 0.5),
            Position = UDim2.new(0, 16, 0.5, 0), size = UDim2.fromOffset(40, 40), Children = { Corner(0, 1) },
        }, card1)
        Helpers.label(string.upper(string.sub(tostring(name), 1, 1)), {
            Size = UDim2.new(1, 0, 1, 0), Font = Enum.Font.GothamBlack, TextSize = 17, color = RoleColor(theme, role),
            Align = Enum.TextXAlignment.Center, Parent = Avatar,
        })
        Helpers.label(name, {
            Position = UDim2.fromOffset(68, 14), size = UDim2.new(1, -(68 + right), 0, 20),
            Font = Enum.Font.GothamBold, TextSize = 15, color = theme.Text, Truncate = true, Parent = card1,
        })
        Helpers.label(role, {
            Position = UDim2.fromOffset(68, 36), size = UDim2.new(1, -(68 + right), 0, 16),
            Font = Enum.Font.GothamMedium, TextSize = 13, color = RoleColor(theme, role), Truncate = true, Parent = card1,
        })
        if SocialUrl ~= "" then
            local CapturedUrl = SocialUrl
            local SocialBtn = h("TextButton", {
                Name = "CopyLink", AnchorPoint = Vector2.new(1, 0.5), BackgroundColor3 = theme.Well, BorderSizePixel = 0,
                Position = UDim2.new(1, -16, 0.5, 0), size = UDim2.fromOffset(96, 32), AutoButtonColor = false, text = "",
                Children = { Corner(Theme1.Radius.Chip) },
            }, card1)
            local SocialBtnLabel = Helpers.label("COPY LINK", {
                Size = UDim2.new(1, 0, 1, 0), Font = Enum.Font.GothamBold, TextSize = 12, color = RoleColor(theme, role),
                Align = Enum.TextXAlignment.Center, Parent = SocialBtn,
            })
            kit.ripple(SocialBtn)
            SocialBtn.Activated:Connect(function()
                pcall(function() (setclipboard or toclipboard)(CapturedUrl) end)
                SocialBtnLabel.Text = "COPIED"
                SocialBtnLabel.TextColor3 = self:Theme().Good
                task.delay(1.4, function()
                    SocialBtnLabel.Text = "COPY LINK"
                    SocialBtnLabel.TextColor3 = RoleColor(self:Theme(), role)
                end)
                self.Library:Notify({ Title = name, Description = "Profile link copied to clipboard!" }, { Time = 2 })
            end)
        end
    end
end
local FontPresets = {
    { Name = "Default" },
    { Name = "Gotham", Regular = "Gotham", Bold = "GothamBold" },
    { Name = "Source Sans", Regular = "SourceSans", Bold = "SourceSansBold" },
    { Name = "Arial", Regular = "Arial", Bold = "ArialBold" },
    { Name = "Roboto", Regular = "Roboto", Bold = "Roboto" },
    { Name = "Ubuntu", Regular = "Ubuntu", Bold = "Ubuntu" },
    { Name = "Nunito", Regular = "Nunito", Bold = "Nunito" },
    { Name = "Titillium", Regular = "TitilliumWeb", Bold = "TitilliumWeb" },
    { Name = "Oswald", Regular = "Oswald", Bold = "Oswald" },
    { Name = "Jura", Regular = "Jura", Bold = "Jura" },
    { Name = "Merriweather", Regular = "Merriweather", Bold = "Merriweather" },
    { Name = "Code", Regular = "Code", Bold = "Code" },
    { Name = "Roboto Mono", Regular = "RobotoMono", Bold = "RobotoMono" },
}
local FontWeight = {
    Gotham = "Regular", GothamMedium = "Regular", SourceSans = "Regular", SourceSansLight = "Regular",
    Arial = "Regular", GothamBold = "Bold", GothamBlack = "Bold", SourceSansBold = "Bold",
    SourceSansSemibold = "Bold", ArialBold = "Bold",
}
local FontOriginal = setmetatable({}, { __mode = "k" })
local FontHooked = setmetatable({}, { __mode = "k" })
local FontByName = {}
for _,p in ipairs(FontPresets) do FontByName[p.Name] = p end
local function LookupFont(name)
    return LookupEnum(Enum.Font, name)
end
local function IsTextObject(inst)
    return inst:IsA("TextLabel") or inst:IsA("TextButton") or inst:IsA("TextBox")
end
local function StyleFont(inst, Preset)
    if not IsTextObject(inst) or Helpers.KeepFont[inst] then return end
    local Original = FontOriginal[inst]
    if not Original then
        Original = inst.Font
        FontOriginal[inst] = Original
    end
    local Target1 = Original
    local Weight = FontWeight[Original.Name]
    if Preset and Preset.Regular and Weight then
        Target1 = LookupFont(Weight == "Bold" and Preset.Bold or Preset.Regular) or Original
    end
    if inst.Font ~= Target1 then inst.Font = Target1 end
end
local function HookFonts(root, GetPreset)
    if not root or FontHooked[root] then return end
    FontHooked[root] = true
    root.DescendantAdded:Connect(function(inst)
        local Preset = GetPreset()
        if not (Preset and Preset.Regular) or not IsTextObject(inst) then return end
        task.defer(function()
            if inst.Parent then StyleFont(inst, GetPreset()) end
        end)
    end)
end
local function MiniSlider(Window, Parent, LabelText, minv, maxv, step, value, fmt, OnChange, order)
    local ui
    local function show(v)
        ui.Show((v - minv) / (maxv - minv), false)
        ui.SetValueText(fmt(v), true)
    end
    ui = kit.slider(Window, Parent, {
        Name = "MiniSlider", title = LabelText, text = fmt(value), order = order, Editable = false,
        ratio = (value - minv) / (maxv - minv),
        OnInput = function(ratio, final)
            local v = math.floor((minv + (maxv - minv) * ratio) / step + 0.5) * step
            v = math.floor(math.clamp(v, minv, maxv) * 1000 + 0.5) / 1000
            show(v)
            OnChange(v, final)
        end,
    })
    return { Frame = ui.Frame, Set = show }
end
function WindowMT:MakePicker(Scroll1, TitleText, GetOptions, GetCurrent, OnPick, MaxHeight, order)
    MaxHeight = MaxHeight or 180
    local theme = self:Theme()
    local wrap = h("Frame", {
        Name = "Picker", BackgroundTransparency = 1, size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
        LayoutOrder = order or 0, Children = { Helpers.listLayout(6) },
    }, Scroll1)
    local head = kit.card(self, wrap, { Button = true, name = "PickerHead", Height = 52, order = 1 })
    Tlabel(TitleText, {
        Position = UDim2.fromOffset(16, 0), size = UDim2.new(0.42, 0, 1, 0), Font = Enum.Font.GothamBold,
        TextSize = 14, color = theme.Text, Truncate = true, Parent = head,
    })
    local ValueLabel = Helpers.label("", {
        Anchor = Vector2.new(1, 0.5), Position = UDim2.new(1, -44, 0.5, 0), size = UDim2.new(0.58, -56, 0, 18),
        Font = Enum.Font.GothamBold, TextSize = 13, color = theme.AccentLight,
        Align = Enum.TextXAlignment.Right, Truncate = true, Parent = head,
    })
    local arrow = kit.icon(head, kit.Icons.right, 16, theme.SubText, {
        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -24, 0.5, 0),
    })
    local list = h("ScrollingFrame", {
        Name = "Options", BackgroundColor3 = theme.Card, BorderSizePixel = 0,
        size = UDim2.new(1, 0, 0, 0), CanvasSize = UDim2.new(), ScrollBarThickness = 3,
        ScrollBarImageColor3 = theme.Line, AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollingDirection = Enum.ScrollingDirection.Y, Visible = false, LayoutOrder = 2,
        Children = { Corner(Theme1.Radius.Card), Helpers.padding(8, 8, 8, 8), Helpers.listLayout(4) },
    }, wrap)
    local IsOpen1 = false
    local Picker = { Frame = wrap }
    local function SetOpen(state)
        IsOpen1 = state
        list.Visible = state
        motor.Tween(arrow, { Rotation = state and 90 or 0 }, 0.2, "Quint.Out")
    end
    function Picker.Refresh()
        local Options1 = GetOptions()
        local Current1, Fallback = GetCurrent()
        local th = self:Theme()
        local shown, Translate2 = Fallback or "-", false
        for _,c in ipairs(list:GetChildren()) do
            if c:IsA("TextButton") then c:Destroy() end
        end
        for i,o in ipairs(Options1) do
            local Active1 = o.Value == Current1
            if Active1 then shown, Translate2 = o.Label, o.Translate == true end
            if IsOpen1 then
                local row = h("TextButton", {
                    BackgroundColor3 = Active1 and th.Accent or th.Tile, BackgroundTransparency = Active1 and 0.78 or 1,
                    BorderSizePixel = 0, size = UDim2.new(1, 0, 0, 34), text = o.Label,
                    Font = Active1 and Enum.Font.GothamBold or Enum.Font.GothamMedium, TextSize = 13,
                    TextXAlignment = Enum.TextXAlignment.Left, AutoButtonColor = false,
                    TextColor3 = Active1 and th.AccentLight or th.SubText, LayoutOrder = i,
                    Children = { Corner(Theme1.Radius.Chip), Helpers.padding(0, 0, 0, 14) },
                }, list)
                if o.Translate then RegisterTranslatable(row, o.Label) end
                row.Activated:Connect(function()
                    SetOpen(false)
                    OnPick(o.Value, o.Label)
                    Picker.Refresh()
                end)
            end
        end
        list.Size = UDim2.new(1, 0, 0, IsOpen1 and math.min(MaxHeight, #Options1 * 38 + 16) or 0)
        if Translate1 then
            TranslatedText(ValueLabel, shown)
        else
            RegisterTranslatable(ValueLabel, nil)
            ValueLabel.Text = shown
        end
    end
    function Picker.Close() SetOpen(false) end
    head.Activated:Connect(function()
        SetOpen(not IsOpen1)
        Picker.Refresh()
    end)
    Picker.Refresh()
    return Picker
end
function WindowMT:InitOptions()
    local AutoSaveState = self.Save:Get("_opt_AutoSave", true)
    self.Save.IsAutoSave = function() return AutoSaveState end
    self.GetAutoSave = function() return AutoSaveState end
    self.SetAutoSave = function(v)
        AutoSaveState = v == true
        self.Save:Save("_opt_AutoSave", AutoSaveState)
        if self.AutoSaveSwitch then self.AutoSaveSwitch.Set(AutoSaveState) end
    end
    self:SetBackgroundOpacity(self.Save:Get("_opt_BackgroundOpacity", self.DefaultBackgroundOpacity or 0.5), true)
    self:SetBackground(self.Save:Get("_opt_Background", self.DefaultBackground or ""), true)
    self:SetFontPreset(self.Save:Get("_opt_Font", self.DefaultFont or "Default"), true)
    local lang = self.Save:Get("_opt_Language", self.DefaultLanguage or "en")
    if lang ~= "en" then self:SetLanguage(lang, true) end
    self:SetLite(self.Save:Get("_opt_Lite", false), true)
end
function WindowMT:BuildSettings(Scroll1)
    local n = 0
    local function NextOrder()
        n = n + (1)
        return n
    end
    local function SwitchRow(title, desc, GetState, SetState)
        local Toggle = kit.toggleRow(self, Scroll1, {
            Name = "MiniToggle", Title = title, Description = desc, State = GetState(), Order = NextOrder(), Height = 60,
        })
        Toggle.Frame.Activated:Connect(function()
            local state = not GetState()
            SetState(state)
            Toggle.Switch.Set(state)
        end)
        return Toggle.Frame, Toggle.Switch
    end
    kit.sectionTitle(self, Scroll1, "General", NextOrder())
    local _, AutoSaveSwitch = SwitchRow("Auto Save changes", "Store your settings as you change them",
        function() return self.GetAutoSave() end,
        function(v) self.SetAutoSave(v) end)
    self.AutoSaveSwitch = AutoSaveSwitch1
    local _, LiteSwitch = SwitchRow("Performance mode", "Fewer effects and faster animations",
        function() return self.Lite == true end,
        function(v) self:SetLite(v) end)
    self.LiteSwitch = LiteSwitch1
    local kbrow = kit.card(self, Scroll1, { Button = true, name = "UIKeybind", Height = 60, order = NextOrder() })
    kit.cardText(self, kbrow, "UI Keybind", "Press a key to show or hide the window", { Right = 136 })
    local KbChip = kit.chipBox(self, kbrow, {
        Anchor = Vector2.new(1, 0.5), Position = UDim2.new(1, -16, 0.5, 0), size = UDim2.fromOffset(108, 30),
    })
    self.KeybindValueLabel = Helpers.label(self.UIKeybindCode.Name, {
        Size = UDim2.new(1, -12, 1, 0), Position = UDim2.fromOffset(6, 0), Font = Enum.Font.GothamBold, TextSize = 13,
        color = self:Theme().AccentLight, Align = Enum.TextXAlignment.Center, Truncate = true, ZIndex = 4, Parent = KbChip,
    })
    kbrow.Activated:Connect(function()
        self.UIKeybindListening = true
        self.KeybindValueLabel.Text = "..."
    end)
    local ScaleSlider
    self.ScaleSliderSet = function(v) if ScaleSlider then ScaleSlider.Set(v) end end
    ScaleSlider = MiniSlider(self, Scroll1, "UI Scale", self.UIScaleMin, self.UIScaleMax, 0.05,
        math.clamp(tonumber(self.Save:Get("_opt_UIScale", self.UIScaleDefault)) or self.UIScaleDefault, self.UIScaleMin, self.UIScaleMax),
        function(v) return math.floor(v * 100 + 0.5) .. "%" end,
        function(v, final)
            if final then
                self.CommitScaleJob = nil
                self.PendingScale = nil
                self:ApplyUIScale(v)
                if self.ScaleSliderSet then self.ScaleSliderSet(v) end
            else
                self.PreferredScale = v
                self.DesignScale = v
                self:SetUIScalePreview(v)
                self:CommitUIScaleSoon(v)
                if self.ScaleSliderSet then self.ScaleSliderSet(v) end
            end
        end, NextOrder())
    do
        local Applied = Helpers.label("", {
            Name = "ScaleApplied", size = UDim2.new(1, -32, 0, 18), Position = UDim2.fromOffset(16, 0),
            Font = Enum.Font.GothamMedium, TextSize = 12, color = self:Theme().SubText, Truncate = true,
            LayoutOrder = NextOrder(), ZIndex = 3,
        }, Scroll1)
        self.ScaleAppliedLabel = Applied
        local function PaintScaleApplied1()
            local want = self.DesignScale or self.UIScaleDefault
            local got = self.CurrentEffectiveScale or want
            local Stored = tonumber(self.Save:Get("_opt_UIScale", nil))
            if Stored and math.abs(Stored - got) > 0.005 then
                Applied.Text = string.format("Saved %d%% - this screen renders %d%%", math.floor(Stored * 100 + 0.5), math.floor(got * 100 + 0.5))
                Applied.TextColor3 = self:Theme().AccentLight
            elseif Stored then
                Applied.Text = string.format("Saved and rendered at %d%%", math.floor(got * 100 + 0.5))
                Applied.TextColor3 = self:Theme().SubText
            else
                Applied.Text = string.format("Rendering at %d%% (not saved yet)", math.floor(got * 100 + 0.5))
                Applied.TextColor3 = self:Theme().SubText
            end
        end
        PaintScaleApplied1()
        table.insert(self.ResizeHooks, PaintScaleApplied1)
        self.PaintScaleApplied = PaintScaleApplied1
        self.GetScaleReadout = function() return PaintScaleApplied1 end
    end
    kit.sectionTitle(self, Scroll1, "Theme Manager", NextOrder(), 8)
    local ThemeCards = {}
    local function PaintThemeCards()
        local th = self:Theme()
        for n,e in pairs(ThemeCards) do
            for _,s in ipairs(e.Swatches) do s.frame.BackgroundColor3 = s.color end
            local Active1 = self.ThemeName == n
            e.parts.Role = Active1 and "Tile" or "Card"
            e.card.BackgroundColor3 = th[e.parts.Role]
            e.name.TextColor3 = Active1 and th.AccentLight or th.Text
            e.Active.Visible = Active1
            e.apply.Visible = not Active1
        end
    end
    for _,t in ipairs({ "Default Quantum", "Purple", "Crimson", "Ocean", "Emerald", "Sunset", "Christmas" }) do
        local tdata = self.Library.Themes[t]
        local card, parts = kit.card(self, Scroll1, { Button = true, name = "ThemeCard", Height = 54, order = NextOrder() })
        local Swatches = {}
        for i,c in ipairs(tdata.PreviewColors) do
            Swatches[i] = {
                color = c,
                frame = h("Frame", {
                    BackgroundColor3 = c, BorderSizePixel = 0, Position = UDim2.new(0, 16 + (i - 1) * 15, 0.5, -10),
                    size = UDim2.fromOffset(20, 20), ZIndex = i, Children = { Corner(0, 1) },
                }, card),
            }
        end
        local NameLabel = Tlabel(tdata.DisplayName, {
            Position = UDim2.fromOffset(90, 0), size = UDim2.new(1, -180, 1, 0), Font = Enum.Font.GothamBold,
            TextSize = 14, color = self:Theme().Text, Parent = card,
        })
        local MarkOpts = {
            Anchor = Vector2.new(1, 0.5), Position = UDim2.new(1, -16, 0.5, 0), size = UDim2.fromOffset(72, 20),
            Font = Enum.Font.GothamBold, TextSize = 13, Align = Enum.TextXAlignment.Right, Parent = card,
        }
        MarkOpts.Color = self:Theme().AccentLight
        local ActiveMark = Tlabel("Active", MarkOpts)
        MarkOpts = {
            Anchor = Vector2.new(1, 0.5), Position = UDim2.new(1, -16, 0.5, 0), size = UDim2.fromOffset(72, 20),
            Font = Enum.Font.GothamBold, TextSize = 13, Align = Enum.TextXAlignment.Right, Parent = card,
            color = self:Theme().Mute,
        }
        local ApplyMark = Tlabel("Apply", MarkOpts)
        ThemeCards[t] = { card = card, parts = parts, name = NameLabel, Active = ActiveMark, apply = ApplyMark, Swatches = Swatches }
        card.Activated:Connect(function()
            if self.ThemeName == t then return end
            self:ApplyTheme(t)
            self.Library:Notify({ Title = "Theme Manager", Description = t .. " theme applied." }, { Time = 2 })
        end)
    end
    PaintThemeCards()
    table.insert(self.ThemeHooks, PaintThemeCards)
    self:BuildAppearance(Scroll1, NextOrder)
end
function WindowMT:SetLite(on, Silent)
    on = on == true
    self.Lite = on
    motor.Lite = on
    if on and self.Intro and self.Intro.Visible then
        self:StopIntro()
        if self.OnIntroFinished then task.defer(self.OnIntroFinished) end
    end
    if on and self.OpenScan then motor.CancelAll(self.OpenScan); self.OpenScan.Visible = false end
    if not Silent then self.Save:Save("_opt_Lite", on) end
    if self.LiteSwitch then self.LiteSwitch.Set(on, false) end
    if self.OnLite then self:OnLite(on) end
end
function WindowMT:SetLanguage(lang, Silent)
    local code
    for n,c in pairs(TranslationData.Languages) do
        if lang == c or lang == n then code = c end
    end
    if not code then return false end
    TranslationData.Notify = function(text)
        self.Library:Notify({ Title = "Language", Description = text, Type = "warning" }, { Time = 5 })
    end
    ApplyTranslation(code)
    if not Silent then
        self.Save:Save("_opt_Language", code)
        self.Library:Notify({
            Title = "Language",
            Description = code == "en" and "Interface restored to English." or "Translating the interface...",
        }, { Time = 2 })
    end
    if self.LanguagePicker then self.LanguagePicker.Refresh() end
    return true
end
function WindowMT:SetFontPreset(name, Silent)
    local Preset = FontByName[name]
    if not Preset then return false end
    self.FontPreset = Preset
    self.Library.FontPreset = Preset
    local roots = { self.ScreenGui, self.Library.Notifications.GUI }
    for _,r in ipairs(roots) do
        HookFonts(r, function() return self.Library.FontPreset end)
        for _,i in ipairs(r:GetDescendants()) do StyleFont(i, Preset) end
    end
    if not Silent then
        self.Save:Save("_opt_Font", Preset.Name)
        self.Library:Notify({ Title = "Font", Description = Preset.Name .. " font applied." }, { Time = 2 })
    end
    if self.FontPicker then self.FontPicker.Refresh() end
    if self.TopFrame then self:LayoutHeader() end
    return true
end
local RETIRED_BACKGROUND = "@bubbles"
function WindowMT:PaintBackground()
    if self.BackgroundTint then self.BackgroundTint.BackgroundTransparency = self.BackgroundOpacity or 0.5 end
end
function WindowMT:BackgroundProblem()
    if self.BackgroundMedia then return nil end
    return "No background is selected. Pick an image or video above, or enter an asset ID."
end
function WindowMT:SetBackgroundOpacity(value, Silent)
    value = math.clamp(tonumber(value) or 0.5, 0.1, 1)
    self.BackgroundOpacity = value
    self:PaintBackground()
    if not Silent then self.Save:Save("_opt_BackgroundOpacity", value) end
    if self.BackgroundSlider then self.BackgroundSlider.Set(value) end
end
function WindowMT:SetBackground(path, Silent)
    local Holder1 = self.BackgroundHolder
    if not Holder1 then return false end
    path = Helpers.Trim(path or "")
    if path == RETIRED_BACKGROUND then path = "" end
    if self.BackgroundMedia then
        self.BackgroundMedia:Destroy()
        self.BackgroundMedia = nil
    end
    self.BackgroundPath = path
    Holder1.Visible = false
    if path ~= "" then
        local asset = media.PathToAsset(path, self.Library.RootFolder or self.Library.Save.FolderName)
        if asset then
            local IsVideo1 = media.IsVideo(path)
            local props = {
                BackgroundTransparency = 1, size = UDim2.new(1, 0, 1, 0), ZIndex = 1,
                name = IsVideo1 and "BackgroundVideo" or "BackgroundImage",
                Children = { Corner(10) },
            }
            if IsVideo1 then
                props.Video, props.Looped, props.Volume, props.Playing = asset, true, 0, true
            else
                props.Image, props.ScaleType = asset, Enum.ScaleType.Crop
            end
            self.BackgroundMedia = h(IsVideo1 and "VideoFrame" or "ImageLabel", props, Holder1)
            Holder1.Visible = true
        end
    end
    if self.BackgroundTexture then
        self.BackgroundTexture.Visible = self.TextureEnabled
    end
    self:PaintBackground()
    if not Silent then self.Save:Save("_opt_Background", path) end
    if self.BackgroundPicker then self.BackgroundPicker.Refresh() end
    return self.BackgroundMedia ~= nil or path == ""
end
function WindowMT:BuildAppearance(Scroll1, NextOrder)
    kit.sectionTitle(self, Scroll1, "Appearance", NextOrder(), 8)
    self.LanguagePicker = self:MakePicker(Scroll1, "Language",
        function()
            local names = {}
            for n in pairs(TranslationData.Languages) do names[#names + 1] = n end
            table.sort(names, function(a, b)
                if a == "English" or b == "English" then return a == "English" and b ~= "English" end
                return a < b
            end)
            local Options1 = {}
            for i,n in ipairs(names) do Options1[i] = { Label = n, value = TranslationData.Languages[n] } end
            return Options1
        end,
        function() return TranslationData.Current or "en" end,
        function(code) self:SetLanguage(code) end, 170, NextOrder())
    self.FontPicker = self:MakePicker(Scroll1, "Font",
        function()
            local Options1 = {}
            for i,p in ipairs(FontPresets) do
                Options1[i] = { Label = p.Name, value = p.Name, Translate = p.Name == "Default" }
            end
            return Options1
        end,
        function() return (self.FontPreset or FontPresets[1]).Name end,
        function(name) self:SetFontPreset(name) end, 170, NextOrder())
    local Folder = self.BackgroundFolder
    pcall(function()
        if isfolder and makefolder then
            if not isfolder(self.Save.FolderName) then makefolder(self.Save.FolderName) end
            if not isfolder(Folder) then makefolder(Folder) end
        end
    end)
    self.BackgroundPicker = self:MakePicker(Scroll1, "Background",
        function()
            local Options1 = { { Label = "None", value = "", Translate = true } }
            for _,p in ipairs(media.ListImages(Folder)) do
                Options1[#Options1 + 1] = { Label = p:match("([^/\\]+)$") or p, value = p }
            end
            for _,p in ipairs(media.ListVideos(Folder)) do
                Options1[#Options1 + 1] = { Label = (p:match("([^/\\]+)$") or p) .. " (video)", value = p }
            end
            return Options1
        end,
        function() return self.BackgroundPath or "", "Custom" end,
        function(path) self:SetBackground(path) end, 170, NextOrder())
    local theme = self:Theme()
    local BoxRow = kit.card(self, Scroll1, { Name = "BackgroundRow", Height = 52, order = NextOrder() })
    local box = h("TextBox", {
        Name = "BackgroundInput", BackgroundTransparency = 1, Position = UDim2.fromOffset(16, 0),
        size = UDim2.new(1, -32, 1, 0), Font = Enum.Font.GothamMedium, TextSize = 13,
        TextColor3 = theme.Text, PlaceholderText = "Asset ID, URL or file path",
        PlaceholderColor3 = theme.Mute, text = "", ClearTextOnFocus = false,
        TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 3,
    }, BoxRow)
    box.FocusLost:Connect(function(EnterPressed)
        if not EnterPressed then return end
        self:SetBackground(box.Text)
        box.Text = ""
    end)
    self.BackgroundInput = box
    self.BackgroundSlider = MiniSlider(self, Scroll1, "Background Opacity", 0.1, 1, 0.05,
        self.Save:Get("_opt_BackgroundOpacity", self.DefaultBackgroundOpacity or 0.5),
        function(v) return math.floor(v * 100 + 0.5) .. "%" end,
        function(v, final)
            self:SetBackgroundOpacity(v, not final)
            local Problem = final and not self.BackgroundHinted and self:BackgroundProblem()
            if Problem then
                self.BackgroundHinted = true
                self.Library:Notify({ Title = "Background", Description = Problem, Type = "info" }, { Time = 4 })
            end
        end, NextOrder())
    self.LanguagePicker.Refresh()
end
function WindowMT:BuildSaveManager(Scroll1)
    local SaveSystem1 = self.Save
    local auto = "[Auto]"
    local btn1 = { Load = 58, Update = 66, Copy = 54, Delete = 62 }
    local gap1, edge2 = 6, 14
    local TEXT_RIGHT = edge1 + btn1.Load + btn1.Update + btn1.Copy + btn1.Delete + gap1 * 3 + 12
    local TEXT_W = 500 - 16 - TEXT_RIGHT
    local IMPORT_ERRORS = {
        empty = "Paste a config code first",
        unrecognised = "That is not a QH-Config code",
        invalid = "That config code is damaged",
    }
    local function Notify1(text, kind)
        self.Library:Notify({ Title = "Save Manager", Description = text, Type = kind or "success" }, { Time = 2 })
    end
    local function clip(text, count)
        local cut = utf8.offset(text, count + 1)
        return cut and text:sub(1, cut - 1) or text
    end
    kit.text(self, "Snapshots of every setting. Name one, load it any time, or share it as a code.", "Sub", {
        Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Wrapped = true,
        VAlign = Enum.TextYAlignment.Top, LayoutOrder = 1, Parent = Scroll1,
    })
    local maker = kit.card(self, Scroll1, { Name = "NewSave", Height = 108, order = 2 })
    local FieldSize = UDim2.new(1, -(14 + 10 + 120 + 14), 0, 36)
    local _, NameBox = kit.input(self, maker, {
        Name = "NamePill", BoxName = "NameInput", Placeholder = "Save name (optional)",
        Position = UDim2.fromOffset(14, 12), size = FieldSize,
    })
    local _, CodeBox = kit.input(self, maker, {
        Name = "CodePill", BoxName = "CodeInput", Placeholder = "Paste a QH-Config code to import",
        Position = UDim2.fromOffset(14, 60), size = FieldSize,
    })
    local CreateBtn = DialogButton(self, maker, "Create Save", {
        Name = "CreateSave", Anchor = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 12), size = UDim2.fromOffset(120, 36),
    })
    local ImportBtn = DialogButton(self, maker, "Import", {
        Name = "ImportButton", kind = "quiet", fill = "Well", TextRole = "Text", Anchor = Vector2.new(1, 0),
        Position = UDim2.new(1, -14, 0, 60), size = UDim2.fromOffset(120, 36),
    })
    local TitleRow = kit.sectionTitle(self, Scroll1, "Saved configurations", 3, 6)
    local _, CountLabel1 = kit.badge(self, TitleRow, "0", {
        Name = "SaveCount", Anchor = Vector2.new(1, 0.5), Position = UDim2.new(1, -4, 0, 21), size = UDim2.fromOffset(28, 18),
    })
    local ListContainer = h("Frame", {
        Name = "SaveList", BackgroundTransparency = 1, size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
        LayoutOrder = 4, Children = { Helpers.listLayout(8, false, Enum.HorizontalAlignment.Center) },
    }, Scroll1)
    local RowFrames = {}
    local RefreshList
    local function BuildRow(save, index, FlashName)
        local th = self:Theme()
        local IsAuto = save.Name == auto
        local Loaded = not IsAuto and SaveSystem1.ActiveProfile == save.Name
        local row = kit.card(self, ListContainer, { Name = "SaveRow", Height = 64, order = index })
        table.insert(RowFrames, row)
        local BadgeText = IsAuto and "AUTO" or (Loaded and "LOADED") or nil
        local BadgeW = IsAuto and 42 or 60
        local head = h("Frame", {
            Name = "Head", BackgroundTransparency = 1, Position = UDim2.fromOffset(16, 11), size = UDim2.new(1, -(16 + TEXT_RIGHT), 0, 20),
            Children = {
                h("UIListLayout", {
                    FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder,
                    VerticalAlignment = Enum.VerticalAlignment.Center,
                }),
            },
        }, row)
        Helpers.label(save.Name, {
            Name = "SaveName", size = UDim2.fromOffset(0, 18), AutomaticSize = Enum.AutomaticSize.X, Font = Enum.Font.GothamBold,
            TextSize = 14, color = th.Text, Truncate = true, LayoutOrder = 1, Parent = head,
            Children = { h("UISizeConstraint", { MaxSize = Vector2.new(TEXT_W - (BadgeText and BadgeW + 8 or 0), 18) }) },
        })
        if BadgeText then
            local pill = h("Frame", {
                Name = "StateBadge", BackgroundColor3 = Loaded and th.AccentSoft or th.Well, BorderSizePixel = 0,
                size = UDim2.fromOffset(BadgeW, 18), LayoutOrder = 2, Children = { Corner(0, 1) },
            }, head)
            kit.text(self, BadgeText, "Tag", {
                Size = UDim2.fromScale(1, 1), TextSize = 12, color = Loaded and th.Text or th.SubText,
                Align = Enum.TextXAlignment.Center, Parent = pill,
            })
        end
        local Summary = save.Date .. "  ·  " .. save.Count .. (save.Count == 1 and " setting" or " settings")
        Helpers.label(Summary, {
            Name = "SaveMeta", Position = UDim2.fromOffset(16, 35), size = UDim2.new(1, -(16 + TEXT_RIGHT), 0, 16),
            Font = Enum.Font.Gotham, TextSize = 12, color = th.Mute, Truncate = true, Parent = row,
        })
        local x = edge1
        local function slot(width)
            local Position1 = UDim2.new(1, -x, 0.5, 0)
            x = x + (width + gap1)
            return Position1
        end
        RowButton(self, row, "Delete", {
            Name = "DeleteButton", ink = "Bad", width = btn1.Delete, Anchor = Vector2.new(1, 0.5), Position = slot(btn1.Delete),
            Confirm = "Sure?", OnClick = function()
                SaveSystem1:DeleteSlot(save.Name)
                Notify1("Deleted save: " .. save.Name, "info")
                RefreshList()
            end,
        })
        RowButton(self, row, "Copy", {
            Name = "CopyButton", width = btn1.Copy, Anchor = Vector2.new(1, 0.5), Position = slot(btn1.Copy),
            OnClick = function()
                local code = SaveSystem1:ExportSave(save.Name)
                if not code then
                    Notify1("Nothing to copy", "warning")
                elseif pcall(function() (setclipboard or toclipboard)(code) end) then
                    Notify1("Config code copied")
                else
                    CodeBox.Text = code
                    Notify1("Clipboard unavailable. The code is in the import box.", "warning")
                end
            end,
        })
        RowButton(self, row, "Update", {
            Name = "UpdateButton", width = btn1.Update, Anchor = Vector2.new(1, 0.5), Position = slot(btn1.Update),
            Confirm = "Sure?", OnClick = function()
                SaveSystem1:CreateSave(save.Name)
                Notify1("Updated save: " .. save.Name)
                RefreshList(save.Name)
            end,
        })
        local LoadBtn = DialogButton(self, row, "Load", {
            Anchor = Vector2.new(1, 0.5), Position = slot(btn1.Load), size = UDim2.fromOffset(btn1.Load, 30),
            Radius = Theme1.Radius.Chip, TextSize = 13, name = "LoadButton",
        })
        LoadBtn.Activated:Connect(function()
            if SaveSystem1:LoadSlot(save.Name) then
                Notify1("Loaded save: " .. save.Name)
            else
                Notify1("Could not load " .. save.Name, "error")
            end
            RefreshList()
        end)
        if FlashName == save.Name and not motor.Lite then
            row.BackgroundColor3 = th.AccentSoft
            motor.Tween(row, { BackgroundColor3 = th.Card }, 1, "Quad.Out")
        end
    end
    function RefreshList(FlashName)
        for _,f in ipairs(RowFrames) do f:Destroy() end
        RowFrames = {}
        local th = self:Theme()
        local saves = SaveSystem1:GetSaves()
        CountLabel.Text = tostring(#saves)
        if #saves == 0 then
            local box = h("Frame", { Name = "EmptyBox", BackgroundTransparency = 1, size = UDim2.new(1, 0, 0, 76) }, ListContainer)
            local title = Helpers.label("No saves found", {
                Name = "EmptyState", Position = UDim2.fromOffset(0, 14), size = UDim2.new(1, 0, 0, 22), Font = Enum.Font.GothamMedium,
                TextSize = 14, color = th.SubText, Align = Enum.TextXAlignment.Center, Parent = box,
            })
            RegisterTranslatable(title, "No saves found")
            local hint = Helpers.label("Create one above, or paste a config code to import it.", {
                Name = "EmptyHint", Position = UDim2.fromOffset(0, 38), size = UDim2.new(1, 0, 0, 18), Font = Enum.Font.Gotham,
                TextSize = 12, color = th.Mute, Align = Enum.TextXAlignment.Center, Parent = box,
            })
            RegisterTranslatable(hint, "Create one above, or paste a config code to import it.")
            table.insert(RowFrames, box)
            return
        end
        local Ordered = {}
        for _,s in ipairs(saves) do
            if s.Name == auto then table.insert(Ordered, 1, s) else table.insert(Ordered, s) end
        end
        for i,s in ipairs(Ordered) do BuildRow(s, i, FlashName) end
    end
    local function Create1()
        local want = clip(Helpers.Trim(NameBox.Text), 32)
        if want:lower() == auto:lower() then
            Notify1("That name is reserved for auto save", "warning")
            return
        end
        local name = SaveSystem1:CreateSave(want ~= "" and SaveSystem1:NextName(want) or nil)
        NameBox.Text = ""
        Notify1("Created save: " .. name)
        RefreshList(name)
    end
    local function Import()
        local name, why = SaveSystem1:ImportSave(CodeBox.Text)
        if not name then
            Notify1(IMPORT_ERRORS[why] or "Import failed", "warning")
            return
        end
        CodeBox.Text = ""
        Notify1("Imported save: " .. name)
        RefreshList(name)
    end
    CreateBtn.Activated:Connect(Create1)
    ImportBtn.Activated:Connect(Import)
    NameBox.FocusLost:Connect(function(enter) if enter then Create1() end end)
    CodeBox.FocusLost:Connect(function(enter) if enter then Import() end end)
    self.RefreshSaveManager = RefreshList
    RefreshList()
end
function WindowMT:SetupSearch()
    local theme = self:Theme()
    local r = Theme1.Radius
    self.SearchMode, self.SearchOpen = false, false
    self.SearchActiveFrame, self.PreSearchFrame = nil, nil
    self.LastSearchMatches = {}
    self.SearchHistory = self.Save:Get("_opt_SearchHistory", {})
    local row_h = 44
    local function PanelX() return self.SearchX or self.TabX or 252 end
    local function PanelW() return math.max(self.SearchW or self.TabW or 380, 320) end
    local Toggle = h("TextButton", {
        Name = "SearchBarFrame", BackgroundColor3 = theme.Tile, BorderSizePixel = 0, AutoButtonColor = false, text = "",
        size = UDim2.fromOffset(32, 32), LayoutOrder = 0, Children = { Corner(r.Tile) },
    }, self.TopBar)
    self.SearchBarFrame, self.SearchToggleBtn = Toggle, Toggle
    self.SearchIcon = kit.icon(Toggle, kit.Icons.search, 16, theme.SubText, {
        Name = "SearchIcon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
    })
    local FieldEdge = Stroke(theme.Line, 0, 1)
    FieldEdge.Name = "Edge"
    local field = h("Frame", {
        Name = "SearchField", BackgroundColor3 = theme.Card, BorderSizePixel = 0, Visible = false, ZIndex = 8,
        AnchorPoint = self.TabContainer.AnchorPoint, Position = UDim2.new(0, self.SearchX or 252, 0.5, 0),
        size = UDim2.fromOffset(self.SearchW or 380, 40),
        ClipsDescendants = true, Children = { Corner(Theme1.Radius.Card), FieldEdge },
    }, self.TopFrame)
    self.SearchField = field
    self.SearchFieldIcon = kit.icon(field, kit.Icons.search, 16, theme.AccentLight, {
        Name = "FieldIcon", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 16, 0.5, 0), ZIndex = 9,
    })
    self.SearchBox = h("TextBox", {
        Name = "SearchBox", BackgroundTransparency = 1, Position = UDim2.fromOffset(44, 0), size = UDim2.new(1, -124, 1, 0),
        Font = Enum.Font.GothamMedium, PlaceholderText = "Search controls...", PlaceholderColor3 = theme.Mute, text = "",
        TextColor3 = theme.Text, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left, ClearTextOnFocus = false,
        ClipsDescendants = true, ZIndex = 9,
    }, field)
    self.SearchCountBadge = h("TextLabel", {
        Name = "SearchCount", BackgroundColor3 = theme.Accent, BorderSizePixel = 0, AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -46, 0.5, 0), size = UDim2.fromOffset(26, 18), Font = Enum.Font.GothamBold, text = "0",
        TextColor3 = theme.OnAccent, TextSize = 12, Visible = false, ZIndex = 10, Children = { Corner(0, 1) },
    }, field)
    self.SearchClearBtn = h("TextButton", {
        Name = "SearchClear", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0.5, 0),
        size = UDim2.fromOffset(24, 24), Font = Enum.Font.GothamBold, text = "×", TextColor3 = theme.SubText, TextSize = 20,
        Visible = false, ZIndex = 10, AutoButtonColor = false, Children = { Corner(0, 1) },
    }, field)
    local panel = h("Frame", {
        Name = "SearchHistoryFrame", BackgroundColor3 = theme.Body, BorderSizePixel = 0, Visible = false, ZIndex = 50,
        Position = UDim2.fromOffset(PanelX(), 58), size = UDim2.fromOffset(PanelW(), 0), ClipsDescendants = true,
        Children = { Corner(14), Stroke(theme.Line, 0, 1) },
    }, self.Body)
    self.SearchHistoryFrame = panel
    local Header1 = Helpers.label("", {
        Name = "PanelHeader", Position = UDim2.fromOffset(18, 11), size = UDim2.new(1, -36, 0, 16), Font = Enum.Font.GothamBold,
        TextSize = 12, color = theme.Mute, ZIndex = 51, Parent = panel,
    })
    local list = h("ScrollingFrame", {
        Name = "SearchTreeScroll", BackgroundTransparency = 1, BorderSizePixel = 0, Active = true, Visible = false,
        Position = UDim2.fromOffset(6, 34), size = UDim2.new(1, -12, 0, 0), CanvasSize = UDim2.new(),
        AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 3, ScrollBarImageColor3 = theme.Line,
        ElasticBehavior = Enum.ElasticBehavior.WhenScrollable, ZIndex = 51,
        Children = { Helpers.listLayout(2, false, Enum.HorizontalAlignment.Center), Helpers.padding(2, 4, 2, 4) },
    }, panel)
    self.SearchTreeScroll = list
    local OverPanel, Pressing = false, false
    panel.MouseEnter:Connect(function() OverPanel = true end)
    panel.MouseLeave:Connect(function() OverPanel = false end)
    local function HidePanel()
        motor.CancelAll(panel)
        panel.Visible = false
        list.Visible = false
        OverPanel, Pressing = false, false
    end
    self.HideSearchPanel = HidePanel
    local function ClearRows()
        for _,c in ipairs(list:GetChildren()) do
            if c:IsA("GuiObject") then c:Destroy() end
        end
    end
    local LastTitle, LastRows
    local function Present(title, RowsHeight)
        LastTitle, LastRows = title, RowsHeight
        Header1.Text = title
        local room = self.BaseH - 58 - 34 - 8 - 12
        local view = math.min(RowsHeight, row_h * 7 + 12, math.max(room, row_h * 2))
        list.Size = UDim2.new(1, -12, 0, view)
        list.Visible = true
        panel.Position = UDim2.fromOffset(PanelX(), 58)
        motor.CancelAll(panel)
        if not panel.Visible then panel.Size = UDim2.fromOffset(PanelW(), 0) end
        panel.Visible = true
        motor.Tween(panel, { Size = UDim2.fromOffset(PanelW(), 34 + view + 8) }, 0.16, "Quint.Out")
    end
    self:AddResizeHook(function()
        if panel.Visible and LastRows then Present(LastTitle, LastRows) end
    end)
    local function NewRow(order, Height1)
        local btn = h("TextButton", {
            Name = "Result", BackgroundColor3 = self:Theme().Tile, BackgroundTransparency = 1, BorderSizePixel = 0,
            AutoButtonColor = false, text = "", size = UDim2.new(1, 0, 0, Height1), LayoutOrder = order, ZIndex = 52,
            Children = { Corner(r.Tile) },
        }, list)
        btn.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                Pressing = true
            end
        end)
        return btn
    end
    local function InitialsMatch(str, Pattern)
        if #Pattern < 2 then return false end
        local at = 1
        for w in str:gmatch("%w+") do
            if w:sub(1, 1) == Pattern:sub(at, at) then
                at = at + 1
                if at > #Pattern then return true end
            end
        end
        return false
    end
    local function CloseMatch(str, Pattern)
        if #Pattern < 3 then return false end
        local first = Pattern:sub(1, 1)
        local start = str:find(first, 1, true)
        while start do
            local at, last = 2, start
            for i = start + 1, #str do
                if at > #Pattern then break end
                if str:sub(i, i) == Pattern:sub(at, at) then
                    at = at + 1
                    last = i
                end
            end
            if at > #Pattern and last - start + 1 <= #Pattern + 2 then return true end
            start = str:find(first, start + 1, true)
        end
        return false
    end
    local function SplitWords(text)
        local words = {}
        for w in string.gmatch(string.lower(text), "%S+") do table.insert(words, w) end
        return words
    end
    local function ScoreSearchEntry(entry, query)
        local q = query:lower()
        local title = (entry.title or ""):lower()
        local menu = (entry.menuTitle or ""):lower()
        local tab = (entry.tabTitle or ""):lower()
        local path = tab .. " " .. menu .. " " .. title
        local score = 0
        if title == q then return 200 end
        if title:sub(1, #q) == q then score = math.max(score, 160) end
        if title:find(q, 1, true) then score = math.max(score, 120) end
        if menu:find(q, 1, true) then score = math.max(score, 90) end
        if tab:find(q, 1, true) then score = math.max(score, 70) end
        local words = SplitWords(q)
        if #words > 1 then
            local AllHit, WordScore = true, 0
            for _,w in ipairs(words) do
                if path:find(w, 1, true) then WordScore = WordScore + 25 else AllHit = false end
            end
            if AllHit then score = math.max(score, 100 + WordScore) end
        end
        if InitialsMatch(title, q) then score = math.max(score, 55) end
        if CloseMatch(title, q) then score = math.max(score, 45) end
        return score
    end
    local function SaveSearchToHistory(query)
        query = query:gsub("^%s+", ""):gsub("%s+$", "")
        if query == "" or #query < 2 then return end
        for i = #self.SearchHistory, 1, -1 do
            if self.SearchHistory[i] == query then table.remove(self.SearchHistory, i) end
        end
        table.insert(self.SearchHistory, 1, query)
        if #self.SearchHistory > 8 then table.remove(self.SearchHistory, 9) end
        self.Save:Save("_opt_SearchHistory", self.SearchHistory)
    end
    local function ShowResults(Matches, query)
        ClearRows()
        local th = self:Theme()
        if #Matches == 0 then
            Helpers.label("Nothing matches \"" .. query .. "\". Try another word.", {
                Name = "NoResults", size = UDim2.new(1, 0, 0, 36), Font = Enum.Font.Gotham, TextSize = 13, color = th.Mute,
                Align = Enum.TextXAlignment.Center, ZIndex = 52, Parent = list,
            })
            Present("No results", 40)
            return
        end
        local shown = math.min(#Matches, 20)
        for i = 1, shown do
            local entry = Matches[i]
            local btn = NewRow(i, row_h)
            Helpers.label(entry.title or "", {
                Position = UDim2.fromOffset(14, 6), size = UDim2.new(1, -28, 0, 18), Font = Enum.Font.GothamBold,
                TextSize = 14, color = th.Text, Truncate = true, ZIndex = 53, Parent = btn,
            })
            Helpers.label((entry.tabTitle or "") .. "  ›  " .. (entry.menuTitle or ""), {
                Position = UDim2.fromOffset(14, 25), size = UDim2.new(1, -28, 0, 14), Font = Enum.Font.Gotham,
                TextSize = 12, color = th.Mute, Truncate = true, ZIndex = 53, Parent = btn,
            })
            btn.Activated:Connect(function()
                Pressing = false
                self:NavigateToSearchEntry(entry)
                HidePanel()
            end)
        end
        Present(#Matches .. (#Matches == 1 and " result" or " results"), shown * (row_h + 2) + 4)
    end
    local function ShowHistory()
        if #self.SearchHistory == 0 then
            HidePanel()
            return
        end
        ClearRows()
        local th = self:Theme()
        for i,q in ipairs(self.SearchHistory) do
            local btn = NewRow(i, 36)
            kit.icon(btn, kit.Icons.clock, 14, th.Mute, {
                AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 14, 0.5, 0), ZIndex = 53,
            })
            Helpers.label(q, {
                Position = UDim2.fromOffset(40, 0), size = UDim2.new(1, -54, 1, 0), Font = Enum.Font.GothamMedium,
                TextSize = 14, color = th.SubText, Truncate = true, ZIndex = 53, Parent = btn,
            })
            btn.Activated:Connect(function()
                Pressing = false
                self.SearchBox.Text = q
                self:DoSearch(q)
                HidePanel()
            end)
        end
        Present("Recent searches", #self.SearchHistory * 38 + 4)
    end
    function self:DoSearch(query)
        query = query:lower():gsub("^%s+", ""):gsub("%s+$", "")
        self.SearchClearBtn.Visible = query ~= ""
        if query == "" then
            self.SearchMode = false
            self.LastSearchMatches = {}
            self.SearchCountBadge.Visible = false
            HidePanel()
            for _,v in ipairs(self.SearchRegistry) do
                v.elementFrame.Visible = true
                v.sectionFrame.Visible = true
                v.sectionScroll.Visible = true
            end
            for _,f in ipairs(self.StaticElements) do f.Visible = true end
            for _,v in ipairs(self.Tabs) do v:LayoutAll() end
            local back = self.PreSearchFrame
            self.PreSearchFrame = nil
            if back then
                local owner = self.PageOwner[back]
                if owner then self:ActivateScroll(back, owner.Button, nil, true) end
            end
            return
        end
        if not self.SearchMode then
            self.SearchMode = true
            self.PreSearchFrame = self.SearchActiveFrame
        end
        for _,v in ipairs(self.SearchRegistry) do v.elementFrame.Visible = false end
        for _,f in ipairs(self.StaticElements) do f.Visible = false end
        for _,v in ipairs(self.Tabs) do self:PaintTab(v, false, true) end
        local Scored = {}
        for i,e in ipairs(self.SearchRegistry) do
            local score = ScoreSearchEntry(e, query)
            if score > 0 then table.insert(Scored, { entry = e, score = score, idx = i }) end
        end
        table.sort(Scored, function(a, b)
            if a.score ~= b.score then return a.score > b.score end
            return a.idx < b.idx
        end)
        self.LastSearchMatches = {}
        local FirstEntry
        for _,i in ipairs(Scored) do
            local entry = i.entry
            table.insert(self.LastSearchMatches, entry)
            entry.elementFrame.Visible = true
            FirstEntry = FirstEntry or entry
        end
        local count = #self.LastSearchMatches
        self.SearchCountBadge.Visible = count > 0
        self.SearchCountBadge.Text = tostring(count)
        self.SearchCountBadge.Size = UDim2.fromOffset(math.max(26, #tostring(count) * 8 + 14), 18)
        ShowResults(self.LastSearchMatches, query)
        if not FirstEntry then
            self:HideAllPages()
            return
        end
        self:RefreshSectionVisibility()
        self:ActivateScroll(FirstEntry.scrollFrame, FirstEntry.tabButton, nil, true)
    end
    local function ExpandSearch()
        if self.Minimized and self.SetMinimized then self.SetMinimized(false) end
        if self.SearchOpen then return end
        self.SearchOpen = true
        self:RefreshHeader()
        local th = self:Theme()
        motor.Tween(Toggle, { BackgroundColor3 = th.Line }, 0.12, "Quad.Out")
        motor.Tween(self.SearchIcon, { ImageColor3 = th.AccentLight }, 0.12, "Quad.Out")
    end
    local function CollapseSearch(force)
        if not self.SearchOpen then return end
        if not force and (self.SearchBox.Text ~= "" or self.SearchBox:IsFocused()) then return end
        self.SearchOpen = false
        self:RefreshHeader()
        local th = self:Theme()
        motor.Tween(Toggle, { BackgroundColor3 = th.Tile }, 0.14, "Quad.Out")
        motor.Tween(self.SearchIcon, { ImageColor3 = th.SubText }, 0.14, "Quad.Out")
    end
    self.ExpandSearch, self.CollapseSearch = ExpandSearch, CollapseSearch
    local SearchToken = 0
    self.SearchBox:GetPropertyChangedSignal("Text"):Connect(function()
        local text = self.SearchBox.Text
        self.SearchClearBtn.Visible = text ~= ""
        if text ~= "" then ExpandSearch() end
        SearchToken = SearchToken + 1
        local token = SearchToken
        task.delay(0.08, function()
            if token ~= SearchToken then return end
            self:DoSearch(text)
            if text == "" then HidePanel() end
        end)
    end)
    self.SearchClearBtn.Activated:Connect(function()
        self.SearchBox.Text = ""
        self:DoSearch("")
        HidePanel()
        self.SearchBox:CaptureFocus()
    end)
    Toggle.Activated:Connect(function()
        if self.SearchOpen and not self.Minimized then
            self.SearchBox.Text = ""
            self:DoSearch("")
            HidePanel()
            CollapseSearch(true)
        else
            ExpandSearch()
            self.SearchBox:CaptureFocus()
        end
    end)
    self.SearchBox.Focused:Connect(function()
        motor.Tween(FieldEdge, { Color = self:Theme().Accent }, 0.14, "Quad.Out")
        ExpandSearch()
        local q = self.SearchBox.Text:gsub("^%s+", ""):gsub("%s+$", "")
        if q ~= "" and #self.LastSearchMatches > 0 then
            ShowResults(self.LastSearchMatches, q)
        elseif q == "" then
            ShowHistory()
        else
            HidePanel()
        end
    end)
    self.SearchBox.FocusLost:Connect(function(EnterPressed)
        motor.Tween(FieldEdge, { Color = self:Theme().Line }, 0.18, "Quad.Out")
        if EnterPressed then SaveSearchToHistory(self.SearchBox.Text) end
        task.delay(0.18, function()
            if self.SearchBox:IsFocused() or OverPanel or Pressing then return end
            HidePanel()
            CollapseSearch()
        end)
    end)
    table.insert(self.ThemeHooks, function(to)
        if not self.SearchOpen then self.SearchIcon.ImageColor3 = to.SubText end
    end)
end
function WindowMT:BuildDefaultTab()
    self.HomeTab = home.Build(self)
    if self.SearchActiveFrame == self.HomeTab.ScrollFrame and self.OnPageShown then
        self:OnPageShown(self.HomeTab)
    end
end
function WindowMT:SetupOnboarding()
    local save, Config2 = self.Save, self.Config
    local log = type(Config1.UpdateLog) == "table" and Config1.UpdateLog or nil
    local LogVersion = log and tostring(log.Version or self.Version) or nil
    local notes = {}
    if log then
        if type(log.Notes) == "string" and log.Notes ~= "" then notes[1] = log.Notes
        elseif type(log.Notes) == "table" then
            for _,n in ipairs(log.Notes) do
                if type(n) == "string" and n ~= "" then notes[#notes + 1] = n end
            end
        end
    end
    local function NeedsLog()
        return LogVersion ~= nil and #notes > 0 and save:Get("_seenUpdateVersion") ~= LogVersion
    end
    local function text(Scroll1, Message, order)
        kit.text(self, Message, "Body", {
            Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Wrapped = true,
            VAlign = Enum.TextYAlignment.Top, LayoutOrder = order, ZIndex = 23, Parent = Scroll1,
        })
    end
    local function Button1(Scroll1, name, Caption, order, fn, quiet)
        local btn = DialogButton(self, Scroll1, Caption, {
            Name = name, kind = quiet and "quiet" or "primary", size = UDim2.new(1, 0, 0, 40), order = order,
        })
        btn.Activated:Connect(fn)
    end
    local OpenPrompt, ClosePrompt, PromptOpen
    local OpenTutorial, CloseTutorial, TutorialOpen
    local OpenLog, CloseLog, LogOpen
    local Choice, FlowActive, Queued = nil, false, false
    local function ShowLogOrFinish()
        if self.Cleaned then FlowActive = false; return end
        if NeedsLog() then OpenLog() else FlowActive = false end
    end
    local function MarkTutorialSeen()
        if save:Get("_tutorialSeen") ~= true then
            save:Save("_tutorialSeen", true)
            save:Flush()
        end
    end
    local function BuildPrompt(Scroll1)
        text(Scroll1, "Would you like a quick guide to the interface? You can skip it and start using the UI now.", 1)
        Button1(Scroll1, "StartTutorial", "Show Tutorial", 2, function()
            if not PromptOpen() then return end
            Choice = "tutorial"
            MarkTutorialSeen()
            ClosePrompt()
        end)
        Button1(Scroll1, "SkipTutorial", "Skip", 3, function()
            if not PromptOpen() then return end
            Choice = "skip"
            MarkTutorialSeen()
            ClosePrompt()
        end, true)
    end
    local function PromptClosed()
        if self.Cleaned then FlowActive = false; return end
        MarkTutorialSeen()
        if Choice == "tutorial" then OpenTutorial() else ShowLogOrFinish() end
    end
    local guide, GuideBlocker, GuideArrow, GuideMessage, GuideStep, GuideNext
    local GuideIndex = 0
    local GuideConnections = {}
    local function ClearGuideConnections()
        for _,c in ipairs(GuideConnections) do c:Disconnect() end
        GuideConnections = {}
    end
    table.insert(self.CleanupHooks, ClearGuideConnections)
    local steps = {
        { Target = function() return self.HomeTab.Button end, text = "Use these tabs to switch pages. Sections are arranged side by side." },
        { Target = function() return self.HomeTab.ScrollFrame:FindFirstChild("Pinned", true) end, text = "Pinned controls appear here. Hover to pin, or double-tap a control on touch devices." },
        { Target = function() return self.HomeTab.ScrollFrame:FindFirstChild("QuickRow", true) end, text = "Use controls like these by tapping them. Other pages can include sliders, dropdowns and more." },
        { Target = function() return self.SettingsBtn end, text = "Open Settings here to change the theme, language, scale and performance mode." },
        { Target = function() return self.SaveManagerBtn end, text = "Use Save Manager to create, load and share your settings." },
    }
    local function PositionGuide()
        if not guide or not guide.Visible or self.Cleaned then return end
        local Target1 = steps[GuideIndex].Target()
        local scale = math.max(self.UIScale.Scale, 0.01)
        local bw, bh = self.BaseW, self.BaseH
        local x, y = bw / 2, 48
        if Target1 and Target1.AbsoluteSize.X > 0 and Target1.AbsoluteSize.Y > 0 then
            x = (Target1.AbsolutePosition.X - self.Body.AbsolutePosition.X + Target1.AbsoluteSize.X / 2) / scale
            y = (Target1.AbsolutePosition.Y - self.Body.AbsolutePosition.Y + Target1.AbsoluteSize.Y / 2) / scale
        end
        x, y = math.clamp(x, 15, bw - 15), math.clamp(y, 15, bh - 15)
        local width, Height = math.min(340, bw - 24), 150
        local below = y < bh / 2
        local cardy = below and math.min(y + 42, bh - Height1 - 10) or math.max(y - Height1 - 42, 10)
        local cardx = math.clamp(x - width / 2, 10, bw - width - 10)
        guide.Size = UDim2.fromOffset(width, Height1)
        guide.Position = UDim2.fromOffset(cardx, cardy)
        GuideArrow.Position = UDim2.fromOffset(x - 16, below and math.max(y + 6, cardy - 31) or math.min(y - 37, cardy + Height1))
        GuideArrow.Text = below and "↑" or "↓"
    end
    local function CloseGuide()
        ClearGuideConnections()
        if guide then guide.Visible = false; GuideBlocker.Visible = false; GuideArrow.Visible = false end
        ShowLogOrFinish()
    end
    local function ShowStep()
        TranslatedText(GuideMessage, steps[GuideIndex].Text)
        TranslatedText(GuideStep, "Step " .. GuideIndex .. " of " .. #steps)
        ClearGuideConnections()
        local function watch(Object, Property)
            if Object then GuideConnections[#GuideConnections + 1] = Object:GetPropertyChangedSignal(Property):Connect(PositionGuide) end
        end
        local Target1 = steps[GuideIndex].Target()
        watch(Target1, "AbsolutePosition")
        watch(Target1, "AbsoluteSize")
        watch(self.Body, "AbsolutePosition")
        watch(self.Body, "AbsoluteSize")
        watch(self.UIScale, "Scale")
        PositionGuide()
    end
    OpenTutorial = function()
        if not guide then
            local theme = self:Theme()
            GuideBlocker = h("TextButton", {
                Name = "TutorialBlocker", Visible = false, Active = true, AutoButtonColor = false,
                text = "", BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.55,
                BorderSizePixel = 0, size = UDim2.fromScale(1, 1), ZIndex = 20,
                Children = { Corner(Theme1.Radius.Window) },
            }, self.Body)
            GuideArrow = h("TextLabel", {
                Name = "TutorialArrow", BackgroundTransparency = 1, BorderSizePixel = 0,
                size = UDim2.fromOffset(32, 32), Font = Enum.Font.GothamBold, TextSize = 28,
                TextColor3 = theme.Accent, text = "↑", ZIndex = 23,
            }, self.Body)
            guide = h("Frame", {
                Name = "TutorialDialog", Visible = false, Active = true, BorderSizePixel = 0,
                BackgroundColor3 = theme.BodyLit, size = UDim2.fromOffset(340, 150), ZIndex = 21,
                Children = { Corner(Theme1.Radius.Window) },
            }, self.Body)
            GuideStep = kit.text(self, "Step 1 of 5", "DialogSub", {
                Position = UDim2.fromOffset(16, 12), size = UDim2.new(1, -32, 0, 18), ZIndex = 22, Parent = guide,
            })
            GuideMessage = kit.text(self, "", "Body", {
                Position = UDim2.fromOffset(16, 34), size = UDim2.new(1, -32, 0, 58),
                Wrapped = true, VAlign = Enum.TextYAlignment.Top, ZIndex = 22, Parent = guide,
            })
            GuideNext = DialogButton(self, guide, "Understand", {
                Name = "UnderstandTutorial", kind = "primary", Position = UDim2.new(0, 16, 1, -48),
                size = UDim2.new(1, -32, 0, 36),
            })
            GuideNext.Parent.ZIndex = 22
            GuideNext.Parent.Face.ZIndex = 23
            GuideNext.ZIndex = 24
            GuideNext.Activated:Connect(function()
                if not guide.Visible then return end
                if GuideIndex >= #steps then CloseGuide() else GuideIndex = GuideIndex + (1); ShowStep() end
            end)
        end
        if not self:IsTabActive(self.HomeTab) then self:OpenPage(self.HomeTab.ScrollFrame, self.HomeTab.Button) end
        GuideIndex = 1
        GuideBlocker.Visible, GuideArrow.Visible, guide.Visible = true, true, true
        ShowStep()
    end
    local function BuildLog(Scroll1)
        text(Scroll1, "Version " .. LogVersion, 1)
        for i,n in ipairs(notes) do text(Scroll1, "• " .. n, i + 1) end
        Button1(Scroll1, "CloseUpdateLog", "Got It", #notes + 2, function() CloseLog() end)
    end
    local function LogClosed()
        if self.Cleaned then FlowActive = false; return end
        save:Save("_seenUpdateVersion", LogVersion)
        save:Flush()
        FlowActive = false
    end
    local function LazyOnboarding(name, ...)
        local args = table.pack(...)
        local real
        local function open()
            if not real then
                real = table.pack(self:MakeOverlay(table.unpack(args, 1, args.n)))
                real[1].Name, real[3].Name = name, "OnboardingBlocker"
            end
            real[4]()
        end
        local function close() if real then real[5]() end end
        local function IsOpen1() return real ~= nil and real[6]() end
        return open, close, IsOpen1
    end
    OpenPrompt, ClosePrompt, PromptOpen = LazyOnboarding("TutorialPrompt",
        "Welcome", kit.Icons.info, 460, 360, PromptClosed, BuildPrompt, "A quick introduction")
    OpenLog, CloseLog, LogOpen = LazyOnboarding("UpdateLogDialog",
        "Update Log", kit.Icons.info, 500, 480, LogClosed, BuildLog, "What's new")
    self.OnIntroFinished = function()
        if Queued or FlowActive or self.Cleaned then return end
        if (Config1.Tutorial == false or save:Get("_tutorialSeen") == true) and not NeedsLog() then return end
        Queued = true
        task.spawn(function()
            while not self.Cleaned do
                if self.UIVisible and not self.Minimized and not self:PanelOpen() and not self.OpenDropdown then break end
                task.wait(0.25)
            end
            Queued = false
            if self.Cleaned then return end
            if (Config1.Tutorial == false or save:Get("_tutorialSeen") == true) and not NeedsLog() then return end
            FlowActive = true
            Choice = nil
            if Config1.Tutorial ~= false and save:Get("_tutorialSeen") ~= true then OpenPrompt() else ShowLogOrFinish() end
        end)
    end
end
function WindowMT:StopIntro()
    self.IntroToken = (self.IntroToken or 0) + 1
    if not self.Intro then return end
    for _,i in ipairs(self.Intro:GetDescendants()) do
        if i:IsA("GuiObject") then motor.CancelAll(i) end
    end
    self.Intro.Visible = false
end
function WindowMT:SealIntro()
    if self.Lite or not self.Intro or not self.IntroLeft or not self.IntroRight then return end
    if self.Minimized or self.Minimizing then
        self:StopIntro()
        if self.OnIntroFinished then task.defer(self.OnIntroFinished) end
        return
    end
    self:StopIntro()
    local intro = self.Intro
    local left, right = self.IntroLeft, self.IntroRight
    local token = self.IntroToken
    intro.Visible = true
    if self.IntroHint then self.IntroHint.Visible = false end
    if self.IntroCover then self.IntroCover.Visible = false end
    left.Position, right.Position = UDim2.fromScale(-0.5, 0), UDim2.fromScale(0.5, 0)
    for _,i in ipairs(self.IntroImages or {}) do i.ImageTransparency = 0.08 end
    for _,e in ipairs(self.IntroEdges or {}) do e.BackgroundTransparency = 0.45 end
    for _,l in ipairs(self.IntroCracks or {}) do l.BackgroundTransparency = 0.08 end
    motor.Tween(left, { Position = UDim2.fromScale(0, 0) }, 0.22, "Quint.Out")
    motor.Tween(right, { Position = UDim2.fromScale(0, 0) }, 0.22, "Quint.Out")
    for _,l in ipairs(self.IntroCracks or {}) do
        motor.Tween(l, { BackgroundTransparency = 1 }, 0.20, "Quad.Out")
    end
    for _,e in ipairs(self.IntroEdges or {}) do
        motor.Tween(e, { BackgroundTransparency = 1 }, 0.20, "Sine.Out")
    end
    for _,i in ipairs(self.IntroImages or {}) do
        motor.Tween(i, { ImageTransparency = 0.72 }, 0.22, "Sine.Out")
    end
    task.delay(0.24, function()
        if token == self.IntroToken and not self.UIVisible and intro.Parent then intro.Visible = false end
    end)
end
function WindowMT:PlayIntro()
    if self.Lite or not self.Body or not self.HomeTab then return end
    if self.Minimized then
        if self.OnIntroFinished then task.defer(self.OnIntroFinished) end
        return
    end
    if not self.Intro then
        local th = self:Theme()
        local intro = h("TextButton", {
            Name = "AvatarIntro", BackgroundTransparency = 1, BorderSizePixel = 0, text = "",
            AutoButtonColor = false, Active = true, ClipsDescendants = true,
            size = UDim2.fromScale(1, 1), ZIndex = 70, Children = { Corner(Theme1.Radius.Window) },
        }, self.Body)
        self.Intro = intro
        local mask = h("CanvasGroup", {
            Name = "IntroMask", BackgroundTransparency = 1, BorderSizePixel = 0,
            size = UDim2.fromScale(1, 1), ClipsDescendants = true, ZIndex = 70,
            Children = { Corner(Theme1.Radius.Window) },
        }, intro)
        local cuts = { 0, -7, 6, -8, 7, -6, 8, -5, 0 }
        local bands = { { 0, 0, 0.5, -140, 1, 0, 0 } }
        for i = 1, 8 do
            bands[#bands + 1] = { 0.5, -140 + (i - 1) * 35, 0, 35, 0, -(i - 1) * 35, cuts[i] }
        end
        bands[#bands + 1] = { 0.5, 140, 0.5, -140, 0, -280, 0 }
        self.IntroImages, self.IntroEdges = {}, {}
        local function half(name, IsLeft)
            local panel = h("Frame", {
                Name = name, BackgroundTransparency = 1, BorderSizePixel = 0,
                size = UDim2.fromScale(1, 1), ZIndex = 71,
            }, mask)
            for _,b in ipairs(bands) do
                local cut = b[7]
                local slice = h("Frame", {
                    Name = "ShardSlice", BackgroundColor3 = th.Body, BorderSizePixel = 0, ClipsDescendants = true,
                    Position = UDim2.new(IsLeft and 0 or 0.5, IsLeft and 0 or cut, b[1], b[2]),
                    size = UDim2.new(0.5, IsLeft and cut or -cut, b[3], b[4]), ZIndex = 71,
                }, panel)
                local image = h("ImageLabel", {
                    Name = "Avatar", BackgroundTransparency = 1, BorderSizePixel = 0,
                    image = kit.Logo, ScaleType = Enum.ScaleType.Fit, ImageTransparency = 1,
                    Position = UDim2.new(IsLeft and 1 or 0, -130 - cut, b[5], b[6]),
                    size = UDim2.fromOffset(260, 280), ZIndex = 72,
                }, slice)
                local edge = h("Frame", {
                    Name = "SoftEdge", BackgroundColor3 = th.BodyLit, BackgroundTransparency = 1,
                    BorderSizePixel = 0, Position = UDim2.new(IsLeft and 1 or 0, IsLeft and -10 or 0, 0, 0),
                    size = UDim2.new(0, 10, 1, 0), ZIndex = 73,
                    Children = { h("UIGradient", {
                        Rotation = 0, Transparency = NumberSequence.new({
                            NumberSequenceKeypoint.new(0, IsLeft and 1 or 0),
                            NumberSequenceKeypoint.new(1, IsLeft and 0 or 1),
                        }),
                    }) },
                }, slice)
                self.IntroImages[#self.IntroImages + 1] = image
                self.IntroEdges[#self.IntroEdges + 1] = edge
            end
            return panel
        end
        self.IntroLeft = half("LeftShard", true)
        self.IntroRight = half("RightShard", false)
        self.IntroCover = h("ImageLabel", {
            Name = "IntactAvatar", BackgroundTransparency = 1, BorderSizePixel = 0,
            image = kit.Logo, ScaleType = Enum.ScaleType.Fit, ImageTransparency = 1,
            AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
            size = UDim2.fromOffset(260, 280), ZIndex = 74,
        }, mask)
        self.IntroCracks = {}
        for i = 1, 8 do
            local cut, NextCut = cuts[i], cuts[i + 1]
            local Vertical = h("Frame", {
                Name = "Crack", BorderSizePixel = 0, BackgroundColor3 = th.AccentLight,
                BackgroundTransparency = 1, Position = UDim2.new(0.5, cut - 1, 0.5, -140 + (i - 1) * 35),
                size = UDim2.fromOffset(2, 35), ZIndex = 75,
            }, mask)
            self.IntroCracks[#self.IntroCracks + 1] = Vertical
            local Horizontal1 = h("Frame", {
                Name = "Crack", BorderSizePixel = 0, BackgroundColor3 = th.AccentLight,
                BackgroundTransparency = 1, Position = UDim2.new(0.5, math.min(cut, NextCut) - 1, 0.5, -140 + i * 35 - 1),
                size = UDim2.fromOffset(math.abs(NextCut - cut) + 2, 2), ZIndex = 75,
            }, mask)
            self.IntroCracks[#self.IntroCracks + 1] = Horizontal1
        end
        local skip = kit.text(self, "Tap to skip", "Cap", {
            Name = "IntroHint", TextSize = 12, TextTransparency = 0.2, Align = Enum.TextXAlignment.Center,
            Anchor = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -14),
            size = UDim2.fromOffset(150, 20), ZIndex = 74, Parent = intro,
        })
        self.IntroHint = skip
        intro.Activated:Connect(function()
            self:StopIntro()
            if self.OnIntroFinished then self.OnIntroFinished() end
        end)
    end
    self:StopIntro()
    local token = self.IntroToken
    local intro, left, right = self.Intro, self.IntroLeft, self.IntroRight
    left.Position, right.Position = UDim2.fromScale(0, 0), UDim2.fromScale(0, 0)
    self.IntroCover.Image, self.IntroCover.ImageTransparency, self.IntroCover.Visible = kit.Logo, 1, true
    for _,i in ipairs(self.IntroImages) do i.Image, i.ImageTransparency = kit.Logo, 1 end
    for _,e in ipairs(self.IntroEdges) do e.BackgroundTransparency = 1 end
    self.IntroHint.Visible = true
    for _,l in ipairs(self.IntroCracks) do l.BackgroundTransparency = 1 end
    intro.Visible = true
    task.spawn(function()
        local Avatar1 = self.HomeTab.ScrollFrame:FindFirstChild("HeroAvatar", true)
        for _ = 1, 12 do
            if token ~= self.IntroToken or self.Cleaned or not self.UIVisible or self.Lite then return end
            if Avatar1 and Avatar1.Image ~= "" and Avatar1.Image ~= kit.Icons.user then break end
            task.wait(0.1)
        end
        if token ~= self.IntroToken or self.Cleaned or not self.UIVisible or self.Lite then return end
        local art = Avatar1 and Avatar1.Image
        if type(art) ~= "string" or art == "" or art == kit.Icons.user then art = kit.Logo end
        self.IntroCover.Image = art
        motor.Tween(self.IntroCover, { ImageTransparency = 0 }, 0.24, "Sine.Out")
        for _,i in ipairs(self.IntroImages) do
            i.Image = art
            motor.Tween(i, { ImageTransparency = 0 }, 0.24, "Sine.Out")
        end
        task.wait(0.48)
        if token ~= self.IntroToken or self.Cleaned or not self.UIVisible or self.Lite then return end
        for _,l in ipairs(self.IntroCracks) do motor.Tween(l, { BackgroundTransparency = 0.1 }, 0.12, "Quad.Out") end
        for _,e in ipairs(self.IntroEdges) do motor.Tween(e, { BackgroundTransparency = 0.5 }, 0.12, "Sine.Out") end
        task.wait(0.16)
        if token ~= self.IntroToken or self.Cleaned or not self.UIVisible or self.Lite then return end
        self.IntroHint.Visible = false
        self.IntroCover.Visible = false
        for _,l in ipairs(self.IntroCracks) do motor.Tween(l, { BackgroundTransparency = 1 }, 0.25, "Quad.Out") end
        motor.Tween(left, { Position = UDim2.fromScale(-0.5, 0) }, 0.42, "Quint.InOut")
        motor.Tween(right, { Position = UDim2.fromScale(0.5, 0) }, 0.42, "Quint.InOut")
        task.wait(0.46)
        if token == self.IntroToken then
            self:StopIntro()
            if self.OnIntroFinished then self.OnIntroFinished() end
        end
    end)
end
function WindowMT:Reveal(FromHidden, TransitionToken)
    local RevealToken = TransitionToken or self.ToggleTransitionToken or 0
    motor.Finish(self.Body)
    motor.CancelAll(self.Curtain)
    if self.OpenScan then
        motor.CancelAll(self.OpenScan)
        self.OpenScan.Visible = false
    end
    self.Body.BackgroundTransparency = self.Save:Get("_opt_UITransparency", 0)
    local pos = self.Body.Position
    if self.Lite or self.Minimized or self.Minimizing then
        motor.CancelAll(self.Body)
        self.Body.Position = pos
        self.Curtain.Visible = false
        self.Body.Visible = true
    else
        self.Body.Position = UDim2.new(pos.X.Scale, pos.X.Offset, pos.Y.Scale, pos.Y.Offset + 16)
        self.Curtain.BackgroundTransparency = 0
        self.Curtain.Visible = true
        self.Body.Visible = true
        motor.Tween(self.Body, { Position = pos }, 0.45, "Quint.Out")
        if self.OpenScan then
            self.OpenScan.Position = UDim2.new(0, 12, 0, 0)
            self.OpenScan.BackgroundTransparency = 0.2
            self.OpenScan.Visible = true
            motor.Tween(self.OpenScan, {
                Position = UDim2.new(0, 12, 1, -2), BackgroundTransparency = 1,
            }, 0.34, "Sine.InOut")
        end
        motor.Tween(self.Curtain, { BackgroundTransparency = 1 }, 0.34, "Sine.Out", function()
            if RevealToken ~= (self.ToggleTransitionToken or 0) then return end
            self.Curtain.Visible = false
            if self.OpenScan then self.OpenScan.Visible = false end
        end)
    end
    if not self.Lite and not self.Minimized and not self.Minimizing then
        self:PlayIntro()
    elseif self.OnIntroFinished then
        task.defer(self.OnIntroFinished)
    end
    if self.OnReveal then self:OnReveal(FromHidden) end
end
function WindowMT:PresentUI()
    self.ToggleClose.Visible = true
    self.ToggleLogo.Visible = true
    self.UIVisible = true
    self.Body.Visible = true
    self:ClampBody()
    self:Reveal(false)
    self:ScheduleRefreshAllLayouts()
end
local function ResolveIcon(icon)
    if type(icon) == "number" then return "rbxassetid://" .. tostring(icon) end
    if type(icon) ~= "string" or icon == "" then return "" end
    return IconMapping[icon] or kit.Icons[icon] or (icon:find("rbx", 1, true) and icon) or ""
end
local function NewPage(Window, name)
    return h("ScrollingFrame", {
        Name = name or "TabPage", BackgroundTransparency = 1, BorderSizePixel = 0, size = UDim2.new(1, 0, 1, 0), ZIndex = 2,
        CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.X, ScrollBarThickness = 0,
        ScrollBarImageTransparency = 1, ScrollingDirection = Enum.ScrollingDirection.X,
        ElasticBehavior = Enum.ElasticBehavior.WhenScrollable, Visible = false,
        Children = {
            h("UIListLayout", {
                FillDirection = Enum.FillDirection.Horizontal, SortOrder = Enum.SortOrder.LayoutOrder,
                HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 18),
            }),
        },
    }, Window.Container)
end
local function FitTab(tab1, Content, label, HasIcon)
    local Natural = math.ceil(MeasureText(label.Text, label.TextSize, label.Font))
    local width = TAB_PAD * 2 + (HasIcon and TAB_ICON + TAB_GAP or 0) + Natural
    label.Size = UDim2.new(0, Natural, 1, 0)
    Content.Size = UDim2.fromOffset(width, tab_h)
    tab1.Size = UDim2.fromOffset(width, tab_h)
end
function WindowMT:AddTab(title, icon, Condition1)
    if type(title) == "table" then
        local cfg = title
        title = cfg.Name or cfg.Title or cfg[1] or "Tab"
        icon = cfg.Icon or cfg[2] or icon
        Condition1 = cfg.Condition or Condition1
    end
    if not CheckCondition(Condition1) then return dummy end
    local theme = self:Theme()
    local IconId1 = ResolveIcon(icon)
    local tab1 = h("TextButton", {
        Name = "Tab", BackgroundColor3 = theme.Card, BackgroundTransparency = 1, BorderSizePixel = 0, AutoButtonColor = false, text = "",
        size = UDim2.fromOffset(TAB_PAD * 2, tab_h), AutomaticSize = Enum.AutomaticSize.None, LayoutOrder = #self.Tabs + 1, ZIndex = 4,
        Children = { Corner(Theme1.Radius.Tile) },
    })
    local Content = h("Frame", {
        Name = "Content", BackgroundTransparency = 1, size = UDim2.fromOffset(TAB_PAD * 2, tab_h),
        AutomaticSize = Enum.AutomaticSize.None, ZIndex = 5,
        Children = {
            h("UIListLayout", {
                FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center,
                HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder,
                Padding = UDim.new(0, TAB_GAP),
            }),
            h("UIPadding", { PaddingLeft = UDim.new(0, TAB_PAD), PaddingRight = UDim.new(0, TAB_PAD) }),
        },
    }, tab1)
    local rail = h("Frame", {
        Name = "Rail", BackgroundTransparency = 1, BorderSizePixel = 0, size = UDim2.fromScale(1, 1), ZIndex = 2,
    }, tab1)
    local TabIcon
    if IconId1 ~= "" then
        TabIcon = kit.icon(Content, IconId1, TAB_ICON, white, { Name = "TabIcon", LayoutOrder = 1, ZIndex = 5, AutomaticSize = Enum.AutomaticSize.None })
    end
    local TabLabel = Tlabel(title, {
        Name = "TabTitle", Font = Enum.Font.GothamBold, TextSize = 15, color = theme.SubText,
        size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.None, LayoutOrder = 2, ZIndex = 5, Parent = Content,
    })
    local function refit() FitTab(tab1, Content, TabLabel, TabIcon ~= nil) end
    refit()
    for _,p in ipairs({ "Text", "Font", "TextSize" }) do
        TabLabel:GetPropertyChangedSignal(p):Connect(refit)
    end
    tab1.Parent = self.TabScroll
    local page1 = NewPage(self)
    local TabObj = setmetatable({}, tabmt)
    TabObj.Window = self
    TabObj.Title = title
    TabObj.Button = tab1
    TabObj.Rail = rail
    TabObj.Shown = "idle"
    TabObj.ScrollFrame = page1
    TabObj.Icon = TabIcon
    TabObj.IconId = IconId1
    TabObj.Label = TabLabel
    TabObj.Sections = {}
    TabObj.SubMenus = {}
    TabObj.Chips = {}
    table.insert(self.Tabs, TabObj)
    self.PageOwner[page1] = TabObj
    local function PaintTabHover(Hovered)
        if TabObj.Shown == "active" then return end
        local CurrentTheme = self:Theme()
        motor.Tween(tab1, {
            BackgroundColor3 = Hovered and CurrentTheme.AccentSoft or CurrentTheme.Card,
            BackgroundTransparency = Hovered and 0.82 or 1,
        }, 0.14, "Quad.Out")
    end
    tab1.MouseEnter:Connect(function() PaintTabHover(true) end)
    tab1.MouseLeave:Connect(function() PaintTabHover(false) end)
    if self.FirstTab then
        self.FirstTab = false
        self:ActivateScroll(page1, tab1, nil, true)
    end
    tab1.Activated:Connect(function()
        self:OpenPage(TabObj:DefaultPage(), tab1)
    end)
    if self.LayoutHeader then task.defer(function() self:LayoutHeader() end) end
    return TabObj
end
function WindowMT:BumpAction()
    self.Stats.actions = self.Stats.actions + 1
end
function WindowMT:TrackActive(info)
    table.insert(self.ActiveFns, info)
    self:ActiveChanged()
    return info
end
function WindowMT:ActiveChanged()
    if self.OnActiveChanged then self:OnActiveChanged() end
end
local function PluralFunctions(count)
    return count .. (count == 1 and " function" or " functions")
end
function WindowMT:IsBulkOffEligible(info)
    return info.BulkOff ~= false
end
function WindowMT:TurnAllOff()
    local Running = {}
    for _,f in ipairs(self.ActiveFns) do
        local NoException, on = pcall(f.Get)
        if NoException and on and self:IsBulkOffEligible(f) then Running[#Running + 1] = f end
    end
    if #Running == 0 then return 0 end
    for _,f in ipairs(Running) do pcall(f.Set, false) end
    self.TurnedOff = Running
    self.Library:Notify({
        Title = "Active Functions", Description = "Turned off " .. PluralFunctions(#Running) .. ".", icon = "power",
        Buttons = { { Text = "Undo", Callback = function() self:RestoreActive() end } },
    }, { Time = 8 })
    self:ActiveChanged()
    return #Running
end
function WindowMT:RestoreActive()
    local list = self.TurnedOff
    self.TurnedOff = nil
    local Restored = 0
    for _,f in ipairs(list or {}) do
        local NoException, on = pcall(f.Get)
        if NoException and not on then
            pcall(f.Set, true)
            Restored = Restored + (1)
        end
    end
    if Restored > 0 then
        self.Library:Notify({ Title = "Active Functions", Description = "Switched " .. PluralFunctions(Restored) .. " back on.", icon = "power" }, { Time = 2 })
    end
    self:ActiveChanged()
    return Restored
end
function WindowMT:Track(Connection)
    if Connection then table.insert(self.Connections, Connection) end
    return Connection
end
function WindowMT:Bind(Signal, fn)
    return self:Track(Signal:Connect(fn))
end
function WindowMT:Cleanup()
    if self.Cleaned then return end
    self.Cleaned = true
    self.Destroyed = true
    self:StopIntro()
    if self.OpenScan then motor.CancelAll(self.OpenScan) end
    if self.Curtain then motor.CancelAll(self.Curtain) end
    for _,h in ipairs(self.CleanupHooks) do pcall(h) end
    self.CleanupHooks = {}
    for _,c in ipairs(self.Connections) do
        pcall(c.Disconnect, c)
    end
    self.Connections = {}
    self.Save:Flush()
    local Windows1 = self.Library.Windows
    for i = #Windows1, 1, -1 do
        if Windows1[i] == self then table.remove(Windows1, i) end
    end
    self:StopPerf()
    if self.Save and self.Save.Flush then pcall(self.Save.Flush, self.Save) end
    if self.Lite then
        local AnyLite = false
        for _,o in ipairs(Windows1) do
            if o.Lite then AnyLite = true end
        end
        motor.Lite = AnyLite
    end
end
function WindowMT:DestroyWithSticker()
    if self.DestroyingWithSticker or not self.Body or not self.Body.Parent then return end
    self.DestroyingWithSticker = true
    local Sticker = h("Frame", {
        Name = "DestroyCrySticker", BackgroundColor3 = Color3.fromRGB(255, 255, 255),
        BackgroundTransparency = 1, BorderSizePixel = 0,
        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -12, 0, -14),
        size = UDim2.fromOffset(44, 44), Rotation = 14, ZIndex = 95, Active = false,
        Children = { Corner(13), Stroke(self:Theme().Accent, 0.2, 1.5) },
    }, self.Body)
    local StickerScale = h("UIScale", { Scale = 0.35 }, Sticker)
    local CryFace = h("TextLabel", {
        Name = "CryingFace", BackgroundTransparency = 1, BorderSizePixel = 0,
        size = UDim2.fromScale(1, 1), text = "😭", Font = Enum.Font.GothamBold,
        TextSize = 28, TextTransparency = 1, TextColor3 = Color3.fromRGB(35, 30, 45),
        TextXAlignment = Enum.TextXAlignment.Center, TextYAlignment = Enum.TextYAlignment.Center,
        ZIndex = 96, Active = false,
    }, Sticker)
    motor.Tween(Sticker, {
        Position = UDim2.new(1, -12, 0, 12), Rotation = -7, BackgroundTransparency = 0,
    }, 0.22, "Back.Out")
    motor.Tween(StickerScale, { Scale = 1 }, 0.22, "Back.Out")
    motor.Tween(CryFace, { TextTransparency = 0 }, 0.12, "Sine.Out")
    task.delay(0.58, function()
        if self.ScreenGui and self.ScreenGui.Parent then self:Destroy() end
    end)
end
function WindowMT:Destroy()
    if self.ScreenGui and self.ScreenGui.Parent then
        self.ScreenGui:Destroy()
    end
    self:Cleanup()
end
function tabmt:LayoutColumns()
    local Window = self.Window
    local Visible = {}
    for _,s in ipairs(self.Sections) do
        if s.Scroll.Visible then table.insert(Visible, s) end
    end
    local gap2 = 18
    local fit1 = math.max(1, math.floor((Window.ContentW + gap2) / (270 + gap2)))
    local Columns = math.min(math.max(#Visible, 1), math.min(3, fit1))
    local Width1 = math.min(math.floor((Window.ContentW - gap2 * (Columns - 1)) / Columns), self.MaxColumn or 440)
    for _,s in ipairs(Visible) do
        s.Scroll.Size = UDim2.new(0, Width1, 1, 0)
    end
end
function tabmt:LayoutAll()
    self:LayoutColumns()
    for _,s in ipairs(self.SubMenus) do s:LayoutColumns() end
end
function tabmt:DefaultPage()
    if self.IsSubMenu then return self.ScrollFrame end
    return self.LastPage or self.ScrollFrame
end
function tabmt:ChipItems()
    local items = {}
    if #self.Sections > 0 then
        items[#items + 1] = { Title = self.Title, IconId = self.IconId, page = self.ScrollFrame }
    end
    for _,s in ipairs(self.SubMenus) do
        items[#items + 1] = { Title = s.Title, IconId = s.IconId, page = s.ScrollFrame }
    end
    return items
end
local CHIP_H, CHIP_BAR, CHIP_PAD, CHIP_GAP, CHIP_ICON, CHIP_MAX = 30, 36, 8, 5, 13, 150
local CHIP_SPACE, CHIP_EDGE, CHIP_TOP, CHIP_GLIDE = 4, 2, 3, 0.36
function tabmt:SnapChipIndicator()
    local ind, chip = self.ChipIndicator, self.ActiveChip
    if not ind then return end
    motor.CancelAll(ind)
    if not chip or chip.Button.Parent == nil then
        ind.Visible = false
        return
    end
    ind.Position = UDim2.fromOffset(chip.X, CHIP_TOP)
    ind.Size = UDim2.fromOffset(chip.W, CHIP_H)
    ind.Visible = true
end
function tabmt:FitChips()
    local Scroll1 = self.SubScroll
    if not Scroll1 then return end
    local x = CHIP_EDGE
    for _,c in ipairs(self.Chips) do
        local label = c.Label
        local Natural = math.ceil(MeasureText(label.Text, label.TextSize, label.Font))
        local Capped = Natural > CHIP_MAX
        local LabelW = Capped and CHIP_MAX or Natural
        local lead = CHIP_PAD + (c.Icon and CHIP_ICON + CHIP_GAP or 0)
        local width = lead + LabelW + CHIP_PAD
        c.X, c.W = x, width
        c.Button.Position = UDim2.fromOffset(x, CHIP_TOP)
        c.Button.Size = UDim2.fromOffset(width, CHIP_H)
        label.Position = UDim2.fromOffset(lead, 0)
        label.Size = UDim2.fromOffset(LabelW, CHIP_H)
        label.TextTruncate = Capped and Enum.TextTruncate.AtEnd or Enum.TextTruncate.None
        x = x + (width + CHIP_SPACE)
    end
    Scroll1.CanvasSize = UDim2.fromOffset(math.max(x - CHIP_SPACE, CHIP_EDGE) + CHIP_EDGE, 0)
    self:SnapChipIndicator()
end
function tabmt:MoveChipIndicator(chip, Instant)
    local ind = self.ChipIndicator
    if not ind or not chip then return end
    local Placed = ind.Visible and self.ActiveChip ~= nil
    self.ActiveChip = chip
    local at, size = UDim2.fromOffset(chip.X, CHIP_TOP), UDim2.fromOffset(chip.W, CHIP_H)
    if Instant or not Placed then
        motor.CancelAll(ind)
        ind.Position = at
        ind.Size = size
        ind.Visible = true
    else
        motor.Tween(ind, { Position = at, size = size }, CHIP_GLIDE, "Quint.Out")
    end
end
function tabmt:PaintChip(chip, state, Instant, Duration)
    if chip.Shown == state and not Instant then return end
    chip.Shown = state
    local th = self.Window:Theme()
    local goal = { TextColor3 = state == "idle" and th.SubText or th.Text }
    if Instant then motor.Set(chip.Label, goal) else motor.Tween(chip.Label, goal, Duration or 0.18, "Quad.Out") end
end
function tabmt:PaintChips(ActivePage, Instant)
    local th = self.Window:Theme()
    if self.ChipIndicator then self.ChipIndicator.BackgroundColor3 = th.AccentSoft end
    for _,c in ipairs(self.Chips) do
        local Active1 = c.Page == ActivePage
        if Active1 then self:MoveChipIndicator(c, Instant) end
        self:PaintChip(c, Active1 and "active" or "idle", Instant)
    end
end
function tabmt:BuildChips()
    local Window = self.Window
    if not self.SubBar then return end
    for _,c in ipairs(self.Chips) do c.Button:Destroy() end
    self.Chips, self.ActiveChip = {}, nil
    local th = Window:Theme()
    for i,_ in ipairs(self:ChipItems()) do
        local btn = h("TextButton", {
            Name = "SubChip", BackgroundColor3 = th.Card, BackgroundTransparency = 1, BorderSizePixel = 0, AutoButtonColor = false, text = "",
            Position = UDim2.fromOffset(CHIP_EDGE, CHIP_TOP), size = UDim2.fromOffset(CHIP_PAD * 2, CHIP_H),
            AutomaticSize = Enum.AutomaticSize.None, ZIndex = 5, Children = { Corner(Theme1.Radius.Chip) },
        }, self.SubScroll)
        local ico
        if item.IconId and item.IconId ~= "" then
            ico = kit.icon(btn, item.IconId, CHIP_ICON, white, {
                Name = "ChipIcon", Position = UDim2.fromOffset(CHIP_PAD, math.floor((CHIP_H - CHIP_ICON) / 2)),
                AutomaticSize = Enum.AutomaticSize.None, ZIndex = 6,
            })
        end
        local label = Tlabel(item.Title, {
            Name = "ChipTitle", Font = Enum.Font.GothamBold, TextSize = 13, color = th.SubText,
            size = UDim2.fromOffset(0, CHIP_H), AutomaticSize = Enum.AutomaticSize.None, ZIndex = 6, Parent = btn,
        })
        local chip = { Button = btn, label = label, icon = ico, page = item.Page, shown = "idle", x = 0, w = 0 }
        table.insert(self.Chips, chip)
        for _,p in ipairs({ "Text", "Font", "TextSize" }) do
            label:GetPropertyChangedSignal(p):Connect(function() self:FitChips() end)
        end
        btn.Activated:Connect(function() Window:OpenPage(chip.Page, self.Button) end)
    end
    self:FitChips()
    self:PaintChips(Window.SearchActiveFrame, true)
end
function tabmt:EnsureSubBar()
    local Window = self.Window
    if self.SubBar then
        self:ShrinkPage(self.ScrollFrame)
        for _,s in ipairs(self.SubMenus) do self:ShrinkPage(s.ScrollFrame) end
        if Window:IsTabActive(self) then self.SubBar.Visible = true end
        return
    end
    self.SubBar = h("Frame", {
        Name = "SubMenuBar", BackgroundTransparency = 1, size = UDim2.new(1, 0, 0, CHIP_BAR), Visible = false, ZIndex = 4,
    }, Window.Container)
    self.SubScroll = h("ScrollingFrame", {
        Name = "Chips", BackgroundTransparency = 1, BorderSizePixel = 0, Active = true, size = UDim2.new(1, 0, 1, 0),
        ScrollBarThickness = 0, ScrollBarImageTransparency = 1, ScrollingDirection = Enum.ScrollingDirection.X,
        AutomaticCanvasSize = Enum.AutomaticSize.None, CanvasSize = UDim2.fromOffset(CHIP_EDGE * 2, 0), ZIndex = 4,
    }, self.SubBar)
    self.ChipIndicator = h("Frame", {
        Name = "ChipIndicator", BackgroundColor3 = Window:Theme().AccentSoft, BorderSizePixel = 0, ZIndex = 4, Visible = false,
        Position = UDim2.fromOffset(CHIP_EDGE, CHIP_TOP), size = UDim2.fromOffset(CHIP_H, CHIP_H),
        AutomaticSize = Enum.AutomaticSize.None, Children = { Corner(Theme1.Radius.Chip) },
    }, self.SubScroll)
    self:ShrinkPage(self.ScrollFrame)
    for _,s in ipairs(self.SubMenus) do self:ShrinkPage(s.ScrollFrame) end
    if Window:IsTabActive(self) then self.SubBar.Visible = true end
end
function tabmt:ShrinkPage(page)
    local Window = self.Window
    Window.PageBase[page] = 46
    page.Size = UDim2.new(1, 0, 1, -46)
    local x = page.Position.X.Offset
    motor.CancelAll(page)
    page.Position = UDim2.new(0, x, 0, 46)
    if x ~= 0 and page.Visible then
        motor.Tween(page, { Position = UDim2.new(0, 0, 0, 46) }, 0.25, "Quint.Out")
    end
end
function tabmt:AddSubMenu(title, icon, Condition1)
    if self.IsSubMenu then return self.Tab:AddSubMenu(title, icon, Condition1) end
    if type(title) == "table" then
        local cfg = title
        title = cfg.Name or cfg.Title or cfg[1] or "Section"
        icon = cfg.Icon or cfg[2] or icon
        Condition1 = cfg.Condition or Condition1
    end
    if not CheckCondition(Condition1) then return dummy end
    local sub = setmetatable({}, tabmt)
    sub.Window = self.Window
    sub.Tab = self
    sub.IsSubMenu = true
    sub.Title = title or "Section"
    sub.FullTitle = self.Title .. " › " .. sub.Title
    sub.Button = self.Button
    sub.ScrollFrame = NewPage(self.Window, "SubMenuPage")
    sub.IconId = ResolveIcon(icon)
    sub.Sections = {}
    sub.SubMenus = {}
    sub.Chips = {}
    table.insert(self.SubMenus, sub)
    self.Window.PageOwner[sub.ScrollFrame] = sub
    self:EnsureSubBar()
    self:BuildChips()
    if #self.Sections == 0 and #self.SubMenus == 1 and self.Window.SearchActiveFrame == self.ScrollFrame then
        self.Window:OpenPage(sub.ScrollFrame, self.Button)
    end
    return sub
end
function tabmt:AddSubSection(title, icon, Condition1)
    return self:AddSubMenu(title, icon, Condition1)
end
function tabmt:AddMenu(title, Condition1)
    if not self.IsSubMenu then return dummy end
    if not self.DirectSection then self.DirectSection = self:AddSection() end
    return self.DirectSection:AddMenu(title, Condition1)
end

function tabmt:AddSection(Condition1)
    if not CheckCondition(Condition1) then return dummy end
    local Window = self.Window
    local theme = Window:Theme()
    local SectionScroll = h("ScrollingFrame", {
        Name = "SectionScroll", BackgroundTransparency = 1, BorderSizePixel = 0, Active = true,
        size = UDim2.new(0, 280, 1, 0), LayoutOrder = #self.Sections + 1, ScrollBarThickness = 0,
        ScrollBarImageColor3 = theme.Line, ScrollBarImageTransparency = 1,
        ScrollingDirection = Enum.ScrollingDirection.Y, AutomaticCanvasSize = Enum.AutomaticSize.Y,
        CanvasSize = UDim2.new(), ElasticBehavior = Enum.ElasticBehavior.WhenScrollable,
    }, self.ScrollFrame)
    local SectionLayout = h("UIListLayout", {
        HorizontalAlignment = Enum.HorizontalAlignment.Left, SortOrder = Enum.SortOrder.LayoutOrder,
        Padding = UDim.new(0, 18),
    }, SectionScroll)
    h("UIPadding", { PaddingTop = UDim.new(0, 2), PaddingRight = UDim.new(0, 10), PaddingBottom = UDim.new(0, 28) }, SectionScroll)
    local SectionObj = setmetatable({}, SectionMT)
    SectionObj.Tab = self
    SectionObj.Window = Window
    SectionObj.Scroll = SectionScroll
    SectionObj.Layout = SectionLayout
    SectionObj.MenuCount = 0
    table.insert(self.Sections, SectionObj)
    self:LayoutColumns()
    local root1 = self.IsSubMenu and self.Tab or self
    if root1.SubBar then root1:BuildChips() end
    return SectionObj
end
function SectionMT:AddMenu(title, Condition1)
    local icon, Description1
    if type(title) == "table" then
        local Config1 = title
        title = Config1.Title or Config1.Name or Config1.Text or "Section"
        icon = Config1.Icon
        Description1 = Config1.Description or Config1.Desc
        if Config1.Condition ~= nil then Condition1 = Config1.Condition end
    end
    if not CheckCondition(Condition1) then return dummy end
    local Window = self.Window
    local theme = Window:Theme()
    self.MenuCount = self.MenuCount + 1
    local SectionStroke = Stroke(theme.Line, 0.72, 1)
    local Section = h("Frame", {
        Name = "Section", BackgroundColor3 = theme.Well, BackgroundTransparency = 0.38,
        BorderSizePixel = 0, size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
        LayoutOrder = self.MenuCount, ClipsDescendants = false,
        Children = {
            Corner(14), SectionStroke,
            h("UIListLayout", {
                HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder,
                Padding = UDim.new(0, 8),
            }),
            Helpers.padding(10, 10, 12, 10),
        },
    }, self.Scroll)
    local HasDescription = type(Description1) == "string" and Description1 ~= ""
    local HeaderHeight = HasDescription and 54 or 38
    local Header1 = h("Frame", {
        Name = "SectionHeader", BackgroundTransparency = 1, BorderSizePixel = 0,
        size = UDim2.new(1, 0, 0, HeaderHeight), LayoutOrder = -1, ZIndex = 3,
    }, Section)
    local IconKey = type(icon) == "string" and string.lower(icon) or nil
    local IconId1 = (IconKey and RemoteIconMapping[IconKey]) or ResolveIcon(icon) or kit.Icons.sliders
    if IconId1 == "" then IconId1 = kit.Icons.sliders end
    local IconTile, IconImage = kit.iconTile(Window, Header1, IconId1, 28, {
        Anchor = Vector2.new(0, 0.5), Position = UDim2.new(0, 0, 0.5, 0),
        fill = theme.AccentSoft, color = theme.AccentLight, Radius = 9, ratio = 0.56,
    })
    local IconGradient = h("UIGradient", {
        Color = ColorSequence.new(theme.AccentSoft, theme.Accent), Rotation = 45,
    }, IconTile)
    local IconStroke = Stroke(theme.AccentLight, 0.78, 1)
    IconStroke.Parent = IconTile
    if IconKey and not RemoteIconMapping[IconKey] and not icon:find("^rbxasset") and not icon:match("^%d+$") then
        PendingSectionIcons[#PendingSectionIcons + 1] = { Name = IconKey, image = IconImage }
        if not RemoteIconsLoaded and not RemoteIconsLoading then LoadRemoteIcons() end
    end
    local SectionTitle = Tlabel(title or "Section", {
        Name = "SectionTitle", Font = Enum.Font.GothamBold, TextSize = 15, color = theme.Text,
        Position = UDim2.new(0, 38, 0, HasDescription and 4 or 0),
        size = UDim2.new(1, -42, 0, HasDescription and 21 or HeaderHeight - 2),
        VAlign = HasDescription and Enum.TextYAlignment.Top or Enum.TextYAlignment.Center,
        Truncate = true, ZIndex = 4, Parent = Header1,
    })
    local DescriptionLabel1
    if HasDescription then
        DescriptionLabel1 = Tlabel(Description1, {
            Name = "SectionDescription", Font = Enum.Font.Gotham, TextSize = 11, color = theme.SubText,
            Position = UDim2.new(0, 38, 0, 25), size = UDim2.new(1, -42, 0, 18),
            Truncate = true, ZIndex = 4, Parent = Header1,
        })
    end
    local Underline = h("Frame", {
        Name = "AccentUnderline", BackgroundColor3 = theme.AccentLight, BackgroundTransparency = 0.48,
        BorderSizePixel = 0, Position = UDim2.new(0, 38, 1, -1), size = UDim2.new(1, -42, 0, 1), ZIndex = 4,
    }, Header1)
    table.insert(Window.ThemeHooks, function()
        if not Section.Parent then return end
        local Current1 = Window:Theme()
        Section.BackgroundColor3 = Current1.Well
        SectionStroke.Color = Current1.Line
        IconTile.BackgroundColor3 = Current1.AccentSoft
        IconGradient.Color = ColorSequence.new(Current1.AccentSoft, Current1.Accent)
        IconStroke.Color = Current1.AccentLight
        IconImage.ImageColor3 = Current1.AccentLight
        SectionTitle.TextColor3 = Current1.Text
        if DescriptionLabel1 then DescriptionLabel1.TextColor3 = Current1.SubText end
        Underline.BackgroundColor3 = Current1.AccentLight
    end)
    local MenuObj = setmetatable({}, MenuMT)
    MenuObj.Section = self
    MenuObj.Window = Window
    MenuObj.Title = title
    MenuObj.Frame = Section
    MenuObj.InnerSection = Section
    return MenuObj
end
function SectionMT:addSubTab(name, Condition1)
    if type(name) == "table" then name = name.Name or name.Title or "SubTab" end
    local sec = self:AddMenu(name or "Main", Condition1)
    return sec
end
local function ResolveSave(self, Savekey)
    if not Savekey then return nil end
    self.Window.Save:RegisterKey(Savekey)
    return self.Window.Save:Get(Savekey, nil)
end
local function RegisterControl1(self, Savekey, Control)
    if Savekey then self.Window.Save:RegisterControl(Savekey, Control) end
end
function MenuMT:addSubMenu(title, Condition1)
    if type(title) == "table" then
        local Config = title
        title = Config.Name or Config.Title or Config.Text or "SubMenu"
        Condition1 = Config.Condition or Condition1
    end
    if not CheckCondition(Condition1) then return dummy end
    local State1 = self.SubMenuState
    if not State1 then
        State1 = { Pages = {} }
        self.SubMenuState = State1
        local Window = self.Window
        local Theme1 = Window:Theme()
        State1.BarStroke = Stroke(Theme1.Line, 0.58, 1)
        State1.Bar = h("Frame", {
            Name = "MenuSubMenuBar", BackgroundColor3 = Theme1.Well, BackgroundTransparency = 0.28,
            BorderSizePixel = 0, size = UDim2.new(1, 0, 0, 36), LayoutOrder = 0, ZIndex = 4,
            Children = { Corner(6), State1.BarStroke },
        }, self.Frame)
        State1.Scroll = h("ScrollingFrame", {
            Name = "MenuSubMenuScroll", BackgroundTransparency = 1, BorderSizePixel = 0, Active = true,
            size = UDim2.new(1, 0, 1, 0), ScrollBarThickness = 0, ScrollBarImageTransparency = 1,
            ScrollingDirection = Enum.ScrollingDirection.X, AutomaticCanvasSize = Enum.AutomaticSize.X,
            CanvasSize = UDim2.new(), ClipsDescendants = true, ZIndex = 5,
            Children = {
                h("UIListLayout", {
                    FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center,
                    HorizontalAlignment = Enum.HorizontalAlignment.Left, SortOrder = Enum.SortOrder.LayoutOrder,
                    Padding = UDim.new(0, 5),
                }),
                Helpers.padding(3, 3, 3, 3),
            },
        }, State1.Bar)
        State1.LayoutTabs = function()
            local Count1 = #State1.Pages
            if Count1 == 0 then return end
            local Scale1 = math.max(Window.UIScale.Scale, 0.01)
            local Available = State1.Scroll.AbsoluteSize.X / Scale1 - 8 - 5 * (Count1 - 1)
            local Width1 = math.clamp(Available / Count1, 104, 196)
            for _,e in ipairs(State1.Pages) do e.Button.Size = UDim2.fromOffset(Width1, 28) end
        end
        State1.Reveal = function(Entry1, Animate)
            local Scroll = State1.Scroll
            local Scale1 = math.max(Window.UIScale.Scale, 0.01)
            local left1 = (Entry1.Button.AbsolutePosition.X - Scroll.AbsolutePosition.X) / Scale1
            local Width1 = Entry1.Button.AbsoluteSize.X / Scale1
            local view1 = Scroll.AbsoluteSize.X / Scale1
            local Current = Scroll.CanvasPosition.X
            local Target = Current
            if left1 < 0 then Target = math.max(0, Current + left1)
            elseif left1 + Width1 > view1 then Target = math.max(0, Current + left1 + Width1 - view1) end
            if math.abs(Target - Current) > 0.5 then
                motor.CancelAll(Scroll)
                if Animate then
                    motor.Tween(Scroll, { CanvasPosition = Vector2.new(Target, 0) }, 0.2, "Quad.Out")
                else
                    Scroll.CanvasPosition = Vector2.new(Target, 0)
                end
            end
        end
        State1.Select = function(Active, Animate)
            if not Active then return end
            local Previous = State1.Active
            State1.Active = Active
            local CurrentTheme = Window:Theme()
            for _,e in ipairs(State1.Pages) do
                local IsActive = e == Active
                e.Page.Visible = IsActive
                motor.CancelAll(e.Scale)
                if IsActive and Animate and Previous ~= Active then
                    e.Scale.Scale = 0.975
                    motor.Tween(e.Scale, { Scale = 1 }, Window.Lite and 0.16 or 0.24, "Quint.Out")
                else
                    e.Scale.Scale = 1
                end
                local BackgroundTransparency = IsActive and 0.08 or 1
                local BackgroundColor = IsActive and CurrentTheme.AccentSoft or CurrentTheme.Card
                local TextColor = IsActive and CurrentTheme.Text or CurrentTheme.SubText
                if Animate then
                    motor.Tween(e.Button, {
                        BackgroundColor3 = BackgroundColor, BackgroundTransparency = BackgroundTransparency,
                        TextColor3 = TextColor,
                    }, 0.18, "Quad.Out")
                else
                    motor.Set(e.Button, {
                        BackgroundColor3 = BackgroundColor, BackgroundTransparency = BackgroundTransparency,
                        TextColor3 = TextColor,
                    })
                end
            end
            State1.Reveal(Active, Animate)
        end
        State1.Bar:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
            State1.LayoutTabs()
            if State1.Active then State1.Reveal(State1.Active, false) end
        end)
        table.insert(Window.ThemeHooks, function()
            if not self.Frame.Parent then return end
            local CurrentTheme = Window:Theme()
            State1.Select(State1.Active, false)
            State1.Bar.BackgroundColor3 = CurrentTheme.Well
            State1.BarStroke.Color = CurrentTheme.Line
        end)
    end
    local IsFirst = #State1.Pages == 0
    local page1 = h("Frame", {
        Name = "MenuSubPage", BackgroundTransparency = 1, size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = #State1.Pages + 1, Visible = IsFirst,
        Children = { Helpers.listLayout(8, false, Enum.HorizontalAlignment.Left) },
    }, self.Frame)
    local PageScale = h("UIScale", { Scale = 1 }, page1)
    local Button = h("TextButton", {
        Name = "MenuSubTab", BackgroundColor3 = self.Window:Theme().Card, BackgroundTransparency = 1,
        BorderSizePixel = 0, AutoButtonColor = false, text = title, TextColor3 = self.Window:Theme().SubText,
        Font = Enum.Font.GothamBold, TextSize = 12, size = UDim2.fromOffset(120, 28),
        AutomaticSize = Enum.AutomaticSize.None, TextTruncate = Enum.TextTruncate.AtEnd,
        LayoutOrder = #State1.Pages + 1, ZIndex = 6,
        Children = { Corner(5), Helpers.padding(8, 0, 8, 0) },
    }, State1.Scroll)
    local Entry1 = { Page = page1, Button = Button, title = title, scale = PageScale }
    table.insert(State1.Pages, Entry1)
    State1.LayoutTabs()
    Button.Activated:Connect(function() State1.Select(Entry1, true) end)
    Button.MouseEnter:Connect(function()
        if State1.Active ~= Entry1 then motor.Tween(Button, { BackgroundTransparency = 0.72 }, 0.14, "Quad.Out") end
    end)
    Button.MouseLeave:Connect(function()
        if State1.Active ~= Entry1 then motor.Tween(Button, { BackgroundTransparency = 1 }, 0.14, "Quad.Out") end
    end)
    if IsFirst then
        for _,c in ipairs(self.Frame:GetChildren()) do
            if c:IsA("GuiObject") and c ~= State1.Bar and c ~= page1 and c.Name ~= "SectionHeader" then
                c.Parent = page1
            end
        end
        State1.Select(Entry1, false)
        self.InnerSection = page1
        self.SubMenuSelect = function() State1.Select(State1.Pages[1], false) end
        for _,e in ipairs(self.Window.SearchRegistry) do
            if e.sectionFrame == self.Frame then e.SubMenuSelect = self.SubMenuSelect end
        end
    end
    local SubMenu = setmetatable({}, MenuMT)
    SubMenu.Section = self.Section
    SubMenu.Window = self.Window
    SubMenu.Title = self.Title .. " / " .. title
    SubMenu.Frame = self.Frame
    SubMenu.InnerSection = page1
    SubMenu.SubMenuSelect = function() State1.Select(Entry1, false) end
    return SubMenu
end
function MenuMT:AddServerBrowser(Config1)
    Config1 = type(Config1) == "table" and Config1 or {}
    local Window = self.Window
    local theme = Window:Theme()
    local Columns1 = Config1.Columns or {
        { Key = "Event", title = "Event" },
        { Key = "Item", title = "Item" },
        { Key = "Players", title = "Players" },
        { Key = "Seen", title = "Seen" },
        { Key = "Job", title = "Job" },
    }
    local count = math.max(1, #Columns1)
    local Height1 = math.max(220, tonumber(Config1.Height) or 360)
    local frame = kit.card(Window, self.InnerSection, { Name = "ServerBrowser", Height = Height1, clip = true })
    Window:RegisterSearchable(frame, Config1.Title or "Server Browser", self, UDim2.fromOffset(18, 19))
    kit.text(Window, Config1.Title or "Server Browser", "Head", {
        Position = UDim2.fromOffset(40, 8), size = UDim2.new(1, -52, 0, 22), Parent = frame, ZIndex = 3,
    })
    local Status1 = kit.text(Window, "", "Sub", {
        Name = "ServerStatus", Position = UDim2.fromOffset(12, 33),
        size = UDim2.new(1, -108, 0, 18), Truncate = true, Parent = frame, ZIndex = 3,
    })
    local Refresh1 = h("TextButton", {
        Name = "Refresh", BackgroundColor3 = theme.Tile, BorderSizePixel = 0,
        Position = UDim2.new(1, -92, 0, 27), size = UDim2.fromOffset(80, 28),
        text = Config1.RefreshText or "Refresh", TextColor3 = theme.Text, Font = Enum.Font.GothamBold,
        TextSize = 12, AutoButtonColor = false, ZIndex = 3, Children = { Corner(8) },
    }, frame)
    RegisterTranslatable(Refresh1, Config1.RefreshText or "Refresh")
    local Search1 = h("TextBox", {
        Name = "ServerFilter", BackgroundColor3 = theme.Well, BorderSizePixel = 0,
        Position = UDim2.fromOffset(12, 60), size = UDim2.new(1, -24, 0, 36),
        text = "", PlaceholderText = Config1.Placeholder or "Filter servers...", ClearTextOnFocus = false,
        Font = Enum.Font.Gotham, TextSize = 13, TextColor3 = theme.Text, PlaceholderColor3 = theme.Mute,
        TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3,
        Children = { Corner(8), h("UIPadding", { PaddingLeft = UDim.new(0, 12) }) },
    }, frame)
    local Header1 = h("Frame", {
        Name = "ServerHeader", BackgroundTransparency = 1, BorderSizePixel = 0,
        Position = UDim2.fromOffset(12, 102), size = UDim2.new(1, -24, 0, 25), ZIndex = 2,
    }, frame)
    local Usable = 0.78
    for i,c in ipairs(Columns1) do
        kit.text(Window, tostring(c.Title or c.Key or ""), "Cap", {
            Position = UDim2.new((i - 1) * Usable / count, 8, 0, 0),
            size = UDim2.new(Usable / count, -8, 1, 0), Truncate = true, Parent = Header1, ZIndex = 3,
        })
    end
    local list = h("ScrollingFrame", {
        Name = "ServerRows", BackgroundTransparency = 1, BorderSizePixel = 0,
        Position = UDim2.fromOffset(12, 129), size = UDim2.new(1, -24, 1, -141),
        CanvasSize = UDim2.fromOffset(0, 0), AutomaticCanvasSize = Enum.AutomaticSize.None,
        ScrollingDirection = Enum.ScrollingDirection.Y, ScrollBarThickness = 3, ZIndex = 2,
    }, frame)
    local empty = kit.text(Window, "", "Sub", {
        Name = "ServerEmpty", Position = UDim2.new(0, 18, 0, 150), size = UDim2.new(1, -36, 0, 50),
        Wrapped = true, Align = Enum.TextXAlignment.Center, Parent = frame, ZIndex = 3,
    })
    local Browser = { Frame = frame, SearchBox = Search1, rows = {}, OnJoin = Config1.OnJoin, OnRefresh = Config1.OnRefresh }
    local drawn = {}
    local Revision, Destroyed1, Loading, Joining, RefreshError, JoinError = 0, false, false, nil, false, false
    local MaxRows1 = math.max(1, math.floor(tonumber(Config1.MaxRows) or 100))
    local function Render()
        if Destroyed1 or not frame.Parent then return end
        for _,r in ipairs(drawn) do r:Destroy() end
        drawn = {}
        local query = string.lower(Search1.Text or "")
        local Visible1, Matched = 0, 0
        for _,d in ipairs(Browser.Rows) do
            if type(data) == "table" then
                local parts = {}
                for i,c in ipairs(Columns1) do
                    local value = data[c.Key]
                    parts[i] = value == nil and "" or tostring(value)
                end
                if query == "" or string.find(string.lower(table.concat(parts, " ")), query, 1, true) then
                    Matched = Matched + (1)
                    if Visible1 < MaxRows1 then
                        local index = Visible1
                        Visible1 = Visible1 + (1)
                        local row = h("Frame", {
                            Name = "ServerRow", BackgroundColor3 = theme.Well, BorderSizePixel = 0,
                            Position = UDim2.fromOffset(0, index * 48), size = UDim2.new(1, -4, 0, 42), ZIndex = 2,
                            Children = { Corner(8) },
                        }, list)
                        drawn[#drawn + 1] = row
                        for i,v in ipairs(parts) do
                            kit.plain(Window, v, "Small", {
                                Position = UDim2.new((i - 1) * Usable / count, 8, 0, 0),
                                size = UDim2.new(Usable / count, -8, 1, 0), Truncate = true, Parent = row, ZIndex = 3,
                            })
                        end
                        local join = h("TextButton", {
                            Name = "Join", BackgroundColor3 = theme.Accent, BorderSizePixel = 0,
                            Position = UDim2.new(Usable, 2, 0, 5), size = UDim2.new(1 - Usable, -8, 0, 32),
                            text = Joining == d and "Joining..." or (Config1.JoinText or "Join"), TextColor3 = theme.OnAccent,
                            Font = Enum.Font.GothamBold, TextSize = 12, AutoButtonColor = false, ZIndex = 3,
                            Children = { Corner(7) },
                        }, row)
                        RegisterTranslatable(join, join.Text)
                        kit.ripple(join)
                        join.Activated:Connect(function()
                            if Destroyed1 or Joining or type(Browser.OnJoin) ~= "function" then return end
                            Joining, JoinError = d, false
                            Render()
                            task.spawn(function()
                                local NoException, Result = pcall(Browser.OnJoin, d)
                                if not NoException then warn("[Server Browser Join] " .. tostring(Result)) end
                                JoinError = not NoException or Result == false
                                Joining = nil
                                if not Destroyed1 and frame.Parent then Render() end
                            end)
                        end)
                    end
                end
            end
        end
        list.CanvasSize = UDim2.fromOffset(0, Visible1 * 48)
        local Summary = Loading and "Refreshing servers..." or (RefreshError and "Refresh failed. Try again." or (JoinError and "Join failed. Try again." or string.format("%d / %d servers", Visible1, #Browser.Rows)))
        if not Loading and not RefreshError and not JoinError and Matched > Visible1 then Summary = string.format("%d / %d matches", Visible1, Matched) end
        TranslatedText(Status1, Summary)
        empty.Visible = Visible1 == 0
        if Visible1 == 0 then
            TranslatedText(empty, Loading and "Looking for servers..." or (RefreshError and "Could not refresh servers. Try again." or (query ~= "" and "No servers match your search." or "No servers available yet. Refresh to check for servers.")))
        end
        TranslatedText(Refresh1, Loading and "Loading..." or (Config1.RefreshText or "Refresh"))
    end
    function Browser:SetRows(rows)
        if Destroyed1 then return end
        Revision = Revision + (1)
        Loading, RefreshError, JoinError = false, false, false
        self.Rows = type(rows) == "table" and rows or {}
        Render()
    end
    function Browser:Refresh()
        if Destroyed1 or type(self.OnRefresh) ~= "function" then return end
        Revision = Revision + (1)
        local RequestRevision = Revision
        Loading, RefreshError = true, false
        Render()
        task.spawn(function()
            local NoException, rows = pcall(self.OnRefresh, self)
            if Destroyed1 or not frame.Parent or Revision ~= RequestRevision then return end
            Loading = false
            if not NoException then
                RefreshError = true
                warn("[Server Browser Refresh] " .. tostring(rows))
                Render()
            elseif type(rows) == "table" then self:SetRows(rows)
            else Render() end
        end)
    end
    function Browser:Destroy()
        if Destroyed1 then return end
        Destroyed1 = true
        Revision = Revision + (1)
        frame:Destroy()
    end
    Refresh1.Activated:Connect(function() Browser:Refresh() end)
    Search1:GetPropertyChangedSignal("Text"):Connect(Render)
    Browser:SetRows(Config1.Rows)
    return Browser
end
MenuMT.addServerBrowser = MenuMT.AddServerBrowser
function MenuMT:addButton(title, Callback1, opts)
    if type(title) == "table" then
        local cfg = title
        title = cfg.Name or cfg.Title or cfg.Text or "Button"
        Callback1 = cfg.Callback or cfg.Function or Callback1
        opts = cfg
    end
    opts = opts or {}
    Callback1 = Callback1 or function() end
    if not CheckCondition(opts.Condition) then return dummy end
    local Window = self.Window
    local theme = Window:Theme()
    local IconId1 = ResolveIcon(opts.Icon)
    local MainButton = kit.card(Window, self.InnerSection, {
        Button = true, name = "Button", Height = IconId1 ~= "" and 58 or 48, auto = type(opts.Description or opts.Desc) == "string" and (opts.Description or opts.Desc) ~= "",
    })
    Window:RegisterSearchable(MainButton, title, self)
    local left = 16
    if IconId1 ~= "" then
        kit.iconTile(Window, MainButton, IconId1, 36, { Anchor = Vector2.new(0, 0.5), Position = UDim2.new(0, 14, 0.5, 0) })
        left = 62
    end
    kit.cardText(Window, MainButton, title, opts.Description or opts.Desc, { Left = left, right = 52 })
    local Arrow1 = kit.icon(MainButton, kit.Icons.right, 16, theme.AccentLight, {
        AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -16, 0.5, 0), ZIndex = 3,
    })
    kit.ripple(MainButton)
    MainButton.MouseEnter:Connect(function()
        motor.Tween(Arrow1, { Position = UDim2.new(1, -12, 0.5, 0) }, 0.2, "Quint.Out")
    end)
    MainButton.MouseLeave:Connect(function()
        motor.Tween(Arrow1, { Position = UDim2.new(1, -16, 0.5, 0) }, 0.24, "Quint.Out")
    end)
    MainButton.Activated:Connect(function()
        Window:BumpAction()
        motor.Tween(Arrow1, { Position = UDim2.new(1, -7, 0.5, 0) }, 0.08, "Quad.Out", function()
            motor.Tween(Arrow1, { Position = UDim2.new(1, -12, 0.5, 0) }, 0.2, "Back.Out")
        end)
        pcall(Callback1)
    end)
    return MainButton
end
function MenuMT:addToggle(title, Default1, Callback1, opts)
    if type(title) == "table" then
        local cfg = title
        title = cfg.Name or cfg.Title or cfg.Text or "Toggle"
        Default1 = (cfg.Default ~= nil and cfg.Default) or (cfg.Value ~= nil and cfg.Value) or Default1
        Callback1 = cfg.Callback or cfg.Function or Callback1
        opts = cfg
    end
    opts = opts or {}
    Callback1 = Callback1 or function() end
    Default1 = Default1 or false
    if not CheckCondition(opts.Condition) then return dummy end
    local Window = self.Window
    local Savekey = opts.Flag or opts.SaveKey or opts.savekey
    local saved = ResolveSave(self, Savekey)
    if saved ~= nil then Default1 = saved end
    local ToggleState = Default1
    local Description1 = opts.Description or opts.Desc
    local IconId1 = ResolveIcon(opts.Icon)
    local row = kit.toggleRow(Window, self.InnerSection, {
        Name = "Toggle", Title = title, Description = Description1, Icon = IconId1 ~= "" and IconId1 or nil, State = ToggleState,
    })
    local ToggleFrame, Switch = row.Frame, row.Switch
    local entry = Window:RegisterSearchable(ToggleFrame, title, self)
    local SubFrames = {}
    local function UpdateSubVisibility()
        for _,s in ipairs(SubFrames) do
            if s.Optional then s.Frame.Visible = ToggleState end
            if s.SetInteractable then s.SetInteractable(ToggleState) end
        end
    end
    local function UpdateToggle(FireCallback1)
        Switch.Set(ToggleState)
        if Savekey then Window.Save:ElementSave(Savekey, ToggleState) end
        if FireCallback1 ~= false then pcall(Callback1, ToggleState) end
        UpdateSubVisibility()
        Window:ActiveChanged()
    end
    RegisterControl1(self, Savekey, {
        Type = "Toggle", Default = Default1,
        Set = function(state, FireCb1)
            ToggleState = state == true
            UpdateToggle(FireCb1)
        end,
        Get = function() return ToggleState end,
    })
    local SubList = opts.SubToggles or opts.subtoggles
    local SubCount1 = (type(SubList) == "table") and #SubList or 0
    Window:TrackActive({
        Title = title, entry = entry, BulkOff = opts.BulkOff ~= false,
        Multi = SubCount1 > 0, SubCount = SubCount1,
        Get = function() return ToggleState end,
        Set = function(on)
            ToggleState = on == true
            UpdateToggle()
        end,
    })
    UpdateToggle()
    ToggleFrame.Activated:Connect(function()
        Window:BumpAction()
        ToggleState = not ToggleState
        UpdateToggle()
    end)
    local Subtoggles = opts.SubToggles or opts.subtoggles
    if type(Subtoggles) == "table" then
        local OriginName = Savekey or title:lower():gsub("%s+", "")
        for i,s in ipairs(Subtoggles) do
            local SubTitle = s.Title or s[1] or "Sub Toggle"
            local SubDefault = s.Default or s[2] or false
            local SubCallback = s.Callback or s[3] or function() end
            local SubSaveKey = s.Flag or s.SaveKey or s.savekey or (OriginName .. "_sub" .. i)
            local IsOptional = s.Optional == true
            local SubSaved = ResolveSave(self, SubSaveKey)
            if SubSaved ~= nil then SubDefault = SubSaved end
            local Holder = h("Frame", {
                Name = "SubToggleHolder", BackgroundTransparency = 1, BorderSizePixel = 0, size = UDim2.new(1, 0, 0, 0),
                AutomaticSize = Enum.AutomaticSize.Y, Visible = not IsOptional or ToggleState,
                Children = { Helpers.padding(0, 0, 4, 16) },
            }, self.InnerSection)
            local SubRow = kit.toggleRow(Window, Holder, {
                Name = "SubToggle", Title = SubTitle, State = SubDefault, Visible = not IsOptional or ToggleState, Height = 48,
            })
            local SubFrame, SubSwitch = SubRow.Frame, SubRow.Switch
            SubFrame:GetPropertyChangedSignal("Visible"):Connect(function() Holder.Visible = SubFrame.Visible end)
            SubFrame.Active = ToggleState
            Window:RegisterSearchable(SubFrame, SubTitle .. " (" .. title .. ")", self)
            local SubState = SubDefault
            local function UpdateSub(FireCallback)
                SubSwitch.Set(SubState)
                Window.Save:ElementSave(SubSaveKey, SubState)
                if FireCallback ~= false then pcall(SubCallback, SubState) end
            end
            RegisterControl1(self, SubSaveKey, {
                Type = "SubToggle", Default = s.Default or s[2] or false,
                Set = function(State1, FireCb)
                    SubState = State1 == true
                    UpdateSub(FireCb)
                end,
                Get = function() return SubState end,
            })
            local function SetInteractable(Enabled, Animate)
                SubFrame.Active = Enabled
                SubRow.SetEnabled(Enabled, Animate)
            end
            SubFrame.Activated:Connect(function()
                if not ToggleState then return end
                Window:BumpAction()
                SubState = not SubState
                UpdateSub()
            end)
            UpdateSub()
            SetInteractable(ToggleState, false)
            table.insert(SubFrames, { Frame = SubFrame, Optional = IsOptional, SetInteractable = SetInteractable })
        end
    end
    return {
        Update = function(state) ToggleState = state UpdateToggle() end,
        Get = function() return ToggleState end,
        frame = ToggleFrame,
    }
end
function MenuMT:addSlider(title, min, max, Default1, Callback1, opts)
    if type(title) == "table" then
        local cfg = title
        title = cfg.Name or cfg.Title or cfg.Text or "Slider"
        min = cfg.Min or cfg.Minimum or min
        max = cfg.Max or cfg.Maximum or max
        Default1 = (cfg.Default ~= nil and cfg.Default) or (cfg.Value ~= nil and cfg.Value) or Default1
        Callback1 = cfg.Callback or cfg.Function or Callback1
        opts = cfg
    end
    opts = opts or {}
    Callback1 = Callback1 or function() end
    min = min or 0
    max = max or 100
    local step = opts.Step or opts.Increment or opts.Precise or 1
    if not CheckCondition(opts.Condition) then return dummy end
    local Savekey = opts.Flag or opts.SaveKey or opts.savekey
    local saved = ResolveSave(self, Savekey)
    if saved ~= nil then Default1 = saved end
    Default1 = math.clamp(Default1 or min, min, max)
    local StepStr = tostring(step)
    local Decimal = select(2, StepStr:find("%.")) and #StepStr - StepStr:find("%.") or 0
    local FormatString = "%." .. Decimal .. "f"
    local span = math.max(max - min, 1e-9)
    local function round(val) return math.floor(val / step + 0.5) * step end
    local Window = self.Window
    local ui
    ui = kit.slider(Window, self.InnerSection, {
        Name = "Slider", title = title, text = string.format(FormatString, Default1), ratio = (Default1 - min) / span,
        OnInput = function(ratio, final)
            if not final then ui.Set(round(min + (max - min) * ratio), false) end
        end,
    })
    local SliderFrame, ValueCount = ui.Frame, ui.Value
    Window:RegisterSearchable(SliderFrame, title, self)
    local function SetSlider(value, Animate1, FireCallback1)
        ui.Show((value - min) / span, Animate1)
        ui.SetValueText(string.format(FormatString, value), true)
        if Savekey then Window.Save:ElementSave(Savekey, value) end
        if FireCallback1 ~= false then pcall(Callback1, value) end
    end
    ui.Set = SetSlider
    SetSlider(Default1, false)
    ValueCount.FocusLost:Connect(function()
        local val = tonumber(ValueCount.Text)
        if val then SetSlider(round(math.clamp(val, min, max)), true)
        else SetSlider(Default1, true) end
    end)
    RegisterControl1(self, Savekey, {
        Type = "Slider", Default = Default1,
        Set = function(val, FireCb1)
            val = tonumber(val) or Default1
            val = math.clamp(val, min, max)
            SetSlider(val, true, FireCb1)
        end,
        Get = function() return tonumber(ValueCount.Text) or Default1 end,
    })
    return {
        Set = function(v) SetSlider(round(math.clamp(v, min, max)), true) end,
        Get = function() return tonumber(ValueCount.Text) or Default1 end,
        frame = SliderFrame,
    }
end
function MenuMT:addDropdown(title, Default1, Options1, Callback1, opts)
    if type(title) == "table" then
        local cfg = title
        title = cfg.Name or cfg.Title or cfg.Text or "Dropdown"
        Default1 = (cfg.Default ~= nil and cfg.Default) or (cfg.Value ~= nil and cfg.Value) or Default1
        Options1 = cfg.Options or cfg.Values or Options1
        Callback1 = cfg.Callback or cfg.Function or Callback1
        opts = cfg
    end
    opts = opts or {}
    Default1 = Default1 or 1
    Options1 = Options1 or {}
    Callback1 = Callback1 or function() end
    local OptionIndex = {}
    local function RebuildOptionIndex()
        table.clear(OptionIndex)
        for i,v in ipairs(Options1) do
            local ValueType = type(v)

            if ValueType == "string" or ValueType == "boolean" or (ValueType == "number" and v == v) then
                if OptionIndex[v] == nil then OptionIndex[v] = i end
            end
        end
    end
    local function FindOption(Value1)
        local ValueType = type(Value1)
        if ValueType == "string" or ValueType == "boolean" or (ValueType == "number" and Value1 == Value1) then
            local Indexed = OptionIndex[Value1]
            if Indexed and Options1[Indexed] == Value1 then return Indexed end
        end

        local found = table.find(Options1, Value1)
        if found then RebuildOptionIndex() end
        return found
    end
    RebuildOptionIndex()
    local Multimode1 = opts.Multi or opts.Multimode or opts.multimode or false
    if not CheckCondition(opts.Condition) then return dummy end
    local Savekey = opts.Flag or opts.SaveKey or opts.savekey
    local saved = ResolveSave(self, Savekey)
    if saved ~= nil then Default1 = saved end
    local SelectedIndices, SelectedIndexSet = {}, {}
    local function AddIndex(i)
        if not SelectedIndexSet[i] then
            SelectedIndexSet[i] = true
            table.insert(SelectedIndices, i)
        end
    end
    local function RemoveIndex(i)
        if not SelectedIndexSet[i] then return end
        SelectedIndexSet[i] = nil
        for k,v in ipairs(SelectedIndices) do
            if v == i then table.remove(SelectedIndices, k) return end
        end
    end
    local function ClearSelection()
        table.clear(SelectedIndices)
        table.clear(SelectedIndexSet)
    end
    local function SelectedValues()
        local t = {}
        for _,i in ipairs(SelectedIndices) do t[#t + 1] = Options1[i] end
        return t
    end
    local function FormatSelection(Selected, limit)
        limit = limit or 2
        if #Selected == 0 then return "None"
        elseif #Selected <= limit then return table.concat(Selected, ", ")
        else
            local shown = {}
            for i = 1, limit do shown[i] = Selected[i] end
            return table.concat(shown, ", ") .. "  +" .. (#Selected - limit)
        end
    end
    local function SetAdd(val)
        if #Options1 < 1 then return end
        local idx = type(val) == "number" and math.clamp(val, 1, #Options1) or type(val) == "string" and FindOption(val)
        if idx then AddIndex(idx) end
    end
    local function InitializeSelection()
        if Multimode1 then
            if typeof(Default1) == "table" then
                for _,v in ipairs(Default1) do SetAdd(v) end
            else
                SetAdd(Default1)
            end
        else
            SetAdd(Default1)
        end
        if #SelectedIndices == 0 and #Options1 > 0 then AddIndex(1) end
    end
    InitializeSelection()
    local Window = self.Window
    local theme = Window:Theme()
    local head1, row1, gap1, DIALOG_W, DIALOG_H = 50, 38, 2, 380, 460
    local DropdownFrame = kit.card(Window, self.InnerSection, { Name = "DropdownCard", Height = head1 })
    local Header = h("TextButton", {
        Name = "Dropdown", BackgroundTransparency = 1, text = "", AutoButtonColor = false,
        size = UDim2.new(1, 0, 0, head1), ZIndex = 2, Children = { Corner(Theme1.Radius.Card) },
    }, DropdownFrame)
    Window:RegisterSearchable(DropdownFrame, title, self)
    local function Summary()
        if Multimode1 then return FormatSelection(SelectedValues(), 2) end
        return Options1[SelectedIndices[1]] or "None"
    end
    kit.text(Window, title, "Head", {
        Position = UDim2.fromOffset(16, 0), size = UDim2.new(1, -206, 1, 0), Truncate = true, ZIndex = 3, Parent = Header,
    })
    local SelectedBox = kit.chipBox(Window, Header, {
        Name = "SelectedBox", Anchor = Vector2.new(1, 0.5), Position = UDim2.new(1, -16, 0.5, 0), size = UDim2.fromOffset(158, 30),
    })
    local SelectedText = Helpers.label(Summary(), {
        Position = UDim2.fromOffset(12, 0), size = UDim2.new(1, -38, 1, 0), Font = Enum.Font.GothamBold,
        TextSize = 13, color = theme.AccentLight, Truncate = true, ZIndex = 4, Parent = SelectedBox,
    })
    kit.icon(SelectedBox, kit.Icons.chevrons, 14, theme.SubText, {
        Name = "Chevron", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), ZIndex = 4,
    })
    local Searchable = opts.Search == true or (opts.Search ~= false and #Options1 > 7)
    local rows, RowsDirty = {}, true
    local SearchBox, list1, Empty1
    local FilterText = ""
    local OpenDlg, CloseDlg, IsDlgOpen
    local CloseFn = function() end
    local function Selected(i) return SelectedIndexSet[i] == true end
    local function ListMax()
        local avail = math.min(DIALOG_H, math.max(Window.BaseH - 24, 240))
        return math.max(row1 * 3, avail - 111 - (Searchable and 46 or 0) - (Multimode1 and 42 or 0))
    end
    local function PaintRow(row, Animate1)
        local th = Window:Theme()
        local sel = Selected(row.Index)
        local fill = {
            BackgroundColor3 = sel and th.AccentSoft or th.Tile,
            BackgroundTransparency = sel and (Multimode1 and 0.5 or 0.68) or 1,
        }
        local text = { TextColor3 = sel and th.Text or th.SubText }
        local CheckBadge1 = row.CheckBadge and {
            BackgroundColor3 = th.AccentSoft,
            BackgroundTransparency = sel and 0.55 or 1,
        }
        local CheckBadgeStroke1 = row.CheckBadgeStroke and {
            Color = th.AccentLight,
            Transparency = sel and 0.6 or 1,
        }
        row.Label.Font = sel and Enum.Font.GothamBold or Enum.Font.GothamMedium
        local BoxFill1 = row.BoxFill and {
            BackgroundColor3 = sel and th.Accent or th.Well,
            BackgroundTransparency = sel and 0 or 1,
        }
        local BoxStroke1 = row.BoxStroke and {
            Color = sel and th.AccentLight or th.Line,
            Transparency = sel and 0.08 or 0.24,
        }
        if Animate1 == false then
            motor.Set(row.Item, fill)
            motor.Set(row.Label, text)
            if BoxFill1 then motor.Set(row.BoxFill, BoxFill1) end
            if BoxStroke1 then motor.Set(row.BoxStroke, BoxStroke1) end
            if CheckBadge1 then motor.Set(row.CheckBadge, CheckBadge1) end
            if CheckBadgeStroke1 then motor.Set(row.CheckBadgeStroke, CheckBadgeStroke1) end
        else
            motor.Tween(row.Item, fill, 0.14, "Quad.Out")
            motor.Tween(row.Label, text, 0.14, "Quad.Out")
            if BoxFill1 then motor.Tween(row.BoxFill, BoxFill1, 0.14, "Quad.Out") end
            if BoxStroke1 then motor.Tween(row.BoxStroke, BoxStroke1, 0.14, "Quad.Out") end
            if CheckBadge1 then motor.Tween(row.CheckBadge, CheckBadge1, 0.14, "Quad.Out") end
            if CheckBadgeStroke1 then motor.Tween(row.CheckBadgeStroke, CheckBadgeStroke1, 0.14, "Quad.Out") end
        end
        if row.CheckBadge then row.CheckBadge.Visible = sel end
        if row.BoxFill then row.BoxFill.Visible = true end
        if row.Box then row.Check.ImageColor3 = th.OnAccent end
        if row.Check.Visible ~= sel then
            row.Check.Visible = sel
            if sel and Animate1 ~= false then
                local full = row.Check.Size
                row.Check.Size = UDim2.fromOffset(6, 6)
                motor.Tween(row.Check, { Size = full }, 0.22, "Back.Out")
            end
        end
    end
    local function PaintAll(Animate1)
        for _,r in ipairs(rows) do PaintRow(r, Animate1) end
    end
    local function ApplyFilter()
        if not list1 then return end
        local query = string.lower(FilterText)
        local shown = 0
        for _,r in ipairs(rows) do
            local match = query == "" or string.find(r.Key, query, 1, true) ~= nil
            r.Item.Visible = match
            if match then shown = shown + (1) end
        end
        Empty1.Visible = shown == 0
        Empty1.Text = #Options1 == 0 and "No options" or "No matches"
        local total = shown == 0 and 44 or shown * (row1 + gap1) - gap1
        list1.CanvasSize = UDim2.fromOffset(0, total)
        list1.Size = UDim2.new(1, 0, 0, math.min(total, ListMax()))
    end
    local function PersistAndTell(value)
        if Savekey then Window.Save:ElementSave(Savekey, value) end
        pcall(Callback1, value)
    end
    local function BuildRow(i, val)
        local th = Window:Theme()
        local sel0 = Selected(i)
        local ItemChildren = { Corner(10) }
        local item1 = h("TextButton", {
            Name = "Item_" .. i, BackgroundColor3 = sel0 and th.AccentSoft or th.Tile,
            BackgroundTransparency = sel0 and (Multimode1 and 0.5 or 0.68) or 1,
            BorderSizePixel = 0, AutoButtonColor = false, text = "", size = UDim2.new(1, -12, 0, row1), LayoutOrder = i, ZIndex = 4,
            Children = ItemChildren,
        }, list1)
        local LabelX = Multimode1 and 44 or 16
        local base = UDim2.new(0, LabelX, 0, 0)
        local ItemLabel = Helpers.label(tostring(val), {
            Name = "Label", Position = base, size = UDim2.new(1, -(LabelX + 44), 1, 0),
            Font = sel0 and Enum.Font.GothamBold or Enum.Font.GothamMedium, TextSize = 14,
            color = sel0 and th.Text or th.SubText, Truncate = true, ZIndex = 5, Parent = item1,
        })
        local row = {
            Index = i, item = item1, label = ItemLabel, base = base, key = string.lower(tostring(val)),
        }
        if Multimode1 then
            row.BoxStroke = Stroke(sel0 and th.AccentLight or th.Line, sel0 and 0.08 or 0.24, 1.25)
            row.Box = h("Frame", {
                Name = "Box", BackgroundTransparency = 1, BorderSizePixel = 0,
                AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 14, 0.5, 0), size = UDim2.fromOffset(20, 20),
                ZIndex = 5, Children = { Corner(6), row.BoxStroke },
            }, item1)
            row.BoxFill = h("Frame", {
                Name = "Fill", BackgroundColor3 = sel0 and th.Accent or th.Well,
                BackgroundTransparency = sel0 and 0 or 1, BorderSizePixel = 0,
                Position = UDim2.fromOffset(3, 3), size = UDim2.new(1, -6, 1, -6),
                Visible = true, ZIndex = 6, Children = { Corner(3) },
            }, row.Box)
            row.Check = kit.icon(row.Box, kit.Icons.check, 11, th.OnAccent, {
                Name = "Check", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
                Visible = sel0, ZIndex = 7,
            })
        else
            row.CheckBadgeStroke = Stroke(th.AccentLight, sel0 and 0.6 or 1, 1)
            row.CheckBadge = h("Frame", {
                Name = "CheckBadge", BackgroundColor3 = th.AccentSoft,
                BackgroundTransparency = sel0 and 0.55 or 1, BorderSizePixel = 0,
                AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -24, 0.5, 0),
                size = UDim2.fromOffset(20, 20), Visible = sel0, ZIndex = 5,
                Children = { Corner(7), row.CheckBadgeStroke },
            }, item1)
            row.Check = kit.icon(row.CheckBadge, kit.Icons.check, 12, th.AccentLight, {
                Name = "Check", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
                Visible = true, ZIndex = 6,
            })
        end
        item1.Activated:Connect(function()
            local Index1 = row.Index
            if Multimode1 then
                if Selected(Index1) then RemoveIndex(Index1) else AddIndex(Index1) end
                PaintRow(row)
                SelectedText.Text = Summary()
                PersistAndTell(SelectedValues())
            else
                ClearSelection()
                AddIndex(Index1)
                SelectedText.Text = Options1[Index1]
                PaintAll(true)
                PersistAndTell(Options1[Index1])
                CloseFn()
            end
        end)
        return row
    end
    local function RebuildRows()
        for i,v in ipairs(Options1) do
            local row = rows[i]
            if not row then
                row = BuildRow(i, v)
                rows[i] = row
            else
                row.Index = i
                row.Key = string.lower(tostring(v))
                row.Item.LayoutOrder = i
                row.Label.Text = tostring(v)
                PaintRow(row, false)
            end
        end
        for i = #rows, #Options1 + 1, -1 do
            rows[i].Item:Destroy()
            rows[i] = nil
        end
        RowsDirty = false
    end

    local function RenderRows()
        if list1 then
            RebuildRows()
        else
            RowsDirty = true
        end
    end
    local function SyncRows()
        if not list1 then return end
        if RowsDirty then RebuildRows() end
        PaintAll(false)
        ApplyFilter()
    end
    local function RevealRows()
        local n = 0
        for _,r in ipairs(rows) do
            if r.Item.Visible then
                n = n + (1)
                if n > 9 then break end
                motor.CancelAll(r.Label)
                r.Label.Position = UDim2.new(0, r.Base.X.Offset + 10, 0, 0)
                r.Label.TextTransparency = 1
                task.delay(0.05 + n * 0.022, function()
                    if r.Item.Parent then
                        motor.Tween(r.Label, { Position = r.Base, TextTransparency = 0 }, 0.26, "Quint.Out")
                    end
                end)
            end
        end
    end
    local function ScrollToSelected()
        local idx = SelectedIndices[1]
        if not idx or not rows[idx] then return end
        if idx == 1 then
            list1.CanvasPosition = Vector2.new(0, 0)
            task.defer(function()
                if list1 and list1.Parent and IsDlgOpen() and SelectedIndices[1] == 1 then
                    list1.CanvasPosition = Vector2.new(0, 0)
                end
            end)
            return
        end
        local Before = 0
        for i = 1, idx - 1 do
            if rows[i].Item.Visible then Before = Before + (1) end
        end
        local view = list1.Size.Y.Offset
        local Furthest = math.max(0, list1.CanvasSize.Y.Offset - view)
        list1.CanvasPosition = Vector2.new(0, math.clamp(Before * (row1 + gap1) - (view - row1) / 2, 0, Furthest))
    end
    local function SetOpen(want)
        if want == (IsDlgOpen() == true) then return end
        if want then
            if Window.Minimized or Window:PanelOpen() then return end
            if Window.OpenDropdown and Window.OpenDropdown ~= CloseFn then Window.OpenDropdown() end
            Window.OpenDropdown = CloseFn
            OpenDlg()
            FilterText = ""
            if SearchBox and SearchBox.Text ~= "" then SearchBox.Text = "" end
            SyncRows()
            ScrollToSelected()
            if not motor.Lite then RevealRows() end
        else
            if Window.OpenDropdown == CloseFn then Window.OpenDropdown = nil end
            CloseDlg()
        end
    end
    CloseFn = function() SetOpen(false) end
    local function build(Scroll1)
        local th = Window:Theme()
        if Searchable then
            local ring = Stroke(th.Accent, 1, 1)
            ring.Name = "Edge"
            local wrap = h("Frame", {
                Name = "SearchWrap", BackgroundColor3 = th.Tile, BorderSizePixel = 0, size = UDim2.new(1, 0, 0, 36),
                LayoutOrder = 1, ZIndex = 3, Children = { Corner(10), ring },
            }, Scroll1)
            kit.icon(wrap, kit.Icons.search, 14, th.Mute, {
                Name = "Glass", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 13, 0.5, 0), ZIndex = 4,
            })
            SearchBox = h("TextBox", {
                Name = "DropdownSearch", text = "", PlaceholderText = "Search options...", PlaceholderColor3 = th.Mute,
                Position = UDim2.fromOffset(36, 0), size = UDim2.new(1, -48, 1, 0), TextSize = 14, Font = Enum.Font.GothamMedium,
                TextColor3 = th.Text, TextXAlignment = Enum.TextXAlignment.Left, BackgroundTransparency = 1,
                BorderSizePixel = 0, ClearTextOnFocus = false, ZIndex = 4,
            }, wrap)
            SearchBox.Focused:Connect(function() motor.Tween(ring, { Transparency = 0.3 }, 0.18, "Quad.Out") end)
            SearchBox.FocusLost:Connect(function() motor.Tween(ring, { Transparency = 1 }, 0.22, "Quad.Out") end)
            SearchBox:GetPropertyChangedSignal("Text"):Connect(function()
                FilterText = SearchBox.Text
                ApplyFilter()
            end)
        end
        list1 = h("ScrollingFrame", {
            Name = "Options", BackgroundTransparency = 1, BorderSizePixel = 0, Active = true, ZIndex = 3,
            size = UDim2.new(1, 0, 0, 0), LayoutOrder = 2, CanvasSize = UDim2.new(), ScrollBarThickness = 3,
            ScrollBarImageColor3 = th.Line, ScrollBarImageTransparency = 0.2, ElasticBehavior = Enum.ElasticBehavior.WhenScrollable,
            Children = { Helpers.listLayout(gap1, false, Enum.HorizontalAlignment.Center) },
        }, Scroll1)
        Empty1 = kit.text(Window, "No options", "Cap", {
            Name = "EmptyOptions", size = UDim2.new(1, 0, 0, 44), Align = Enum.TextXAlignment.Center, Visible = false,
            LayoutOrder = 0, ZIndex = 4, Parent = list1,
        })
        if Multimode1 then
            local Footer = h("Frame", {
                Name = "Footer", BackgroundTransparency = 1, size = UDim2.new(1, 0, 0, 32), LayoutOrder = 3, ZIndex = 3,
                Children = {
                    h("UIListLayout", {
                        FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right,
                        VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 8),
                    }),
                },
            }, Scroll1)
            local ClearBtn1 = kit.actionButton(Window, Footer, "Clear", { Name = "ClearAll", Variant = "Soft", order = 1, Height = 30, TextSize = 13 })
            local DoneBtn = kit.actionButton(Window, Footer, "Done", { Name = "Done", Variant = "Strong", order = 2, Height = 30, TextSize = 13 })
            ClearBtn1.Activated:Connect(function()
                ClearSelection()
                PaintAll(true)
                SelectedText.Text = Summary()
                PersistAndTell({})
            end)
            DoneBtn.Activated:Connect(CloseFn)
        end
    end
    local Estimate = 111 + (Searchable and 46 or 0) + (Multimode1 and 42 or 0) + math.min(math.max(#Options1, 1) * (row1 + gap1), ListMax())
    local Overlay = table.pack(Window:MakeLazyOverlay(
        title, kit.Icons.list, DIALOG_W, DIALOG_H,
        function() if Window.OpenDropdown == CloseFn then Window.OpenDropdown = nil end end,
        build, Multimode1 and "Choose any number of options" or "Choose one option",
        { MinH = 150, StartH = Estimate }))
    OpenDlg, CloseDlg, IsDlgOpen = Overlay[4], Overlay[5], Overlay[6]
    Header.Activated:Connect(function() SetOpen(not IsDlgOpen()) end)
    pcall(Callback1, Multimode1 and SelectedValues() or Options1[SelectedIndices[1]] or "None")
    local function Persist()
        if not Savekey then return end
        self.Window.Save:ElementSave(Savekey, Multimode1 and SelectedValues() or Options1[SelectedIndices[1]])
    end
    local DropdownControl = {
        Type = "Dropdown", Default = Default1,
        Set = function(val, FireCb1)
            if Multimode1 then
                ClearSelection()
                if type(val) == "table" then
                    for _,i in ipairs(val) do
                        local idx = FindOption(i)
                        if idx then AddIndex(idx) end
                    end
                end
                SelectedText.Text = Summary()
                Persist()
                if FireCb1 ~= false then pcall(Callback1, SelectedValues()) end
            else
                local idx = (type(val) == "string" and FindOption(val)) or (type(val) == "number" and val)
                if idx and Options1[idx] then
                    ClearSelection()
                    AddIndex(idx)
                    SelectedText.Text = Options1[idx]
                    Persist()
                    if FireCb1 ~= false then pcall(Callback1, Options1[idx]) end
                end
            end
            if IsDlgOpen() then SyncRows() end
        end,
        Get = function() return Multimode1 and SelectedValues() or (Options1[SelectedIndices[1]] or "None") end,
    }
    RegisterControl1(self, Savekey, DropdownControl)
    local DropdownObj
    DropdownObj = {
        Frame = DropdownFrame,
        open = function() SetOpen(true) end,
        close = function() SetOpen(false) end,
        IsOpen = function() return IsDlgOpen() == true end,
        Set = function(a, b, c)
            if a == DropdownObj then DropdownControl.Set(b, c) else DropdownControl.Set(a, b) end
        end,
        Get = function() return DropdownControl.Get() end,
        Clear = function()
            ClearSelection()
            SelectedText.Text = "None"
            if IsDlgOpen() then SyncRows() end
            pcall(Callback1, Multimode1 and {} or "None")
        end,
        Refresh = function(a, b)
            local NewOptions = a
            if a == DropdownObj then NewOptions = b end
            local prev = SelectedValues()
            Options1 = type(NewOptions) == "table" and NewOptions or {}
            RebuildOptionIndex()
            ClearSelection()
            local function readd(val)
                if val then
                    local idx = FindOption(val)
                    if idx then AddIndex(idx) end
                end
            end
            if Multimode1 then
                for _,v in ipairs(prev) do readd(v) end
            else
                readd(prev[1])
            end
            if #SelectedIndices == 0 and #Options1 > 0 then AddIndex(1) end
            SelectedText.Text = Summary()

            RenderRows()
            if IsDlgOpen() then SyncRows() end
        end,

        Rename = function(find, repl)
            if type(find) ~= "string" or type(repl) ~= "string" then return false end
            local Changed1 = false
            local Wanted = {}
            for i,v in ipairs(Options1) do
                local text = tostring(v)
                if string.find(text, find, 1, true) then
                    local Updated = string.gsub(text, find, repl)
                    if Updated ~= text then
                        Options1[i] = Updated
                        Changed1 = true
                        if Selected(i) then Wanted[#Wanted + 1] = Updated end
                    end
                end
            end
            if not Changed1 then return false end
            RebuildOptionIndex()
            SelectedText.Text = Summary()
            RenderRows()
            if IsDlgOpen() then SyncRows() end
            if #Wanted > 0 then pcall(Callback1, Multimode1 and SelectedValues() or Wanted[1]) end
            return true
        end,
    }
    return DropdownObj
end
function MenuMT:addMultiDropdown(title, Default1, Options1, Callback1, opts)
    if type(title) == "table" then
        title.Multi = true
        title.Multimode = true
        title.multimode = true
        return self:addDropdown(title)
    end
    opts = opts or {}
    opts.Multi = true
    opts.Multimode = true
    return self:addDropdown(title, Default1, Options1, Callback1, opts)
end
function MenuMT:addTextbox(title, Callback1, ConfirmText, opts)
    if type(title) == "table" then
        local cfg = title
        title = cfg.Name or cfg.Title or cfg.Text or "Textbox"
        Callback1 = cfg.Callback or cfg.Function or Callback1
        ConfirmText = cfg.Adjustable or cfg.AdjustableTitle or ConfirmText
        opts = cfg
    end
    opts = opts or {}
    Callback1 = Callback1 or function() end
    if not CheckCondition(opts.Condition) then return dummy end
    local Savekey = opts.Flag or opts.SaveKey or opts.savekey
    if Savekey then self.Window.Save:RegisterKey(Savekey) end
    local SavedText = Savekey and self.Window.Save:Get(Savekey, "") or ""
    local Window = self.Window
    local theme = Window:Theme()
    local TextBoxFrame = kit.card(Window, self.InnerSection, { Name = "Textbox", Height = 128 })
    Window:RegisterSearchable(TextBoxFrame, title or "Textbox", self)
    kit.text(Window, title or "Textbox", "Head", {
        Name = "Title", Position = UDim2.fromOffset(16, 11), size = UDim2.new(1, -32, 0, 22), Truncate = true, ZIndex = 3,
        Parent = TextBoxFrame,
    })
    h("Frame", {
        Name = "Divider", BackgroundColor3 = theme.Line, BackgroundTransparency = 0.35, BorderSizePixel = 0,
        Position = UDim2.fromOffset(16, 37), size = UDim2.new(1, -32, 0, 1), ZIndex = 3,
    }, TextBoxFrame)
    local _, TextBox = kit.input(Window, TextBoxFrame, {
        Position = UDim2.fromOffset(16, 46), size = UDim2.new(1, -32, 0, 34), Placeholder = title or "Enter here...",
        text = SavedText,
    })
    local ButtonHolder = h("Frame", {
        Name = "Buttons", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, 90),
        size = UDim2.fromOffset(0, 28), AutomaticSize = Enum.AutomaticSize.X, ZIndex = 4,
        Children = {
            h("UIListLayout", {
                FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8),
                HorizontalAlignment = Enum.HorizontalAlignment.Right,
                VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder,
            }),
        },
    }, TextBoxFrame)
    local ClearBtn = kit.actionButton(Window, ButtonHolder, "Clear", { Name = "Clear", Variant = "Soft", order = 1, Height = 28, TextSize = 13 })
    local JoinBtn = kit.actionButton(Window, ButtonHolder, ConfirmText or "Confirm", { Name = "Join", Variant = "Strong", order = 2, Height = 28, TextSize = 13 })
    ClearBtn.Activated:Connect(function()
        TextBox.Text = ""
        if Savekey then self.Window.Save:ElementSave(Savekey, "") end
        TextBox:CaptureFocus()
    end)
    JoinBtn.Activated:Connect(function()
        Window:BumpAction()
        if TextBox.Text ~= "" then
            if Savekey then self.Window.Save:ElementSave(Savekey, TextBox.Text) end
            pcall(Callback1, TextBox.Text)
        end
    end)
    TextBox.FocusLost:Connect(function(EnterPressed)
        if EnterPressed and TextBox.Text ~= "" then
            if Savekey then self.Window.Save:ElementSave(Savekey, TextBox.Text) end
            pcall(Callback1, TextBox.Text)
        end
    end)
    if SavedText ~= "" then
        task.defer(function() pcall(Callback1, SavedText) end)
    end
    RegisterControl1(self, Savekey, {
        Type = "Textbox", Default = "",
        Set = function(text, FireCb1)
            text = tostring(text or "")
            TextBox.Text = text
            if FireCb1 ~= false then pcall(Callback1, text) end
        end,
        Get = function() return TextBox.Text end,
    })
    return {
        TextBox = TextBox, Clear = ClearBtn, join = JoinBtn, frame = TextBoxFrame,
        SetText = function(_, text) TextBox.Text = text or "" end,
        GetText = function() return TextBox.Text end,
    }
end
function MenuMT:addLabel(title, Description1, opts)
    if type(title) == "table" then
        local cfg = title
        title = cfg.Name or cfg.Title or cfg.Text or "Label"
        Description1 = cfg.Description or cfg.Desc or cfg.Content or Description1
        opts = cfg
    end
    opts = opts or {}
    if not CheckCondition(opts.Condition) then return dummy end
    local Window = self.Window
    local theme = Window:Theme()
    local LabelFrame = kit.card(Window, self.InnerSection, { Name = "Label", Height = 44, auto = true })
    Window:RegisterStatic(LabelFrame)
    local TextHost = h("Frame", {
        Name = "Text", BackgroundTransparency = 1, size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
        Children = {
            h("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 4) }),
            Helpers.padding(14, 16, 14, 16),
        },
    }, LabelFrame)
    local Title1 = Tlabel(title or "Default Title", {
        Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1,
        Font = Enum.Font.GothamBold, TextSize = 14, color = theme.Text,
        Wrapped = true, rich = true, VAlign = Enum.TextYAlignment.Top, ZIndex = 3, Parent = TextHost,
    })
    local HasDesc = Description1 and Description1 ~= ""
    local DescriptionLabel = Tlabel(Description1 or "", {
        Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2,
        Font = Enum.Font.Gotham, TextSize = 13, color = theme.SubText, Wrapped = true, rich = true,
        VAlign = Enum.TextYAlignment.Top, Visible = HasDesc and true or false, ZIndex = 3, Parent = TextHost,
    })
    local LabelFunc = {}
    function LabelFunc:RefreshTitle(NewTitle)
        TranslatedText(Title1, NewTitle or "")
    end
    function LabelFunc:RefreshDesc(NewDesc)
        TranslatedText(DescriptionLabel, NewDesc or "")
        DescriptionLabel.Visible = NewDesc and NewDesc ~= "" and true or false
    end
    return LabelFunc
end
function MenuMT:addParagraph(title, Content1)
    if type(title) == "table" then
        local cfg = title
        title = cfg.Title or cfg.Name or "Paragraph"
        Content1 = cfg.Content or cfg.Text or cfg.Description or ""
    end
    title = title or "Paragraph"
    Content1 = Content1 or ""
    local Window = self.Window
    local theme = Window:Theme()
    local ParaFrame = kit.card(Window, self.InnerSection, { Name = "Paragraph", Height = 44, auto = true })
    Window:RegisterStatic(ParaFrame)
    local TextHost = h("Frame", {
        Name = "Text", BackgroundTransparency = 1, size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
        Children = {
            h("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 4) }),
            Helpers.padding(14, 16, 14, 16),
        },
    }, ParaFrame)
    local TitleLabel = Tlabel(title, {
        Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1, Wrapped = true,
        Font = Enum.Font.GothamBold, TextSize = 14, color = theme.Text, VAlign = Enum.TextYAlignment.Top,
        ZIndex = 3, Parent = TextHost,
    })
    local ContentLabel = Tlabel(Content1, {
        Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2, Font = Enum.Font.Gotham,
        TextSize = 13, color = theme.SubText, Wrapped = true, VAlign = Enum.TextYAlignment.Top, ZIndex = 3, Parent = TextHost,
    })
    return {
        SetTitle = function(_, t)
            t = tostring(t or "")
            TranslatedText(TitleLabel, t)
        end,
        SetContent = function(_, c)
            c = tostring(c or "")
            TranslatedText(ContentLabel, c)
        end,
        Instance = ParaFrame,
    }
end
function MenuMT:addLine()
    return self.Window:RegisterStatic(h("Frame", {
        Name = "Line", BackgroundTransparency = 1, BorderSizePixel = 0, size = UDim2.new(1, 0, 0, 12),
        Children = {
            h("Frame", {
                BackgroundColor3 = self.Window:Theme().Line, BackgroundTransparency = 0.35, BorderSizePixel = 0,
                AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0), size = UDim2.new(1, -8, 0, 1),
            }),
        },
    }, self.InnerSection))
end
function MenuMT:addButtonGrid(title, Buttons1)
    Buttons1 = Buttons1 or {}
    local Window = self.Window
    local theme = Window:Theme()
    local rows = math.ceil(#Buttons1 / 3)
    local HasTitle = title and title ~= ""
    local headh = HasTitle and 44 or 14
    local TotalH = headh + rows * 38 + math.max(rows - 1, 0) * 8 + 14
    local GridFrame = kit.card(Window, self.InnerSection, { Name = "ButtonGrid", Height = TotalH })
    Window:RegisterSearchable(GridFrame, title or "ButtonGrid", self)
    if HasTitle then
        Tlabel(title, {
            Position = UDim2.fromOffset(16, 13), size = UDim2.new(1, -32, 0, 18), Font = Enum.Font.GothamBold,
            TextSize = 14, color = theme.Text, Truncate = true, ZIndex = 3, Parent = GridFrame,
        })
    end
    for i,b in ipairs(Buttons1) do
        local col = (i - 1) % 3
        local row = math.floor((i - 1) / 3)
        local IsLocked = b.Locked == true
        local btn2 = kit.card(Window, GridFrame, {
            Button = true, name = "GridButton", Radius = Theme1.Radius.Chip, role = "Tile",
            Position = UDim2.new(col / 3, 16 - 8 * col, 0, headh + row * 46), size = UDim2.new(1 / 3, -16, 0, 38),
            ZIndex = 3,
        })
        Tlabel(b.Label or ("Button " .. i), {
            Size = UDim2.new(1, IsLocked and -24 or -8, 1, 0), Position = UDim2.fromOffset(4, 0),
            Font = Enum.Font.GothamBold, TextSize = 13, color = IsLocked and theme.Mute or theme.SubText,
            Align = Enum.TextXAlignment.Center, Truncate = true, ZIndex = 4, Parent = btn2,
        })
        if IsLocked then
            kit.icon(btn2, kit.Icons.lock, 12, theme.Mute, {
                AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), ImageTransparency = 0.2, ZIndex = 5,
            })
            kit.ripple(btn2)
            btn2.Activated:Connect(function()
                if typeof(b.LockedCallback) == "function" then
                    b.LockedCallback()
                else
                    Window.Library:Notify({
                        Title = "Locked",
                        Description = (b.Label or "This button") .. " is currently locked.",
                    }, { Time = 2 })
                end
            end)
        else
            kit.ripple(btn2)
            btn2.Activated:Connect(function()
                Window:BumpAction()
                if typeof(b.Callback) == "function" then b.Callback() end
            end)
        end
    end
    return GridFrame
end
function MenuMT:addKeybind(title, Default1, Callback1, opts)
    if type(title) == "table" then
        local cfg = title
        title = cfg.Name or cfg.Title or cfg.Text or "Keybind"
        Default1 = cfg.Default or cfg.Key or Enum.KeyCode.RightControl
        Callback1 = cfg.Callback or cfg.Function or function() end
        opts = cfg
    end
    opts = opts or {}
    Callback1 = Callback1 or function() end
    Default1 = Default1 or Enum.KeyCode.RightControl
    if typeof(Default1) == "string" then
        Default1 = ToInput(Default1) or Enum.KeyCode.RightControl
    end
    if not CheckCondition(opts.Condition) then return dummy end
    local Savekey = opts.Flag or opts.SaveKey or opts.savekey
    local CurrentKey = Default1
    if Savekey then
        self.Window.Save:RegisterKey(Savekey)
        CurrentKey = ToInput(self.Window.Save:Get(Savekey, nil)) or CurrentKey
    end
    local Listening = false
    local Window = self.Window
    local theme = Window:Theme()
    local KeybindFrame = kit.card(Window, self.InnerSection, { Name = "Keybind", Height = 50 })
    Window:RegisterSearchable(KeybindFrame, title, self)
    Tlabel(title, {
        Position = UDim2.fromOffset(16, 0), size = UDim2.new(1, -144, 1, 0), Font = Enum.Font.GothamBold,
        TextSize = 14, color = theme.Text, Truncate = true, ZIndex = 3, Parent = KeybindFrame,
    })
    local KeybindButton = h("TextButton", {
        BackgroundColor3 = theme.Well, BorderSizePixel = 0,
        AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0.5, 0),
        size = UDim2.fromOffset(108, 30), Font = Enum.Font.GothamBold, text = CurrentKey.Name,
        TextColor3 = theme.AccentLight, TextSize = 13, TextTruncate = Enum.TextTruncate.AtEnd,
        AutoButtonColor = false, ZIndex = 4,
        Children = { Corner(Theme1.Radius.Chip) },
    }, KeybindFrame)
    local function FormatKey(key)
        if typeof(key) == "EnumItem" then return key.Name end
        return tostring(key or "None")
    end
    local function UpdateKey(NewKey)
        CurrentKey = NewKey
        KeybindButton.Text = FormatKey(NewKey)
        KeybindButton.TextColor3 = Window:Theme().AccentLight
        if Savekey then self.Window.Save:ElementSave(Savekey, NewKey.Name) end
        pcall(Callback1, NewKey)
    end
    local ListenConn, ListenToken = nil, 0
    local function StopListening()
        Listening = false
        if ListenConn then
            ListenConn:Disconnect()
            ListenConn = nil
        end
    end
    KeybindButton.Activated:Connect(function()
        if Listening then return end
        Listening = true
        ListenToken = ListenToken + (1)
        local token = ListenToken
        KeybindButton.Text = "..."
        KeybindButton.TextColor3 = Window:Theme().Warn
        ListenConn = uis.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.Keyboard then
                if input.KeyCode ~= Enum.KeyCode.Unknown then
                    StopListening()
                    UpdateKey(input.KeyCode)
                end
            elseif input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.MouseButton2 or input.UserInputType == Enum.UserInputType.MouseButton3 then
                StopListening()
                UpdateKey(input.UserInputType)
            end
        end)
        task.delay(6, function()
            if Listening and token == ListenToken then
                StopListening()
                KeybindButton.Text = FormatKey(CurrentKey)
                KeybindButton.TextColor3 = Window:Theme().AccentLight
            end
        end)
    end)
    RegisterControl1(self, Savekey, {
        Type = "Keybind", Default = Default1 and Default1.Name or "RightControl",
        Set = function(val, FireCb1)
            local k = ToInput(val)
            if k then
                CurrentKey = k
                KeybindButton.Text = FormatKey(k)
                if FireCb1 ~= false then pcall(Callback1, k) end
            end
        end,
        Get = function() return CurrentKey and CurrentKey.Name or "None" end,
    })
    return {
        Set = function(_, key)
            local k = ToInput(key)
            if k then UpdateKey(k) end
        end,
        Get = function(_) return CurrentKey end,
        Instance = KeybindFrame,
    }
end
function MenuMT:addColorPicker(title, Default1, Callback1, opts)
    if type(title) == "table" then
        local cfg = title
        title = cfg.Name or cfg.Title or cfg.Text or "Color Picker"
        Default1 = cfg.Default or cfg.Color or cfg.Value or pal.AccentLight
        Callback1 = cfg.Callback or cfg.Function or Callback1
        opts = cfg
    end
    opts = opts or {}
    Callback1 = Callback1 or function() end
    Default1 = Helpers.Hex(Default1, pal.AccentLight)
    if not CheckCondition(opts.Condition) then return dummy end
    local Savekey = opts.Flag or opts.SaveKey or opts.savekey
    local CurrentColor = Default1
    local CurrentHue, CurrentSat, CurrentVal = CurrentColor:ToHSV()
    if Savekey then
        self.Window.Save:RegisterKey(Savekey)
        local saved = self.Window.Save:Get(Savekey, nil)
        if saved then
            CurrentColor = Helpers.Hex(saved, CurrentColor)
            CurrentHue, CurrentSat, CurrentVal = CurrentColor:ToHSV()
        end
    end
    local IsOpen1 = false
    local DraggingSV, DraggingHue = false, false
    local Window = self.Window
    local theme = Window:Theme()
    local CPFrame = kit.card(Window, self.InnerSection, { Name = "ColorPickerFrame", Height = 50, clip = true })
    Window:RegisterSearchable(CPFrame, title, self, UDim2.fromOffset(18, 25))
    Tlabel(title or "Color Picker", {
        Position = UDim2.fromOffset(40, 0), size = UDim2.new(1, -164, 0, 50), Font = Enum.Font.GothamBold,
        TextSize = 14, color = theme.Text, Truncate = true, ZIndex = 3, Parent = CPFrame,
    })
    local chip1 = h("TextButton", {
        Name = "ColorPreviewChip", BackgroundColor3 = CurrentColor, BorderSizePixel = 0,
        AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0, 25),
        size = UDim2.fromOffset(88, 30), AutoButtonColor = false, text = "", ZIndex = 4,
        Children = { Corner(Theme1.Radius.Chip) },
    }, CPFrame)
    local HexBadge = Helpers.label(Helpers.ToHex(CurrentColor), {
        Size = UDim2.new(1, 0, 1, 0), Font = Enum.Font.Code, TextSize = 12,
        color = ReadableOn(CurrentColor), Align = Enum.TextXAlignment.Center, ZIndex = 5, Parent = chip1,
    })
    local Editor
    local PresetColors = {
        c1(239, 68, 68), c1(249, 115, 22), c1(234, 179, 8), c1(34, 197, 94),
        c1(6, 182, 212), c1(59, 130, 246), pal.AccentLight, c1(255, 255, 255),
    }
    local function RgbText()
        return string.format("RGB: %d, %d, %d",
            math.floor(CurrentColor.R * 255), math.floor(CurrentColor.G * 255), math.floor(CurrentColor.B * 255))
    end
    local function SyncEditor()
        if not Editor then return end
        Editor.SVBox.BackgroundColor3 = Color3.fromHSV(CurrentHue, 1, 1)
        Editor.PickerDot.Position = UDim2.new(CurrentSat, 0, 1 - CurrentVal, 0)
        Editor.HueCursor.Position = UDim2.new(0.5, 0, CurrentHue, 0)
        Editor.RgbDisplay.Text = RgbText()
    end
    local function UpdateUI(DoCallback)
        CurrentColor = Color3.fromHSV(CurrentHue, CurrentSat, CurrentVal)
        local hex = Helpers.ToHex(CurrentColor)
        chip1.BackgroundColor3 = CurrentColor
        HexBadge.Text = hex
        HexBadge.TextColor3 = ReadableOn(CurrentColor)
        SyncEditor()
        if Savekey then self.Window.Save:ElementSave(Savekey, hex) end
        if DoCallback ~= false then
            pcall(Callback1, CurrentColor, hex, {
                R = math.floor(CurrentColor.R * 255),
                G = math.floor(CurrentColor.G * 255),
                b = math.floor(CurrentColor.B * 255),
            })
        end
    end
    local function BuildEditor()
        local EditorContainer = h("Frame", {
            Name = "EditorContainer", BackgroundTransparency = 1,
            Position = UDim2.new(0, 14, 0, 52), size = UDim2.new(1, -28, 0, 140), ZIndex = 3,
        }, CPFrame)
        local svbox = h("TextButton", {
            Name = "SVBox", BackgroundColor3 = Color3.fromHSV(CurrentHue, 1, 1), BorderSizePixel = 0, text = "", AutoButtonColor = false,
            size = UDim2.new(1, -32, 0, 82), ClipsDescendants = true, ZIndex = 4,
            Children = {
                Corner(4),
                h("Frame", {
                    Name = "SatLayer", BackgroundColor3 = c1(255, 255, 255), BorderSizePixel = 0,
                    size = UDim2.new(1, 0, 1, 0), ZIndex = 5,
                    Children = {
                        Corner(4),
                        h("UIGradient", {
                            Transparency = NumberSequence.new({
                                NumberSequenceKeypoint.new(0, 0),
                                NumberSequenceKeypoint.new(1, 1),
                            }),
                        }),
                    },
                }),
                h("Frame", {
                    Name = "ValLayer", BackgroundColor3 = c1(0, 0, 0), BorderSizePixel = 0,
                    size = UDim2.new(1, 0, 1, 0), ZIndex = 6,
                    Children = {
                        Corner(4),
                        h("UIGradient", {
                            Rotation = 90,
                            Transparency = NumberSequence.new({
                                NumberSequenceKeypoint.new(0, 1),
                                NumberSequenceKeypoint.new(1, 0),
                            }),
                        }),
                    },
                }),
            },
        }, EditorContainer)
        local PickerDot = h("Frame", {
            Name = "PickerDot", AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = c1(255, 255, 255),
            BorderSizePixel = 0, Position = UDim2.new(CurrentSat, 0, 1 - CurrentVal, 0),
            size = UDim2.new(0, 10, 0, 10), ZIndex = 8,
            Children = {
                Corner(0, 1),
                h("Frame", {
                    AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = pal.Well, BorderSizePixel = 0,
                    Position = UDim2.new(0.5, 0, 0.5, 0), size = UDim2.new(0, 6, 0, 6), ZIndex = 9,
                    Children = { Corner(0, 1) },
                }),
            },
        }, svbox)
        local HueBar = h("TextButton", {
            Name = "HueBar", BackgroundColor3 = c1(255, 255, 255), BorderSizePixel = 0, text = "", AutoButtonColor = false,
            AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0),
            size = UDim2.new(0, 22, 0, 82), ClipsDescendants = true, ZIndex = 4,
            Children = {
                Corner(4),
                h("UIGradient", {
                    Rotation = 90,
                    color = ColorSequence.new({
                        ColorSequenceKeypoint.new(0.00, c1(255, 0, 0)),
                        ColorSequenceKeypoint.new(0.17, c1(255, 255, 0)),
                        ColorSequenceKeypoint.new(0.33, c1(0, 255, 0)),
                        ColorSequenceKeypoint.new(0.50, c1(0, 255, 255)),
                        ColorSequenceKeypoint.new(0.67, c1(0, 0, 255)),
                        ColorSequenceKeypoint.new(0.83, c1(255, 0, 255)),
                        ColorSequenceKeypoint.new(1.00, c1(255, 0, 0)),
                    }),
                }),
            },
        }, EditorContainer)
        local HueCursor = h("Frame", {
            Name = "HueCursor", AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = c1(255, 255, 255),
            BorderSizePixel = 0, Position = UDim2.new(0.5, 0, CurrentHue, 0),
            size = UDim2.new(1, 0, 0, 3), ZIndex = 7, Children = { Corner(0, 1) },
        }, HueBar)
        local SwatchesRow = h("Frame", {
            Name = "SwatchesRow", BackgroundTransparency = 1, Position = UDim2.new(0, 0, 0, 88),
            size = UDim2.new(1, 0, 0, 20), ZIndex = 4,
            Children = { Helpers.listLayout(5, true, Enum.HorizontalAlignment.Center) },
        }, EditorContainer)
        local InfoRow = h("Frame", {
            Name = "InfoRow", BackgroundTransparency = 1, Position = UDim2.new(0, 0, 0, 114),
            size = UDim2.new(1, 0, 0, 22), ZIndex = 4,
        }, EditorContainer)
        local RgbDisplay = Helpers.label(RgbText(), {
            Position = UDim2.new(0, 2, 0, 0), size = UDim2.new(1, -78, 1, 0),
            Font = Enum.Font.Code, TextSize = 12, color = pal.SubText, ZIndex = 5, Parent = InfoRow,
        })
        local CopyHexBtn = h("TextButton", {
            Name = "CopyHexBtn", BackgroundColor3 = pal.Tile, BorderSizePixel = 0,
            AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0),
            size = UDim2.new(0, 70, 0, 20), Font = Enum.Font.GothamBold, text = "COPY HEX",
            TextColor3 = pal.SubText, TextSize = 12, AutoButtonColor = false, ZIndex = 5,
            Children = { Corner(4) },
        }, InfoRow)
        Editor = { Container = EditorContainer, SVBox = svbox, PickerDot = PickerDot, HueCursor = HueCursor, RgbDisplay = RgbDisplay }
        for i,c in ipairs(PresetColors) do
            local pbtn = h("TextButton", {
                Name = "Preset_" .. i, BackgroundColor3 = c, BorderSizePixel = 0,
                size = UDim2.new(0, 18, 0, 18), text = "", AutoButtonColor = false,
                LayoutOrder = i, ZIndex = 5, Children = { Corner(3) },
            }, SwatchesRow)
            pbtn.Activated:Connect(function()
                CurrentColor = c
                CurrentHue, CurrentSat, CurrentVal = CurrentColor:ToHSV()
                UpdateUI(true)
            end)
        end
        CopyHexBtn.Activated:Connect(function()
            local hex = Helpers.ToHex(CurrentColor)
            pcall(function()
                if setclipboard then
                    setclipboard(hex)
                    self.Window.Library:Notify({ Title = "Color Copied", Description = hex .. " copied to clipboard!" })
                end
            end)
        end)
        local function UpdateSVFromInput(input)
            local AbsPos = svbox.AbsolutePosition
            local AbsSize = svbox.AbsoluteSize
            CurrentSat = math.clamp((input.Position.X - AbsPos.X) / AbsSize.X, 0, 1)
            CurrentVal = 1 - math.clamp((input.Position.Y - AbsPos.Y) / AbsSize.Y, 0, 1)
            UpdateUI(true)
        end
        local ReleaseScroll
        local ActiveColorInput, ActiveColorTarget
        local function grab()
            if not ReleaseScroll then ReleaseScroll = kit.holdScroll(svbox) end
        end
        local function UpdateHueFromInput(input)
            local AbsPos = HueBar.AbsolutePosition
            local AbsSize = HueBar.AbsoluteSize
            CurrentHue = math.clamp((input.Position.Y - AbsPos.Y) / math.max(AbsSize.Y, 1), 0, 1)
            UpdateUI(true)
        end
        local function BeginColorDrag(input, Target1)
            if ActiveColorInput then return end
            if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then return end
            ActiveColorInput, ActiveColorTarget = input, Target1
            DraggingSV, DraggingHue = Target1 == "SV", Target1 == "Hue"
            grab()
            if Target1 == "SV" then UpdateSVFromInput(input) else UpdateHueFromInput(input) end
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End or input.UserInputState == Enum.UserInputState.Cancel then
                    if ActiveColorInput == input then
                        ActiveColorInput, ActiveColorTarget = nil, nil
                        DraggingSV, DraggingHue = false, false
                        if ReleaseScroll then ReleaseScroll() end
                        ReleaseScroll = nil
                    end
                end
            end)
        end
        svbox.InputBegan:Connect(function(input) BeginColorDrag(input, "SV") end)
        HueBar.InputBegan:Connect(function(input) BeginColorDrag(input, "Hue") end)
        local function MatchesColorTouch(input)
            return ActiveColorInput and ActiveColorInput.UserInputType == Enum.UserInputType.Touch and input.UserInputType == Enum.UserInputType.Touch and input.TouchId == ActiveColorInput.TouchId
        end
        local function UpdateColorDrag(input)
            if ActiveColorTarget == "SV" then UpdateSVFromInput(input)
            elseif ActiveColorTarget == "Hue" then UpdateHueFromInput(input) end
        end
        self.Window:Bind(uis.InputChanged, function(input)
            if ActiveColorInput and ActiveColorInput.UserInputType == Enum.UserInputType.MouseButton1 and input.UserInputType == Enum.UserInputType.MouseMovement then UpdateColorDrag(input) end
        end)
        self.Window:Bind(uis.TouchMoved, function(input)
            if MatchesColorTouch(input) then UpdateColorDrag(input) end
        end)
        local function EndColorDrag(input)
            if not ActiveColorInput then return end
            local MouseRelease = ActiveColorInput.UserInputType == Enum.UserInputType.MouseButton1 and input.UserInputType == Enum.UserInputType.MouseButton1
            if input ~= ActiveColorInput and not MouseRelease and not MatchesColorTouch(input) then return end
            ActiveColorInput, ActiveColorTarget = nil, nil
            DraggingSV, DraggingHue = false, false
            if ReleaseScroll then ReleaseScroll() end
            ReleaseScroll = nil
        end
        self.Window:Bind(uis.InputEnded, EndColorDrag)
        self.Window:Bind(uis.TouchEnded, EndColorDrag)
    end
    chip1.Activated:Connect(function()
        if not Editor then BuildEditor() end
        IsOpen1 = not IsOpen1
        motor.Tween(CPFrame, { Size = UDim2.new(1, 0, 0, IsOpen1 and 204 or 46) }, 0.26, "Quint.Out")
    end)
    UpdateUI(false)
    RegisterControl1(self, Savekey, {
        Type = "ColorPicker", Default = Helpers.ToHex(Default1),
        Set = function(val, FireCb1)
            CurrentColor = Helpers.Hex(val, pal.AccentLight)
            CurrentHue, CurrentSat, CurrentVal = CurrentColor:ToHSV()
            UpdateUI(FireCb1 ~= false)
        end,
        Get = function() return Helpers.ToHex(CurrentColor) end,
    })
    return {
        Set = function(_, col)
            CurrentColor = Helpers.Hex(col, pal.AccentLight)
            CurrentHue, CurrentSat, CurrentVal = CurrentColor:ToHSV()
            UpdateUI(true)
        end,
        Get = function(_) return CurrentColor end,
        GetValue = function(_) return CurrentColor end,
        GetHex = function(_) return Helpers.ToHex(CurrentColor) end,
        Instance = CPFrame,
    }
end
tabmt.addSubMenu = tabmt.AddSubMenu
tabmt.addSubSection = tabmt.AddSubSection
MenuMT.AddSubMenu = MenuMT.addSubMenu
MenuMT.AddButton = MenuMT.addButton
MenuMT.AddToggle = MenuMT.addToggle
MenuMT.AddSlider = MenuMT.addSlider
MenuMT.AddDropdown = MenuMT.addDropdown
MenuMT.AddMultiDropdown = MenuMT.addMultiDropdown
MenuMT.AddTextBox = MenuMT.addTextbox
MenuMT.AddTextbox = MenuMT.addTextbox
MenuMT.AddInput = MenuMT.addTextbox
MenuMT.addInput = MenuMT.addTextbox
MenuMT.AddLabel = MenuMT.addLabel
MenuMT.AddKeybind = MenuMT.addKeybind
MenuMT.AddLine = MenuMT.addLine
MenuMT.AddDivider = MenuMT.addLine
MenuMT.addDivider = MenuMT.addLine
MenuMT.AddParagraph = MenuMT.addParagraph
MenuMT.AddButtonGrid = MenuMT.addButtonGrid
MenuMT.AddColorPicker = MenuMT.addColorPicker
function QuantumOnyx:CreateWindow(Config1)
    Config1 = Config1 or {}
    local Window = setmetatable({}, WindowMT)
    Window.Library = self
    Window.Save = self.Save
    Window.RootFolder = Config1.RootFolder or self.RootFolder or self.Save.FolderName
    Window.Config = Config1
    Window.Title = Config1.Title or "Quantum Onyx"
    Window.Subtitle = Config1.Subtitle or "Untitled"
    Window.Version = Config1.Version or "v1.0"
    Window.ThemeName = Config1.Theme or self.ThemeName or "Purple"
    Window.Tabs = {}
    Window.SearchRegistry = {}
    Window.StaticElements = {}
    Window.Favorites = { List = {}, Entries = {} }
    Window.FirstTab = true
    Window.LayoutRefreshRegistry = {}
    Window.ThemeHooks = {}
    Window.UIVisible = true
    Window.Connections = {}
    Window.CleanupHooks = {}
    Window.TLabel = Tlabel
    Window.TRegister = RegisterTranslatable
    Window.TSet = TranslatedText
    Window.ActiveFns = {}
    Window.Stats = { actions = 0, started = os.clock() }
    Window.Perf = { fps = 0, ping = 0, frames = 0, last = os.clock(), subs = {}, count = 0, token = 0 }
    Window.DesignW, Window.DesignH, Window.MinW, Window.MinH = 900, 520, 720, 340
    Window.BaseW, Window.BaseH, Window.HeaderH, Window.Pad, Window.MiniW = 900, 520, 60, 16, 480
    Window.ResizeHooks = {}
    Window.PageOwner = setmetatable({}, { __mode = "k" })
    Window.PageBase = setmetatable({}, { __mode = "k" })
    Window.ContentW = Window.BaseW - Window.Pad * 2
    Window.ContentH = Window.BaseH - Window.HeaderH - 8 - Window.Pad
    if Config1.SaveFile and type(Config1.SaveFile) == "string" and Config1.SaveFile ~= "" then
        self.Save:Flush()
        self.Save._fileName = self.Save:GetFileName(Config1.SaveFile)
        self.Save.Settings = {}
        self.Save:Load()
    else
        self.Save:Load()
    end
    Window.Favorites.List = self.Save:Get("_favorites", {})
    local SavedTheme = self.Save:Get("_activeTheme", nil)
    if type(SavedTheme) == "string" and self.Themes[SavedTheme] then
        Window.ThemeName = SavedTheme
    end
    if self.Themes[Window.ThemeName] then
        self.ThemeName = Window.ThemeName
        SetActiveTheme(Window.ThemeName)
    end
    local theme = Window:Theme()
    local r = Theme1.Radius
    Window.ScreenGui = h("ScreenGui", {
        Name = Helpers.RandomName(), ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
    }, CoreGui)
    Helpers.Protect(Window.ScreenGui, CoreGui)
    Window.ScreenGui.Destroying:Connect(function() Window:Cleanup() end)
    Window.UIScaleMin = 0.75
    Window.FitScaleMin = 0.30
    Window.UIScaleMax = 1.80
    Window.UIScaleDefault = 1.0
    Window.DesignScale = tonumber(self.Save:Get("_opt_UIScale", nil)) or Window.UIScaleDefault
    Window.UIScale = h("UIScale", { Scale = 1 })
    Window.Body = h("Frame", {
        Name = "Body", BackgroundColor3 = theme.Body, BorderSizePixel = 0,
        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0),
        size = UDim2.fromOffset(Window.BaseW, Window.BaseH), Active = true,
        Children = { Corner(r.Window) },
    }, Window.ScreenGui)
    kit.tone(Window.Body, theme.BodyLit, theme.Body, 90)
    Window.UIScale.Parent = Window.Body
    Window.TitleAvatar = h("ImageLabel", {
        Name = "TitleAvatar", BackgroundTransparency = 1, BorderSizePixel = 0, image = "",
        AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.19, 0, 0, 0),
        size = UDim2.fromOffset(144, 144), ScaleType = Enum.ScaleType.Fit, ZIndex = 8, Visible = false,
    }, Window.Body)
    Window.TitleAvatarFade = h("UIGradient", {
        Rotation = 90,
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0),
            NumberSequenceKeypoint.new(0.74, 0),
            NumberSequenceKeypoint.new(0.9, 0.18),
            NumberSequenceKeypoint.new(1, 0.42),
        }),
    }, Window.TitleAvatar)
    Window.TitleAvatarAllowed = false
    Window.TitleAvatarPendingFade = false
    Window.BackgroundFolder = Config1.BackgroundFolder or (Window.RootFolder .. "/Backgrounds")
    Window.DefaultBackground = Config1.Background
    if Config1.Background == false then Window.DefaultBackground = "" end
    Window.DefaultBackgroundOpacity = Config1.BackgroundOpacity
    Window.DefaultFont = Config1.FontPreset or Config1.Font
    Window.DefaultLanguage = Config1.Language
    Window.BackgroundHolder = h("Frame", {
        Name = "BackgroundHolder", BackgroundTransparency = 1, size = UDim2.new(1, 0, 1, 0),
        ZIndex = 0, ClipsDescendants = true, Visible = false,
        Children = { Corner(r.Window) },
    }, Window.Body)
    Window.BackgroundTint = h("Frame", {
        Name = "BackgroundTint", BackgroundColor3 = theme.Body, BackgroundTransparency = 0.5,
        BorderSizePixel = 0, size = UDim2.new(1, 0, 1, 0), ZIndex = 2, Children = { Corner(r.Window) },
    }, Window.BackgroundHolder)
    Window.BackgroundTexture = h("ImageLabel", {
        Name = "BackgroundTexture", BackgroundTransparency = 1, BorderSizePixel = 0, Active = false,
        size = UDim2.fromScale(1, 1), ZIndex = 1, image = "rbxassetid://922275274",
        ScaleType = Enum.ScaleType.Tile, TileSize = UDim2.fromOffset(112, 112),
        ImageColor3 = theme.AccentLight, ImageTransparency = 0.94,
        Visible = Config1.BackgroundTexture ~= false, Children = { Corner(r.Window) },
    }, Window.Body)
    Window.TextureEnabled = Config1.BackgroundTexture ~= false
    self.Notifications:Init()
    Window:UpdateAutoScale()
    Window.TopFrame = h("Frame", {
        Name = "Header", BackgroundTransparency = 1, size = UDim2.new(1, 0, 0, Window.HeaderH), ZIndex = 5, Active = true,
    }, Window.Body)
    Window.TitleLabel = kit.plain(Window, Window.Title, "HeaderTitle", {
        Position = UDim2.fromOffset(Window.Pad, 8), size = UDim2.fromOffset(226, 24), Truncate = true, ZIndex = 5,
        Parent = Window.TopFrame,
    })
    Window.SubtitleLabel = kit.plain(Window, "", "HeaderSub", {
        Position = UDim2.fromOffset(Window.Pad, 33), size = UDim2.fromOffset(226, 17), rich = true, Truncate = true, ZIndex = 5,
        Parent = Window.TopFrame,
    })
    Window:SetSubtitle()
    Window.TopBar = h("Frame", {
        Name = "TopBar", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -14, 0.5, 0), size = UDim2.fromOffset(0, 32), AutomaticSize = Enum.AutomaticSize.X,
        ZIndex = 7,
        Children = {
            h("UIListLayout", {
                FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center,
                HorizontalAlignment = Enum.HorizontalAlignment.Right, SortOrder = Enum.SortOrder.LayoutOrder,
                Padding = UDim.new(0, 6),
            }),
        },
    }, Window.TopFrame)
    Window.SaveManagerBtn = Window:MakeTopButton("SaveManagerBtn", kit.Icons.save, 10)
    Window.CreditsBtn = Window:MakeTopButton("CreditsBtn", kit.Icons.users, 20, false, true)
    Window.SettingsBtn = Window:MakeTopButton("SettingsBtn", kit.Icons.settings, 30)
    Window.NoticeBtn, Window.NoticeIcon = Window:MakeTopButton("NoticeBtn", kit.Icons.bell, 40)
    local BadgePill = h("Frame", {
        Name = "NoticeBadgePill", BackgroundColor3 = Window:Theme().Bad, BorderSizePixel = 0,
        AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 3, 0, -2),
        size = UDim2.fromOffset(16, 12), Visible = false, ZIndex = 9, Children = { Corner(0, 1) },
    }, Window.NoticeBtn)
    local NoticeBadge1 = Helpers.label("", {
        Name = "NoticeBadge", BackgroundTransparency = 1, size = UDim2.fromScale(1, 1),
        Font = Enum.Font.GothamBold, TextSize = 10,
        color = Theme1.onColor(Window:Theme().Bad, Window:Theme().Text),
        Align = Enum.TextXAlignment.Center, ZIndex = 10, Parent = BadgePill,
    })
    Window.NoticeBadge = NoticeBadge1
    Window.NoticeBadgePill = BadgePill
    local function PaintNoticeBadge()
        local Notifications1 = Window.Library.Notifications
        if not Notifications1:IsEnabled() then
            BadgePill.Visible = false
            NoticeBadge1.Text = ""
            return
        end
        local Unread = Notifications1:UnreadCount()
        BadgePill.Visible = Unread > 0
        NoticeBadge1.Visible = true
        NoticeBadge1.Text = Unread > 9 and "9+" or tostring(Unread)
        NoticeBadge1.TextColor3 = Theme1.onColor(Window:Theme().Bad, Window:Theme().Text)
        BadgePill.BackgroundColor3 = Window:Theme().Bad
        BadgePill.Size = UDim2.fromOffset(Unread > 9 and 20 or 16, 12)
        if Window.NoticeIcon then
            Window.NoticeIcon.ImageColor3 = Unread > 0 and Window:Theme().Text or Window:Theme().SubText
        end
    end
    Window.NoticeBadgePaint = PaintNoticeBadge
    PaintNoticeBadge()
    Window.Library.Notifications:SubscribeLog(function() PaintNoticeBadge() end)
    h("Frame", { Name = "Spacer", BackgroundTransparency = 1, size = UDim2.fromOffset(6, 1), LayoutOrder = 90 }, Window.TopBar)
    Window.MinimizeButton, Window.MinimizeIcon = Window:MakeTopButton("MinimizeButton", kit.Icons.minus, 100, true)
    Window.CloseButton = Window:MakeTopButton("CloseButton", kit.Icons.close, 101, true)
    Window.StatsPills = h("Frame", {
        Name = "StatsPills", BackgroundTransparency = 1, Visible = false, AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.new(0, 252, 0.5, 0), size = UDim2.fromOffset(146, 28), ZIndex = 5,
        Children = { Helpers.listLayout(6, true, Enum.HorizontalAlignment.Left) },
    }, Window.TopFrame)
    local function pill(name, order, text)
        local box = h("Frame", {
            Name = name, BackgroundColor3 = theme.Tile, BorderSizePixel = 0, LayoutOrder = order,
            size = UDim2.fromOffset(60, 24), Children = { Corner(r.Chip), Stroke(theme.Line, 0.55, 1) },
        }, Window.StatsPills)
        local label = Helpers.label(text, {
            Size = UDim2.new(1, 0, 1, 0), Font = Enum.Font.GothamBold, TextSize = 11, color = theme.Mute,
            Align = Enum.TextXAlignment.Center, Parent = box,
        })
        box:SetAttribute("PillFor", name)
        return label
    end
    Window.FpsLabel = pill("FpsPill", 1, "- FPS")
    Window.PingLabel = pill("PingPill", 2, "9999 ms")
    Window.StatsPillsGap = 8
    Window.StatsPills.Size = UDim2.fromOffset(60 * 2 + 8, 24)
    Window.FpsLabel.Text = "000 FPS"
    Window.PingLabel.Text = "0000 ms"
    Window.TabContainer = h("Frame", {
        Name = "TabBar", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.new(0, 252, 0.5, 0), size = UDim2.fromOffset(380, 40), ZIndex = 5,
    }, Window.TopFrame)
    Window.TabScroll = h("ScrollingFrame", {
        Name = "TabScroll", Active = true, BackgroundTransparency = 1, BorderSizePixel = 0,
        size = UDim2.new(1, 0, 1, 0), ScrollBarThickness = 0,
        ScrollBarImageTransparency = 1, ScrollingDirection = Enum.ScrollingDirection.X,
        AutomaticCanvasSize = Enum.AutomaticSize.X, CanvasSize = UDim2.new(),
        ElasticBehavior = Enum.ElasticBehavior.WhenScrollable, ZIndex = 6, ClipsDescendants = true,
        Children = { Helpers.padding(0, 6, 0, 6) },
    }, Window.TabContainer)
    Window.TabLayout = h("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center,
        HorizontalAlignment = Enum.HorizontalAlignment.Left,
        SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 6),
    }, Window.TabScroll)
    Window.TabIndicator = h("Frame", {
        Name = "TabIndicator", BorderSizePixel = 0, ZIndex = 2, Visible = false,
        size = UDim2.fromScale(1, 1), Children = { Corner(r.Tile) },
    })
    kit.tone(Window.TabIndicator, theme.AccentSoft, theme.AccentDeep, 0)
    kit.tone(h("Frame", {
        Name = "Bar", BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -3),
        size = UDim2.new(0.4, 0, 0, 2), ZIndex = 3, Children = { Corner(0, 1) },
    }, Window.TabIndicator), theme.AccentLight, theme.Accent, 0)
    Window.TabScroll.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseWheel then
            local cur = Window.TabScroll.CanvasPosition
            motor.Tween(Window.TabScroll, { CanvasPosition = Vector2.new(math.max(0, cur.X - input.Position.Z * 70), 0) }, 0.15, "Quad.Out")
        end
    end)
    Window.MainContainer = h("Frame", {
        Name = "Pages", BackgroundTransparency = 1, Position = UDim2.fromOffset(Window.Pad, Window.HeaderH + 8),
        size = UDim2.fromOffset(Window.ContentW, Window.ContentH), ZIndex = 2, ClipsDescendants = true,
    }, Window.Body)
    Window.Container = h("Folder", { Name = "Container" }, Window.MainContainer)
    Window.PageCurtain = h("Frame", {
        Name = "PageCurtain", BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false, Active = false,
        size = UDim2.new(1, 0, 1, 0), ZIndex = 3, Children = { Corner(r.Window) },
    }, Window.Body)
    kit.tone(Window.PageCurtain, theme.BodyLit, theme.Body, 90)
    Window.Curtain = h("Frame", {
        Name = "Curtain", BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false, Active = false, ClipsDescendants = true,
        size = UDim2.new(1, 0, 1, 0), ZIndex = 60, Children = { Corner(r.Window) },
    }, Window.Body)
    kit.tone(Window.Curtain, theme.BodyLit, theme.Body, 90)
    Window.OpenScan = h("Frame", {
        Name = "OpenScan", BackgroundColor3 = theme.AccentLight, BackgroundTransparency = 1,
        BorderSizePixel = 0, size = UDim2.new(1, -24, 0, 2), Visible = false, Active = false, ZIndex = 61,
        Children = {
            Corner(0, 1),
            h("UIGradient", { Transparency = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, 0.2),
                NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(0.8, 0.2), NumberSequenceKeypoint.new(1, 1),
            }) }),
        },
    }, Window.Curtain)
    Window:LayoutHeader()
    if not Window.Save:Get("_opt_WinPos", nil) then
        motor.CancelAll(Window.Body)
        Window.Body.Position = UDim2.new(0.5, 0, 0.5, 0)
    end
    task.defer(function()
        if Window.TopBar and Window.TopBar.AbsoluteSize.X > 0 and Window.TopFrame then
            Window:LayoutHeader()
        else
            task.delay(0.1, function()
                if Window.TopBar and Window.TopBar.AbsoluteSize.X > 0 and Window.TopFrame then
                    Window:LayoutHeader()
                end
            end)
        end
    end)
    Window.ToggleClose = h("Frame", {
        Name = "ToggleClose", BackgroundColor3 = theme.Card, BackgroundTransparency = 1, BorderSizePixel = 0,
        Position = UDim2.new(0.016, 0, 0.219, 0), size = UDim2.fromOffset(74, 74), Active = true,
        Children = { Corner(0, 1) },
    }, Window.ScreenGui)
    Window.ToggleUIScale = h("UIScale", { Scale = 1 }, Window.ToggleClose)
    Window.ToggleLogo = h("ImageButton", {
        Name = "ToggleLogo", BackgroundTransparency = 1, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0.5, 0, 0.5, 0), size = UDim2.new(1, 0, 1, 0), AutoButtonColor = false,
        image = kit.Logo, Active = true, Children = { Corner(0, 1) },
    }, Window.ToggleClose)
    Window.TogglePulseScale = h("UIScale", { Name = "TogglePulseScale", scale = 1 }, Window.ToggleLogo)
    local geoms = Window.Save
    Window:Bind(Window.Body:GetPropertyChangedSignal("Position"), function()
        geoms.GeomDirty = os.clock()
        if geoms.GeomJob then return end
        geoms.GeomJob = task.delay(2, function()
            geoms.GeomJob = nil
            if Window.Minimized then return end
            local p = Window.Body.Position
            geoms:ElementSave("_opt_WinPos", { x = p.X.Scale, xo = p.X.Offset, y = p.Y.Scale, yo = p.Y.Offset })
        end)
    end)
    local SavedPos = Window.Save:Get("_opt_WinPos", nil)
    local Restored = false
    if type(SavedPos) == "table" and (tonumber(SavedPos.x) or tonumber(SavedPos.y)) then
        local px = UDim2.new(tonumber(SavedPos.x) or 0.5, tonumber(SavedPos.xo) or 0, tonumber(SavedPos.y) or 0.5, tonumber(SavedPos.yo) or 0)
        Window.Body.Position = px
        Window:ClampBody()
        local after = Window.Body.Position
        local area = Window:GetArea()
        local s = math.max(Window.UIScale.Scale, 0.01)
        local hw = Window.Body.Size.X.Offset * s / 2
        local hh = Window.Body.Size.Y.Offset * s / 2
        local cx = area.X * after.X.Scale + after.X.Offset
        local cy = area.Y * after.Y.Scale + after.Y.Offset
        Restored = cx > hw and cx < area.X - hw and cy > hh and cy < area.Y - hh
    end
    if not Restored then
        motor.CancelAll(Window.Body)
        Window.Body.Position = UDim2.new(0.5, 0, 0.5, 0)
    end
    Helpers.MakeDraggable(Window.TopFrame, Window.Body, uis, function(Signal, fn) return Window:Bind(Signal, fn) end,
        function() Window:ClampBody() end)
    Window:SetupToggle()
    Window:SetupWindowButtons()
    Window:SetupSearch()
    Window.ActivePanel = ActivePanel.Create(Window)
    Window:BuildDefaultTab()
    Window:SetupOnboarding()
    Window:UpdateAutoScale()
    Window:PresentUI()
    do
        local tries = 0
        local function Settle()
            if Window.Destroyed then return end
            tries = tries + 1
            local gui = Window.ScreenGui
            local size = gui and gui.AbsoluteSize or Vector2.new(0, 0)
            if size.X >= 50 and size.Y >= 50 then
                Window:UpdateAutoScale()
                if Window.LayoutHeader then Window:LayoutHeader() end
                Window:ClampBody()
                return
            end
            if tries < 40 then
                task.delay(0.1, Settle)
            end
        end
        task.defer(Settle)
    end
    do
        local Camera = workspace.CurrentCamera
        local RefitQueued = false
        local LastArea
        local function refit()
            if Window.Destroyed then return end
            local area = Window:GetArea()
            if LastArea and math.abs(area.X - LastArea.X) < 0.5 and math.abs(area.Y - LastArea.Y) < 0.5 then return end
            LastArea = area
            local pref = Window.PreferredScale or Window:ScaleFromStored()
            Window:SetUIScalePreview(pref)
            if Window.LayoutHeader then Window:LayoutHeader() end
            Window:ClampBody()
            if Window.GetScaleReadout then
                local label = Window:GetScaleReadout()
                if label then label() end
            end
        end
        local function QueueRefit()
            if RefitQueued then return end
            RefitQueued = true
            task.defer(function()
                RefitQueued = false
                refit()
            end)
        end
        if Camera then
            Window:Bind(Camera:GetPropertyChangedSignal("ViewportSize"), QueueRefit)
        end
        Window:Bind(Window.ScreenGui:GetPropertyChangedSignal("AbsoluteSize"), QueueRefit)
        Window:Bind(Window.UIScale:GetPropertyChangedSignal("Scale"), function()
            if Window.LayoutHeader then task.defer(function() Window:LayoutHeader() end) end
        end)
    end
    table.insert(self.Windows, Window)
    return Window
end
QuantumOnyx.Motor = motor
QuantumOnyx.DestroyGui = function(self)
    for i = #self.Windows, 1, -1 do self.Windows[i]:Destroy() end
end
return QuantumOnyx
