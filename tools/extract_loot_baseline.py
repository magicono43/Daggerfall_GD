"""Pin the approved read-only DFU matrix data; never translate executable behavior."""
import hashlib
import json
import pathlib
import re

ROOT = pathlib.Path(__file__).resolve().parents[1]
SOURCE = ROOT / 'reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Game/Items/LootTables.cs'
ORDER = ['WP', 'AM', 'C1', 'C2', 'C3', 'P1', 'P2', 'M1', 'M2', 'MI', 'CL', 'BK', 'RL']

def extract():
    raw = SOURCE.read_bytes()
    text = raw.decode('utf-8-sig')
    provenance = {'source': SOURCE.relative_to(ROOT).as_posix(), 'sha256': hashlib.sha256(raw).hexdigest(), 'license': 'MIT', 'copyright': 'Copyright (C) 2009-2023 Daggerfall Workshop', 'baseline': 'DFU 1.1.1 local snapshot; native ITEM-020 probability semantics'}
    entries = []
    for key, body in re.findall(r'new LootChanceMatrix\(\)\s*\{key = "([^"]+)",([^}]+)\}', text):
        values = {name: int(value) for name, value in re.findall(r'(\w+)\s*=\s*(\d+)', body)}
        entries.append({'id': 'dfu-none' if key == '-' else 'dfu-'+key.lower(), 'value': {'schema': 'loot-v1', 'kind': 'table', 'classic_key': key, 'gold': [values.pop('MinGold'), values.pop('MaxGold')], 'chances': {name: values[name] for name in ORDER}, 'provenance': provenance}})
    mapping = re.search(r'string\[\] lootTableKeys = \{(.*?)\};', text, re.S).group(1)
    for index, (key, name) in enumerate(re.findall(r'"(\w)",\s*//\s*([^\r\n]+)', mapping)):
        entries.append({'id': 'dungeon-'+str(index), 'value': {'schema': 'loot-v1', 'kind': 'mapping', 'index': index, 'name': name.strip(), 'table': 'dfu-'+key.lower(), 'provenance': provenance}})
    for key, chance in zip('JKLMNO', [2, 1, 1, 2, 2, 15]):
        entries.append({'id': 'supplement-'+key.lower(), 'value': {'schema': 'loot-v1', 'kind': 'supplement', 'table': 'dfu-'+key.lower(), 'stages': [{'id': name, 'chance': probability, 'provider': provider} for name, probability, provider in [('map', chance, 'pending.map'), ('potion', 4, 'pending.potion'), ('recipe', 2, 'pending.recipe')]], 'provenance': provenance}})
    assert len(entries) == 47
    return {'domain': 'item.loot', 'path': 'catalog', 'operation': 'add', 'entries': entries}

if __name__ == '__main__':
    target = ROOT / 'main_project/content/items/loot.json'
    target.write_text(json.dumps(extract(), indent=2)+'\n', encoding='utf-8')
    print(target)
