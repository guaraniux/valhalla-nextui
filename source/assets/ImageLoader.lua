-- Propósito: Carga imágenes y resuelve alternativas de assets.
return function(context)
    local ContentProvider = context.ContentProvider
    local Cache = context.Cache
    local urlAsset = context.urlAsset
    local preloaded = context.preloaded
    local function assetId(source)
        if type(source) == "number" then
            return tostring(source)
        end
        if type(source) ~= "string" then
            return nil
        end
        local id = source:match("^(%d+)$") or source:match("^rbxassetid://(%d+)$")
        if id then
            return id
        end
        local host, path = source:lower():match("^https?://([^/]+)/(.+)$")
        if not path then
            return nil
        end
        local route = path:match("^([^?]*)")
        local query = path:gsub("#.*$", "") .. "&"
        if host == "assetdelivery.roblox.com" and (route == "v1/asset" or route == "v1/asset/") then
            return query:match("[?&]id=(%d+)&")
        end
        if host == "www.roblox.com" or host == "roblox.com" then
            if route == "asset" or route == "asset/" then
                return query:match("[?&]id=(%d+)&")
            end
            if route == "thumbs/asset.ashx" then
                return query:match("[?&]assetid=(%d+)&"), true
            end
        end
        return nil
    end
    local function imageSrc(v)
        local id, thumbnail = assetId(v)
        if id then
            return thumbnail and ("rbxthumb://type=Asset&id=" .. id .. "&w=420&h=420") or ("rbxassetid://" .. id)
        end
        if type(v) ~= "string" or v == "" then
            return ""
        end
        return v
    end

    local function loadIcon(icon, id)
        local num = assetId(id)
        local candidates = { imageSrc(id) }
        if num then
            local thumbnail = "rbxthumb://type=Asset&id=" .. num .. "&w=420&h=420"
            if thumbnail ~= candidates[1] then
                table.insert(candidates, thumbnail)
            end
        end

        local function try(img)
            if img == "" then
                return false
            end
            icon.Image = img
            if preloaded[img] then
                return true
            end
            local status, done = nil, false
            task.spawn(function()
                pcall(function()
                    ContentProvider:PreloadAsync({ icon }, function(_, st)
                        status = st
                    end)
                end)
                done = true
            end)
            local waited = 0
            while not done and waited < 4 do
                task.wait(0.05)
                waited = waited + 0.05
            end
            if status == Enum.AssetFetchStatus.Success or (status == nil and icon.IsLoaded) then
                preloaded[img] = true
                return true
            end
            return false
        end

        if not num and type(id) == "string" and id:match("^https?://") then
            local asset, why = urlAsset(id)
            if not asset then
                warn("[NextUI] Image link failed (" .. id .. "): " .. tostring(why))
                icon.Image = ""
                return false
            end
            local loaded = try(asset)
            Cache.release()
            if not loaded then
                icon.Image = ""
            end
            return loaded
        end

        for _, c in ipairs(candidates) do
            if try(c) then
                return true
            end
        end

        if num then
            local fetched, objs = pcall(function()
                return game:GetObjects("rbxassetid://" .. num)
            end)
            if fetched and type(objs) == "table" then
                for _, ob in ipairs(objs) do
                    local tex
                    if ob:IsA("Decal") or ob:IsA("Texture") then
                        tex = ob.Texture
                    end
                    if ob:IsA("ImageLabel") or ob:IsA("ImageButton") then
                        tex = ob.Image
                    end
                    if tex and tex ~= "" and try(tex) then
                        return true
                    end
                end
            end
        end

        icon.Image = ""
        return false
    end

    context.imageSrc = imageSrc
    context.loadIcon = loadIcon
end
