"""Compact, read-only evidence indexing for the IMP-021 mod support review."""
import hashlib
import json
from pathlib import Path

REPO = Path(__file__).resolve().parents[4]
OUT = REPO / 'design_docs/development/evidence/IMP-021-MOD-SUPPORT-REVIEW-2026-11-30.audit.json'

def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()

def load(path):
    return json.loads(path.read_text(encoding='utf-8-sig'))

def main():
    runs = []
    for root in sorted((REPO / 'main_project/tests/.runs').glob('imp021-mod-review-*')):
        result_path = root / 'result.json'
        if not result_path.exists():
            continue
        result = load(result_path)
        failures = [c for c in result['checks'] if c['expected'] != c['actual']]
        runs.append(dict(root=root.relative_to(REPO).as_posix(), count=result['count'],
                         ok=result['ok'], display=result['display'], engine=result['engine'],
                         failures=failures, observations=result['observations'],
                         files={p.name:digest(p) for p in root.iterdir()
                                if p.is_file() and p.suffix in ('.json','.log','.png','.zip')},
                         original_report=result.get('original_report'),
                         source_after=load(root/'source-after.json') if (root/'source-after.json').exists() else 'not captured; original source hash manifest retained'))
    reused = []
    for inc in (1,2,3):
        original_path = REPO / f'design_docs/development/evidence/IMP-021-INCREMENT-{inc}-2026-11-30.audit.json'
        original = load(original_path)
        identity = original['source_identity'] if inc == 3 else original['reports'][0]['source_identity']
        changed = []
        for path, expected in identity['inputs'].items():
            actual = digest(REPO/path)
            if actual.lower() != expected.lower():
                changed.append(dict(path=path, historical=expected, current=actual))
        reused.append(dict(increment=inc, source=original_path.relative_to(REPO).as_posix(),
                           input_count=len(identity['inputs']), changed=changed,
                           scope='Historical evidence, not a fresh full-suite pass. Increment-3 recorded 26 inputs match; current review independently exercises selected mod paths.'))
    data = dict(schema='imp021-mod-support-review-audit-v1', status='review delivered; findings open; no repairs',
                start_est='2026-11-30 14:54:40 UTC-05:00', runs=runs, historical_input_comparison=reused,
                fixture_inputs={p.name:digest(p) for p in Path(__file__).parent.iterdir() if p.is_file()},
                deferred=['Comprehensive checkpoints/broad matrices and Windows debug/release exports await explicit user instruction and authorization',
                          'Real QUEST/LAW/MAGIC/ECON providers, original/late quest intake and projectile recovery',
                          'Unsupported placement/world population/streaming/rebase/wagon/exit/drop/reset/disposal contexts',
                          'IMP-023 native NPC/equipment/corpse/interaction/multi-owner restoration',
                          'Physical devices, user review acceptance, parent IMP-021 and M2'])
    data['selected_evidence'] = {'headless':'imp021-mod-review-671b147c8be2402996e66801b5db09a0',
                                 'rendered':'imp021-mod-review-31ec1e4a9d704c5cb0ffcca9f0ccd053',
                                 'npc_probe':'imp021-mod-review-f6843ae708ce48d193cb76d01606e7aa'}
    data['capture_review'] = {'path':'main_project/tests/.runs/imp021-mod-review-31ec1e4a9d704c5cb0ffcca9f0ccd053/review-mod-support.png',
                              'reviewed':True,'observation':'Actual stock frame, remote items/quantity and Exit visible. Earlier direct-host captures did not qualify stock UI appearance.'}
    cleanup = REPO/'main_project/tests/.runs/imp021-mod-review-audit/cleanup.json'
    if cleanup.exists():
        data['cleanup'] = load(cleanup)
    data['baseline_source_sha256'] = digest(REPO/'reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Game/Items/LootTables.cs')
    OUT.write_text(json.dumps(data,indent=2)+'\n',encoding='utf-8')
    print(json.dumps({'reports':len(runs),'runs':[{k:r[k] for k in ('root','count','ok','display')} for r in runs],
                      'historical_changed':{r['increment']:len(r['changed']) for r in reused}},indent=2))

if __name__ == '__main__':
    main()
