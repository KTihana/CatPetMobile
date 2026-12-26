"""Merge tools/catalog/*.json into assets/data.json. Items that disappear are remembered with their price under "gone", so old saves are refunded."""
import json, glob
P = 'assets/data.json'
d = json.load(open(P, encoding='utf8')); items = [i for f in ('home', 'food', 'wear', 'cars', 'tech', 'furn3', 'decor3', 'wear3', 'food3', 'gacha') for i in json.load(open(f'tools/catalog/{f}.json', encoding='utf8'))]
ids = {i['id'] for i in items}; assert len(ids) == len(items), 'an id is used twice'
gone = {**d.get('gone', {}), **{i['id']: i['price'] for i in d['items'] if i['id'] not in ids}}; d['gone'] = {k: v for k, v in gone.items() if k not in ids}; d['items'] = items
json.dump(d, open(P, 'w', encoding='utf8', newline='\n'), ensure_ascii=False, separators=(',', ':')); print(len(items), 'items', len(d['gone']), 'gone')
