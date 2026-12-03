"""Review labels for separated source model bounds, never a traversal graph.

Consumes already pinned independent observations, not classic bytes. Bounding
groups conservatively identify separation; overlap does NOT certify a passage.
These labels are evidence only and are never loaded by a game owner.
"""
import hashlib
import json
import pathlib
import sys

def register(source_path, layout_path, output):
    source = json.loads(source_path.read_text(encoding='utf-8-sig'))
    layout = json.loads(layout_path.read_text(encoding='utf-8-sig'))['entries'][0]['value']['data']
    models = [(p['id']+'/'+r['id'], r) for p in source['placements']
              for r in p['records'] if 'expected_bounds' in r]
    parents = list(range(len(models)))
    def root(i):
        while parents[i] != i:
            parents[i] = parents[parents[i]]
            i = parents[i]
        return i
    for i, (_, record) in enumerate(models):
        low, high = record['expected_bounds']
        for j in range(i):
            other_low, other_high = models[j][1]['expected_bounds']
            if all(low[k] <= other_high[k]+.001 and high[k] >= other_low[k]-.001 for k in range(3)):
                parents[root(i)] = root(j)
    groups = {}
    for i, row in enumerate(models):
        groups.setdefault(root(i), []).append(row)
    regions = []
    for members in groups.values():
        identities = sorted(key for key, _ in members)
        regions.append(dict(label='bounds-group-'+identities[0].replace('/', '-'),
            models=identities,
            bounds=[[min(r['expected_bounds'][0][k] for _, r in members) for k in range(3)],
                    [max(r['expected_bounds'][1][k] for _, r in members) for k in range(3)]],
            survey_routes=[]))
    for landing in layout['arrivals']['landings']:
        p = next(p for p in layout['placements'] if p['id'] == landing['placement'])
        local = landing['guard']['transform']['position']
        offset = p['transform']['position']
        anchor = [(local[k]+offset[k])*.025*(1 if k==0 else -1) for k in range(3)]
        matched = set()
        for key, r in models:
            low, high = r['expected_bounds']
            if all(low[k]-.001 <= anchor[k] <= high[k]+.001 for k in range(3)):
                matched.add(key)
        for region in regions:
            if matched.intersection(region['models']): region['survey_routes'].append(landing['id'])
    result = dict(schema='source-geometry-region-register-v1',
        source_sha256=hashlib.sha256(source_path.read_bytes()).hexdigest(),
        layout_sha256=hashlib.sha256(layout_path.read_bytes()).hexdigest(),
        source_files=source['sources'],
        interpretation='Separate source model-bounds groups at 1 mm tolerance. No contact between groups; overlap within one group is NOT evidence of traversable connectivity. Includes isolated decoration; group count is not a room count. Labels are non-authoritative review evidence; all source placements stay unchanged.',
        regions=sorted(regions, key=lambda r: r['label']))
    output.parent.mkdir(parents=True, exist_ok=True)
    output.write_text(json.dumps(result, indent=2)+'\n', encoding='utf-8')
    print('Registered', len(regions), 'separated bounds groups for', len(models), 'models')

if __name__ == '__main__':
    register(*(pathlib.Path(p) for p in sys.argv[1:4]))
