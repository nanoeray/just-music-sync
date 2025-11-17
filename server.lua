local QBCore = exports['qb-core']:GetCoreObject()

local CurrentSong = nil
-- { url = "...", startedAt = os.time(), src = serverId }

RegisterNetEvent('just-music-sync:server:onPlay', function(url, position)
    local src = source
    if not url or url == "" then return end

    position = tonumber(position) or 0

    -- Sunucuda gerçek zamanı tutuyoruz ki sonradan bağlananlar için kullanabilelim
    local now = os.time()

    CurrentSong = {
        url       = url,
        startedAt = now - math.floor(position), -- şarkının 0. saniyesi ne zamandı
        src       = src
    }

    -- Dinleyen herkese: url + O ANKİ pozisyonu gönder
    TriggerClientEvent('just-music-sync:client:play', -1, url, position, src)
end)

RegisterNetEvent('just-music-sync:server:onStop', function()
    CurrentSong = nil
    TriggerClientEvent('just-music-sync:client:stop', -1)
end)

-- Müziği açan oyuncu oyundan düşerse / çıkarsa herkeste müziği kes
AddEventHandler('playerDropped', function(reason)
    local src = source

    if CurrentSong and CurrentSong.src == src then
        print(("[just-music-sync] Kaynak oyuncu (%d) oyundan çıktı, müzik durduruluyor."):format(src))
        CurrentSong = nil
        TriggerClientEvent('just-music-sync:client:stop', -1)
    end
end)


-- Sonradan oyuna girenler için (istersen):
QBCore.Functions.CreateCallback('just-music-sync:server:getCurrent', function(source, cb)
    if not CurrentSong then
        cb(nil)
        return
    end

    local now = os.time()
    local position = math.max(0, now - CurrentSong.startedAt)

    cb({
        url      = CurrentSong.url,
        position = position,
        src      = CurrentSong.src
    })
end)