"""Read-only, one-location source inventory; not a gameplay qualification.
Reuses documented on-disk layouts; only selected MAPS entries and five RDB
payloads are read. No identity allocation, corpus sweep or source mutation.
"""
import collections, hashlib, json, re, struct, sys
from pathlib import Path

repo = Path(__file__).resolve().parents[2]
if len(sys.argv)!=3:raise SystemExit('Usage: observe_privateers_hold.py EXPLICIT_ARENA2 NEW_OUTPUT')
source=Path(sys.argv[1]);out=Path(sys.argv[2])
assert source.is_absolute() and out.is_absolute() and not out.exists()
# Output belongs to disposable workspace evidence, never the external source or
# reference tree. resolve() rejects an escaping symlink/junction as well.
output_root=(repo/'main_project/tests/.checks').resolve()
assert out.resolve().is_relative_to(output_root) and out.resolve()!=output_root
profile_path = repo/'main_project/content/layouts/profile.json'
profile = json.loads(profile_path.read_text(encoding='utf-8'))
location = next(x for x in profile['locations'] if x['id']=='place-04310')
def digest(b): return hashlib.sha256(b).hexdigest()
def file_digest(path):
    h=hashlib.sha256()
    with path.open('rb') as f:
        for chunk in iter(lambda:f.read(1024*1024),b''):h.update(chunk)
    return h.hexdigest()
def u16(b,p): return struct.unpack_from('<H',b,p)[0]
def u32(b,p): return struct.unpack_from('<I',b,p)[0]
def i32(b,p): return struct.unpack_from('<i',b,p)[0]
def directory(path):
    with path.open('rb') as f:
        count,kind=struct.unpack('<HH',f.read(4)); assert kind==0x100
        f.seek(-18*count,2); raw=f.read(18*count)
        offset=4; entries=[]
        for n in range(count):
            name=raw[n*18:n*18+14].split(b'\0')[0].decode('ascii')
            size=u32(raw,n*18+14)
            entries.append(dict(name=name,ordinal=n,offset=offset,size=size));offset+=size
        assert offset==path.stat().st_size-len(raw)
        return entries
def payload(path,entry):
    with path.open('rb') as f:f.seek(entry['offset']);b=f.read(entry['size'])
    assert len(b)==entry['size'];return b

maps_path=source/'MAPS.BSA';blocks_path=source/'BLOCKS.BSA'
source_hashes={p.name:file_digest(p) for p in [maps_path,blocks_path]}
assert all(source_hashes[name]==profile['files'][name] for name in source_hashes)
maps=directory(maps_path); blocks={x['name']:x for x in directory(blocks_path)}
name_entry=maps[location['region']*4+3];names=payload(maps_path,name_entry)
name=names[4+32*location['ordinal']:4+32*(location['ordinal']+1)].split(b'\0')[0].decode('ascii')
assert name=="Privateer's Hold"
map_entry=maps[location['region']*4+1];mp=payload(maps_path,map_entry);count=u32(mp,0)
table_entry=maps[location['region']*4+2];table=payload(maps_path,table_entry)
map_row=17*location['ordinal'];map_id=i32(table,map_row);dungeon_type=table[map_row+12]
matches=[struct.unpack_from('<IHH',mp,4+n*8) for n in range(count) if u16(mp,10+n*8)==location['location_id']]
assert len(matches)==1
at=4+count*8+matches[0][0];at+=4+u32(mp,at)*6+112

enum=(repo/'reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/DaggerfallUnityEnums.cs').read_text(encoding='utf-8-sig')
enum=enum[enum.index('public enum MobileTypes'):];enum=enum[:enum.index('\n    }')]
mobile_names={}; value=-1
for line in enum.splitlines():
    line=line.split('//')[0].strip()
    match=re.fullmatch(r'(\w+)(?:\s*=\s*(\d+))?,?',line)
    if not match:continue
    value=int(match[2]) if match[2] else value+1
    mobile_names[value]=match[1]
placements=[];all_actions=[];all_enemies=[];all_treasure=[];all_doors=[];all_markers=[]
known={0,1,2,3,4,5,6,7,8,9,11,12,14,16,17,18,20,21,22,23,24,25,26,28,29,30,31,99}
for n in range(u16(mp,at+10)):
    x,z,bits=struct.unpack_from('<bbH',mp,at+17+n*4)
    block_name=f'{"NWLSBM"[bits>>11]}{bits&1023:07d}.RDB'
    entry=blocks[block_name];b=payload(blocks_path,entry)
    key=next(k for k in profile['blocks'] if k['name']==block_name)
    assert digest(b)==key['sha256']
    placement=location['placements']['dungeon/'+str(n)]
    records=[];seen=set();width,height=struct.unpack_from('<II',b,4)
    for root in range(width*height):
        address=i32(b,9532+root*4)
        while address>=0:
            assert address not in seen;seen.add(address)
            nxt,previous,px,py,pz,kind,resource=struct.unpack_from('<iiiiiBI',b,address)
            r=dict(placement=placement,block=block_name,record=key['records'][str(address)],address=address,kind=kind,position=[px,py,pz])
            if kind==1:
                r['rotation']=list(struct.unpack_from('<iii',b,resource));index=u16(b,resource+12)
                r['model']=int(b[20+index*8:25+index*8].split(b'\0')[0])
                r['description']=b[25+index*8:28+index*8].split(b'\0')[0].decode('ascii')
                r['trigger_or_lock']=u32(b,resource+14);r['sound']=b[resource+18]
                action=i32(b,resource+19)
                if action>0:
                    axis,duration,magnitude,target,code=struct.unpack_from('<BHHiB',b,action)
                    r['action']=dict(axis=axis,duration=duration,magnitude=magnitude,target=target,code=code,non_executing=code not in known)
                if r['model']!=72100 and r['description'] in ['DOR','DDR','NEW','CAV']: all_doors.append(r.copy())
            elif kind==3:
                texture,flags,magnitude,sound,target,code=struct.unpack_from('<HHBBiB',b,resource)
                r.update(archive=texture>>7,texture_record=texture&127,flags=flags,magnitude=magnitude,sound=sound)
                if code or target>0:r['action']=dict(target=target,code=code,non_executing=code not in known)
                if r['archive']==199:
                    all_markers.append(r.copy())
                    if r['texture_record']==16:
                        r['mobile_id']=magnitude;r['mobile_name']=mobile_names.get(magnitude,'unknown')
                        all_enemies.append(r.copy())
                    if r['texture_record']==19:all_treasure.append(r.copy())
                if r['archive']==216:all_treasure.append(r.copy())
            elif kind==2:r['radius']=u16(b,resource+8)
            else:raise AssertionError(kind)
            if 'action' in r:all_actions.append(r.copy())
            records.append(r);address=nxt
    placements.append(dict(placement=placement,block=block_name,block_id=key['id'],grid=[x,z],sha256=digest(b),record_counts=dict(collections.Counter(str(r['kind']) for r in records)),models=sorted({r['model'] for r in records if r['kind']==1}),flats=dict(collections.Counter(f"{r['archive']}/{r['texture_record']}" for r in records if r['kind']==3))))
assert len(placements)==5 and all(r['mobile_name']!='unknown' for r in all_enemies)
assert all(file_digest(source/name)==value for name,value in source_hashes.items())
result = {
    'schema': 'privateers-hold-source-inventory-v1',
    'observer_sha256': digest(Path(__file__).read_bytes()),
    'source_hashes': source_hashes,
    'scope': 'one location, source observations only; no geometry/execution/spawn/route qualification',
    'location': location,
    'name': name,
    'map_id': map_id,
    'dungeon_type_raw': dungeon_type,
    'profile_sha256': digest(profile_path.read_bytes()),
    'maps_entries': [dict(**entry, sha256=digest(payload(maps_path, entry)))
                     for entry in [name_entry, map_entry, table_entry]],
    'placements': placements,
    'doors': all_doors,
    'actions': all_actions,
    'fixed_enemy_markers': all_enemies,
    'treasure_markers': all_treasure,
    'editor_markers': all_markers,
    'summary': {
        'enemies': dict(collections.Counter(r['mobile_name'] for r in all_enemies)),
        'action_codes': dict(collections.Counter(str(r['action']['code']) for r in all_actions)),
        'door_tags': dict(collections.Counter(r['description'] for r in all_doors)),
        'treasure': len(all_treasure),
        'editor_markers': dict(collections.Counter(str(r['texture_record']) for r in all_markers)),
    },
}
out.write_text(json.dumps(result,indent=2)+'\n',encoding='utf-8')
print(json.dumps(dict(placements=[{k:p[k] for k in ['placement','block','grid','record_counts']} for p in placements],summary=result['summary']),indent=2))
