local QBCore = exports['qb-core']:GetCoreObject()
local musicId = "lb_phone_synced_music"
local MaxDistance = 15.0  -- ne kadar yakında duyulsun, istersen düşür / yükselt

local currentSourceServerId = nil
local followThreadRunning = false

-- NUI'dan gelen play (url + position)
RegisterNUICallback('onPlay', function(data, cb)
    local url = data and data.url
    local position = 0

    if data and data.position then
        position = tonumber(data.position) or 0
    end

    if url and url ~= "" then
        TriggerServerEvent('just-music-sync:server:onPlay', url, position)
    end

    cb({})
end)

RegisterNUICallback('onStop', function(_, cb)
    TriggerServerEvent('just-music-sync:server:onStop')
    cb({})
end)

-- 🔊 Asıl sync burada
RegisterNetEvent('just-music-sync:client:play', function(url, position, sourceServerId)
    if not url or url == "" then return end

    -- 1) Şarkıyı başlatan kişi BEN isem, xSound ile çalmıyoruz (zaten telefondan duyuyor)
    local myServerId = GetPlayerServerId(PlayerId())
    if myServerId == sourceServerId then
        local xsound = exports['xsound']
        if xsound:soundExists(musicId) then
            xsound:Destroy(musicId)
        end
        return
    end

    position = tonumber(position) or 0
    currentSourceServerId = sourceServerId

    local xsound = exports['xsound']
    if xsound:soundExists(musicId) then
        xsound:Destroy(musicId)
    end

    -- 2) Kaynak oyuncuyu bul; bulamıyorsak (stream edilemiyorsa) hiç çalma → uzak demektir
    local playerId = GetPlayerFromServerId(sourceServerId)
    if playerId == -1 then
        currentSourceServerId = nil
        return
    end

    local ped = GetPlayerPed(playerId)
    local pos = GetEntityCoords(ped)

    -- 3) 3D pozisyonlu ses, sadece yakındakiler duysun
    xsound:PlayUrlPos(musicId, url, 0.25, pos, true)
    xsound:setSoundDynamic(musicId, true)
    xsound:Distance(musicId, MaxDistance)
    xsound:setVolumeMax(musicId, 0.25)

    -- 4) Pause/continue için direkt pozisyona sarıyoruz
    xsound:setTimeStamp(musicId, position)

    -- 5) Kaynağın hareketine göre sesi takip eden thread
    if not followThreadRunning then
        followThreadRunning = true

        CreateThread(function()
            while followThreadRunning do
                Wait(250)

                if not xsound:soundExists(musicId) then
                    followThreadRunning = false
                    break
                end

                if not currentSourceServerId then goto continue end

                local srcPlayerId = GetPlayerFromServerId(currentSourceServerId)
                if srcPlayerId == -1 then goto continue end

                local srcPed = GetPlayerPed(srcPlayerId)
                local srcPos = GetEntityCoords(srcPed)

                xsound:Position(musicId, srcPos)

                -- Mesafe kontrolü – sadece MaxDistance içindeyse volume açık
                local myPos = GetEntityCoords(PlayerPedId())
                local dist = #(myPos - srcPos)

                if dist > MaxDistance then
                    xsound:setVolumeMax(musicId, 0.0)
                else
                    xsound:setVolumeMax(musicId, 0.25)
                end

                ::continue::
            end
        end)
    end
end)

RegisterNetEvent('just-music-sync:client:stop', function()
    local xsound = exports['xsound']
    if xsound:soundExists(musicId) then
        xsound:Destroy(musicId)
    end
    currentSourceServerId = nil
    followThreadRunning = false
end)

-- İstersen: sonradan girenler için
CreateThread(function()
    Wait(5000)
    QBCore.Functions.TriggerCallback('just-music-sync:server:getCurrent', function(session)
        if session and session.url then
            TriggerEvent('just-music-sync:client:play', session.url, session.position, session.src)
        end
    end)
end)
