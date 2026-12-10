# Roblox slideshow producer ([🎯] SNIPED promo)

Accounts (HQ `accounts/`): `tiktok-jc` (@jeffcreates, 6 PM), `tiktok-jacob` (@jacobisrelatabl, 12 PM), `tiktok-jason` (@jasonisrelatable, 6 PM). 1 slideshow per account per day.
Rules: HQ doc `roblox/slides-rules` (read it first; it wins over this file).

1. For each account, the next empty slot in the next 48 h (America/Chicago). Skip slots that already have a postq doc.
2. Pick a UNIQUE angle per account (never the same list/title as the other two accounts or the last 5 posts on any of them). Lean Christmas while it's December: "best FPS games to play this Christmas", "Roblox games for winter break", "cozy Christmas Roblox games", etc. Christmas slideshows are Jeff's best performers (185K views on @jeffcreates).
3. [🎯] SNIPED (universe 10778519033) is always #1, written exactly "[🎯] SNIPED". Other 9 games: real, currently popular Roblox games that fit the angle; look up their universe ids and use `thumbs.json`/the Roblox thumbnails API for images. Never Jeff's other games.
4. Edit the GAMES list + titles in `render.py` for the angle and run it (`python3 render.py`): 12 slides 1080x1920, safe zone x 60-900 / y 380-1620 (TikTok tabs cover y<360, caption y>1640, right rail x>930 below y 980; measured 12-10 from a real post where the title sat under the tabs). Never move text above SAFE top. Look at every slide before upload.
5. Sound: proven in the niche (slideshow with 100K+ likes using it, or 10K+ videos), mood-matched. Record `sound {title, id, url, why}`.
6. Description: long, relatable, proper punctuation, list of all games, question CTA, exactly 5 relevant hashtags.
7. Upload slides with `upload_asset`, write `postq/<acc>-<YYYYMMDD>-<HHMM>`: format "slides", channels [acc], engines {acc: "browser"}, images [{assetId}], title, caption, sound, at = slot ISO, studio "roblox", producer "roblox-slides", **status "draft"** (Jeff 12-10: drafts only while testing - never "queued").
