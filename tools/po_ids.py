#!/usr/bin/env python3

# Text is not a key (#136c): gives an id, a tag, to each text that the
# game translates, and keys the translations by these ids.
#
#   tools/po_ids.py        (from the root of the repository)
#
# Run after tools/po.py and tools/convert.py, which write the texts as
# they are in the original. It changes in place:
#
#   - the data: a text of a level, a levelset, a story or a worldmap that
#     has a translation becomes its id, named after where it lives:
#         levelname = :level.snow7_grumbel.name
#         text = :story.tutorial_intro.page2
#     (a text with no translation stays a text: the game shows it as is);
#   - data/po/LANG.po.atm: `texts = [ @:level.snow7_grumbel.name = "...",
#     @:back = "Zurück", ... ]`, the ids of the texts that a translation
#     exists for, and nothing else (the texts of the editor of the
#     original, which the port does not have, are left out);
#   - data/po/en.po.atm: the English of every id.
#
# The ids of the texts of the code are in UI below, reviewed by hand; the
# code writes them as tags (`eng.tr(:back)`). The names of the actions
# are the tags of the actions themselves.
#
# Idempotent: a text already an id, and a .po already by ids, are left
# as they are.

import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from convert import atm_str

UI = {
    'Released:%3d/%d   Out:%3d   Saved:%3d/%d': 'counters',
    'unlimited': 'unlimited',
    'Solved:': 'solved',
    'levels': 'levels',
    'Story': 'story',
    'Levelsets': 'levelsets',
    'Options': 'options',
    'Exit': 'exit',
    'Option Menu': 'option_menu',
    'Close': 'close',
    'Fullscreen': 'fullscreen',
    'Mouse Grab': 'mouse_grab',
    'Software Cursor': 'software_cursor',
    'Autoscrolling': 'autoscrolling',
    'Drag&Drop Scrolling': 'drag_drop_scrolling',
    'Print FPS': 'print_fps',
    'Resolution:': 'resolution',
    'Language:': 'language',
    'Master Volume:': 'master_volume',
    'Sound Volume:': 'sound_volume',
    'Music Volume:': 'music_volume',
    'Perfect! You saved everyone possible - great!': 'result_perfect',
    'No-one got killed, pretty good work.': 'result_none_killed',
    'You saved exactly what you needed - you made it, but\nmaybe you can do better?': 'result_exactly',
    'Not everybody was saved, but still good work!': 'result_good',
    'What can I say, you made it - congratulations!': 'result_made_it',
    'You killed everybody, not good.': 'result_all_killed',
    'No-one got saved - I know you can do better.': 'result_none_saved',
    "Only one more and you would have made it - try again!": 'result_one_more',
    'Only a handful more and you would have made it - try again!': 'result_handful',
    "You didn't save enough, but you saved a few.  Next\ntime you might do better.": 'result_few',
    'Success!': 'success',
    'Failure!': 'failure',
    'Saved: ': 'saved',
    'Died: ': 'died',
    'Time left: ': 'time_left',
    'Retry': 'retry',
    'Play': 'play',
    'Back': 'back',
    'Give up': 'give_up',
    'Number of Pingus: ': 'number_of_pingus',
    'Number to Save: ': 'number_to_save',
    'Time: ': 'time',
    'Author: ': 'author',
    'skip': 'skip',
    'Leave?': 'leave',
}

# the actions: the tag of the action is the id of its name
ACTIONS = ['angel', 'basher', 'blocker', 'boarder', 'bomber', 'bridger',
           'climber', 'deceased', 'digger', 'drown', 'exiter', 'faller', 'floater',
           'jumper', 'laserkill', 'miner', 'slider', 'smashed', 'splashed',
           'superman', 'waiter', 'walker']

STR = r'"((?:\\.|[^"\\])*)"'

def unesc (s):
    return re.sub(r'\\(.)', lambda m: {'n': '\n', 't': '\t'}.get(m.group(1), m.group(1)), s)

def slug (s):
    s = re.sub(r'[^a-z0-9]+', '_', s.lower()).strip('_')
    return s if re.match(r'[a-z]', s) else 'n' + s

def po_texts (path):
    s = open(path, encoding='utf-8').read()
    return {unesc(k): unesc(v) for k, v in re.findall(r'\.\[' + STR + r'\]\s*=\s*' + STR, s)}

def main ():
    po_dir = 'data/po'
    langs = sorted(f[:-len('.po.atm')] for f in os.listdir(po_dir)
                   if f.endswith('.po.atm') and f != 'en.po.atm')
    texts = {l: po_texts(os.path.join(po_dir, l + '.po.atm')) for l in langs}
    msgids = set().union(*texts.values())
    if not msgids:
        print('po_ids: the .po files are by ids already')
        return

    ids = {}            # id -> English
    of = {}             # English -> [ids]
    def add (id, en):
        ids[id] = en
        of.setdefault(en, []).append(id)
    for en, id in UI.items():
        add(id, en)
    for a in ACTIONS:
        ids[a] = 'Dead' if a == 'deceased' else a.capitalize()
        of.setdefault(a.capitalize(), []).append(a)

    # the data: (directory, suffix, kind, fields of a field)
    def rewrite (path, kind, fields, pages):
        name = slug(os.path.basename(path).split('.')[0])
        s = open(path, encoding='utf-8').read()
        n = [0]
        def field (m):
            key, en = m.group(2), unesc(m.group(3))
            if key == 'text' and pages:
                n[0] += 1
                id = '%s.%s.page%d' % (kind, name, n[0])
            elif key in fields:
                id = '%s.%s.%s' % (kind, name, fields[key])
            else:
                return m.group(0)
            if en not in msgids:
                return m.group(0)
            add(id, en)
            return '%s%s = :%s' % (m.group(1), key, id)
        t = re.sub(r'(^\s*)(\w+) = ' + STR, field, s, flags=re.M)
        if t != s:
            open(path, 'w', encoding='utf-8').write(t)
    for root, _, files in os.walk('data/levels'):
        for f in files:
            if f.endswith('.pingus.atm'):
                rewrite(os.path.join(root, f), 'level', {'levelname': 'name', 'description': 'description'}, False)
    for f in os.listdir('data/levelsets'):
        if f.endswith('.levelset.atm'):
            rewrite(os.path.join('data/levelsets', f), 'levelset', {'title': 'title', 'description': 'description'}, False)
    for f in os.listdir('data/stories'):
        if f.endswith('.story.atm'):
            rewrite(os.path.join('data/stories', f), 'story', {'title': 'title'}, True)
    for f in os.listdir('data/worldmaps'):
        if f.endswith('.worldmap.atm'):
            rewrite(os.path.join('data/worldmaps', f), 'worldmap', {'name': 'name', 'description': 'description'}, False)

    def write (path, lang, pairs):
        out = [':pingus.po [', '    lang = %s,' % atm_str(lang), '    texts = [']
        for id, v in pairs:
            out.append('        .[:%s] = %s,' % (id, atm_str(v)))
        out += ['    ],', ']', '']
        open(path, 'w', encoding='utf-8').write('\n'.join(out))
    write(os.path.join(po_dir, 'en.po.atm'), 'en', sorted(ids.items()))
    for l in langs:
        pairs = []
        for en, tr in texts[l].items():
            for id in of.get(en, []):
                pairs.append((id, tr))
        write(os.path.join(po_dir, l + '.po.atm'), l, sorted(pairs))
    print('po_ids: %d ids, %d languages' % (len(ids), len(langs)))

main()
