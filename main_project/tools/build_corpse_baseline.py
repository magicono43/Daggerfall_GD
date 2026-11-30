"""Explicit representative corpse art from read-only classic headers; no pixels copied."""
import hashlib
import json
import struct
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SOURCE = Path('C:/Games/Daggerfall/arena2')
REFERENCE = ROOT.parent / 'reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Utility/EnemyBasics.cs'
entries = []
for name, archive, record in [('rat', 401, 1), ('human', 380, 1)]:
    raw = (SOURCE / f'TEXTURE.{archive:03}').read_bytes()
    start = struct.unpack_from('<i', raw, 28 + record * 20)[0]
    width, height = struct.unpack_from('<hh', raw, start + 4)
    sx, sy = struct.unpack_from('<hh', raw, start + 24)
    entries.append({'id': f'corpse-{name}', 'value': {
        'schema': 'enemy-visuals-v1', 'kind': 'image',
        'source': {'kind': 'classic', 'archive': archive, 'record': record, 'frame': 0},
        'world_size': [(width + int(width * sx / 256)) * .025,
                       (height + int(height * sy / 256)) * .025],
        'pivot': [.5, 1.0],
        'provenance': {'source': f'TEXTURE.{archive:03}', 'sha256': hashlib.sha256(raw).hexdigest(),
                       'mapping': 'DFU EnemyBasics Rat / Knight / City Watch CorpseTexture; MIT data mapping; representative course appearance',
                       'mapping_sha256': hashlib.sha256(REFERENCE.read_bytes()).hexdigest(),
                       'license': 'External classic pixels remain Bethesda content; no pixels bundled; project-authored mapping tool'}}})
(ROOT / 'content/combat/corpse_images.json').write_text(json.dumps({
    'domain': 'av.enemy-visuals', 'path': 'catalog', 'operation': 'add', 'entries': entries}, indent=2) + '\n')
print([(e['id'], e['value']['world_size']) for e in entries])
