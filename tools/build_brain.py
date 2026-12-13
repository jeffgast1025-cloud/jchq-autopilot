#!/usr/bin/env python3
"""Build the HQ brain: copy the vault's rule files into one folder any model can read, plus INDEX.md.

Usage (on Jeff's PC, or in the cloud after staging the vault files):
    python3 tools/build_brain.py --vault "C:/Users/JeffG/Downloads/Notes/💯 AIOS" --out ../jchq-brain

Layout written:
    INDEX.md            what each file is and when to read it (agents read this first)
    playbook/           Roblox Game Design Playbook (+ Nintendo Psychology notes)
    mistakes/           Mistakes Log
    sound/              Sound Library
    thumbnails/         Thumbnail rules
    games/              each game's "- Game Design" page
    agents/             agent role files (from this repo's .claude/agents)
The brain repo must stay PRIVATE (game plans, rules). Never commit it into jchq-autopilot (public).
"""
import argparse, os, re, shutil, pathlib

SECTIONS = [
    ('playbook', [r'Roblox Game Design Playbook\.md$', r'Nintendo Psychology.*\.md$'], 'Rules Jeff set for EVERY game (likes, UI, monetization, feel). Read before building anything.'),
    ('mistakes', [r'Mistakes Log\.md$'], 'Bugs and wrong turns already made, with the fix. Read the section matching your task.'),
    ('sound', [r'Sound Library\.md$'], 'Proven and blacklisted sound ids.'),
    ('thumbnails', [r'Thumbnail.*\.md$'], 'Thumbnail and icon rules + learned rules.'),
    ('games', [r'- Game Design\.md$'], 'One design page per game.'),
]

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--vault', required=True)
    ap.add_argument('--out', required=True)
    a = ap.parse_args()
    vault, out = pathlib.Path(a.vault), pathlib.Path(a.out)
    repo = pathlib.Path(__file__).resolve().parents[1]
    files = [p for p in vault.rglob('*.md') if 'History' not in p.parts and '.obsidian' not in p.parts]
    index = ['# Jeff Creates HQ brain', '', 'Read this first. Open only the files your task needs.', '']
    for sec, pats, why in SECTIONS:
        hits = [p for p in files if any(re.search(x, p.name) for x in pats)]
        if not hits: continue
        (out / sec).mkdir(parents=True, exist_ok=True)
        index += [f'## {sec}/', why, '']
        for p in sorted(hits):
            dst = out / sec / p.name
            shutil.copy2(p, dst)
            index.append(f'- `{sec}/{p.name}` ({round(p.stat().st_size / 1024)} KB)')
        index.append('')
    ag = repo / '.claude' / 'agents'
    if ag.exists():
        (out / 'agents').mkdir(parents=True, exist_ok=True)
        index += ['## agents/', 'One role file per agent. The runner adds yours to every task.', '']
        for p in sorted(ag.glob('*.md')):
            shutil.copy2(p, out / 'agents' / p.name)
            index.append(f'- `agents/{p.name}`')
    (out / 'INDEX.md').write_text('\n'.join(index) + '\n', encoding='utf-8')
    print('brain written to', out)

if __name__ == '__main__':
    main()
