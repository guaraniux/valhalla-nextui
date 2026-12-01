-- Propósito: Materializa bajo demanda los PNG Tabler incluidos y conserva sus URIs por carpeta.
return function(context, catalog)
    local resolved = {}
    local native = {
        writefile = writefile,
        readfile = readfile,
        isfile = isfile,
        makefolder = makefolder,
        isfolder = isfolder,
        getcustomasset = getcustomasset,
        getsynasset = getsynasset,
    }
    local function capability(name)
        return context.genv[name] or _G[name] or native[name]
    end
    local function get(name)
        local asset = catalog[name]
        if not asset then
            return nil, "unknown icon"
        end
        local folder = context.NextUI.IconsFolder or "NextUI/assets/icons"
        local path = folder .. "/" .. asset.fileName
        if resolved[path] then
            return resolved[path]
        end
        local write = capability("writefile")
        local resolve = capability("getcustomasset") or capability("getsynasset")
        if type(write) ~= "function" or type(resolve) ~= "function" then
            return nil, "file and custom asset APIs unavailable"
        end
        local ok, result = pcall(function()
            local make, exists = capability("makefolder"), capability("isfolder")
            local current = ""
            if type(make) == "function" then
                for segment in folder:gmatch("[^/\\]+") do
                    current = current == "" and segment or current .. "/" .. segment
                    if type(exists) ~= "function" or not exists(current) then
                        make(current)
                    end
                end
            end
            local read, isFile = capability("readfile"), capability("isfile")
            local content = type(read) == "function" and type(isFile) == "function" and isFile(path) and read(path)
                or nil
            if content ~= asset.data then
                assert(write(path, asset.data) ~= false, "icon write failed")
            end
            local uri = resolve(path)
            assert(type(uri) == "string" and uri ~= "", "icon asset resolution failed")
            return uri
        end)
        if not ok then
            return nil, tostring(result)
        end
        resolved[path] = result
        return result
    end
    return get
end
