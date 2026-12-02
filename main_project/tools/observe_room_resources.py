"""Read-only resource inventory for the bounded Privateer's Hold opening review."""
import hashlib
import json
import pathlib
import struct
import sys
sys.dont_write_bytecode = True
from observe_dungeon_assembly import rdb
from observe_layout_source import archive

root = pathlib.Path(sys.argv[1])
destination = pathlib.Path(sys.argv[2])
_, blocks = archive(root / "BLOCKS.BSA")
block = next(entry for entry in blocks if entry["name"] == "S0000999.RDB")
assert block["sha256"] == "761f5118289b237842045f110bca2d0b9384af55339e3a89950b3c1cae75818d"
records = rdb(block)
model_ids = {record["model"] for record in records if "model" in record}
textures = {record["texture"] for record in records if "texture" in record}
models = (root / "ARCH3D.BSA").read_bytes()
count, kind = struct.unpack_from("<HH", models)
assert kind == 0x200
offset = 4
found = set()
for index in range(count):
    key, length = struct.unpack_from("<II", models, len(models)-count*8+index*8)
    if key in model_ids:
        assert key not in found
        found.add(key)
        model = models[offset:offset+length]
        face_at = struct.unpack_from("<i", model, 60)[0]
        for face in range(struct.unpack_from("<i", model, 8)[0]):
            vertices = model[face_at]
            textures.add(struct.unpack_from("<H", model, face_at+2)[0] >> 7)
            face_at += 8 + vertices*8
    offset += length
assert found == model_ids
textures.update([119,120,122,123,124,168,199])
files = ["ARCH3D.BSA","BLOCKS.BSA","MAPS.BSA","PAL.PAL","ART_PAL.COL"] + [f"TEXTURE.{archive:03}" for archive in sorted(textures)]
result = {"schema":"room-review-resources-v1","block":"S0000999.RDB","block_sha256":block["sha256"],"models":len(found),"texture_archives":sorted(textures),"resource_sources":[{"file":f"TEXTURE.{archive:03}","format":"classic-texture-v1"} for archive in sorted(textures)],"sources":{name:hashlib.sha256((root/name).read_bytes()).hexdigest() for name in files},"scope":"Only the opening block's referenced models/flats plus the fixed dungeon palette; no corpus qualification. Original bytes remain external."}
destination.write_text(json.dumps(result,indent=2)+"\n",encoding="utf-8")
print(f"Observed {len(found)} models / {len(textures)} texture archives in one source block")
