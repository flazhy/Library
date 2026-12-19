return function(Dependencies)
    local HttpService = game:GetService("HttpService")
    local ayaha = {}
    local FAMILY = "Ayaha"
    local url = "https://raw.githubusercontent.com/flazhy/QuantumOnyx/main/Util/LibraryModule/Ayaha.ttf"
    local LETTERS = "^[A-Za-z ]+$"
    local cache = {}
    local function Environment()
        return getgenv and getgenv() or nil
    end
    local function AssetFn()
        local env = Environment()
        return getcustomasset or (env and env.getcustomasset) or getsynasset or (env and env.getsynasset)
    end
    local function EnsureFolder(path)
        if type(isfolder) ~= "function" or type(makefolder) ~= "function" then return false end
        local Current = ""
        for p in string.gmatch(path, "[^/\\]+") do
            Current = Current == "" and p or (Current .. "/" .. p)
            if not isfolder(Current) then
                local NoException = pcall(makefolder, Current)
                if not NoException and not isfolder(Current) then return false end
            end
        end
        return Current ~= ""
    end
    local function ValidFont(data)
        if type(data) ~= "string" or #data < 1000 then return false end
        local Signature = data:sub(1, 4)
        return Signature == "\0\1\0\0" or Signature == "OTTO" or Signature == "true"
    end
    local function FetchFont()
        local NoException, data = pcall(function() return game:HttpGet(url) end)
        if not NoException or not ValidFont(data) then
            local env = getgenv and getgenv() or nil
            local RequestFn = (syn and syn.request) or http_request or (http and http.request) or request or httprequest or (env and env.request) or (env and env.http_request) or (env and env.httprequest)
            if type(RequestFn) == "function" then
                local RequestOk, Response = pcall(RequestFn, { Url = url, Method = "GET" })
                if RequestOk and type(Response) == "table" and (not Response.StatusCode or Response.StatusCode == 200) then
                    data = Response.Body
                else
                    data = nil
                end
            else
                data = nil
            end
        end
        return ValidFont(data) and data or nil
    end
    function ayaha.Fits(text)
        return type(text) == "string" and text:match(LETTERS) ~= nil
    end
    function ayaha.Data()
        return FetchFont()
    end
    function ayaha.Face(Folder)
        Folder = type(Folder) == "string" and Folder ~= "" and Folder or "Quantum Onyx Next"
        local Resolve = AssetFn()
        if type(writefile) ~= "function" or type(Resolve) ~= "function" or type(Font) == "nil" then return nil end
        local dir = Folder .. "/Assets"
        local ttf = dir .. "/Ayaha.ttf"
        local json = dir .. "/Ayaha.json"
        local kept = cache[Folder]
        if kept and (type(isfile) ~= "function" or isfile(ttf)) then return kept end
        local NoException, face = pcall(function()
            if not EnsureFolder(dir) then return nil end
            local Current = false
            if type(isfile) == "function" and type(readfile) == "function" and isfile(ttf) then
                local read, Content = pcall(readfile, ttf)
                Current = read and ValidFont(Content)
            end
            if not Current then
                local data = FetchFont()
                if not data then return nil end
                writefile(ttf, data)
            end
            local asset = Resolve(ttf)
            writefile(json, HttpService:JSONEncode({
                name = FAMILY,
                faces = { { name = "Regular", weight = 400, style = "normal", assetId = asset } },
            }))
            return Font.new(Resolve(json))
        end)
        if NoException and face then
            cache[Folder] = face
            return face
        end
        return nil
    end
    return ayaha
end
