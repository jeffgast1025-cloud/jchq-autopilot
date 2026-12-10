import sys, json, re, difflib, urllib.parse, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import appstyle as A
S = json.load(open(os.path.join(A.D, "specs_1210.json")))
OVR = {"Piggy": "1516533665", "Spin and Hide": "10775439496", "Anime Pixel Legends": "10774764208"}
def search(name):
    if name in OVR: return OVR[name], name, 1.0
    d = A.jget(f"https://apis.roblox.com/search-api/omni-search?searchQuery={urllib.parse.quote(name)}&pageType=all&sessionId=rr")
    best, bs = None, -1
    for g in d.get("searchResults", []):
        if g.get("contentGroupType") != "Game": continue
        for c in g["contents"][:6]:
            s = difflib.SequenceMatcher(None, re.sub(r"[^a-z0-9]", "", name.lower()), re.sub(r"[^a-z0-9]", "", c["name"].lower())).ratio()
            if s > bs: best, bs = c, s
    return str(best["universeId"]), best["name"], round(bs, 2)
only = sys.argv[1:]
for pid, sp in S.items():
    if only and pid not in only: continue
    photo = os.path.join(A.D, "vibes", sp["photo"])
    if not os.path.exists(photo): print("SKIP no photo", pid, sp["photo"]); continue
    games = [{"uid": "10778519033", "cap": sp.get("sniped", "One shot, one kill \U0001F3AF\U0001F525")}]
    for name, cap in sp["games"]:
        uid, real, sc = search(name); print(pid, name, "->", real, sc)
        games.append({"uid": uid, "cap": cap})
    A.build({"theme": sp["theme"], "photo": photo, "cover": sp["cover"], "end": sp["end"], "games": games}, f"/home/claude/rr2/{pid}")
