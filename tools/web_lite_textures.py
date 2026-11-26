#!/usr/bin/env python3
"""Web-only texture cap (v1.102 load speed, rewritten after the Nov 26 box reset).
apply: set process/size_limit=512 on VRAM-compressed detail maps (nor/rough/arm/ao/...).
restore: put back the .import files saved by apply (imports are untracked in the recovered repo).
"""
import os, re, sys, tarfile
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SAVE = os.path.join(ROOT, 'build-out', 'web_lite_saved_imports.tar')
DEALL = '--all' in sys.argv  # Nov 26 rebuild: cap every VRAM texture (pck budget)
TAIL = {'nor', 'normal', 'rough', 'roughness', 'arm', 'orm', 'ao', 'occlusion', 'metal', 'metallic',
          'metalness', 'spec', 'specular', 'disp', 'displacement', 'height', 'bump'}
ALL = '--all' in sys.argv  # Nov 26 rebuild: cap every VRAM texture (pck budget)
TAIL = {'gl', 'dx', '1k', '2k', '4k', '8k'}
def is_detail(src):
    t = re.split(r'[_.\- ]+', os.path.splitext(src)[0].lower())
    while t and t[-1] in TAIL: t.pop()
    return bool(t) and t[-1] in DETAIL
def imports():
    for dp, dns, fns in os.walk(os.path.join(ROOT, 'assets')):
        for f in fns:
            if f.endswith('.import') and (ALL or is_detail(f[:-7])) and '/ui' not in dp:
                p = os.path.join(dp, f); t = open(p, encoding='utf-8').read()
                if 'importer="texture"' in t and 'compress/mode=2' in t:
                    yield p, t
def apply(limit=512):
    os.makedirs(os.path.dirname(SAVE), exist_ok=True)
    n = 0
    with tarfile.open(SAVE, 'w') as tf:
        for p, t in imports():
            tf.add(p, arcname=os.path.relpath(p, ROOT))
            if re.search(r'(?m)^process/size_limit=', t):
                t2 = re.sub(r'(?m)^process/size_limit=.*$', f'process/size_limit={limit}', t)
            else:
                t2 = t.replace('[params]\n', f'[params]\n\nprocess/size_limit={limit}\n', 1)
            if t2 != t:
                open(p, 'w', encoding='utf-8', newline='').write(t2); n += 1
    print(f'web_lite_textures: size_limit={limit} on {n} imports' + (' (all VRAM textures)' if ALL else ' (detail maps)'))
def restore():
    with tarfile.open(SAVE) as tf:
        tf.extractall(ROOT); print(f'web_lite_textures: restored {len(tf.getnames())} .import files')
if __name__ == '__main__':
    {'apply': apply, 'restore': restore}[sys.argv[1]]()
