local Library = ...
local Helpers, Theme = Library.Helpers, Library.Theme
local HttpService, RequestUtils = Library.Shared.HttpService, Library.Shared.RequestUtils
local Themes = Theme.Themes
local ActiveTheme = Themes.Purple
local PAL = setmetatable({}, { __index = function(_, key) return ActiveTheme[key] end })
local function CurrentTheme() return ActiveTheme end
local function setActiveTheme(name)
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
    local values, parts, at = {}, {}, 1
    while at <= #text do
        local first, last = text:find("%d+", at)
        if not first then
            parts[#parts + 1] = text:sub(at)
            break
        end
        while text:sub(last + 1, last + 1):match("[,%.]") and text:sub(last + 2, last + 2):match("%d") do
            local _, longer = text:find("%d+", last + 2)
            last = longer
        end
        parts[#parts + 1] = text:sub(at, first - 1)
        values[#values + 1] = text:sub(first, last)
        parts[#parts + 1] = "QONXNUM" .. (#values - 1) .. "XQ"
        at = last + 1
    end
    return table.concat(parts), values
end
local function PlaceholderCount(text)
    local count = 0
    for _ in text:gmatch("QONXNUM%d+XQ") do count = count + (1) end
    return count
end
local function Fill(template, values)
    local used = 0
    local filled = template:gsub("QONXNUM(%d+)XQ", function(index)
        local value = values[tonumber(index) + 1]
        if value then used = used + (1) end
        return value
    end)
    if used ~= #values then return nil end
    return filled
end
local function CacheKey(lang, template)
    return lang .. ":" .. template
end
local function Store(lang, template, translated)
    local good = type(translated) == "string" and translated ~= "" and PlaceholderCount(translated) == PlaceholderCount(template)
    if good then
        TranslationData.Cache[CacheKey(lang, template)] = translated
        return true
    end
    TranslationData.Cache[CacheKey(lang, template)] = nil
    return false
end
local Pump
local function Enqueue(template)
    local data = TranslationData
    if data.Queued[template] then return end
    if not template:find("%a%a") or template:match("^%s*QONXNUM%d+XQ%s*[mM][sS]%s*$") then
        data.Cache[CacheKey(data.Current, template)] = false
        return
    end
    data.Queued[template] = true
    data.Waiting[#data.Waiting + 1] = template
    Pump()
end
local function Sync(instance, entry)
    local data = TranslationData
    local now = instance.Text
    if now ~= entry.shown and now ~= entry.original then
        if now == "" or now:find("<%a[^>]*>") then
            entry.original, entry.shown, entry.template = now, now, nil
            return
        end
        entry.original, entry.template = now, nil
    end
    local goal = entry.original
    if goal == "" or goal:find("<%a[^>]*>") then entry.shown = goal; return end
    if data.Current ~= "en" then
        if not entry.template then entry.template, entry.values = Templatize(goal) end
        local hit = data.Cache[CacheKey(data.Current, entry.template)]
        if hit then
            goal = Fill(hit, entry.values) or entry.original
        elseif hit == nil then
            Enqueue(entry.template)
        end
    end
    entry.shown = goal
    if goal ~= now then
        entry.writing = true
        pcall(function() instance.Text = goal end)
        entry.writing = false
    end
end
local function RegisterTranslatable(instance, text)
    if not instance then return end
    if type(text) ~= "string" or text == "" or text:find("<%a[^>]*>") then
        TranslationData.RegisteredElements[instance] = nil
        return
    end
    local entry = { original = text, shown = text }
    TranslationData.RegisteredElements[instance] = entry
    if not TranslationData.ObservedElements[instance] then
        TranslationData.ObservedElements[instance] = true
        instance:GetPropertyChangedSignal("Text"):Connect(function()
            local current = TranslationData.RegisteredElements[instance]
            if current and not current.writing then Sync(instance, current) end
        end)
    end
    if TranslationData.Current ~= "en" then Sync(instance, entry) end
end
local function tlabel(text, opts)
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
    for line in (text .. "\n"):gmatch("(.-)\n") do lines[#lines + 1] = line end
    return lines
end
local function DecodeTranslation(body)
    if type(body) ~= "string" or body == "" then return nil end
    local ok, decoded = pcall(function() return HttpService:JSONDecode(body) end)
    if not ok or type(decoded) ~= "table" or type(decoded[1]) ~= "table" then return nil end
    local pieces = {}
    for _, segment in ipairs(decoded[1]) do
        if type(segment) == "table" and type(segment[1]) == "string" then pieces[#pieces + 1] = segment[1] end
    end
    local joined = table.concat(pieces)
    return joined ~= "" and joined or nil
end
local function Request(lang, lines)
    local env = getgenv and getgenv() or nil
    local requesters, seen = {}, {}
    local REAL_HTTP = (syn and syn.request) or http_request
        or (type(http) == "table" and http.request) or request or httprequest
    RequestUtils:AddUnique(requesters, seen, REAL_HTTP)
    RequestUtils:AddUnique(requesters, seen, env and env.request)
    RequestUtils:AddUnique(requesters, seen, env and env.http_request)
    RequestUtils:AddUnique(requesters, seen, env and env.httprequest)
    local function ReadUrl(url)
        local fetchers = {}
        for _, requester in ipairs(requesters) do
            local send, requestUrl = requester, url
            fetchers[#fetchers + 1] = function()
                local response = send({ Url = requestUrl, Method = "GET", Headers = { ["Accept"] = "application/json" } })
                if type(response) == "string" then return response end
                if type(response) ~= "table" then return nil end
                local status = tonumber(response.StatusCode or response.Status or response.status_code)
                if status and (status < 200 or status >= 300) then return nil end
                return response.Body or response.body
            end
        end
        fetchers[#fetchers + 1] = function() return game:HttpGet(url) end
        fetchers[#fetchers + 1] = function() return HttpService:GetAsync(url) end
        fetchers[#fetchers + 1] = function()
            local response = HttpService:RequestAsync({ Url = url, Method = "GET", Headers = { ["Accept"] = "application/json" } })
            if type(response) == "table" and response.Success then return response.Body end
            return nil
        end
        for _, fetch in ipairs(fetchers) do
            local ok, body = pcall(fetch)
            if ok and type(body) == "string" and body ~= "" then return body end
        end
        return nil
    end
    local query = HttpService:UrlEncode(table.concat(lines, "\n"))
    local urls = {
        string.format(TRANSLATE_URL, lang, query),
        string.format("https://translate.google.com/translate_a/single?client=gtx&sl=auto&tl=%s&dt=t&q=%s", lang, query),
    }
    for _, url in ipairs(urls) do
        local translated = DecodeTranslation(ReadUrl(url))
        if translated then return translated end
    end
    local memoryLang = ({ fil = "tl", ["zh-cn"] = "zh-CN", ["zh-tw"] = "zh-TW" })[lang] or lang
    local linesTranslated = {}
    for index, line in ipairs(lines) do
        local memoryUrl = "https://api.mymemory.translated.net/get?q=" .. HttpService:UrlEncode(line)
            .. "&langpair=en%7C" .. HttpService:UrlEncode(memoryLang)
        local body = ReadUrl(memoryUrl)
        local ok, decoded = pcall(function() return HttpService:JSONDecode(body or "") end)
        local translated = ok and decoded and decoded.responseData and decoded.responseData.translatedText
        if type(translated) ~= "string" or translated == "" then return nil end
        translated = translated:gsub("&quot;", '"'):gsub("&#39;", "'"):gsub("&#x27;", "'")
            :gsub("&lt;", "<"):gsub("&gt;", ">"):gsub("&amp;", "&")
        linesTranslated[index] = translated
    end
    return #linesTranslated > 0 and table.concat(linesTranslated, "\n") or nil
end
local function Translate(lang, lines)
    local joined = Request(lang, lines)
    if not joined then
        if #lines <= 1 then return false end
        local middle = math.floor(#lines / 2)
        local left = Translate(lang, { table.unpack(lines, 1, middle) })
        local right = Translate(lang, { table.unpack(lines, middle + 1) })
        return left and right
    end
    if #lines == 1 then
        return Store(lang, lines[1], (joined:gsub("\n$", "")))
    end
    local result = SplitLines(joined)
    if #result > #lines and result[#result] == "" then result[#result] = nil end
    if #result == #lines then
        local valid = true
        for i, template in ipairs(lines) do
            if not Store(lang, template, result[i]) then valid = false end
        end
        if valid then return true end
    end
    local middle = math.floor(#lines / 2)
    return Translate(lang, { table.unpack(lines, 1, middle) }) and Translate(lang, { table.unpack(lines, middle + 1) })
end
local function TakeBatch(lang)
    local data = TranslationData
    local batch, chars = {}, 0
    for _, template in ipairs(data.Waiting) do
        if data.Cache[CacheKey(lang, template)] == nil then
            if #batch > 0 and (template:find("\n", 1, true)
                or #batch >= BATCH_LINES or chars + #template + 1 > BATCH_CHARS) then
                break
            end
            batch[#batch + 1] = template
            chars = chars + #template + 1
            if template:find("\n", 1, true) then break end
        end
    end
    return batch
end
local function Prune(lang)
    local data = TranslationData
    local keep = {}
    data.Queued = {}
    for _, template in ipairs(data.Waiting) do
        if data.Cache[CacheKey(lang, template)] == nil then
            keep[#keep + 1] = template
            data.Queued[template] = true
        end
    end
    data.Waiting = keep
end
local function Refresh()
    for instance, entry in pairs(TranslationData.RegisteredElements) do Sync(instance, entry) end
end
Pump = function()
    local data = TranslationData
    if data.Working or data.Current == "en" or #data.Waiting == 0 then return end
    data.Working = true
    task.delay(COALESCE, function()
        local failures, pause, gaveUp = 0, RETRY_FIRST, false
        while data.Current ~= "en" and #data.Waiting > 0 do
            local lang = data.Current
            local batch = TakeBatch(lang)
            if #batch == 0 then
                Prune(lang)
                break
            end
            if Translate(lang, batch) then
                failures, pause = 0, RETRY_FIRST
                if data.Current == lang then Prune(lang) end
                Refresh()
                task.wait(BATCH_GAP)
            else
                failures = failures + (1)
                if failures >= RETRY_LIMIT then
                    gaveUp = true
                    break
                end
                task.wait(pause)
                pause = math.min(pause * 2, RETRY_LONGEST)
            end
        end
        data.Working = false
        if gaveUp then
            local retryLanguage = data.Current
            if data.Notify then data.Notify("Translation requests failed. Check that your executor allows HTTP requests, then the library will retry automatically.") end
            task.delay(RETRY_LONGEST, function()
                if data.Current ~= retryLanguage or data.Working or #data.Waiting == 0 then return end
                data.Waiting, data.Queued = {}, {}
                Refresh()
                Pump()
            end)
        else
            if data.Current ~= "en" and #data.Waiting == 0 and data.Notify then
                data.Notify("Interface translation applied.")
            end
            Pump()
        end
    end)
end
local function OnScreen(instance)
    local node = instance
    while node and node:IsA("GuiObject") do
        if not node.Visible then return false end
        node = node.Parent
    end
    return node ~= nil
end
local function ApplyTranslation(langCode)
    local data = TranslationData
    data.Current = langCode
    data.Waiting, data.Queued = {}, {}
    local shown, hidden = {}, {}
    for instance, entry in pairs(data.RegisteredElements) do
        local list = OnScreen(instance) and shown or hidden
        list[#list + 1] = { instance, entry }
    end
    for _, list in ipairs({ shown, hidden }) do
        for _, pair in ipairs(list) do Sync(pair[1], pair[2]) end
    end
end
return {
    ApplyTranslation = ApplyTranslation,
    CurrentTheme = CurrentTheme,
    PAL = PAL,
    RegisterTranslatable = RegisterTranslatable,
    Themes = Themes,
    TranslatedText = TranslatedText,
    TranslationData = TranslationData,
    setActiveTheme = setActiveTheme,
    tlabel = tlabel,
}
