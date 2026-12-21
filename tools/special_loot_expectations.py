"""Independent stock PCG32 oracle for ph_loot_samples, using pinned source odds.

Run with the external ARENA2 directory. Only the reference prefix and MAGIC.DEF
group and trigger bytes supply inputs. An optional completed Samples result
provides only source identities and starting offsets, never RNG state or outcomes.
"""
import hashlib
import json
from collections import Counter
from pathlib import Path
import sys

from extract_loot_baseline import ROOT, extract

TABLES = {r['id']: r['value'] for r in extract()['entries']}
# EnemyBasics.cs map chances, LootTables.GenerateLoot for N.
SOURCES = {'archer': ('c', 0), 'thief': ('o', 2), 'rogue': ('o', 1),
           'warrior': ('t', 0), 'nightblade': ('u', 1), 'orc': ('a', 0),
           'skeleton': ('h', 1), 'orc-shaman': ('u', 3), 'imp': ('d', 1),
           'pile': ('n', 2)}
# GetEnumArray lengths and regular base group ordering in ItemBuilder.
SIZES = dict(WP=19, AM=11, C1=15, C2=5, C3=3, P1=15, P2=19, M1=9,
             M2=2, MI=36, CL=35, BK=90, RL=13, potion=20, map=1, recipe=20)


class PCG:
    def __init__(self, seed, increment=109):
        self.increment = increment
        self.state = 0
        self.raw()
        self.state += seed
        self.raw()

    def raw(self):
        old = self.state
        self.state = (old * 6364136223846793005 + self.increment) % (2**64)
        x = (((old >> 18) ^ old) >> 27) & 0xffffffff
        rotation = old >> 59
        return ((x >> rotation) | (x << ((-rotation) & 31))) & 0xffffffff

    def pick(self, n):
        if n == 1:
            return 0
        while (value := self.raw()) < 2**32 % n:
            pass
        return value % n


def roll(magic, source, seed, level=1, female=True, offset=None):
    key, mark = SOURCES[source]
    table = TABLES['dfu-' + key]
    rand = PCG(seed)
    if offset is not None:
        digest = hashlib.sha256(b'rpg-rng-v1' + bytes(34) + b'loot').digest()
        increment = (2 * int.from_bytes(digest[8:16], 'little') + 1) % 2**64
        rand = PCG(int.from_bytes(digest[:8], 'little'), increment)
        for _ in range(offset):
            rand.raw()
    lo, hi = table['gold']
    gold = (lo + rand.pick(hi - lo + 1)) * level
    result = []
    clothes = 35 if female else 41
    groups = [(11, 18, clothes, 13, clothes, 8, 8), (11, 18, clothes, clothes, 8), (18,)]
    wearable = [(11, 18, clothes, clothes, 8, 7), (11, 18, clothes, clothes, 7), (18,)]
    for category, chance in table['chances'].items():
        if category in ('C1', 'C2', 'P1', 'P2'):
            chance *= level
        while chance >= 1 and rand.pick(100) < min(int(chance), 100):
            value = rand.pick(clothes if category == 'CL' else SIZES[category])
            result.append((category, value))
            if category == 'MI':
                record = 4 + (10 + value) * 62
                triggers = magic[record + 35:record + 55:2]
                bases = wearable if any(t in (1, 9, 10) for t in triggers) else groups
                group = bases[magic[record + 33]]
                rand.pick(group[rand.pick(len(group))])
            chance /= 2
    for stage, chance in [('map', mark), ('potion', 4 if key == 'n' else 3), ('recipe', 2)]:
        if chance and rand.pick(100) < chance:
            result.append((stage, rand.pick(SIZES[stage])))
    return gold, result


def expected(magic, name, level):
    gold, categories = [], Counter()
    extra = arrows = 0
    for seed in range(1000):
        amount, selections = roll(magic, name, seed, level)
        gold.append(amount)
        extra += bool(selections)
        categories.update(kind for kind, _ in selections)
        arrows += selections.count(('WP', 18))
    return dict(count=len(gold), empty=0, coins_only=len(gold)-extra, non_gold=extra,
                total_gold=sum(gold), min_gold=min(gold), max_gold=max(gold),
                categories=categories, ammo_selections=arrows)


def main():
    magic = (Path(sys.argv[1]) / 'MAGIC.DEF').read_bytes()
    assert hashlib.sha256(magic).hexdigest() == '04ba8a529be11653e8d2bc66adaec2dfc3009f93ceec75f5c175cdeddab808ba'
    project = ROOT / 'main_project'
    stock = json.loads((project / 'content/items/loot.json').read_text(encoding='utf-8'))
    assert stock['entries'][:47] == extract()['entries']
    result = {}
    for source in SOURCES:
        profile = 'ph-ordinary-treasure' if source == 'pile' else f'dungeon-{source}-loot'
        result[profile] = {str(level): expected(magic, source, level) for level in (1, 10)}
    if len(sys.argv) > 2:
        report = json.loads(Path(sys.argv[2]).read_text(encoding='utf-8-sig'))
        for mode in ('stock', 'alternate'):
            counts, awards = Counter(), Counter()
            for row in report['observations'][mode]['sources']:
                if row['offset'] < 0:
                    continue
                coins, selections = roll(magic, row['kind'], 0, offset=row['offset'])
                counts.update((row['kind'], key) for key, _ in selections)
                awards.update(key for key, _ in selections)
                assert coins == row['coins'], (mode, row['kind'], coins, row['coins'])
            print(mode, counts, awards)
        return
    target = project / 'tests/special_loot_expectations.json'
    target.write_text(json.dumps(result, indent=2, sort_keys=True) + '\n', encoding='utf-8')


if __name__ == '__main__':
    main()
