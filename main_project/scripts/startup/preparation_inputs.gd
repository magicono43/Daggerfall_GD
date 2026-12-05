extends RefCounted
## Ephemeral byte identity for one unpublished DATA candidate. Never persisted.
## A failed/unsupported observation disables reuse; normal owners still validate.
const Paths = preload("res://scripts/mod/package_library.gd")
var _files := {}
var _bytes := 0
var _ok := true
func file(path: String) -> void:
	if _files.has(path): return
	var digest := FileAccess.get_sha256(path)
	if digest.is_empty(): _ok = false; return
	var stream := FileAccess.open(path,FileAccess.READ)
	if stream == null: _ok = false; return
	_bytes += stream.get_length(); stream.close()
	_files[path] = digest
func tree(path: String, storage: RefCounted = null) -> void:
	if storage != null:
		var state: Dictionary = storage.platform("inspect",path)
		if not state.ok or state.detail != "directory": _ok = false; return
	var directory := DirAccess.open(path)
	if directory == null or directory.list_dir_begin() != OK: _ok = false; return
	if directory.is_link(path): directory.list_dir_end(); _ok = false; return
	var names: Array[String] = []
	var name := directory.get_next()
	while not name.is_empty(): names.append(name); name = directory.get_next()
	directory.list_dir_end(); names.sort()
	for child: String in names:
		var target := path.path_join(child)
		if directory.is_link(child): _ok = false; continue
		if storage != null:
			var state: Dictionary = storage.platform("inspect",target)
			if not state.ok or state.detail not in ["file","directory"]: _ok = false; continue
		if directory.dir_exists(child): tree(target,storage)
		else: file(target)
func capture(mods: RefCounted, classic: RefCounted, definitions: RefCounted) -> Dictionary:
	_files.clear(); _bytes = 0; _ok = true
	# These are explicit application content roots, never the project/cache tree.
	tree("res://content")
	for registered: Dictionary in definitions.preparation_sources():
		for entry: Variant in registered.files:
			var relative: String = entry if entry is String else str(entry.get("file","")) if entry is Dictionary else ""
			if not Paths.relative_path(relative).ok: _ok = false; continue
			var read: Dictionary = definitions.read_file(mods.adapter,registered.root,relative)
			if not read.ok: _ok = false; continue
			var hash := HashingContext.new(); hash.start(HashingContext.HASH_SHA256); hash.update(read.bytes)
			_files[str(registered.root).path_join(relative)] = hash.finish().hex_encode()
			_bytes += read.bytes.size()
	for source: Dictionary in classic.inventory(): file(source.source)
	var packages: Dictionary = mods.available()
	var plan: Dictionary = mods.validate_dependencies()
	if not plan.ok: return {"ok":false}
	for id: String in plan.order:
		var package: Dictionary = packages[id]
		if not mods.read_package_file(id,"mod.json").ok: _ok = false; continue
		# Hash ZIP bytes as well as folder payloads: same-size/mtime edits matter.
		if package.format == "zip":
			var state: Dictionary = mods.adapter.platform("inspect",package.path)
			if not state.ok or state.detail != "file": _ok = false; continue
			file(package.path)
		else: tree(package.path,mods.adapter)
	# Loose DATA/media remains the registry's captured first-intake snapshot.
	# It is intentionally not live-adopted by Continue, matching explicit rebuilds.
	return {"ok":_ok,"digest":JSON.stringify({"files":_files,"revision":mods.revision,"profile":mods.selected,"plan":mods.planning_input()},"",true).sha256_text(),"files":_files.size(),"bytes":_bytes}
