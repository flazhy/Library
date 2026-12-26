local Library = ...
local Helpers = Library.Helpers
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")
local TextService = game:GetService("TextService")
local CoreGui = (gethui and gethui()) or game:GetService("CoreGui")
local h, C = Helpers.h, Helpers.C
local corner, stroke = Helpers.corner, Helpers.stroke
local WHITE = Color3.new(1, 1, 1)
local Dummy
Dummy = setmetatable({}, { __index = function() return function() return Dummy end end })
local function lookupEnum(enum, name)
    local ok, item = pcall(function() return enum[name] end)
    return ok and item or nil
end
local function toInput(value)
    if typeof(value) == "EnumItem" then return value end
    if type(value) ~= "string" then return nil end
    return lookupEnum(Enum.KeyCode, value) or lookupEnum(Enum.UserInputType, value)
end
local function checkCondition(cond)
    if cond == nil then return true end
    if type(cond) == "function" then
        local ok, res = pcall(cond)
        return ok and res
    end
    if type(cond) == "table" and type(cond.fn) == "function" then
        local ok, res = pcall(cond.fn)
        return ok and res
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
function RequestUtils:AddUnique(Requesters, Seen, Requester)
    if type(Requester) == "function" and not Seen[Requester] then
        Seen[Requester] = true
        Requesters[#Requesters + 1] = Requester
    end
end
local function FetchIconJson()
    local env
    pcall(function() env = getgenv and getgenv() or nil end)
    local requesters, seen = {}, {}
    RequestUtils:AddUnique(requesters, seen, syn and syn.request)
    RequestUtils:AddUnique(requesters, seen, http_request)
    RequestUtils:AddUnique(requesters, seen, type(http) == "table" and http.request)
    RequestUtils:AddUnique(requesters, seen, request)
    RequestUtils:AddUnique(requesters, seen, httprequest)
    RequestUtils:AddUnique(requesters, seen, env and env.request)
    RequestUtils:AddUnique(requesters, seen, env and env.http_request)
    RequestUtils:AddUnique(requesters, seen, env and env.httprequest)
    for _, send in ipairs(requesters) do
        local ok, response = pcall(send, {
            Url = ICON_JSON_URL, Method = "GET", Headers = { ["Accept"] = "application/json" },
        })
        if ok then
            if type(response) == "string" and response ~= "" then return response end
            if type(response) == "table" then
                local status = tonumber(response.StatusCode or response.Status or response.status_code)
                local body = response.Body or response.body
                if (not status or (status >= 200 and status < 300)) and type(body) == "string" and body ~= "" then
                    return body
                end
            end
        end
    end
    local fetchers = {
        function() return game:HttpGet(ICON_JSON_URL) end,
        function() return HttpService:GetAsync(ICON_JSON_URL) end,
        function()
            local response = HttpService:RequestAsync({
                Url = ICON_JSON_URL, Method = "GET", Headers = { ["Accept"] = "application/json" },
            })
            return type(response) == "table" and response.Success and response.Body or nil
        end,
    }
    for _, fetch in ipairs(fetchers) do
        local ok, body = pcall(fetch)
        if ok and type(body) == "string" and body ~= "" then return body end
    end
    return nil
end
local function LoadRemoteIcons()
    if RemoteIconsLoaded or RemoteIconsLoading then return end
    RemoteIconsLoading = true
    task.spawn(function()
        local body = FetchIconJson()
        local ok, decoded = pcall(function() return HttpService:JSONDecode(body or "") end)
        local icons = ok and type(decoded) == "table" and (decoded.icons or decoded) or nil
        local loaded = false
        if type(icons) == "table" then
            for name, asset in pairs(icons) do
                local key = type(name) == "string" and string.lower(name) or nil
                local id = type(asset) == "number" and ("rbxassetid://" .. tostring(asset)) or asset
                if key and type(id) == "string" and id:match("^rbxassetid://%d+$") then
                    RemoteIconMapping[key] = id
                    loaded = true
                end
            end
        end
        if loaded then
            RemoteIconsLoaded = true
            for _, pending in ipairs(PendingSectionIcons) do
                local image = pending.Image
                local remote = RemoteIconMapping[pending.Name]
                if remote and image and image.Parent then image.Image = remote end
            end
            table.clear(PendingSectionIcons)
        end
        RemoteIconsLoading = false
    end)
end

return {
    C = C,
    CoreGui = CoreGui,
    Dummy = Dummy,
    HttpService = HttpService,
    IconMapping = IconMapping,
    LoadRemoteIcons = LoadRemoteIcons,
    PendingSectionIcons = PendingSectionIcons,
    Players = Players,
    RemoteIconMapping = RemoteIconMapping,
    RequestUtils = RequestUtils,
    RunService = RunService,
    TextService = TextService,
    UIS = UIS,
    WHITE = WHITE,
    checkCondition = checkCondition,
    corner = corner,
    h = h,
    lookupEnum = lookupEnum,
    stroke = stroke,
    toInput = toInput,
}
