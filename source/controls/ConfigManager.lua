-- Propósito: Construye el control ConfigManager.
return function(context)
    local NextUI = context.NextUI
    local self = context.self
    function self:AddConfigManager(o)
        o = o or {}
        local list = self:AddDropdown({
            Title = o.Title or "Config",
            Description = o.Description or "Saved configs in your workspace",
            Flag = o.Flag or "_config_select",
            Values = NextUI:ListConfigs(),
        })
        table.insert(NextUI._configLists, list)
        local nameBox = self:AddTextbox({
            Title = "New config name",
            Description = "Existing names get (1), (2) and so on",
            Flag = (o.Flag and (o.Flag .. "_name")) or "_config_name",
            Placeholder = "my config",
        })
        local function selected()
            local name = list:Get()
            if not name then
                NextUI:Warning("No config", "Select a config first.")
            end
            return name
        end

        self:AddButton({
            Title = "Save config",
            Description = "Creates a new config from the name above",
            Callback = function()
                local name = NextUI:CreateConfig(nameBox:Get())
                if name then
                    nameBox:Set("")
                    NextUI:Success("Config saved", name)
                else
                    NextUI:Error("Could not save", "Your executor has no file access.")
                end
            end,
        })
        self:AddButton({
            Title = "Update config",
            Description = "Overwrites the selected config with your current settings",
            Callback = function()
                local name = selected()
                if not name then
                    return
                end
                if NextUI:UpdateConfig(name) then
                    NextUI:Success("Config updated", name)
                else
                    NextUI:Error("Could not update", "Your executor has no file access.")
                end
            end,
        })
        self:AddButton({
            Title = "Load config",
            Callback = function()
                local name = selected()
                if not name then
                    return
                end
                if NextUI:LoadConfig(name) then
                    NextUI:Success("Config loaded", name)
                else
                    NextUI:Warning("Not found", "That config no longer exists.")
                    NextUI:RefreshConfigs()
                end
            end,
        })
        self:AddButton({
            Title = "Delete config",
            Callback = function()
                local name = selected()
                if not name then
                    return
                end
                local win = NextUI.Windows[#NextUI.Windows]
                win:Dialog({
                    Title = "Delete config?",
                    Content = '"' .. name .. '" will be removed from your workspace.',
                    Buttons = {
                        {
                            Title = "Delete",
                            Primary = true,
                            Callback = function()
                                if NextUI:DeleteConfig(name) then
                                    NextUI:Info("Deleted", name)
                                end
                            end,
                        },
                        { Title = "Cancel" },
                    },
                })
            end,
        })
        return list
    end
end
