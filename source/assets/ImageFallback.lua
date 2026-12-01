-- Propósito: Alterna imagen y reserva según la carga vigente, sin superponerlas.
return function(context)
    return function(image, placeholder)
        local alive, generation, lastSource = true, 0, nil
        local state = "failed"
        local function refresh()
            if not alive then
                return
            end
            if image.Image ~= "" and image.IsLoaded then
                state = "ready"
            end
            image.Visible = state == "ready"
            placeholder.Visible = state == "failed" and placeholder.Image ~= ""
        end
        local connection = image:GetPropertyChangedSignal("IsLoaded"):Connect(refresh)
        local controller = {}
        function controller:Set(source)
            if not alive then
                return false
            end
            source = context.imageSrc(source)
            if source == lastSource then
                return true
            end
            lastSource = source
            generation = generation + 1
            local current = generation
            state = source == "" and "failed" or "loading"
            image.Image = source:match("^https?://") and "" or source
            refresh()
            if source == "" or state == "ready" then
                return true
            end
            task.spawn(function()
                if not alive or current ~= generation then
                    return
                end
                local staged = context.New("ImageLabel", { Image = "" })
                local ok, loaded = pcall(context.loadIcon, staged, source)
                if alive and current == generation then
                    if ok and loaded and staged.Image ~= "" then
                        image.Image = staged.Image
                        state = "ready"
                    else
                        state = "failed"
                    end
                    refresh()
                end
                staged:Destroy()
            end)
            return true
        end
        function controller:Destroy()
            if not alive then
                return
            end
            alive = false
            generation = generation + 1
            connection:Disconnect()
        end
        return controller
    end
end
