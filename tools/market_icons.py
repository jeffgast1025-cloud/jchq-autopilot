#!/usr/bin/env python3
"""Fetch Roblox game icons for the HQ Market page and shrink them for upload.

The HQ page blocks external images, so card icons are served from the artifact at
market/icons/<hash>.webp (summary.iconLocal + icon + '.webp').

Usage (cloud shell, see "HOW TO RUN" step 4 in tools/market_snapshot.js):
  python3 -I tools/market_icons.py --have <file with list_files output> --out /home/claude/jcm_icons <hash> [<hash> ...]

Hashes come from JCM.json('icons') (space separated). Icons already listed in the --have file are skipped.
Prints a JSON list ready for mcp__claude-artifacts__publish_files (mode "patch"). Delete --out after publishing.
Needs Pillow and network access to tr.rbxcdn.com.
"""
import argparse, io, json, os, re, sys, urllib.request

PRE, SUF = 'https://tr.rbxcdn.com/', '/150/150/Image/Webp/noFilter'
SIZE, QUALITY = 96, 80


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--have', help='file holding list_files output (icons already in the artifact are skipped)')
    ap.add_argument('--out', required=True, help='output dir (must be under /home/claude for publish_files)')
    ap.add_argument('hashes', nargs='+')
    a = ap.parse_args()
    have = open(a.have, encoding='utf-8', errors='replace').read() if a.have else ''
    from PIL import Image
    os.makedirs(a.out, exist_ok=True)
    files, failed = [], []
    for h in dict.fromkeys(x for arg in a.hashes for x in arg.split()):
        if not re.fullmatch(r'[A-Za-z0-9_-]{8,80}', h):
            failed.append(h); continue
        name = f'market/icons/{h}.webp'
        if name in have:
            continue
        try:
            with urllib.request.urlopen(PRE + h + SUF, timeout=20) as r:
                im = Image.open(io.BytesIO(r.read())).convert('RGB')
            path = os.path.join(os.path.abspath(a.out), h + '.webp')
            im.resize((SIZE, SIZE), Image.LANCZOS).save(path, 'WEBP', quality=QUALITY, method=6)
            files.append({'as': name, 'path': path})
        except Exception as e:  # keep going; report at the end
            failed.append(f'{h} ({e.__class__.__name__})')
    print(json.dumps(files))
    if failed:
        print('failed: ' + ', '.join(failed), file=sys.stderr)


if __name__ == '__main__':
    main()
