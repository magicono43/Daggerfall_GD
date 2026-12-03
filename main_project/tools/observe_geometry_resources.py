"""Inventory resources for selected pinned placements; never import a dungeon.

Uses the existing source observations and archive reader. Source bytes stay
external. Output is metadata under .checks for review before content publication.
"""
import hashlib
import json
import pathlib
import struct
import sys
sys.dont_write_bytecode = True
from observe_layout_source import archive

def observe(root, inventory_path, destination):
    project = pathlib.Path(__file__).resolve().parents[1]
    destination = destination.resolve()
    assert destination.is_relative_to(project / 'tests' / '.checks')
    assert not destination.exists(), 'Use a new observation output'
    inventory = json.loads(inventory_path.read_text(encoding='utf-8-sig'))
    for name, expected in inventory['source_hashes'].items():
        assert hashlib.sha256((root / name).read_bytes()).hexdigest() == expected
    _, blocks = archive(root / 'BLOCKS.BSA')
    selected = {p['block']: p for p in inventory['placements']}
    for entry in blocks:
        if entry['name'] in selected:
            assert entry['sha256'] == selected[entry['name']]['sha256']
    model_ids = {m for p in selected.values() for m in p['models']}
    # Flat archive selectors are already preserved in the pinned inventory.
    textures = {int(t.split('/')[0]) for p in selected.values() for t in p['flats']}
    models = (root / 'ARCH3D.BSA').read_bytes()
    count, kind = struct.unpack_from('<HH', models)
    assert kind == 0x200
    offset = 4
    found = set()
    for index in range(count):
        key, length = struct.unpack_from('<II', models, len(models)-count*8+index*8)
        if key in model_ids:
            assert key not in found
            found.add(key)
            model = models[offset:offset+length]
            face_at = struct.unpack_from('<i', model, 60)[0]
            for _ in range(struct.unpack_from('<i', model, 8)[0]):
                vertices = model[face_at]
                textures.add(struct.unpack_from('<H', model, face_at+2)[0] >> 7)
                face_at += 8 + vertices*8
        offset += length
    assert found == model_ids
    textures.update([119, 120, 122, 123, 124, 168, 199])
    files = ['ARCH3D.BSA', 'BLOCKS.BSA', 'MAPS.BSA', 'PAL.PAL', 'ART_PAL.COL']
    files += [f'TEXTURE.{a:03}' for a in sorted(textures)]
    result = dict(schema='geometry-review-resources-v1', models=len(found),
        placements=[dict(placement=p['placement'], block=p['block'], sha256=p['sha256']) for p in selected.values()],
        inventory_sha256=hashlib.sha256(inventory_path.read_bytes()).hexdigest(),
        texture_archives=sorted(textures),
        resource_sources=[dict(file=f'TEXTURE.{a:03}', format='classic-texture-v1') for a in sorted(textures)],
        sources={name: hashlib.sha256((root/name).read_bytes()).hexdigest() for name in files},
        scope='Five selected Privateers Hold placements only; model/flat selectors and fixed palette. No corpus qualification. External classic data license applies; no source bytes copied.')
    scenery = []
    selectors = {tuple(map(int, t.split('/'))) for p in selected.values() for t in p['flats']}
    for a, r in sorted(selectors):
        if a == 199 or (a, r) == (210, 0):
            continue # Editor/gameplay markers stay data; existing 210/0 is reused.
        raw = (root / f'TEXTURE.{a:03}').read_bytes()
        assert r < struct.unpack_from('<h', raw)[0]
        at = struct.unpack_from('<i', raw, 28+r*20)[0]
        width, height = struct.unpack_from('<hh', raw, at+4)
        frames = struct.unpack_from('<H', raw, at+20)[0]
        sx, sy = struct.unpack_from('<hh', raw, at+24)
        size = [(width+int(width*sx/256))*.025, (height+int(height*sy/256))*.025]
        assert width > 0 and height > 0 and 0 < frames <= 256 and min(size) > 0
        provenance = dict(source=f'TEXTURE.{a:03}/{r}', sha256=result['sources'][f'TEXTURE.{a:03}'],
            dimensions=[width,height], scale=[sx,sy], frames=frames,
            placement='DFU MeshReader.GetBillboardMesh: centre pivot; truncated size*scale/256 adjustment; 0.025 metre/classic unit.',
            timing='DFU DaggerfallBillboard: light archive210 at 12 fps, other animated flats at 5 fps. Single frames remain static.',
            license='Classic game assets remain external under their source license; source interpretation references DFU 1.1.1 MIT. Appearance only, no action or hazard execution.')
        key = f'classic-scenery-{a}-{r}'
        value = dict(schema='world-presentation-v1', kind='billboard',
            frames=[dict(kind='classic', archive=a, record=r, frame=f) for f in range(frames)],
            durations=[1/(12 if a==210 else 5)]*frames, static_frame=0 if frames==1 else -1,
            phase='independent', group='', size=size, pivot=[.5,.5], alpha='cutout',
            facing='fixed-y', independent=False, shadows=False, provenance=provenance)
        scenery += [dict(id=key, value=value), dict(id=f'source-{a}-{r}', value=dict(
            schema='world-presentation-v1', kind='scenery', archive=a, record=r, profile=key, provenance=provenance))]
    result['scenery'] = dict(domain='av.world-presentation', path='catalog', operation='add', entries=scenery)
    destination.parent.mkdir(parents=True, exist_ok=True)
    destination.write_text(json.dumps(result, indent=2)+'\n', encoding='utf-8')
    print(f'Observed {len(found)} models / {len(textures)} texture archives')

if __name__ == '__main__':
    observe(pathlib.Path(sys.argv[1]), pathlib.Path(sys.argv[2]), pathlib.Path(sys.argv[3]))
