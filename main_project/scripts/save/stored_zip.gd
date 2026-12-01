extends RefCounted
## Strict ZIP32 STORE profile: no encryption, ZIP64, descriptors, comments,
## extras, symlinks, directories or compression. Never extracts to filesystem.
const MAX_ARCHIVE := 67108864
const MAX_ENTRY := 16777216
const MAX_ENTRIES := 128

static func failure(kind: String) -> Dictionary:
	return {"ok":false,"kind":kind,"reason":"Generation archive rejected: "+kind}

static func safe_path(path: String) -> bool:
	if path.is_empty() or path.length() > 160 or path != path.to_lower() or path.begins_with("/") or path.ends_with("/"): return false
	for c in path:
		if c not in "abcdefghijklmnopqrstuvwxyz0123456789._-/": return false
	for part in path.split("/"):
		if part in ["",".",".."] or part.ends_with("."): return false
	return true

static func crc(bytes: PackedByteArray) -> int:
	var table := PackedInt64Array()
	for i in 256:
		var row := i
		for bit in 8: row = (row >> 1) ^ (0xedb88320 if row & 1 else 0)
		table.append(row)
	var value := 0xffffffff
	for byte in bytes:
		value = (value >> 8) ^ table[(value ^ byte) & 255]
	return value ^ 0xffffffff

static func u16(bytes: PackedByteArray, value: int) -> void:
	bytes.append(value & 255); bytes.append((value >> 8) & 255)

static func u32(bytes: PackedByteArray, value: int) -> void:
	u16(bytes,value); u16(bytes,value >> 16)

static func encode(entries: Dictionary) -> Dictionary:
	if entries.is_empty() or entries.size() > MAX_ENTRIES: return failure("archive_limit")
	var bytes := PackedByteArray()
	var directory := PackedByteArray()
	var paths := entries.keys()
	paths.sort()
	for path in paths:
		if not path is String or not safe_path(path): return failure("unsafe_path")
		if not entries[path] is PackedByteArray or entries[path].size() > MAX_ENTRY: return failure("archive_limit")
		var data: PackedByteArray = entries[path]
		var name: PackedByteArray = path.to_ascii_buffer()
		var checksum := crc(data)
		var offset := bytes.size()
		u32(bytes,0x04034b50); u16(bytes,20); u16(bytes,0); u16(bytes,0); u16(bytes,0); u16(bytes,33)
		u32(bytes,checksum); u32(bytes,data.size()); u32(bytes,data.size()); u16(bytes,name.size()); u16(bytes,0)
		bytes.append_array(name); bytes.append_array(data)
		u32(directory,0x02014b50); u16(directory,20); u16(directory,20); u16(directory,0); u16(directory,0); u16(directory,0); u16(directory,33)
		u32(directory,checksum); u32(directory,data.size()); u32(directory,data.size()); u16(directory,name.size())
		for i in 4: u16(directory,0)
		u32(directory,0); u32(directory,offset); directory.append_array(name)
		if bytes.size()+directory.size()+22 > MAX_ARCHIVE: return failure("archive_limit")
	var central := bytes.size()
	bytes.append_array(directory)
	u32(bytes,0x06054b50); u16(bytes,0); u16(bytes,0); u16(bytes,paths.size()); u16(bytes,paths.size()); u32(bytes,directory.size()); u32(bytes,central); u16(bytes,0)
	return {"ok":true,"bytes":bytes}

static func decode(bytes: PackedByteArray) -> Dictionary:
	if bytes.size() > MAX_ARCHIVE: return failure("archive_limit")
	if bytes.size() < 22: return failure("malformed_archive")
	var end := bytes.size()-22
	if bytes.decode_u32(end) != 0x06054b50 or bytes.decode_u16(end+4) != 0 or bytes.decode_u16(end+6) != 0 or bytes.decode_u16(end+20) != 0: return failure("malformed_archive")
	var count := bytes.decode_u16(end+10)
	var central := bytes.decode_u32(end+16)
	if count < 1 or count > MAX_ENTRIES: return failure("archive_limit")
	if bytes.decode_u16(end+8) != count or central+bytes.decode_u32(end+12) != end: return failure("malformed_archive")
	var at := central
	var local := 0
	var entries := {}
	var descriptions := []
	# Inspect the entire directory and local layout before allocating entry data.
	for i in count:
		if at+46 > end or bytes.decode_u32(at) != 0x02014b50: return failure("malformed_archive")
		var size := bytes.decode_u32(at+24)
		var name_size := bytes.decode_u16(at+28)
		if size > MAX_ENTRY or bytes.decode_u32(at+20) > MAX_ENTRY: return failure("archive_limit")
		if bytes.decode_u16(at+6) > 20 or bytes.decode_u16(at+8) != 0 or bytes.decode_u16(at+10) != 0: return failure("unsupported_archive")
		if bytes.decode_u32(at+20) != size or bytes.decode_u16(at+30) != 0 or bytes.decode_u16(at+32) != 0 or bytes.decode_u16(at+34) != 0 or bytes.decode_u32(at+38) != 0 or bytes.decode_u32(at+42) != local: return failure("malformed_archive")
		if name_size < 1 or name_size > 160 or at+46+name_size > end: return failure("unsafe_path")
		var name_bytes := bytes.slice(at+46,at+46+name_size)
		var path := name_bytes.get_string_from_ascii()
		if not safe_path(path) or path.to_ascii_buffer() != name_bytes: return failure("unsafe_path")
		if entries.has(path): return failure("duplicate_entry")
		entries[path] = true
		if local+30+name_size+size > central or bytes.decode_u32(local) != 0x04034b50: return failure("malformed_archive")
		if bytes.decode_u16(local+4) != bytes.decode_u16(at+6) or bytes.decode_u16(local+6) != 0 or bytes.decode_u16(local+8) != 0 or bytes.decode_u32(local+14) != bytes.decode_u32(at+16) or bytes.decode_u32(local+18) != size or bytes.decode_u32(local+22) != size or bytes.decode_u16(local+26) != name_size or bytes.decode_u16(local+28) != 0 or bytes.slice(local+30,local+30+name_size) != name_bytes: return failure("malformed_archive")
		descriptions.append({"path":path,"start":local+30+name_size,"size":size,"crc":bytes.decode_u32(at+16)})
		local += 30+name_size+size
		at += 46+name_size
	if at != end or local != central: return failure("malformed_archive")
	var corrupt := []
	for entry: Dictionary in descriptions:
		var data := bytes.slice(entry.start,entry.start+entry.size)
		if crc(data) != entry.crc: corrupt.append(entry.path)
		entries[entry.path] = data
	return {"ok":true,"entries":entries,"corrupt":corrupt}
