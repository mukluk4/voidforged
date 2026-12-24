"""edit_live.py <herald|weekly|chr> <in> <out>: adds Chest Day's lines to a live file; stops if it does not fit."""
import sys
kind, src, dst = sys.argv[1:]
s = open(src, encoding='utf-8', newline='').read()
def before(anchor, text):
    global s
    if s.count(anchor) != 1: sys.exit(f'{src}: "{anchor.strip()}" found {s.count(anchor)} times')
    s = s.replace(anchor, text + anchor)
if kind == 'herald':
    if 'cdhub' in s: sys.exit('Chest Day is already in the Herald')
    before('local function link(text)', '-- Chest Day (rift/chest_day, by Vonova, 2026-12-24): lines starting "mimic"; loaded with pcall like the others\n'
           'local cd_ok, cdhub = pcall(require, "chestday")\nif not cd_ok then cdhub = nil end\n\n')
    before('    -- GM: "seb close <inst>"', '    if cdhub and cdhub.host(e) then return end   -- before Seb: "mimic return" and "mimic records" are ours\n')
    before('        if #links == 0 then', '        local cd = cdhub and cdhub.menu_link(client)   -- also pays marks owed to someone who was cut off\n'
           '        if cd then links[#links + 1] = cd end\n')
elif kind == 'weekly':
    before('    seb       = "Siege of Sebilis",', '    mimic     = "Chest Day",\n')
else:
    if not s.startswith('22\r\n') or not s.endswith('cdm,cdm\r\n') or 'mim,' in s: sys.exit('veeshan_chr.txt is not the expected list')
    s = '23' + s[2:] + 'mim,mim_chr\r\n'
open(dst, 'w', encoding='utf-8', newline='').write(s)
