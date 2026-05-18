-- Taxi Job System - Client Side
local screenW, screenH = guiGetScreenSize()
local isTaxiDriver = false
local activeTrip = nil
local showPickupButton = false
local showDropoffButton = false
local currentNPC = nil

local HUD_COLOR_BG = tocolor(0, 0, 0, 180)
local HUD_COLOR_TEXT = tocolor(255, 255, 255, 255)
local HUD_COLOR_GREEN = tocolor(0, 255, 0, 255)
local HUD_COLOR_YELLOW = tocolor(255, 255, 0, 255)
local HUD_COLOR_BLUE = tocolor(0, 136, 255, 255)

local destinationMarker = nil
local destinationBlip = nil

addEventHandler("onClientResourceStart", resourceRoot, function()
    outputChatBox("[Taksi] Resource yuklendi! /taksici ile meslege basla.", 0, 255, 0)
end)

addEvent("taxi:jobStarted", true)
addEventHandler("taxi:jobStarted", root, function()
    isTaxiDriver = true
    outputChatBox("[Taksi] Taksici modu aktif! NPC'leri takip et.", 0, 255, 0)
end)

addEvent("taxi:jobEnded", true)
addEventHandler("taxi:jobEnded", root, function()
    isTaxiDriver = false
    activeTrip = nil
    if destinationMarker then
        destroyElement(destinationMarker)
        destinationMarker = nil
    end
    if destinationBlip then
        destroyElement(destinationBlip)
        destinationBlip = nil
    end
    outputChatBox("[Taksi] Taksici modu kapatildi.", 255, 0, 0)
end)

addEvent("taxi:tripStarted", true)
addEventHandler("taxi:tripStarted", root, function(data)
    activeTrip = data
    
    if destinationMarker then
        destroyElement(destinationMarker)
    end
    if destinationBlip then
        destroyElement(destinationBlip)
    end
    
    destinationMarker = createMarker(data.destination.x, data.destination.y, data.destination.z - 1, "cylinder", 3, 255, 0, 0, 150)
    destinationBlip = createBlip(data.destination.x, data.destination.y, data.destination.z, 52)
    
    outputChatBox("[Taksi] Yolcu alindi! Hedefe git.", 0, 255, 0)
end)

addEvent("taxi:tripEnded", true)
addEventHandler("taxi:tripEnded", root, function(data)
    activeTrip = nil
    
    if destinationMarker then
        destroyElement(destinationMarker)
        destinationMarker = nil
    end
    if destinationBlip then
        destroyElement(destinationBlip)
        destinationBlip = nil
    end
    
    outputChatBox("[Taksi] Kazanc: $" .. data.pay .. " | Toplam: $" .. data.totalEarnings, 0, 255, 0)
end)

addEvent("taxi:tripCancelled", true)
addEventHandler("taxi:tripCancelled", root, function()
    activeTrip = nil
    
    if destinationMarker then
        destroyElement(destinationMarker)
        destinationMarker = nil
    end
    if destinationBlip then
        destroyElement(destinationBlip)
        destinationBlip = nil
    end
end)

addEvent("taxi:updateDistance", true)
addEventHandler("taxi:updateDistance", root, function(data)
    if activeTrip then
        activeTrip.remaining = data.remaining
    end
end)

function drawTaxiHUD()
    if not isTaxiDriver then return end
    
    local panelW = 250
    local panelH = activeTrip and 120 or 80
    local panelX = 20
    local panelY = 20
    
    dxDrawRectangle(panelX, panelY, panelW, panelH, HUD_COLOR_BG, false)
    dxDrawRectangle(panelX, panelY, panelW, 2, HUD_COLOR_YELLOW, false)
    
    dxDrawText("TAKSICI", panelX + 10, panelY + 5, panelX + panelW - 10, panelY + 25, HUD_COLOR_YELLOW, 1.0, "default-bold", "left", "top")
    
    if activeTrip then
        dxDrawText("Yolcu #" .. activeTrip.npcID, panelX + 10, panelY + 30, panelX + panelW - 10, panelY + 50, HUD_COLOR_TEXT, 0.8, "default-bold", "left", "top")
        dxDrawText("Mesafe: " .. (activeTrip.remaining or math.floor(activeTrip.distance)) .. "m", panelX + 10, panelY + 50, panelX + panelW - 10, panelY + 70, HUD_COLOR_TEXT, 0.8, "default-bold", "left", "top")
        dxDrawText("Kazanc: $" .. activeTrip.pay, panelX + 10, panelY + 70, panelX + panelW - 10, panelY + 90, HUD_COLOR_GREEN, 0.8, "default-bold", "left", "top")
    else
        dxDrawText("Durum: Musait", panelX + 10, panelY + 30, panelX + panelW - 10, panelY + 50, HUD_COLOR_GREEN, 0.8, "default-bold", "left", "top")
        dxDrawText("Yolcu ara...", panelX + 10, panelY + 50, panelX + panelW - 10, panelY + 70, HUD_COLOR_TEXT, 0.8, "default-bold", "left", "top")
    end
end

function drawActionButtons()
    if not isTaxiDriver then return end
    
    if showPickupButton and not activeTrip then
        local btnW = 150
        local btnH = 40
        local btnX = (screenW - btnW) / 2
        local btnY = screenH - 100
        
        dxDrawRectangle(btnX, btnY, btnW, btnH, tocolor(0, 200, 0, 200), false)
        dxDrawText("YOLCU AL", btnX, btnY, btnX + btnW, btnY + btnH, tocolor(255, 255, 255, 255), 1.0, "default-bold", "center", "center")
    end
    
    if showDropoffButton and activeTrip then
        local btnW = 150
        local btnH = 40
        local btnX = (screenW - btnW) / 2
        local btnY = screenH - 100
        
        dxDrawRectangle(btnX, btnY, btnW, btnH, tocolor(200, 0, 0, 200), false)
        dxDrawText("YOLCU BIRAK", btnX, btnY, btnX + btnW, btnY + btnH, tocolor(255, 255, 255, 255), 1.0, "default-bold", "center", "center")
    end
end

addEventHandler("onClientRender", root, function()
    drawTaxiHUD()
    drawActionButtons()
    
    if not isTaxiDriver then return end
    
    local px, py, pz = getElementPosition(localPlayer)
    
    if not activeTrip then
        showPickupButton = false
        for i, loc in ipairs({{x=2493.5, y=-1682.3, z=13.3}, {x=2035.2, y=-1420.5, z=17.2}, {x=1567.8, y=-1723.4, z=13.5}, {x=2789.1, y=-2456.7, z=13.1}, {x=-2034.5, y=156.8, z=28.5}, {x=-1987.3, y=-567.2, z=32.1}, {x=2234.5, y=1678.9, z=10.8}, {x=1456.7, y=2345.6, z=10.5}}) do
            local dist = getDistanceBetweenPoints3D(px, py, pz, loc.x, loc.y, loc.z)
            if dist <= 5 then
                showPickupButton = true
                currentNPC = i
                break
            end
        end
    else
        showDropoffButton = false
        if activeTrip.destination then
            local dist = getDistanceBetweenPoints3D(px, py, pz, activeTrip.destination.x, activeTrip.destination.y, activeTrip.destination.z)
            if dist <= 5 then
                showDropoffButton = true
            end
        end
    end
end)

addEventHandler("onClientClick", root, function(button, state, x, y)
    if button == "left" and state == "down" then
        if showPickupButton and not activeTrip then
            triggerServerEvent("taxi:startTrip", localPlayer, currentNPC)
        end
        
        if showDropoffButton and activeTrip then
            triggerServerEvent("taxi:endTrip", localPlayer)
        end
    end
end)

addEventHandler("onClientPlayerVehicleExit", localPlayer, function()
    if activeTrip then
        triggerServerEvent("taxi:cancelTrip", localPlayer)
    end
end)