function GetLibrary(requested)
    local notif = loadstring(game:HttpGet("https://raw.githubusercontent.com/SCRIPTHUB-dev-god/core-ui/refs/heads/main/notification.lua"))()
    local url
    if requested == "latest" then
        url = "https://raw.githubusercontent.com/SCRIPTHUB-dev-god/User-Interface/refs/heads/main/ui-loader/fireui-v1.0.2.lua"
    else
        url = "https://raw.githubusercontent.com/SCRIPTHUB-dev-god/User-Interface/refs/heads/main/ui-loader/fireui-"..requested..".lua"
    end
    local success, lib = pcall(function()
        return loadstring(game:HttpGet(url, true))()
    end)
    if not success or not lib then
        notif.send("Error!", "Version "..tostring(requested).." not found! Fallback to v1.0.1", 5)
        local fallbackUrl = "https://raw.githubusercontent.com/SCRIPTHUB-dev-god/User-Interface/refs/heads/main/ui-loader/fireui-v1.0.1.lua"
        lib = loadstring(game:HttpGet(fallbackUrl, true))()
    end
    return lib
end
