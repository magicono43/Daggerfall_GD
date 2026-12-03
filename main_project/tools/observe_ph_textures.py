"""Bounded read-only PH texture-table observation from pinned classic/DFU inputs.

No gameplay RNG, resource writes, catalog regeneration or reference mutation.
"""
import hashlib
import json
import pathlib
import struct
import sys

sys.dont_write_bytecode = True
from observe_layout_source import archive, u16, u32


def observe(source):
    project = pathlib.Path(__file__).resolve().parents[1]
    geography = json.loads((project / 'content/geography/profile.json').read_text())
    layout = json.loads((project / 'content/layouts/profile.json').read_text())
    ph = next(row for row in geography['locations'] if row['id'] == 'place-04310')
    mapping = next(row for row in layout['locations'] if row['id'] == ph['id'])
    maps_bytes, maps = archive(source / 'MAPS.BSA')
    climate_bytes = (source / 'CLIMATE.PAK').read_bytes()
    sha = lambda data: hashlib.sha256(data).hexdigest()
    assert sha(maps_bytes) == geography['files']['MAPS.BSA']['sha256']
    assert sha(climate_bytes) == geography['files']['CLIMATE.PAK']['sha256']
    dungeon = maps[mapping['region'] * 4 + 1]['payload']
    matches = [struct.unpack_from('<IHH', dungeon, 4 + n * 8)
               for n in range(u32(dungeon, 0))
               if u16(dungeon, 10 + n * 8) == mapping['location_id']]
    assert len(matches) == 1
    exterior_id = matches[0][2]
    assert exterior_id == ph['quest_id'] == 50049 and ph['full_map'] == 187853213
    # The directory is keyed by EXTERIOR ID. DFU seeds from the dungeon's
    # embedded RecordElement.Header.LocationId, a distinct value in PH.
    record_at = 4 + u32(dungeon, 0) * 8 + matches[0][0]
    header_at = record_at + 4 + u32(dungeon, record_at) * 6
    seed = u16(dungeon, header_at + 33)
    assert seed == 50050 and u32(dungeon, header_at + 41) == exterior_id
    y, x = divmod(ph['map_key'], 1000)
    at = u32(climate_bytes, y * 4)
    row = bytearray()
    while len(row) < 1001:
        count, value = struct.unpack_from('<HB', climate_bytes, at)
        at += 3
        assert count and len(row) + count <= 1001
        row.extend([value] * count)
    climate = row[x + 1]  # PAK's leading column is not a map pixel.
    climate_index = [0, 0, 0, 1, 2, 3, 4, 5, 5, 5][climate - 223]
    archive_indices = [0, 0, 1, 4, 4, 0, 3, 3, 3, 0]
    base = [19, 119, 319, 419, 119][archive_indices[climate_index]]
    state = seed
    draws = []
    table = []
    for _ in range(5):
        state = (state * 1103515245 + 12345) & 0xffffffffffffffff
        draw = (state >> 16) & 0x7fff
        draws.append(draw)
        offset = draw % 5
        table.append(base + (4 if offset == 2 else offset))
    table.append(68 + 100 * archive_indices[climate - 224])
    # MapsFile.GetClimateSettings: these PH woodland climates use Temperate300.
    assert climate in (230, 231, 232)
    slots = dict(zip(map(str, [119, 120, 122, 123, 124, 168]), table))
    reference = project.parent / 'reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts'
    names = ['Internal/DaggerfallDungeon.cs', 'DungeonTextureTables.cs',
             'Internal/DaggerfallMesh.cs', 'API/DFRandom.cs', 'API/MapsFile.cs',
             'Game/Utility/TravelTimeCalculator.cs']
    return dict(schema='ph-texture-observation-v1', location=ph['id'], full_map=ph['full_map'],
                exterior_location_id=exterior_id, dungeon_seed=seed,
                dungeon_record_offset=record_at, dungeon_header_offset=header_at,
                pixel=[x, y], climate_pixel=[x + 1, y],
                climate=climate, mode='DFU main-story classic algorithm (not forced climate/alternate)',
                draws=draws, slots=slots, additional_slots={'74': 374},
                sources={'MAPS.BSA': sha(maps_bytes), 'CLIMATE.PAK': sha(climate_bytes)},
                dfu_sha256={name: sha((reference / name).read_bytes()) for name in names},
                license='DFU1.1.1 MIT interpretation; original assets remain external/read-only')


if __name__ == '__main__':
    result = observe(pathlib.Path(sys.argv[1]))
    if len(sys.argv) > 2:
        output = pathlib.Path(sys.argv[2])
        if output.exists():
            raise RuntimeError('Refusing to overwrite an observation')
        output.write_text(json.dumps(result, indent=2) + '\n')
    print(json.dumps(result, indent=2))
