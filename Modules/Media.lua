return function(Dependencies)
    local media = {}
    function media.PathToAsset(path, FolderName)
        if type(path) ~= "string" or path == "" then return nil end
        local Trimmed = path:gsub("^%s+", ""):gsub("%s+$", "")
        if Trimmed == "" then return nil end
        if Trimmed:match("^%d+$") then
            return "rbxassetid://" .. Trimmed
        end
        if Trimmed:find("^rbxassetid://") or Trimmed:find("^rbxasset://") or Trimmed:find("^http://") or Trimmed:find("^https://") then
            return Trimmed
        end
        local CustomAssetFn = getcustomasset or (getgenv and getgenv().getcustomasset) or getsynasset or (getgenv and getgenv().getsynasset)
        if CustomAssetFn then
            local NoException, asset = pcall(CustomAssetFn, Trimmed)
            if NoException and type(asset) == "string" and asset ~= "" then return asset end
            if FolderName then
                local FolderPath1 = FolderName .. "/" .. Trimmed
                NoException, asset = pcall(CustomAssetFn, FolderPath1)
                if NoException and type(asset) == "string" and asset ~= "" then return asset end
                local FolderPath2 = FolderName .. "\\" .. Trimmed
                NoException, asset = pcall(CustomAssetFn, FolderPath2)
                if NoException and type(asset) == "string" and asset ~= "" then return asset end
            end
            NoException, asset = pcall(function() return CustomAssetFn(Trimmed, true) end)
            if NoException and type(asset) == "string" and asset ~= "" then return asset end
        end
        return Trimmed
    end
    function media.ListImages(Folder)
        local Images = {}
        if not (isfolder and listfiles and isfolder(Folder)) then return Images end
        local NoException, files = pcall(listfiles, Folder)
        if not NoException or not files then return Images end
        for _,p in ipairs(files) do
            local lower = string.lower(p)
            if lower:find("%.png") or lower:find("%.jpe?g") or lower:find("%.webp") or lower:find("%.gif") or lower:find("%.bmp") then
                table.insert(Images, p)
            end
        end
        table.sort(Images)
        return Images
    end
    function media.ListVideos(Folder)
        local Videos = {}
        if not (isfolder and listfiles and isfolder(Folder)) then return Videos end
        local NoException, files = pcall(listfiles, Folder)
        if not NoException or not files then return Videos end
        for _,p in ipairs(files) do
            local lower = string.lower(p)
            if lower:find("%.webm") or lower:find("%.mp4") or lower:find("%.mov") or lower:find("%.mkv") or lower:find("%.avi") then
                table.insert(Videos, p)
            end
        end
        table.sort(Videos)
        return Videos
    end
    function media.IsVideo(path)
        if type(path) ~= "string" then return false end
        local lower = string.lower(path):gsub("%s+$", "")
        return lower:find("%.webm") ~= nil or lower:find("%.mp4") ~= nil or lower:find("%.mov") ~= nil or lower:find("%.mkv") ~= nil or lower:find("%.avi") ~= nil or lower:find("%[vid%]") ~= nil
    end
    return media
end
