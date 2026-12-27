extends RefCounted
## Read one exact selected generation off-thread. No gameplay reconstruction.
const Bundle = preload("res://scripts/save/generation_bundle.gd")
var path := ""
var reference := {}
func read() -> Dictionary:
	var file := FileAccess.open(path,FileAccess.READ)
	if file == null: return {}
	var length := file.get_length()
	if length > Bundle.Zip.MAX_ARCHIVE or str(length) != reference.bytes: file.close(); return {}
	var bytes := file.get_buffer(length); file.close()
	if Bundle.digest(bytes) != reference.sha256: return {}
	var archive := Bundle.Zip.decode(bytes)
	if not archive.ok or not archive.entries.has("manifest.json") or "manifest.json" in archive.corrupt: return {}
	var manifest: Dictionary = Bundle.Plain.new().decode(archive.entries["manifest.json"])
	if not manifest.ok or not manifest.value is Dictionary or manifest.value.get("identity") != reference.identity: return {}
	if manifest.value.get("native") != Bundle.FORMAT or not Bundle.supported(manifest.value.get("base_format")) or manifest.value.get("manifest_schema") != "generation-manifest-v1": return {}
	var p: Variant = manifest.value.get("preview")
	if not p is Dictionary or p.size() != 5 or p.get("state") != "present" or p.get("identity") != reference.identity or p.get("path") != "preview.png" or not archive.entries.has("preview.png") or "preview.png" in archive.corrupt: return {}
	var png: PackedByteArray = archive.entries["preview.png"]
	if p.get("bytes") != str(png.size()) or p.get("sha256") != Bundle.digest(png) or not Bundle.preview_valid(png): return {}
	return {"identity":reference.identity.duplicate(true),"png":png}
