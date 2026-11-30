"""Index explicitly selected IMP-021 repair/checkpoint reports, without running tests."""
import hashlib
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[4]

def read(path):
    return json.loads(path.read_text(encoding='utf-8-sig'))

def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()

reports = []
for name in sys.argv[1:]:
    run = ROOT/'main_project/tests/.runs'/name
    result = read(run/'result.json')
    errors = (run/'stderr.log').read_text(encoding='utf-8-sig')
    identity = read(run/'source-identity.json')
    changed = []
    for path, expected in identity['inputs'].items():
        absolute = Path(path) if Path(path).is_absolute() else ROOT/path
        # Evidence collectors do not participate in the engine's behavior.
        if absolute.suffix == '.py':
            continue
        if sha(absolute).lower() != expected.lower():
            changed.append(path)
    reports.append(dict(root=run.relative_to(ROOT).as_posix(), count=result['count'],ok=result['ok'],
                        display=result['display'],engine=result['engine'],observations=result.get('observations',{}),
                        failures=[c for c in result['checks'] if c['expected'] != c['actual']],
                        engine_errors=bool(re.search(r'SCRIPT ERROR:|ERROR: (?!Failed to read the root certificate store)',errors)),
                        current_input_changes=changed,
                        files={p.name:sha(p) for p in run.iterdir() if p.is_file() and p.suffix in ['.json','.log','.zip','.png']}))
cleanup = ROOT/'main_project/tests/.runs/imp021-repair-audit/cleanup.json'
data = dict(schema='imp021-mod-repair-verification-v1',start_est='2026-11-30 15:15:29 UTC-05:00',
            status='repairs implemented; authorized IMP-021 verification pass',reports=reports,
            cleanup=read(cleanup) if cleanup.exists() else [],
            all_selected_pass=all(r['ok'] and not r['failures'] and not r['engine_errors'] and not r['current_input_changes'] for r in reports),
            deferred=['Windows debug/release exports: no explicit export scope authorization',
                      'Real QUEST/LAW/MAGIC/ECON and other unavailable enabling providers',
                      'IMP-023 native corpse/NPC/equipment/interaction/multi-owner restoration',
                      'Physical devices and user acceptance of repairs/parent IMP-021/M2'])
target=ROOT/'design_docs/development/evidence/IMP-021-MOD-REPAIR-VERIFICATION-2026-11-30.audit.json'
target.write_text(json.dumps(data,indent=2)+'\n',encoding='utf-8')
print(json.dumps({'all_selected_pass':data['all_selected_pass'],'reports':[{k:r[k] for k in ('root','count','ok','current_input_changes')} for r in reports]},indent=2))
