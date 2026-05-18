-- Taxi Job System - Server Side
local taxiDrivers = {}
local playerEarnings = {}
local activeTrips = {}
local npcPeds = {}
local npcMarkers = {}
local npcBlips = {}

local TAXI_PAY_PER_METER = 2
local SPEED_BONUS_THRESHOLD = 60
local SPEED_BONUS_MULTIPLIER = 1.5

local npcLocations = {
    {x=2493.5, y=-1682.3, z=13.3, rot=90},
    {x=2035.2, y=-1420.5, z=17.2, rot=180},
    {x=1567.8, y=-1723.4, z=13.5, rot=270},
    {x=2789.1, y=-2456.7, z=13.1, rot=0},
    {x=-2034.5, y=156.8, z=28.5, rot=90},
    {x=-1987.3, y=-567.2, z=32.1, rot=180},
    {x=2234.5, y=1678.9, z=10.8, rot=270},
    {x=1456.7, y=2345.6, z=10.5, rot=0}
}

local destinationPoints = {
    {x=2493.5, y=-1682.3, z=13.3},
    {x=2035.2, y=-1420.5, z=17.2},
    {x=1567.8, y=-1723.4, z=13.5},
    {x=2789.1, y=-2456.7, z=13.1},
    {x=-2034.5, y=156.8, z=28.5},
    {x=-1987.3, y=-567.2, z=32.1},
    {x=2234.5, y=1678.9, z=10.8},
    {x=1456.7, y=2345.6, z=10.5}
}

function isPlayerTaxiDriver(player)
    return taxiDrivers[player] or false
end

function getPlayerTaxiEarnings(player)
    return playerEarnings[player] or 0
end

addEventHandler("onPlayerJoin", root, function()
    playerEarnings[source] = 0
end)

addEventHandler("onPlayerQuit", root, function()
    taxiDrivers[source] = nil
    playerEarnings[source] = nil
    if activeTrips[source] then
        cancelTrip(source)
    end
end)

function spawnNPCs()
    for i, loc in ipairs(npcLocations) do
        local ped = createPed(7, loc.x, loc.y, loc.z, loc.rot)
        setElementFrozen(ped, true)
        setElementData(ped, "npcType", "taxi_passenger")
        setElementData(ped, "npcID", i)
        
        local marker = createMarker(loc.x, loc.y, loc.z - 1, "cylinder", 3, 0, 255, 0, 150)
        setElementData(marker, "npcID", i)
        
        local blip = createBlipAttachedTo(ped, 51)
        
        npcPeds[i] = ped
        npcMarkers[i] = marker
        npcBlips[i] = blip
    end
end

addEventHandler("onResourceStart", resourceRoot, function()
    spawnNPCs()
    outputServerLog("[Taxi] NPC'ler spawn edildi!")
end)

addEventHandler("onResourceStop", resourceRoot, function()
    for _, ped in pairs(npcPeds) do
        if isElement(ped) then destroyElement(ped) end
    end
    for _, marker in pairs(npcMarkers) do
        if isElement(marker) then destroyElement(marker) end
    end
    for _, blip in pairs(npcBlips) do
        if isElement(blip) then destroyElement(blip) end
    end
end)

addCommandHandler("taksici", function(player)
    if taxiDrivers[player] then
        outputChatBox("[Taksi] Zaten taksicisin!", player, 255, 0, 0)
        return
    end
    
    taxiDrivers[player] = true
    playerEarnings[player] = 0
    outputChatBox("[Taksi] Taksici meslegine basladin! /taksicicik ile cikabilirsin.", player, 0, 255, 0)
    triggerClientEvent(player, "taxi:jobStarted", player)
end)

addCommandHandler("taksicicik", function(player)
    if not taxiDrivers[player] then
        outputChatBox("[Taksi] Taksici degilsin!", player, 255, 0, 0)
        return
    end
    
    if activeTrips[player] then
        cancelTrip(player)
    end
    
    taxiDrivers[player] = nil
    outputChatBox("[Taksi] Taksici mesleginden ciktin. Toplam kazanc: $" .. (playerEarnings[player] or 0), player, 0, 255, 0)
    triggerClientEvent(player, "taxi:jobEnded", player)
end)

addEvent("taxi:startTrip", true)
addEventHandler("taxi:startTrip", root, function(npcID)
    local player = source
    if not taxiDrivers[player] then return end
    if activeTrips[player] then
        outputChatBox("[Taksi] Zaten aktif bir yolculugun var!", player, 255, 0, 0)
        return
    end
    
    local npcLoc = npcLocations[npcID]
    if not npcLoc then return end
    
    local px, py, pz = getElementPosition(player)
    local dist = getDistanceBetweenPoints3D(px, py, pz, npcLoc.x, npcLoc.y, npcLoc.z)
    
    if dist > 5 then
        outputChatBox("[Taksi] NPC'ye cok uzaksin!", player, 255, 0, 0)
        return
    end
    
    local destIndex = math.random(1, #destinationPoints)
    while destinationPoints[destIndex].x == npcLoc.x and destinationPoints[destIndex].y == npcLoc.y do
        destIndex = math.random(1, #destinationPoints)
    end
    
    local dest = destinationPoints[destIndex]
    local tripDistance = getDistanceBetweenPoints3D(npcLoc.x, npcLoc.y, npcLoc.z, dest.x, dest.y, dest.z)
    
    activeTrips[player] = {
        npcID = npcID,
        destination = dest,
        distance = tripDistance,
        startTime = getTickCount(),
        pay = math.floor(tripDistance * TAXI_PAY_PER_METER)
    }
    
    triggerClientEvent(player, "taxi:tripStarted", player, {
        npcID = npcID,
        destination = dest,
        distance = tripDistance,
        pay = activeTrips[player].pay
    })
    
    outputChatBox("[Taksi] Yolculuk basladi! Hedefe git ve yolcuyu birak.", player, 0, 255, 0)
end)

addEvent("taxi:endTrip", true)
addEventHandler("taxi:endTrip", root, function()
    local player = source
    if not taxiDrivers[player] then return end
    if not activeTrips[player] then return end
    
    local trip = activeTrips[player]
    local px, py, pz = getElementPosition(player)
    local dist = getDistanceBetweenPoints3D(px, py, pz, trip.destination.x, trip.destination.y, trip.destination.z)
    
    if dist > 5 then
        outputChatBox("[Taksi] Hedef noktaya cok uzaksin!", player, 255, 0, 0)
        return
    end
    
    local elapsedTime = (getTickCount() - trip.startTime) / 1000
    local finalPay = trip.pay
    
    if elapsedTime < SPEED_BONUS_THRESHOLD then
        finalPay = math.floor(finalPay * SPEED_BONUS_MULTIPLIER)
        outputChatBox("[Taksi] Hizli teslimat bonusu! +50%", player, 0, 255, 0)
    end
    
    playerEarnings[player] = (playerEarnings[player] or 0) + finalPay
    givePlayerMoney(player, finalPay)
    
    outputChatBox("[Taksi] Yolculuk tamamlandi! Kazanc: $" .. finalPay .. " (Mesafe: " .. math.floor(trip.distance) .. "m)", player, 0, 255, 0)
    
    triggerClientEvent(player, "taxi:tripEnded", player, {
        pay = finalPay,
        distance = trip.distance,
        time = elapsedTime,
        totalEarnings = playerEarnings[player]
    })
    
    activeTrips[player] = nil
end)

function cancelTrip(player)
    if activeTrips[player] then
        outputChatBox("[Taksi] Yolculuk iptal edildi!", player, 255, 0, 0)
        triggerClientEvent(player, "taxi:tripCancelled", player)
        activeTrips[player] = nil
    end
end

addEvent("taxi:cancelTrip", true)
addEventHandler("taxi:cancelTrip", root, function()
    cancelTrip(source)
end)

setTimer(function()
    for player, trip in pairs(activeTrips) do
        if isElement(player) then
            local px, py, pz = getElementPosition(player)
            local dist = getDistanceBetweenPoints3D(px, py, pz, trip.destination.x, trip.destination.y, trip.destination.z)
            
            triggerClientEvent(player, "taxi:updateDistance", player, {
                distance = dist,
                remaining = math.floor(dist)
            })
        end
    end
end, 1000, 0)