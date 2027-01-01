local Config = {
    BaseUrl = "https://raw.githubusercontent.com/flazhy/Library/a6e99a0c60ff0a0d699b40e1c14bb617178d94be/Modules/",
    Attempts = 3,
    Files = {
        "Services", "Motor", "Theme", "Helpers", "Kit", "Ayaha",
        "ActivePanel", "Island", "VirtualList", "Flags", "Home", "Media",
        "SaveSystem", "Notification", "Shared", "Translate", "Window",
        "Search", "Header", "Settings", "Tabs", "Controls",
        "Create",
    },
}

local Loader = { Library = {}, Chunks = {}, Waiting = #Config.Files }

function Loader:Supported()
    if game == nil or game.ClassName ~= "DataModel" then return false end
    if typeof and typeof(game.Players) ~= "Instance" then return false end
    return (type and pcall and rawget and rawset) ~= nil
end

function Loader:Fetch(Name)
    for i = 1, Config.Attempts do
        local Fetched, Source = pcall(game.HttpGet, game, Config.BaseUrl .. Name .. ".lua")
        self.Chunks[Name] = Fetched and string.find(Source, "return", 1, true) and loadstring(Source, "=" .. Name) or nil
        if self.Chunks[Name] then break end
        task.wait(0.4 * i)
    end
    self.Waiting = self.Waiting - 1
end

function Loader:Build()
    for _, v in ipairs(Config.Files) do
        task.spawn(self.Fetch, self, v)
    end
    while self.Waiting > 0 do task.wait() end
    for _, v in ipairs(Config.Files) do
        self.Library[v] = assert(self.Chunks[v], "[QuantumOnyx] " .. v .. " could not be loaded")(self.Library)
    end
    return self.Library.Create
end

if not Loader:Supported() then
    warn("[QuantumOnyx] unsupported environment")
    return
end

return Loader:Build()
