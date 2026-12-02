> **Image generation rule (Jeff, 12-02): all images are made with ChatGPT in the browser. Never use ForgeGUI for anything.**

# Jeff Creates HQ - autopilot
Daily What If Shorts. Claude's daily task writes `specs/YYYY-MM-DD.json` and pushes. GitHub Actions renders it (`render.py`, headless three.js sim + generated audio, 1080x1920) and uploads it to YouTube (`upload.py`). Results land in `results/`.

Secrets (Settings > Secrets and variables > Actions): `YT_CLIENT_ID`, `YT_CLIENT_SECRET`, `YT_REFRESH_TOKEN`. Optional variable `YT_PRIVACY` (public/private/unlisted).
