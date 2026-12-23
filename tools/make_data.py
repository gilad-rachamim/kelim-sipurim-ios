# -*- coding: utf-8 -*-
"""אוסף את הסיפורים, קריאת שמע וההקלטות לתוך Resources. שימוש: python -I -X utf8 tools/make_data.py <מאגר-האתר> <assets-של-sipur-native>"""
import json, re, subprocess, sys, os, html

site, native = sys.argv[1], sys.argv[2]
here = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
res = os.path.join(here, 'Resources')

def git(path):
    return subprocess.check_output(['git', '-C', site, 'show', 'origin/main:' + path])

def js(path):
    return json.loads(git(path).decode('utf-8'))

def clean(t):
    return re.sub(r'\s*\[(וואו|שקט)\]', '', t).strip()

meta = js('data/sipurim/meta.json')

def story(s, slug=None, about=None):
    m = meta.get(s['title'], {})
    g = lambda k: s.get(k) or m.get(k) or ''
    src = s.get('sources') or ''
    if isinstance(src, list):
        src = '; '.join(x if isinstance(x, str) else x.get('ref', '') for x in src)
    return {'id': slug or s.get('slug') or m.get('slug') or s.get('src_id'),
            'title': s['title'], 'about': about or s.get('about') or ' · '.join(s.get('midot') or m.get('midot') or []) or s.get('topic', ''),
            'text': [clean(p) for p in s['text']], 'takeaway': g('takeaway'), 'question': g('question'),
            'goodnight': g('goodnight'), 'sources': src}

shelves = [
    {'id': 'laila', 'title': 'סיפורים לכל לילה', 'stories': [story(s) for s in js('data/sipurim/mekori.json')]},
    {'id': 'sifria', 'title': 'שבת, חסד ומידות', 'stories': [story(s) for s in js('data/sipurim/sifria.json')]},
]
pm = js('data/sipurim/parasha-meta.json')
for slug in ['miketz', 'vayigash', 'vayechi', 'shemot', 'vaera']:
    shelves.append({'id': 'p-' + slug, 'title': 'פרשת ' + pm[slug]['name'], 'parasha': pm[slug]['name'],
                    'stories': [story(s) for s in js('data/sipurim/parasha/%s.json' % slug)]})
shelves.append({'id': 'chanuka', 'title': 'סיפורי חנוכה', 'stories': [story(s, slug='chanuka-%d' % i) for i, s in enumerate(js('data/sipurim/chanuka.json'))]})

ids = [s['id'] for sh in shelves for s in sh['stories']]
assert all(ids) and len(ids) == len(set(ids)), 'מזהים חסרים או כפולים'
json.dump(shelves, open(os.path.join(res, 'stories.json'), 'w', encoding='utf-8'), ensure_ascii=False, separators=(',', ':'))

# הדף השבועי כפי שהוא באתר: אותו קובץ נקרא גם מהרשת, באותו מפענח
page = git('kodesh/sipurim/shavua/index.html').decode('utf-8')
open(os.path.join(res, 'shavua.html'), 'w', encoding='utf-8', newline='\n').write(page)
for src in re.findall(r'src="/kodesh/sipurim/shavua/([^"]+\.mp3)"', page):
    name = src.replace('/', '-')
    open(os.path.join(res, name), 'wb').write(git('kodesh/sipurim/shavua/' + src))

for n in ['ash', 'sef', 'em']:
    data = open(os.path.join(native, 'shema', n + '.txt'), 'rb').read()
    open(os.path.join(res, 'shema-%s.txt' % n), 'wb').write(data)
print(len(ids), 'סיפורים')
