-- Propósito: Carga iconos y administra la caché de imágenes.
return function(context)
    local HttpService = context.HttpService
    local ContentProvider = context.ContentProvider
    local genv = context.genv
    local NextUI = context.NextUI

    -- Nota: Los iconos se incluyen como datos locales del bundle.
    local catalog = require("core.IconAssets").assets
    local getStoredIcon = require("assets.IconStore")(context, catalog)
    local IconAssets = setmetatable({}, {
        __index = function(_, name)
            return getStoredIcon(name)
        end,
    })
    NextUI.Icons = table.freeze(IconAssets)
    NextUI.IconNames = {}
    for name in pairs(catalog) do
        table.insert(NextUI.IconNames, name)
    end
    table.sort(NextUI.IconNames)
    table.freeze(NextUI.IconNames)

    local preloaded = genv.NextUIPreloaded or {}
    genv.NextUIPreloaded = preloaded

    NextUI._iconsReady = true
    local iconQueue, iconQueued = {}, {}
    local iconFlushScheduled, iconFlushing = false, false

    local function flushIcons()
        if iconFlushing then
            return
        end
        iconFlushing = true
        task.spawn(function()
            while #iconQueue > 0 do
                local batch = iconQueue
                iconQueue = {}
                for i = 1, #batch, 100 do
                    local chunk = { table.unpack(batch, i, math.min(i + 99, #batch)) }
                    local ok = pcall(function()
                        ContentProvider:PreloadAsync(chunk)
                    end)
                    for _, id in ipairs(chunk) do
                        if ok then
                            preloaded[id] = true
                        end
                        iconQueued[id] = nil
                    end
                end
            end
            iconFlushing = false
            NextUI._iconsReady = true
        end)
    end

    local function queueIcon(id)
        if type(id) ~= "string" or preloaded[id] or iconQueued[id] then
            return
        end
        iconQueued[id] = true
        iconQueue[#iconQueue + 1] = id
        NextUI._iconsReady = false
        if not iconFlushScheduled then
            iconFlushScheduled = true
            task.defer(function()
                iconFlushScheduled = false
                flushIcons()
            end)
        end
    end

    local Cache = { dir = "NextUI/cache", pending = 0, counter = 0 }

    local function ensureFolderPath(path)
        if not (makefolder and isfolder) then
            return
        end
        local current = ""
        for part in string.gmatch(tostring(path or ""), "[^/\\]+") do
            current = current == "" and part or (current .. "/" .. part)
            local checked, exists = pcall(isfolder, current)
            if not (checked and exists) then
                local created = pcall(makefolder, current)
                if not created then
                    local verified, nowExists = pcall(isfolder, current)
                    if not (verified and nowExists) then
                        return false
                    end
                end
            end
        end
        return true
    end

    function Cache.wipe()
        pcall(function()
            if isfolder and listfiles and delfile and isfolder(Cache.dir) then
                for _, f in ipairs(listfiles(Cache.dir)) do
                    pcall(delfile, f)
                end
            end
        end)
    end

    function Cache.release()
        Cache.pending = math.max(0, Cache.pending - 1)
        if Cache.pending == 0 then
            Cache.wipe()
        end
    end

    function Cache.name()
        Cache.counter = Cache.counter + 1
        local ok, guid = pcall(function()
            return HttpService:GenerateGUID(false)
        end)
        if not ok or type(guid) ~= "string" then
            guid = tostring(os.time()) .. tostring(math.random(100000, 999999))
        end
        return Cache.dir .. "/" .. Cache.counter .. "_" .. (guid:gsub("[^%w]", "")) .. ".png"
    end

    local function isImageData(d)
        return type(d) == "string" and (d:sub(2, 4) == "PNG" or d:sub(1, 2) == "\255\216")
    end

    local function urlAsset(url)
        local getAsset = getcustomasset or getsynasset
        if not writefile then
            return nil, "writefile is not supported by your executor"
        end
        if not getAsset then
            return nil, "getcustomasset is not supported by your executor"
        end
        pcall(ensureFolderPath, Cache.dir)

        local ok, data = pcall(function()
            return game:HttpGet(url)
        end)
        if not ok then
            return nil, "download failed: " .. tostring(data)
        end
        if type(data) ~= "string" or #data < 8 then
            return nil, "download returned no data"
        end
        if not isImageData(data) then
            local head = (data:sub(1, 16):gsub("[^%w%p ]", "."))
            return nil, "the link is not a PNG or JPG file (it starts with: " .. head .. ")"
        end

        Cache.pending = Cache.pending + 1
        local path = Cache.name()
        local wok, werr = pcall(writefile, path, data)
        if not wok then
            Cache.release()
            return nil, "writefile failed: " .. tostring(werr)
        end
        local gok, asset = pcall(getAsset, path)
        if not gok or not asset then
            Cache.release()
            return nil, "getcustomasset failed: " .. tostring(asset)
        end
        return asset
    end

    local warnedIcons = {}
    local function resolveIcon(name)
        if type(name) == "number" then
            return "rbxassetid://" .. name
        end
        if type(name) ~= "string" or name == "" then
            return nil
        end
        name = context.imageSrc and context.imageSrc(name) or name
        if name:match("^rbxthumb://") then
            return name
        end
        if name:find("^https?://") then
            local a = urlAsset(name)
            if a then
                task.delay(5, Cache.release)
            end
            return a
        end
        if name:find("rbxasset") then
            return name
        end
        local found, reason = getStoredIcon(name)
        if found then
            queueIcon(found)
        elseif not warnedIcons[reason] then
            warnedIcons[reason] = true
            warn("[NextUI] " .. NextUI:Translate("ui.iconUnavailable", { name = name, details = reason }))
        end
        return found
    end

    function NextUI:GetIcon(name)
        return resolveIcon(name)
    end

    function NextUI:PreloadAllIcons()
        for _, name in ipairs(self.IconNames) do
            local id = getStoredIcon(name)
            if id then
                queueIcon(id)
            end
        end
    end

    context.Cache = Cache
    context.IconAssets = IconAssets
    context.preloaded = preloaded
    context.urlAsset = urlAsset
    context.resolveIcon = resolveIcon
end
