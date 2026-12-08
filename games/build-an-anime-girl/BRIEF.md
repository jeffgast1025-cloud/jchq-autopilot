# Build an Anime Girl - design brief (Jeff 12-07)

Reference: Build An Anime Character (Tomark Interactive). Live trackers: ~2-6K playing, 14M+ visits, 255K favorites, peak 9.4K, 25-player servers, 9 passes (VIP 49 R$).
Their loop: sit at a 2-seat table (4P party tables too) -> wait or "Fight with AI" -> OPPONENT FOUND + countdown -> a character roll spins and lands -> you drop that character into one of 5 empty stat rows (Strength, Speed, Abilities, IQ, Durability) -> repeat until all 5 filled (turn timer) -> SHOWDOWN: values count up from 0, AVG SCORE, letter grade, radar chart -> rematch vote / leave. Extra buttons: Reveal All, See Best, Reroll, Steal, Shuffle. Modes per anime (e.g. One Piece Mode). Rarities up to Mythical. Codes, quests, free rewards.

## Our game: Build an Anime Girl (Christmas launch)
- Same table loop, our stats: CUTENESS, AURA, BRAINS, STRENGTH, RIZZ (5 rows). Each girl has a value 0-100 per stat; you only score the stat of the row you put her in.
- Rolls include rarities: Common, Rare, Epic, Legendary, Mythical, plus TROLL rolls (funny/cursed images, very low stats, "L" sound) and CORRUPTED rolls (glitch-frame versions, random huge or tiny stat, gamble). Jeff: "There's some troll images. There's some, like, corrupt images. We just need loads of images."
- Modes: All Anime, plus single-anime modes later (Oshi no Ko Mode, Franxx Mode...).
- Power-ups (dev products, also earnable): Reroll, Steal (swap one of your rows with the opponent's), Shuffle, Reveal Next, Lock (protect a row from Steal).
- Win = higher average. Winner gets coins + XP + win streak; loser gets a little. Bots fill tables after 8 s.
- Leaderboards that feel like Please Donate / Please Wait (not the same layout): big glowing in-world boards in the snowy plaza: TOP ROBUX SPENT (live, updates the moment anyone buys, row slides up, feed line "X spent R$399 on VIP"), MOST WINS, BEST WIN STREAK, HIGHEST SCORE. Big spends trigger server-wide moments: R$100+ board flash + sound, 500+ banner with avatar + confetti, 1,000+ screen shake + giant number, 5,000+ full takeover (aurora/fireworks). Top spender in server gets a crown.
- Theme: snowy Christmas plaza: snow ground, falling snow, pine trees with lights, a giant tree in the middle, tables under string lights, warm lamp posts, presents. Night-ish blue sky with aurora.
- Monetization: passes VIP (x1.5 coins, gold name, chat tag), 2x Luck (better rarity odds), Extra Rerolls, ALL PASSES bundle (prices just under Robux packs: 299/399/799/1699). Products: Reroll x3, Steal, Lock, Luck boost 15 min, coin packs, donations 10-10,000. Cosmetics bought with coins/Robux: chairs, table skins, win effects (shown when you win).
- Reward flow rule: every reward flies to its HUD home, counters roll, sounds per landing.
- UI: competitive clean: black panels, one accent colour per element, bold font (Bangers/Fredoka), no white shine lines or glow on UI, show-don't-tell tutorial.
- Images: one config list of girls {id, name, anime, rarity, stats, imageId}; start with placeholder colour cards, swap in uploaded images later (vault episode frames, cropped portraits; troll + corrupt variants). Never suggestive images.
