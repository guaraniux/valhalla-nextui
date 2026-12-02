-- Propósito: Ofrece un proveedor de idioma aislado para regresiones de navegación y búsqueda.
return function()
    local provider = {
        language = "es",
        listeners = {},
        catalogs = {
            example = {
                es = {
                    tab = "Configuración",
                    section = "Opciones",
                    control = "Usuarios en línea",
                    details = "Detalles",
                    main = "Principal",
                },
                en = {
                    tab = "Settings",
                    section = "Options",
                    control = "Online users",
                    details = "Detailed settings",
                    main = "Overview",
                },
            },
        },
    }
    function provider:registerNamespace(name, catalogs)
        self.catalogs[name] = catalogs
        return function()
            self.catalogs[name] = nil
        end
    end
    function provider:getLanguage()
        return self.language
    end
    function provider:subscribe(callback)
        self.listeners[callback] = true
        return function()
            self.listeners[callback] = nil
        end
    end
    function provider:translate(key, _, fallback)
        local namespace, path = key:match("^([^.]+)%.(.+)$")
        local catalogs = self.catalogs[namespace]
        local value = catalogs and catalogs[self.language]
        for part in (path or ""):gmatch("[^.]+") do
            value = type(value) == "table" and value[part] or nil
        end
        return value or fallback or key
    end
    function provider:change(code)
        self.language = code
        for callback in pairs(table.clone(self.listeners)) do
            callback(code)
        end
    end
    return provider
end
