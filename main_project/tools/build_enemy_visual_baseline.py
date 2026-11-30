"""Author the bounded, explicit visual catalog from read-only classic headers.

No pixels are copied. Runtime uses the checked DATA decoder. Run manually only
when deliberately updating the source mapping, then review the JSON diff.
"""
import json
import struct
import hashlib
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SOURCE = Path('C:/Games/Daggerfall/arena2')
entries = []
for name, archive, attack, strike in [
    ('rat', 255, [0, 1, 2, 3, 4, 5], 3),
    ('knight', 488, [0, 0, 1, 2, 2, 1, 0], 3),
    ('watch', 399, [0, 1, 2, 3, 4], 2),
]:
    raw = (SOURCE / f'TEXTURE.{archive:03}').read_bytes()
    provenance = {'source': f'TEXTURE.{archive:03}', 'sha256': hashlib.sha256(raw).hexdigest(),
                  'mapping': 'DFU EnemyBasics + DaggerfallMobileUnit; MIT; representative art only, synthetic course stats unchanged'}
    counts = []
    for record in range(20):
        start = struct.unpack_from('<i', raw, 28 + record * 20)[0]
        width, height = struct.unpack_from('<hh', raw, start + 4)
        frames = struct.unpack_from('<H', raw, start + 20)[0]
        sx, sy = struct.unpack_from('<hh', raw, start + 24)
        counts.append(frames)
        for frame in range(frames):
            entries.append({'id': f'{name}-{record}-{frame}', 'value': {
                'schema': 'enemy-visuals-v1', 'kind': 'image',
                'source': {'kind': 'classic', 'archive': archive, 'record': record, 'frame': frame},
                'world_size': [(width + int(width * sx / 256)) * .025,
                               (height + int(height * sy / 256)) * .025],
                'pivot': [.5, 1.0], 'provenance': provenance}})
    states = {}
    for state, base, fps in [('idle', 15, 4), ('move', 0, 6), ('attack', 5, 10), ('hurt', 10, 4)]:
        directions = []
        for direction, offset in enumerate([0, 1, 2, 3, 4, 3, 2, 1]):
            record = base + offset
            sequence = attack if state == 'attack' else list(range(counts[record]))
            assert max(sequence) < counts[record], (name, record, counts[record], sequence)
            mirror = direction > 4
            if name == 'rat' and state == 'idle':
                mirror = direction in [1, 2, 3]
            directions.append({'images': [f'{name}-{record}-{frame}' for frame in sequence],
                               'mirror': mirror, 'strike': strike if state == 'attack' else 0})
        states[state] = {'directions': directions} if state == 'attack' else {'fps': fps, 'directions': directions}
    entries.append({'id': name, 'value': {'schema': 'enemy-visuals-v1', 'kind': 'profile',
        'scale': 1.0, 'sampling': 'nearest', 'states': states,
        'death': 'omit', 'provenance': provenance}})
path = ROOT / 'content/npc/visuals.json'
path.write_text(json.dumps({'domain': 'av.enemy-visuals', 'path': 'catalog', 'operation': 'add', 'entries': entries}, indent=2) + '\n')
print([(e['id'], e['value']['states']['move']['directions'][0]) for e in entries if e['value']['kind'] == 'profile'])
