"""Turn a full manifest into one that only ships Voidforged's own files.

    python slim_manifest.py make-base <manifest.txt> <groups.json> <keep.txt> <base.tsv>
    python slim_manifest.py slim <manifest.txt> <base.tsv> <out manifest.txt> [--version V] [--patcher <exe>] [--message TEXT ...]
    python slim_manifest.py orphans <manifest.txt> <objects dir>

base.tsv (md5, size, path) lists the untouched EverQuest client files. It stays out of git.
slim: an F line that is still the base version becomes a V line (checked by VoidPatcher 1.6+, never downloaded). A base
file we changed has another md5, so it stays an F line. I lines that are the stock file are dropped. S becomes T, which
older patchers skip, so they can't move a player's zone files aside.
orphans: prints the objects no line needs any more; those must leave the patch host.
"""
import argparse
import hashlib
import json
import os
import re
import sys


def rows(path):
    with open(path, encoding='utf-8', newline='') as f:
        return [l.rstrip('\r\n') for l in f if l.strip()]


def make_base(a):
    keep = {l.strip().lower() for l in rows(a.keep) if not l.startswith('#')}
    groups = json.load(open(a.groups, encoding='utf-8'))
    stock = {p.lower() for g, v in groups.items() if g[0] in 'ABC' for _, p in v} - keep
    out = []
    for l in rows(a.manifest):
        p = l.split('\t')
        if p[0] == 'F' and p[3].lower() in stock:
            out.append('\t'.join(p[1:4]))
    ini = [l.split('\t') for l in rows(a.manifest) if l.startswith('I\t')]
    out += ['\t'.join(p[1:4]) for p in ini if p[3].lower() not in keep]
    with open(a.base, 'w', encoding='utf-8', newline='\n') as f:
        f.write('\n'.join(out) + '\n')
    print(f'{len(out)} base files, {len(keep)} kept as ours')


def slim(a):
    base = {(p[2].lower(), p[0]) for p in (l.split('\t') for l in rows(a.base))}
    out, n, size = [], {'F': 0, 'V': 0, 'H': 0, 'L': 0, 'I': 0}, 0
    for l in rows(a.manifest):
        p = l.split('\t')
        if a.message and p[0] == 'message':
            continue
        if p[0] == 'version' and a.version:
            out.append('version\t' + a.version)
            out += ['message\t' + m for m in a.message]
            continue
        if p[0] == 'patcher' and a.patcher:
            data = open(a.patcher, 'rb').read()
            l = f'patcher\t{hashlib.md5(data).hexdigest()}\t{len(data)}'
        if p[0] == 'F' and (p[3].lower(), p[1]) in base:
            l = 'V' + l[1:]
        elif p[0] == 'I' and (p[3].lower(), p[1]) in base:
            continue
        elif p[0] == 'S':
            l = 'T' + l[1:]
        if l[0] in n and l[1:2] == '\t':
            n[l[0]] += 1
            size += int(p[2]) if l[0] != 'V' else 0
        out.append(l)
    if not n['V'] or not n['F']:
        sys.exit('nothing to slim: is this the right base list?')
    with open(a.out, 'w', encoding='utf-8', newline='\n') as f:
        f.write('\n'.join(out) + '\n')
    print(f"ships {n['F'] + n['H'] + n['L'] + n['I']} files, {size / 2**20:.0f} MB; checks {n['V']} of the player's own")


def orphans(a):
    need = {p[1] for p in (l.split('\t') for l in rows(a.manifest)) if p[0] in ('F', 'I', 'H', 'L', 'patcher')}
    for root, _, files in os.walk(a.objects):
        for f in sorted(files):
            if re.fullmatch('[0-9a-f]{32}', f) and f not in need:
                print(f)


ap = argparse.ArgumentParser()
sub = ap.add_subparsers(dest='cmd', required=True)
s = sub.add_parser('make-base')
for x in ('manifest', 'groups', 'keep', 'base'):
    s.add_argument(x)
s.set_defaults(fn=make_base)
s = sub.add_parser('slim')
for x in ('manifest', 'base', 'out'):
    s.add_argument(x)
s.add_argument('--version')
s.add_argument('--patcher')
s.add_argument('--message', action='append', default=[])
s.set_defaults(fn=slim)
s = sub.add_parser('orphans')
s.add_argument('manifest')
s.add_argument('objects')
s.set_defaults(fn=orphans)
a = ap.parse_args()
a.fn(a)
