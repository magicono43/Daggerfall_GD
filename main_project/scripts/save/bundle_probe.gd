extends RefCounted
## Bounded discovery only. Skips owner bodies and previews; never certifies
## required owner records or compatibility. IMP-023 remains authoritative.
const Bundle = preload("res://scripts/save/generation_bundle.gd")

static func inspect_file(path: String, reference: Dictionary) -> Dictionary:
	var file := FileAccess.open(path,FileAccess.READ)
	if file == null: return unavailable("The committed generation is missing or unreadable. Restore that exact file or delete this slot.")
	if file.get_length() != int(reference.bytes):
		file.close()
		return unavailable("The committed generation length changed. Restore that exact file or delete this slot.")
	var manifest := {}
	var seen := {}
	var directory_reached := false
	for i in Bundle.Zip.MAX_ENTRIES+1:
		var at := file.get_position()
		var header := file.get_buffer(30)
		if header.size() < 30: break
		if header.decode_u32(0) == 0x02014b50:
			directory_reached = true
			break
		if i == Bundle.Zip.MAX_ENTRIES or header.decode_u32(0) != 0x04034b50 or header.decode_u16(4) > 20 or header.decode_u16(6) != 0 or header.decode_u16(8) != 0 or header.decode_u16(28) != 0: break
		var size := header.decode_u32(22)
		var length := header.decode_u16(26)
		if size > Bundle.Zip.MAX_ENTRY or size != header.decode_u32(18) or length < 1 or length > 160 or at+30+length+size > file.get_length(): break
		var name := file.get_buffer(length).get_string_from_ascii()
		if not Bundle.Zip.safe_path(name) or seen.has(name): break
		seen[name] = true
		if name == "manifest.json":
			if size > 262144: break
			var bytes := file.get_buffer(size)
			if Bundle.Zip.crc(bytes) != header.decode_u32(14): break
			var decoded := Bundle.Plain.new().decode(bytes)
			if not decoded.ok or not decoded.value is Dictionary: break
			manifest = decoded.value
		else: file.seek(at+30+length+size)
	file.close()
	if not directory_reached: return unavailable("The native archive layout is damaged or unsupported. Restore the exact file or delete this slot.")
	if manifest.is_empty(): return unavailable("The native manifest is unreadable. Restore the committed file or delete this slot.")
	if manifest.get("native") != Bundle.FORMAT or not Bundle.supported(manifest.get("base_format")) or manifest.get("manifest_schema") != "generation-manifest-v1": return unavailable("This generation requires a compatible native format version.")
	if manifest.get("identity") != reference.identity: return unavailable("The bundle does not match this committed identity.")
	if FileAccess.get_sha256(path) != reference.sha256: return unavailable("The committed generation digest changed. Restore that exact file or delete this slot.")
	return {"available":true,"reason":"Native preflight is required before loading.","preview":"placeholder"}

static func unavailable(reason: String) -> Dictionary:
	return {"available":false,"reason":reason,"preview":"placeholder"}
