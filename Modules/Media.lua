local Media = {}
function Media.PathToAsset(path, folderName)
    if type(path) ~= "string" or path == "" then return nil end
    local trimmed = path:gsub("^%s+", ""):gsub("%s+$", "")
    if trimmed == "" then return nil end
    if trimmed:match("^%d+$") then
        return "rbxassetid://" .. trimmed
    end
    if trimmed:find("^rbxassetid://") or trimmed:find("^rbxasset://")
        or trimmed:find("^http://") or trimmed:find("^https://") then
        return trimmed
    end
    local customAssetFn = getcustomasset or (getgenv and getgenv().getcustomasset)
        or getsynasset or (getgenv and getgenv().getsynasset)
    if customAssetFn then
        local ok, asset = pcall(customAssetFn, trimmed)
        if ok and type(asset) == "string" and asset ~= "" then return asset end
        if folderName then
            local folderPath1 = folderName .. "/" .. trimmed
            ok, asset = pcall(customAssetFn, folderPath1)
            if ok and type(asset) == "string" and asset ~= "" then return asset end
            local folderPath2 = folderName .. "\\" .. trimmed
            ok, asset = pcall(customAssetFn, folderPath2)
            if ok and type(asset) == "string" and asset ~= "" then return asset end
        end
        ok, asset = pcall(function() return customAssetFn(trimmed, true) end)
        if ok and type(asset) == "string" and asset ~= "" then return asset end
    end
    return trimmed
end
function Media.ListImages(folder)
    local images = {}
    if not (isfolder and listfiles and isfolder(folder)) then return images end
    local ok, files = pcall(listfiles, folder)
    if not ok or not files then return images end
    for _, path in ipairs(files) do
        local lower = string.lower(path)
        if lower:find("%.png") or lower:find("%.jpe?g") or lower:find("%.webp")
            or lower:find("%.gif") or lower:find("%.bmp") then
            table.insert(images, path)
        end
    end
    table.sort(images)
    return images
end
function Media.ListVideos(folder)
    local videos = {}
    if not (isfolder and listfiles and isfolder(folder)) then return videos end
    local ok, files = pcall(listfiles, folder)
    if not ok or not files then return videos end
    for _, path in ipairs(files) do
        local lower = string.lower(path)
        if lower:find("%.webm") or lower:find("%.mp4") or lower:find("%.mov")
            or lower:find("%.mkv") or lower:find("%.avi") then
            table.insert(videos, path)
        end
    end
    table.sort(videos)
    return videos
end
function Media.IsVideo(path)
    if type(path) ~= "string" then return false end
    local lower = string.lower(path):gsub("%s+$", "")
    return lower:find("%.webm") ~= nil or lower:find("%.mp4") ~= nil
        or lower:find("%.mov") ~= nil or lower:find("%.mkv") ~= nil
        or lower:find("%.avi") ~= nil or lower:find("%[vid%]") ~= nil
end
return Media
