-- Propósito: Administra favoritos y la preferencia de confirmación de cierre.
return function(context)
    local HttpService = context.HttpService
    local NextUI = context.NextUI

    function NextUI:ConfigureStorage(options)
        options = options or {}
        self.ConfigFolder = options.ConfigFolder or self.ConfigFolder
        self.DataFolder = options.DataFolder or self.DataFolder
        self.IconsFolder = options.IconsFolder or self.IconsFolder
        if options.CacheFolder then
            self:SetCacheFolder(options.CacheFolder)
        end
        self:LoadFavorites()
    end

    NextUI.Favorites = NextUI.Favorites or {}

    function NextUI:LoadFavorites()
        self.Favorites = {}
        if not (readfile and isfile) then
            return
        end
        pcall(function()
            local path = (self.DataFolder or self.ConfigFolder) .. "/favorites.json"
            if isfile(path) then
                local data = HttpService:JSONDecode(readfile(path))
                if type(data) == "table" then
                    for _, k in ipairs(data) do
                        self.Favorites[k] = true
                    end
                end
            end
        end)
    end

    function NextUI:SaveFavorites()
        if not writefile then
            return
        end
        local dataFolder = self.DataFolder or self.ConfigFolder
        local list = {}
        for k in pairs(self.Favorites) do
            table.insert(list, k)
        end
        table.sort(list)
        pcall(function()
            if makefolder and isfolder and not isfolder(dataFolder) then
                makefolder(dataFolder)
            end
        end)
        pcall(writefile, dataFolder .. "/favorites.json", HttpService:JSONEncode(list))
    end

    function NextUI:IsFavorite(key)
        return self.Favorites[key] == true
    end

    function NextUI:ToggleFavorite(key)
        if self.Favorites[key] then
            self.Favorites[key] = nil
        else
            self.Favorites[key] = true
        end
        self:SaveFavorites()
        return self.Favorites[key] == true
    end

    function NextUI:GetQuitSkip()
        if not (readfile and isfile) then
            return false
        end
        local path = (self.DataFolder or self.ConfigFolder) .. "/quit-confirm.json"
        local ok, res = pcall(function()
            if not isfile(path) then
                return false
            end
            return tostring(readfile(path)):match("^%s*(.-)%s*$") == "true"
        end)
        return ok and res == true
    end

    function NextUI:SetQuitSkip(v)
        if not writefile then
            return false
        end
        local dataFolder = self.DataFolder or self.ConfigFolder
        pcall(function()
            if makefolder and isfolder and not isfolder(dataFolder) then
                makefolder(dataFolder)
            end
        end)
        return (pcall(writefile, dataFolder .. "/quit-confirm.json", v and "true" or "false"))
    end
end
