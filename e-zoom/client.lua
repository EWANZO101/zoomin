-- ====================================
-- ENHANCED MINIMAP DISPLAY v2.0
-- Complete refactor with improved performance and features
-- ====================================

-- Configuration module
local Config = {
    -- Zoom settings
    zoom = {
        current = 0,
        min = 0,
        max = 200,
        step = 10
    },
    
    -- Live view window settings
    liveView = {
        enabled = false,
        position = { x = 960, y = 150 },
        size = 300,
        alpha = 180,
        borderColor = { r = 74, g = 144, b = 226, a = 255 },
        backgroundColor = { r = 10, g = 10, b = 10 },
        moveSpeed = 5
    },
    
    -- Display settings
    display = {
        showPlayerInfo = true,
        showCoordinates = true,
        showBlips = true,
        blipRenderDistance = 2000,
        refreshRate = 0 -- 0 for every frame
    },
    
    -- UI themes
    themes = {
        current = "default",
        available = {
            default = { border = {74, 144, 226}, bg = {10, 10, 10} },
            dark = { border = {30, 30, 30}, bg = {5, 5, 5} },
            light = { border = {200, 200, 200}, bg = {240, 240, 240} },
            neon = { border = {0, 255, 255}, bg = {0, 10, 20} }
        },
        {
            name = "Saved Positions",
            items = {
                {name = "Save to Slot 1", type = "button", action = function()
                    Config.savedPositions.slot1 = {x = Config.liveView.position.x, y = Config.liveView.position.y}
                    Utils.Notify("Position saved to Slot 1", "success")
                    PlaySoundFrontend(-1, "CHECKPOINT_NORMAL", "HUD_MINI_GAME_SOUNDSET", true)
                end},
                {name = "Load Slot 1", type = "button", action = function()
                    if Config.savedPositions.slot1 then
                        Config.liveView.position = {x = Config.savedPositions.slot1.x, y = Config.savedPositions.slot1.y}
                        Utils.Notify("Position loaded from Slot 1", "success")
                    else
                        Utils.Notify("Slot 1 is empty", "error")
                    end
                end},
                {name = "Save to Slot 2", type = "button", action = function()
                    Config.savedPositions.slot2 = {x = Config.liveView.position.x, y = Config.liveView.position.y}
                    Utils.Notify("Position saved to Slot 2", "success")
                    PlaySoundFrontend(-1, "CHECKPOINT_NORMAL", "HUD_MINI_GAME_SOUNDSET", true)
                end},
                {name = "Load Slot 2", type = "button", action = function()
                    if Config.savedPositions.slot2 then
                        Config.liveView.position = {x = Config.savedPositions.slot2.x, y = Config.savedPositions.slot2.y}
                        Utils.Notify("Position loaded from Slot 2", "success")
                    else
                        Utils.Notify("Slot 2 is empty", "error")
                    end
                end},
                {name = "Save to Slot 3", type = "button", action = function()
                    Config.savedPositions.slot3 = {x = Config.liveView.position.x, y = Config.liveView.position.y}
                    Utils.Notify("Position saved to Slot 3", "success")
                    PlaySoundFrontend(-1, "CHECKPOINT_NORMAL", "HUD_MINI_GAME_SOUNDSET", true)
                end},
                {name = "Load Slot 3", type = "button", action = function()
                    if Config.savedPositions.slot3 then
                        Config.liveView.position = {x = Config.savedPositions.slot3.x, y = Config.savedPositions.slot3.y}
                        Utils.Notify("Position loaded from Slot 3", "success")
                    else
                        Utils.Notify("Slot 3 is empty", "error")
                    end
                end}
            }
        }
    },
    
    -- Menu settings
    menu = {
        visible = false,
        position = { x = 0.5, y = 0.5 },
        width = 0.35,
        height = 0.6,
        selectedIndex = 1,
        selectedCategory = 1,
        animation = {
            scale = 0,
            targetScale = 0,
            speed = 0.15
        }
    },
    
    -- Saved positions
    savedPositions = {
        slot1 = nil,
        slot2 = nil,
        slot3 = nil
    }
}

-- Utilities module
local Utils = {}

function Utils.Clamp(value, min, max)
    return math.max(min, math.min(max, value))
end

function Utils.GetScreenDimensions()
    return GetActiveScreenResolution()
end

function Utils.Notify(message, type)
    SetNotificationTextEntry("STRING")
    AddTextComponentString(message)
    DrawNotification(false, false)
    
    -- Optional: Log to console
    if type == "error" then
        print("^1[Minimap Error] " .. message .. "^0")
    elseif type == "success" then
        print("^2[Minimap] " .. message .. "^0")
    else
        print("[Minimap] " .. message)
    end
end

function Utils.DrawTextWithStyle(text, x, y, scale, font, color, shadow, outline, align)
    SetTextFont(font or 0)
    SetTextScale(scale or 0.3, scale or 0.3)
    SetTextColour(color.r or 255, color.g or 255, color.b or 255, color.a or 255)
    
    if shadow then
        SetTextDropshadow(0, 0, 0, 0, 255)
    end
    
    if outline then
        SetTextOutline()
    end
    
    if align then
        SetTextCentre(align == "center")
        SetTextRightJustify(align == "right")
    end
    
    SetTextEntry("STRING")
    AddTextComponentString(text)
    DrawText(x, y)
end

-- Renderer module
local Renderer = {}

function Renderer.DrawBorder(x, y, w, h, thickness, color, screenW, screenH)
    -- Top border
    DrawRect(x, y - h/2 - thickness/(2*screenH), w + thickness/screenW, thickness/screenH, 
             color.r, color.g, color.b, color.a)
    -- Bottom border
    DrawRect(x, y + h/2 + thickness/(2*screenH), w + thickness/screenW, thickness/screenH, 
             color.r, color.g, color.b, color.a)
    -- Left border
    DrawRect(x - w/2 - thickness/(2*screenW), y, thickness/screenW, h + thickness/screenH, 
             color.r, color.g, color.b, color.a)
    -- Right border
    DrawRect(x + w/2 + thickness/(2*screenW), y, thickness/screenW, h + thickness/screenH, 
             color.r, color.g, color.b, color.a)
end

function Renderer.DrawTitleBar(x, y, w, h, title, zoomPercent, color, screenW, screenH)
    -- Title bar background
    DrawRect(x, y - h/2 + 15/screenH, w, 30/screenH, color.r, color.g, color.b, 255)
    
    -- Title text
    Utils.DrawTextWithStyle(
        title,
        x - w/2 + 10/screenW,
        y - h/2 + 5/screenH,
        0.4,
        4,
        {r = 255, g = 255, b = 255, a = 255},
        true,
        true
    )
    
    -- Zoom percentage
    Utils.DrawTextWithStyle(
        string.format("Zoom: %d%%", zoomPercent),
        x + w/2 - 70/screenW,
        y - h/2 + 8/screenH,
        0.35,
        0,
        {r = 255, g = 255, b = 255, a = 255},
        true,
        false
    )
end

function Renderer.DrawMinimapContent(x, y, w, h, screenW, screenH)
    local playerPed = PlayerPedId()
    local playerCoords = GetEntityCoords(playerPed)
    local heading = GetEntityHeading(playerPed)
    
    -- Background for minimap area
    DrawRect(x, y, w, h, 20, 40, 20, 200)
    
    -- Render blips if enabled
    if Config.display.showBlips then
        Renderer.DrawBlips(x, y, w, h, screenW, screenH, playerCoords)
    end
    
    -- Draw player position (center)
    DrawRect(x, y, 8/screenW, 8/screenH, 255, 0, 0, 255)
    
    -- Draw heading indicator
    Renderer.DrawHeadingIndicator(x, y, heading, screenW, screenH)
end

function Renderer.DrawBlips(centerX, centerY, mapW, mapH, screenW, screenH, playerCoords)
    local blipColors = {
        [1] = {244, 67, 54},      -- Red
        [2] = {76, 175, 80},       -- Green  
        [3] = {33, 150, 243},      -- Blue
        [5] = {255, 235, 59},      -- Yellow
        [47] = {255, 152, 0},      -- Orange
        [84] = {156, 39, 176}      -- Purple
    }
    
    -- Iterate through all possible blip IDs
    for i = 0, 1500 do
        local blip = GetFirstBlipInfoId(i)
        if DoesBlipExist(blip) and IsBlipOnMinimap(blip) then
            local blipCoords = GetBlipInfoIdCoord(blip)
            local distance = #(playerCoords - blipCoords)
            
            if distance < Config.display.blipRenderDistance then
                -- Calculate relative position
                local dx = blipCoords.x - playerCoords.x
                local dy = blipCoords.y - playerCoords.y
                
                -- Scale to minimap (simplified projection)
                local scale = (mapW * screenW) / (Config.display.blipRenderDistance * 2)
                local blipX = centerX + (dx * scale / screenW)
                local blipY = centerY - (dy * scale / screenH)
                
                -- Check if within bounds
                if math.abs(blipX - centerX) < mapW/2 and math.abs(blipY - centerY) < mapH/2 then
                    local colorId = GetBlipInfoIdColour(blip)
                    local color = blipColors[colorId] or {255, 255, 255}
                    
                    -- Draw blip with pulse effect for important ones
                    local size = 6
                    if GetBlipInfoIdSprite(blip) == 1 then -- Waypoint
                        size = 10
                        color = {255, 200, 0}
                    end
                    
                    DrawRect(blipX, blipY, size/screenW, size/screenH, color[1], color[2], color[3], 220)
                end
            end
        end
    end
end

function Renderer.DrawHeadingIndicator(x, y, heading, screenW, screenH)
    local arrowLength = 20
    local headingRad = math.rad(heading)
    
    -- Calculate arrow end point
    local arrowEndX = x + math.sin(headingRad) * arrowLength / screenW
    local arrowEndY = y - math.cos(headingRad) * arrowLength / screenH
    
    -- Draw arrow line
    local steps = 10
    for i = 1, steps do
        local t = i / steps
        local px = x + (arrowEndX - x) * t
        local py = y + (arrowEndY - y) * t
        DrawRect(px, py, 3/screenW, 3/screenH, 255, 255, 0, 255)
    end
    
    -- Arrow head
    DrawRect(arrowEndX, arrowEndY, 8/screenW, 8/screenH, 255, 255, 0, 255)
end

-- UI Menu Module
local Menu = {
    categories = {
        {
            name = "Main Settings",
            items = {
                {name = "Live View", type = "toggle", value = function() return Config.liveView.enabled end,
                 action = function() Config.liveView.enabled = not Config.liveView.enabled end},
                {name = "Player Info", type = "toggle", value = function() return Config.display.showPlayerInfo end,
                 action = function() Config.display.showPlayerInfo = not Config.display.showPlayerInfo end},
                {name = "Show Blips", type = "toggle", value = function() return Config.display.showBlips end,
                 action = function() Config.display.showBlips = not Config.display.showBlips end},
                {name = "Hide Original Map", type = "toggle", value = function() return not IsRadarEnabled() end,
                 action = function() DisplayRadar(not IsRadarEnabled()) end}
            }
        },
        {
            name = "Position",
            items = {
                {name = "Top Center", type = "button", action = function() 
                    Config.liveView.position = {x = 960, y = 150} 
                    Utils.Notify("Moved to top center", "success")
                end},
                {name = "Bottom Center", type = "button", action = function() 
                    Config.liveView.position = {x = 960, y = 900}
                    Utils.Notify("Moved to bottom center", "success")
                end},
                {name = "Top Left", type = "button", action = function() 
                    Config.liveView.position = {x = 200, y = 150}
                    Utils.Notify("Moved to top left", "success")
                end},
                {name = "Top Right", type = "button", action = function() 
                    Config.liveView.position = {x = 1720, y = 150}
                    Utils.Notify("Moved to top right", "success")
                end},
                {name = "Bottom Left", type = "button", action = function() 
                    Config.liveView.position = {x = 200, y = 900}
                    Utils.Notify("Moved to bottom left", "success")
                end},
                {name = "Bottom Right", type = "button", action = function() 
                    Config.liveView.position = {x = 1720, y = 900}
                    Utils.Notify("Moved to bottom right", "success")
                end}
            }
        },
        {
            name = "Appearance",
            items = {
                {name = "Size", type = "slider", min = 200, max = 600, step = 50,
                 value = function() return Config.liveView.size end,
                 action = function(val) Config.liveView.size = val end},
                {name = "Transparency", type = "slider", min = 50, max = 255, step = 25,
                 value = function() return Config.liveView.alpha end,
                 action = function(val) Config.liveView.alpha = val end},
                {name = "Zoom Level", type = "slider", min = 0, max = 200, step = 10,
                 value = function() return Config.zoom.current end,
                 action = function(val) Config.zoom.current = val end},
                {name = "Theme: Default", type = "button", action = function()
                    local theme = Config.themes.available.default
                    Config.liveView.borderColor = {r = theme.border[1], g = theme.border[2], b = theme.border[3], a = 255}
                    Config.liveView.backgroundColor = {r = theme.bg[1], g = theme.bg[2], b = theme.bg[3]}
                    Config.themes.current = "default"
                end},
                {name = "Theme: Dark", type = "button", action = function()
                    local theme = Config.themes.available.dark
                    Config.liveView.borderColor = {r = theme.border[1], g = theme.border[2], b = theme.border[3], a = 255}
                    Config.liveView.backgroundColor = {r = theme.bg[1], g = theme.bg[2], b = theme.bg[3]}
                    Config.themes.current = "dark"
                end},
                {name = "Theme: Neon", type = "button", action = function()
                    local theme = Config.themes.available.neon
                    Config.liveView.borderColor = {r = theme.border[1], g = theme.border[2], b = theme.border[3], a = 255}
                    Config.liveView.backgroundColor = {r = theme.bg[1], g = theme.bg[2], b = theme.bg[3]}
                    Config.themes.current = "neon"
                end}
            }
        }
    }
}

function Menu.DrawBackground()
    local m = Config.menu
    local scale = m.animation.scale
    
    if scale <= 0 then return end
    
    -- Animated background
    DrawRect(m.position.x, m.position.y, m.width * scale, m.height * scale, 10, 10, 10, math.floor(230 * scale))
    
    -- Border
    local borderSize = 0.003
    DrawRect(m.position.x, m.position.y - (m.height * scale)/2, m.width * scale, borderSize, 74, 144, 226, math.floor(255 * scale))
    DrawRect(m.position.x, m.position.y + (m.height * scale)/2, m.width * scale, borderSize, 74, 144, 226, math.floor(255 * scale))
    DrawRect(m.position.x - (m.width * scale)/2, m.position.y, borderSize, m.height * scale, 74, 144, 226, math.floor(255 * scale))
    DrawRect(m.position.x + (m.width * scale)/2, m.position.y, borderSize, m.height * scale, 74, 144, 226, math.floor(255 * scale))
    
    -- Header
    DrawRect(m.position.x, m.position.y - (m.height * scale)/2 + 0.025, m.width * scale, 0.05, 74, 144, 226, math.floor(255 * scale))
    
    -- Title
    SetTextFont(4)
    SetTextScale(0.6, 0.6)
    SetTextColour(255, 255, 255, math.floor(255 * scale))
    SetTextCentre(true)
    SetTextEntry("STRING")
    AddTextComponentString("🗺️ MINIMAP CONTROL MENU")
    DrawText(m.position.x, m.position.y - (m.height * scale)/2 + 0.01)
end

function Menu.DrawCategories()
    local m = Config.menu
    local scale = m.animation.scale
    if scale <= 0 then return end
    
    local categoryY = m.position.y - (m.height * scale)/2 + 0.08
    local categoryHeight = 0.03
    
    for i, category in ipairs(Menu.categories) do
        local isSelected = (m.selectedCategory == i)
        
        -- Category tab
        local tabX = m.position.x - (m.width * scale)/2 + 0.05 + (i-1) * 0.11
        
        if isSelected then
            DrawRect(tabX, categoryY, 0.1, categoryHeight, 74, 144, 226, math.floor(200 * scale))
        else
            DrawRect(tabX, categoryY, 0.1, categoryHeight, 40, 40, 40, math.floor(150 * scale))
        end
        
        -- Category name
        SetTextFont(0)
        SetTextScale(0.3, 0.3)
        SetTextColour(255, 255, 255, math.floor(255 * scale))
        SetTextCentre(true)
        SetTextEntry("STRING")
        AddTextComponentString(category.name)
        DrawText(tabX, categoryY - 0.01)
    end
end

function Menu.DrawItems()
    local m = Config.menu
    local scale = m.animation.scale
    if scale <= 0 then return end
    
    local category = Menu.categories[m.selectedCategory]
    if not category then return end
    
    local startY = m.position.y - (m.height * scale)/2 + 0.12
    local itemHeight = 0.04
    local itemSpacing = 0.045
    
    for i, item in ipairs(category.items) do
        local itemY = startY + (i-1) * itemSpacing
        local isSelected = (m.selectedIndex == i)
        
        -- Item background
        if isSelected then
            DrawRect(m.position.x, itemY, (m.width * scale) - 0.02, itemHeight, 74, 144, 226, math.floor(100 * scale))
            
            -- Animated selection indicator
            local pulse = math.sin(GetGameTimer() * 0.005) * 0.5 + 0.5
            DrawRect(m.position.x - (m.width * scale)/2 + 0.015, itemY, 0.005, itemHeight, 
                     255, 255, 255, math.floor((150 + pulse * 105) * scale))
        else
            DrawRect(m.position.x, itemY, (m.width * scale) - 0.02, itemHeight, 30, 30, 30, math.floor(100 * scale))
        end
        
        -- Item name
        SetTextFont(0)
        SetTextScale(0.35, 0.35)
        SetTextColour(255, 255, 255, math.floor((isSelected and 255 or 180) * scale))
        SetTextEntry("STRING")
        AddTextComponentString(item.name)
        DrawText(m.position.x - (m.width * scale)/2 + 0.025, itemY - 0.012)
        
        -- Item value/action display
        if item.type == "toggle" then
            local isOn = item.value()
            local toggleX = m.position.x + (m.width * scale)/2 - 0.04
            
            -- Toggle background
            DrawRect(toggleX, itemY, 0.06, 0.025, 40, 40, 40, math.floor(150 * scale))
            
            -- Toggle slider
            local sliderX = toggleX + (isOn and 0.015 or -0.015)
            DrawRect(sliderX, itemY, 0.025, 0.02, 
                     isOn and 76 or 200, isOn and 175 or 50, isOn and 80 or 50, math.floor(255 * scale))
            
            -- ON/OFF text
            SetTextFont(0)
            SetTextScale(0.25, 0.25)
            SetTextColour(255, 255, 255, math.floor(200 * scale))
            SetTextCentre(true)
            SetTextEntry("STRING")
            AddTextComponentString(isOn and "ON" or "OFF")
            DrawText(toggleX, itemY - 0.008)
            
        elseif item.type == "slider" then
            local value = item.value()
            local percentage = (value - item.min) / (item.max - item.min)
            local sliderX = m.position.x + (m.width * scale)/2 - 0.08
            local sliderWidth = 0.12
            
            -- Slider background
            DrawRect(sliderX, itemY, sliderWidth, 0.01, 40, 40, 40, math.floor(150 * scale))
            
            -- Slider fill
            local fillWidth = sliderWidth * percentage
            DrawRect(sliderX - sliderWidth/2 + fillWidth/2, itemY, fillWidth, 0.01, 74, 144, 226, math.floor(255 * scale))
            
            -- Slider handle
            local handleX = sliderX - sliderWidth/2 + fillWidth
            DrawRect(handleX, itemY, 0.01, 0.025, 255, 255, 255, math.floor(255 * scale))
            
            -- Value text
            SetTextFont(0)
            SetTextScale(0.25, 0.25)
            SetTextColour(255, 255, 255, math.floor(200 * scale))
            SetTextCentre(true)
            SetTextEntry("STRING")
            AddTextComponentString(tostring(math.floor(value)))
            DrawText(sliderX + sliderWidth/2 + 0.02, itemY - 0.008)
            
        elseif item.type == "button" then
            if isSelected then
                SetTextFont(0)
                SetTextScale(0.3, 0.3)
                SetTextColour(255, 200, 0, math.floor(255 * scale))
                SetTextCentre(true)
                SetTextEntry("STRING")
                AddTextComponentString("[ PRESS ENTER ]")
                DrawText(m.position.x + (m.width * scale)/2 - 0.08, itemY - 0.01)
            end
        end
    end
end

function Menu.DrawInstructions()
    local m = Config.menu
    local scale = m.animation.scale
    if scale <= 0 then return end
    
    local instructY = m.position.y + (m.height * scale)/2 - 0.03
    
    -- Instructions background
    DrawRect(m.position.x, instructY, (m.width * scale) - 0.02, 0.04, 20, 20, 20, math.floor(150 * scale))
    
    -- Instructions text
    SetTextFont(0)
    SetTextScale(0.28, 0.28)
    SetTextColour(180, 180, 180, math.floor(255 * scale))
    SetTextCentre(true)
    SetTextEntry("STRING")
    AddTextComponentString("↑↓ Navigate | ←→ Adjust/Change Category | Enter: Select | M: Close Menu")
    DrawText(m.position.x, instructY - 0.01)
end

function Menu.Draw()
    if not Config.menu.visible and Config.menu.animation.scale <= 0 then return end
    
    -- Update animation
    local m = Config.menu
    if m.visible then
        m.animation.targetScale = 1
    else
        m.animation.targetScale = 0
    end
    
    m.animation.scale = m.animation.scale + (m.animation.targetScale - m.animation.scale) * m.animation.speed
    
    -- Draw menu components
    Menu.DrawBackground()
    Menu.DrawCategories()
    Menu.DrawItems()
    Menu.DrawInstructions()
end

function Menu.HandleInput()
    if not Config.menu.visible then return end
    
    local m = Config.menu
    local category = Menu.categories[m.selectedCategory]
    if not category then return end
    
    -- Navigate items
    if IsControlJustPressed(0, 172) then -- Up
        m.selectedIndex = m.selectedIndex - 1
        if m.selectedIndex < 1 then
            m.selectedIndex = #category.items
        end
        PlaySoundFrontend(-1, "NAV_UP_DOWN", "HUD_FRONTEND_DEFAULT_SOUNDSET", true)
    end
    
    if IsControlJustPressed(0, 173) then -- Down
        m.selectedIndex = m.selectedIndex + 1
        if m.selectedIndex > #category.items then
            m.selectedIndex = 1
        end
        PlaySoundFrontend(-1, "NAV_UP_DOWN", "HUD_FRONTEND_DEFAULT_SOUNDSET", true)
    end
    
    -- Navigate categories
    if IsControlJustPressed(0, 174) then -- Left
        m.selectedCategory = m.selectedCategory - 1
        if m.selectedCategory < 1 then
            m.selectedCategory = #Menu.categories
        end
        m.selectedIndex = 1
        PlaySoundFrontend(-1, "NAV_LEFT_RIGHT", "HUD_FRONTEND_DEFAULT_SOUNDSET", true)
    end
    
    if IsControlJustPressed(0, 175) then -- Right
        m.selectedCategory = m.selectedCategory + 1
        if m.selectedCategory > #Menu.categories then
            m.selectedCategory = 1
        end
        m.selectedIndex = 1
        PlaySoundFrontend(-1, "NAV_LEFT_RIGHT", "HUD_FRONTEND_DEFAULT_SOUNDSET", true)
    end
    
    -- Handle item interaction
    local item = category.items[m.selectedIndex]
    if item then
        if item.type == "toggle" or item.type == "button" then
            if IsControlJustPressed(0, 201) then -- Enter
                item.action()
                PlaySoundFrontend(-1, "SELECT", "HUD_FRONTEND_DEFAULT_SOUNDSET", true)
            end
        elseif item.type == "slider" then
            if IsControlPressed(0, 174) then -- Left
                local newVal = item.value() - item.step
                if newVal >= item.min then
                    item.action(newVal)
                end
            end
            if IsControlPressed(0, 175) then -- Right
                local newVal = item.value() + item.step
                if newVal <= item.max then
                    item.action(newVal)
                end
            end
        end
    end
end

-- Main minimap display
local Minimap = {}

function Minimap.DrawLiveView()
    if not Config.liveView.enabled then return end
    
    local screenW, screenH = Utils.GetScreenDimensions()
    local cfg = Config.liveView
    
    -- Convert to normalized coordinates
    local x = cfg.position.x / screenW
    local y = cfg.position.y / screenH
    local w = cfg.size / screenW
    local h = cfg.size / screenH
    
    -- Draw background
    DrawRect(x, y, w, h, cfg.backgroundColor.r, cfg.backgroundColor.g, 
             cfg.backgroundColor.b, cfg.alpha)
    
    -- Draw border
    Renderer.DrawBorder(x, y, w, h, 3, cfg.borderColor, screenW, screenH)
    
    -- Draw title bar
    local zoomPercent = math.floor((Config.zoom.current / Config.zoom.max) * 100)
    Renderer.DrawTitleBar(x, y, w, h, "Live Minimap", zoomPercent, cfg.borderColor, screenW, screenH)
    
    -- Calculate minimap content area
    local mapX = x
    local mapY = y + 10/screenH
    local mapW = w - 20/screenW
    local mapH = h - 60/screenH
    
    -- Draw minimap content
    Renderer.DrawMinimapContent(mapX, mapY, mapW, mapH, screenW, screenH)
    
    -- Draw instructions
    Utils.DrawTextWithStyle(
        "Arrow Keys: Move | PgUp/PgDn: Zoom | /maphelp for commands",
        x - w/2 + 5/screenW,
        y + h/2 - 12/screenH,
        0.25,
        0,
        {r = 180, g = 180, b = 180, a = 255},
        false,
        false
    )
end

function Minimap.DrawPlayerInfo()
    if not Config.display.showPlayerInfo then return end
    
    local ped = PlayerPedId()
    local coords = GetEntityCoords(ped)
    local heading = GetEntityHeading(ped)
    local speed = 0
    local health = GetEntityHealth(ped)
    local armor = GetPedArmour(ped)
    local vehicle = GetVehiclePedIsIn(ped, false)
    
    if vehicle ~= 0 then
        speed = math.floor(GetEntitySpeed(vehicle) * 3.6)
    end
    
    -- Format info string
    local info = string.format(
        "Pos: %.1f, %.1f, %.1f | Dir: %.0f° | Speed: %d km/h | HP: %d | Armor: %d", 
        coords.x, coords.y, coords.z, heading, speed, health, armor
    )
    
    -- Draw with background
    local screenW, screenH = Utils.GetScreenDimensions()
    DrawRect(0.12, 0.96, 0.22, 0.025, 0, 0, 0, 150)
    
    Utils.DrawTextWithStyle(
        info,
        0.01,
        0.95,
        0.3,
        0,
        {r = 255, g = 255, b = 255, a = 180},
        true,
        true
    )
end

-- Input handler
local Input = {}

function Input.HandleZoom()
    if IsControlJustPressed(0, 10) then -- Page Up
        if Config.zoom.current < Config.zoom.max then
            Config.zoom.current = Utils.Clamp(
                Config.zoom.current + Config.zoom.step,
                Config.zoom.min,
                Config.zoom.max
            )
            Utils.Notify(string.format("Zoom: %d%%", 
                math.floor((Config.zoom.current / Config.zoom.max) * 100)))
        end
    elseif IsControlJustPressed(0, 11) then -- Page Down
        if Config.zoom.current > Config.zoom.min then
            Config.zoom.current = Utils.Clamp(
                Config.zoom.current - Config.zoom.step,
                Config.zoom.min,
                Config.zoom.max
            )
            Utils.Notify(string.format("Zoom: %d%%", 
                math.floor((Config.zoom.current / Config.zoom.max) * 100)))
        end
    elseif IsControlJustPressed(0, 213) then -- Home
        Config.zoom.current = 0
        Utils.Notify("Zoom reset to default")
    end
end

function Input.HandleMovement()
    if not Config.liveView.enabled then return end
    
    local screenW, screenH = Utils.GetScreenDimensions()
    local cfg = Config.liveView
    local speed = cfg.moveSpeed
    
    if IsControlPressed(0, 172) then -- Up
        cfg.position.y = math.max(cfg.size/2, cfg.position.y - speed)
    end
    if IsControlPressed(0, 173) then -- Down
        cfg.position.y = math.min(screenH - cfg.size/2, cfg.position.y + speed)
    end
    if IsControlPressed(0, 174) then -- Left
        cfg.position.x = math.max(cfg.size/2, cfg.position.x - speed)
    end
    if IsControlPressed(0, 175) then -- Right
        cfg.position.x = math.min(screenW - cfg.size/2, cfg.position.x + speed)
    end
end

-- Command registration
local Commands = {}

function Commands.RegisterAll()
    -- Toggle live view
    RegisterCommand('liveview', function(source, args)
        if args[1] then
            local action = args[1]:lower()
            if action == 'on' then
                Config.liveView.enabled = true
                Utils.Notify("Live minimap enabled", "success")
            elseif action == 'off' then
                Config.liveView.enabled = false
                Utils.Notify("Live minimap disabled")
            else
                Utils.Notify("Usage: /liveview [on/off]", "error")
            end
        else
            Config.liveView.enabled = not Config.liveView.enabled
            Utils.Notify("Live minimap: " .. (Config.liveView.enabled and "ON" or "OFF"))
        end
    end, false)
    
    -- Move live view
    RegisterCommand('moveview', function(source, args)
        if args[1] and args[2] then
            local x = tonumber(args[1])
            local y = tonumber(args[2])
            if x and y then
                local screenW, screenH = Utils.GetScreenDimensions()
                Config.liveView.position.x = Utils.Clamp(x, Config.liveView.size/2, screenW - Config.liveView.size/2)
                Config.liveView.position.y = Utils.Clamp(y, Config.liveView.size/2, screenH - Config.liveView.size/2)
                Utils.Notify(string.format("Live view moved to: %d, %d", 
                    Config.liveView.position.x, Config.liveView.position.y), "success")
            else
                Utils.Notify("Invalid coordinates", "error")
            end
        else
            Utils.Notify(string.format("Usage: /moveview [x] [y] | Current: %d, %d", 
                Config.liveView.position.x, Config.liveView.position.y))
        end
    end, false)
    
    -- Resize live view
    RegisterCommand('viewsize', function(source, args)
        if args[1] then
            local size = tonumber(args[1])
            if size and size >= 200 and size <= 600 then
                Config.liveView.size = size
                Utils.Notify("Live view size: " .. size, "success")
            else
                Utils.Notify("Size must be between 200-600", "error")
            end
        else
            Utils.Notify("Usage: /viewsize [200-600] | Current: " .. Config.liveView.size)
        end
    end, false)
    
    -- Set transparency
    RegisterCommand('viewalpha', function(source, args)
        if args[1] then
            local alpha = tonumber(args[1])
            if alpha and alpha >= 50 and alpha <= 255 then
                Config.liveView.alpha = alpha
                Utils.Notify("Transparency set to: " .. alpha, "success")
            else
                Utils.Notify("Alpha must be between 50-255", "error")
            end
        else
            Utils.Notify("Usage: /viewalpha [50-255] | Current: " .. Config.liveView.alpha)
        end
    end, false)
    
    -- Change theme
    RegisterCommand('maptheme', function(source, args)
        if args[1] then
            local theme = args[1]:lower()
            if Config.themes.available[theme] then
                Config.themes.current = theme
                local colors = Config.themes.available[theme]
                Config.liveView.borderColor = {r = colors.border[1], g = colors.border[2], b = colors.border[3], a = 255}
                Config.liveView.backgroundColor = {r = colors.bg[1], g = colors.bg[2], b = colors.bg[3]}
                Utils.Notify("Theme changed to: " .. theme, "success")
            else
                local available = ""
                for k, _ in pairs(Config.themes.available) do
                    available = available .. k .. " "
                end
                Utils.Notify("Available themes: " .. available, "error")
            end
        else
            Utils.Notify("Usage: /maptheme [theme] | Current: " .. Config.themes.current)
        end
    end, false)
    
    -- Toggle player info
    RegisterCommand('playerinfo', function()
        Config.display.showPlayerInfo = not Config.display.showPlayerInfo
        Utils.Notify("Player info: " .. (Config.display.showPlayerInfo and "ON" or "OFF"))
    end, false)
    
    -- Toggle blips
    RegisterCommand('mapblips', function()
        Config.display.showBlips = not Config.display.showBlips
        Utils.Notify("Blip display: " .. (Config.display.showBlips and "ON" or "OFF"))
    end, false)
    
    -- Minimap visibility
    RegisterCommand('hideminimap', function()
        DisplayRadar(false)
        Utils.Notify("Original minimap hidden")
    end, false)
    
    RegisterCommand('showminimap', function()
        DisplayRadar(true)
        Utils.Notify("Original minimap shown")
    end, false)
    
    -- Save configuration
    RegisterCommand('saveconfig', function()
        -- This would save to a local file/database in a real implementation
        Utils.Notify("Configuration saved! (Feature requires server-side implementation)", "success")
    end, false)
    
    -- Menu command
    RegisterCommand('mapmenu', function()
        Config.menu.visible = not Config.menu.visible
        if Config.menu.visible then
            PlaySoundFrontend(-1, "SELECT", "HUD_FRONTEND_DEFAULT_SOUNDSET", true)
            Utils.Notify("Menu opened - Press M to close", "success")
        else
            PlaySoundFrontend(-1, "BACK", "HUD_FRONTEND_DEFAULT_SOUNDSET", true)
        end
    end, false)
    
    -- Quick position presets
    RegisterCommand('maptop', function()
        Config.liveView.position.x = 960
        Config.liveView.position.y = 150
        Utils.Notify("Minimap moved to top center", "success")
    end, false)
    
    RegisterCommand('mapbottom', function()
        Config.liveView.position.x = 960
        Config.liveView.position.y = 900
        Utils.Notify("Minimap moved to bottom center", "success")
    end, false)
    
    RegisterCommand('mapleft', function()
        Config.liveView.position.x = 200
        Config.liveView.position.y = 540
        Utils.Notify("Minimap moved to left side", "success")
    end, false)
    
    RegisterCommand('mapright', function()
        Config.liveView.position.x = 1720
        Config.liveView.position.y = 540
        Utils.Notify("Minimap moved to right side", "success")
    end, false)
    
    RegisterCommand('mapcorner', function(source, args)
        local corner = args[1] and args[1]:lower() or "tl"
        local positions = {
            tl = {200, 150},    -- top left
            tr = {1720, 150},   -- top right
            bl = {200, 900},    -- bottom left
            br = {1720, 900}    -- bottom right
        }
        
        if positions[corner] then
            Config.liveView.position.x = positions[corner][1]
            Config.liveView.position.y = positions[corner][2]
            Utils.Notify("Minimap moved to " .. corner .. " corner", "success")
        else
            Utils.Notify("Usage: /mapcorner [tl/tr/bl/br]", "error")
        end
    end, false)
    
    -- Help command
    RegisterCommand('maphelp', function()
        TriggerEvent('chat:addMessage', {
            color = {74, 144, 226},
            multiline = true,
            args = {"Enhanced Minimap v2.0", [[
🎮 CONTROLS:
• Page Up/Down - Zoom in/out
• Home - Reset zoom
• Arrow Keys - Move live view window

📍 POSITION COMMANDS:
• /moveview [x] [y] - Set exact position
• /maptop - Move to top center
• /mapbottom - Move to bottom center
• /mapleft - Move to left side
• /mapright - Move to right side
• /mapcorner [tl/tr/bl/br] - Move to corners

📍 MAIN COMMANDS:
• /liveview [on/off] - Toggle live minimap
• /viewsize [200-600] - Change window size
• /viewalpha [50-255] - Set transparency
• /maptheme [theme] - Change theme (default/dark/light/neon)
• /playerinfo - Toggle player info display
• /mapblips - Toggle blip display
• /hideminimap - Hide original minimap
• /showminimap - Show original minimap
• /saveconfig - Save current settings

🎨 EXAMPLE POSITIONS:
• /moveview 960 150 - Top center
• /moveview 200 150 - Top left
• /moveview 1720 150 - Top right
• /moveview 200 900 - Bottom left
• /moveview 1720 900 - Bottom right
• /moveview 960 540 - Screen center

📊 FEATURES:
• Real-time minimap content
• Dynamic blip rendering
• Player position & heading
• Customizable themes
• Performance optimized
• Smooth animations
            ]]}
        })
    end, false)
end

-- Main threads
Citizen.CreateThread(function()
    -- Register all commands
    Commands.RegisterAll()
    
    -- Register key mapping for menu
    RegisterKeyMapping('mapmenu', 'Open Minimap Menu', 'keyboard', 'M')
    
    -- Initial setup
    Utils.Notify("Enhanced Minimap v2.0 loaded! Press M for menu or /maphelp for commands", "success")
end)

-- Rendering thread
Citizen.CreateThread(function()
    while true do
        Citizen.Wait(Config.display.refreshRate)
        
        -- Apply zoom
        if Config.zoom.current > 0 then
            SetRadarZoom(Config.zoom.current)
        end
        
        -- Draw UI elements
        Minimap.DrawLiveView()
        Minimap.DrawPlayerInfo()
        Menu.Draw()
    end
end)

-- Input handling thread
Citizen.CreateThread(function()
    while true do
        Citizen.Wait(0)
        
        -- Toggle menu with M key
        if IsControlJustPressed(0, 244) then -- M key
            Config.menu.visible = not Config.menu.visible
            if Config.menu.visible then
                PlaySoundFrontend(-1, "SELECT", "HUD_FRONTEND_DEFAULT_SOUNDSET", true)
            else
                PlaySoundFrontend(-1, "BACK", "HUD_FRONTEND_DEFAULT_SOUNDSET", true)
            end
        end
        
        -- Handle menu input when open
        if Config.menu.visible then
            Menu.HandleInput()
            -- Disable other controls while menu is open
            DisableControlAction(0, 1, true) -- Look LR
            DisableControlAction(0, 2, true) -- Look UD
            DisableControlAction(0, 24, true) -- Attack
            DisableControlAction(0, 25, true) -- Aim
            DisableControlAction(0, 47, true) -- Weapon
        else
            -- Handle normal input
            Input.HandleZoom()
            Input.HandleMovement()
        end
    end
end)

-- Performance monitoring thread (optional)
Citizen.CreateThread(function()
    while true do
        Citizen.Wait(5000) -- Check every 5 seconds
        
        -- Cleanup any unused resources
        collectgarbage("collect")
    end
end)