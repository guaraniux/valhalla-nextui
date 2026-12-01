-- Propósito: Carga imágenes y resuelve alternativas de assets.
return function(context)
    local ContentProvider = context.ContentProvider
    local Cache = context.Cache
    local urlAsset = context.urlAsset
    local preloaded = context.preloaded
    local function imageSrc(v)
        if type(v) == "number" then
            return "rbxassetid://" .. v
        end
        if type(v) ~= "string" or v == "" then
            return ""
        end
        if v:match("^%d+$") then
            return "rbxassetid://" .. v
        end
        return v
    end

    local function loadIcon(icon, id)
        if type(id) == "string" and id:match("^https?://") then
            local a, why = urlAsset(id)
            if not a then
                warn("[NextUI] Image link failed (" .. id .. "): " .. tostring(why))
                icon.Image = ""
                return false
            end
            icon.Image = a
            local done = false
            task.spawn(function()
                pcall(function()
                    ContentProvider:PreloadAsync({ icon })
                end)
                done = true
            end)
            local waited = 0
            while not done and waited < 5 do
                task.wait(0.05)
                waited = waited + 0.05
            end
            Cache.release()
            return true
        end
        local num = (type(id) == "number" or tostring(id):match("^%d+$")) and tostring(id):match("%d+") or nil
        local candidates = { imageSrc(id) }
        if num then
            table.insert(candidates, "rbxthumb://type=Asset&id=" .. num .. "&w=420&h=420")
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
