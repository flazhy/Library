local HttpService = game:GetService("HttpService")
local Ayaha = {}
local FAMILY = "Ayaha"
local URL = "https://raw.githubusercontent.com/flazhy/QuantumOnyx/main/Util/LibraryModule/Ayaha.ttf"
local LETTERS = "^[A-Za-z ]+$"
local cache = {}
local function environment()
    return getgenv and getgenv() or nil
end
local function assetFn()
    local env = environment()
    return getcustomasset or (env and env.getcustomasset) or getsynasset or (env and env.getsynasset)
end
local function ensureFolder(path)
    if type(isfolder) ~= "function" or type(makefolder) ~= "function" then return false end
    local current = ""
    for part in string.gmatch(path, "[^/\\]+") do
        current = current == "" and part or (current .. "/" .. part)
        if not isfolder(current) then
            local ok = pcall(makefolder, current)
            if not ok and not isfolder(current) then return false end
        end
    end
    return current ~= ""
end
local function validFont(data)
    if type(data) ~= "string" or #data < 1000 then return false end
    local signature = data:sub(1, 4)
    return signature == "\0\1\0\0" or signature == "OTTO" or signature == "true"
end
local function fetchFont()
    local ok, data = pcall(function() return game:HttpGet(URL) end)
    if not ok or not validFont(data) then
        local env = getgenv and getgenv() or nil
        local requestFn = (syn and syn.request) or http_request or (http and http.request) or request or httprequest
            or (env and env.request) or (env and env.http_request) or (env and env.httprequest)
        if type(requestFn) == "function" then
            local requestOk, response = pcall(requestFn, { Url = URL, Method = "GET" })
            if requestOk and type(response) == "table" and (not response.StatusCode or response.StatusCode == 200) then
                data = response.Body
            else
                data = nil
            end
        else
            data = nil
        end
    end
    return validFont(data) and data or nil
end
function Ayaha.Fits(text)
    return type(text) == "string" and text:match(LETTERS) ~= nil
end
function Ayaha.Data()
    return fetchFont()
end
function Ayaha.Face(folder)
    folder = type(folder) == "string" and folder ~= "" and folder or "Quantum Onyx Next"
    local resolve = assetFn()
    if type(writefile) ~= "function" or type(resolve) ~= "function" or type(Font) == "nil" then return nil end
    local dir = folder .. "/Assets"
    local ttf = dir .. "/Ayaha.ttf"
    local json = dir .. "/Ayaha.json"
    local kept = cache[folder]
    if kept and (type(isfile) ~= "function" or isfile(ttf)) then return kept end
    local ok, face = pcall(function()
        if not ensureFolder(dir) then return nil end
        local current = false
        if type(isfile) == "function" and type(readfile) == "function" and isfile(ttf) then
            local read, content = pcall(readfile, ttf)
            current = read and validFont(content)
        end
        if not current then
            local data = fetchFont()
            if not data then return nil end
            writefile(ttf, data)
        end
        local asset = resolve(ttf)
        writefile(json, HttpService:JSONEncode({
            name = FAMILY,
            faces = { { name = "Regular", weight = 400, style = "normal", assetId = asset } },
        }))
        return Font.new(resolve(json))
    end)
    if ok and face then
        cache[folder] = face
        return face
    end
    return nil
end
return Ayaha
