# 📱 just-music-sync
### LB-Phone Music Sync for FiveM (3D Positional Audio + Pause/Resume Sync)

This resource adds **fully synchronized shared music** to the LB-Phone music app.  
When a player plays a song in LB-Phone, nearby players will hear the same music in **3D positional audio**, synced to the exact playback timestamp — including **pause, resume, and seeking**.

LB-Phone normally only plays the audio locally for the phone user.  
**just-music-sync** bridges LB-Phone with the FiveM world and xSound to make music audible to others *realistically*.

---

## ✨ Features

- ✔ **3D positional audio** — only players within distance hear the music
- ✔ **Perfect sync** — pause → resume continues from the exact position
- ✔ **Stops automatically** if the player who started the music disconnects
- ✔ **Filters out LB-Phone UI sounds** (clicks, ringtones, notifications)
- ✔ **Lightweight** and no modification of LB-Phone code (only 1 injected script)
- ✔ Works with **xSound**
- ✔ Zero impact on LB-Phone UI performance

---

## 📦 Requirements

- **LB-Phone** (any recent version)
- **xSound**
- **qb-core** or compatible framework

---

## 🔧 Installation

### 1️⃣ Add the hook to LB-Phone HTML

(If u want to add blacklisted audio files, u cant add them into EXCLUDE_PATTERNS array.)

Note: Script only catches external URL songs added as http link on the LB-Phone music config.

Open: lb-phone/ui/dist/index.html


Insert this **just above `</body>`**:

```html
<script>
    // just-music-sync bridge
    (function () {

    const EXCLUDE_PATTERNS = [
        "cfx-nui-lb-phone/ui",
        "/sounds/",
        "/audio/",
        "notification",
        "click",
        "ringtone",
        ".ogg",
    ];

    function isExcluded(url) {
        if (!url) return true;
        url = url.toLowerCase();
        for (const p of EXCLUDE_PATTERNS) {
            if (url.includes(p.toLowerCase())) return true;
        }
        return false;
    }

    const originalPlay = HTMLMediaElement.prototype.play;
    HTMLMediaElement.prototype.play = function () {
        try {
            if (this && this.tagName === "AUDIO") {
                const src = this.currentSrc || this.src;
                const position = this.currentTime || 0;

                if (isExcluded(src)) {
                    return originalPlay.apply(this, arguments);
                }

                console.log("[just-music-sync] MUSIC PLAY:", src, "pos:", position);

                fetch("https://just-music-sync/onPlay", {
                    method: "POST",
                    headers: { "Content-Type": "application/json; charset=utf-8" },
                    body: JSON.stringify({ url: src, position: position })
                }).catch(() => {});
            }
        } catch (e) {
            console.warn("[just-music-sync] play hook error:", e);
        }
        return originalPlay.apply(this, arguments);
    };

    const originalPause = HTMLMediaElement.prototype.pause;
    HTMLMediaElement.prototype.pause = function () {
        try {
            if (this && this.tagName === "AUDIO") {
                const src = this.currentSrc || this.src;

                if (isExcluded(src)) {
                    return originalPause.apply(this, arguments);
                }

                fetch("https://just-music-sync/onStop", {
                    method: "POST",
                    headers: { "Content-Type": "application/json; charset=utf-8" },
                    body: "{}"
                }).catch(() => {});
            }
        } catch (e) {
            console.warn("[just-music-sync] pause hook error:", e);
        }
        return originalPause.apply(this, arguments);
    };

    console.log("[just-music-sync] hook loaded with lb-phone EXCLUDE filters");

    })();
</script>
```
---

## 2️⃣ Add resource to server.cfg
```
ensure lb-phone
ensure just-music-sync
```
---
Note: just-music-sync must be started after LB-Phone.
---

## 🔊 How It Works

LB-Phone uses a hidden <audio> element to play music.
This script injects a tiny JS hook that:

Detects when music starts playing

Reads the URL being played

Reads the live playback timestamp

Sends the data to FiveM client

Client forwards it to server

Server broadcasts it to nearby players

Nearby players hear the same song in 3D

Pause → Resume continues at the correct time

If the music owner disconnects, all players stop hearing it

---

## 🎧 Why This Exists

LB-Phone is powerful, but music has always been local-only.
Servers wanted:

shared music experiences

realistic music from phones

parties & hangout spots with synced songs

synced playback across players

This script introduces all of that with almost no overhead.

---

## ⚠️ Known Limitations

Very distant players will not hear anything (expected; player not streamed).

LB-Phone volume slider does not control 3D volume (xSound does).

Custom LB-Phone builds may require tweaking EXCLUDE_PATTERNS.

---

## 🐞 Bug Reports & Support

If you found an issue or want a feature:

---

## 📬 Discord: nanoeray
Feel free to DM — all feedback is welcome.

---

## ❤️ Credits

Script development: nanoeray

LB-Phone by LB

xSound by Xogy

Community testers

---

## 🎉 Enjoy synchronized music in your city!