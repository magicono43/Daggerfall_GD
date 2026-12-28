extends RefCounted
## One LOC root owns these handles. They are never part of geometry or SAVE.
## Initial bindings are prepared in LOC's private viewport. A live rollover
## stages all affected roots and terrain banks before the synchronous exchange.
const Art = preload("res://scripts/data/exterior_art.gd")
const Atlas = preload("res://scripts/av/replacement_instances.gd")
const Boards = preload("res://scripts/av/world_billboards.gd")
var _av: RefCounted
var _gates: RefCounted
var _content: int
var _context := {}
var _season := ""
var selection := {}
var models := []
var floors := []
var scenery := []
var _pending := {}

func configure(av: RefCounted, gates: RefCounted, site: String, season: String) -> Dictionary:
	_av = av
	_gates = gates
	_content = av.definitions.content_ticket()
	var read: Dictionary = av.definitions.query(Art.Geo.DOMAIN,site.get_slice("#",0),site.get_slice("#",1))
	if not read.ok: return read
	var place: Dictionary = read.record.value.data
	var pixel := [int(place.position[0]),int(place.position[1])]
	var grid: Dictionary = av.definitions.point_query(Art.Geo.DOMAIN,{"op":"terrain","pixel":pixel})
	if not grid.ok: return grid
	var climate: String = grid.taps[4].climate
	var source: Dictionary = av.definitions.query(Art.Geo.DOMAIN,climate.get_slice("#",0),climate.get_slice("#",1))
	if not source.ok: return source
	_context = {"op":"exterior","category":source.record.value.data.category,"climate":climate,"region":place.region,"site":site}
	_season = season
	selection = _select(season)
	return selection

func _select(season: String) -> Dictionary:
	if _av.definitions.content_ticket()!=_content: return {"ok":false,"reason":"Exterior publication changed."}
	return _av.definitions.point_query("av.world-presentation",_context.merged({"season":season}))

func context(season: String = _season) -> Dictionary:
	return {"space":"exterior","climate":_context.climate,"season":season}

func pixels(archive: int, record: int) -> Dictionary:
	var result: Dictionary = _av.image({"kind":"classic","archive":archive,"record":record,"frame":0})
	if not result.ok: return result.merged({"reason":"Required exterior TEXTURE.%03d/%d unavailable."%[archive,record]},true)
	return result

func palette(keys: Array, sizes: PackedVector2Array, art: Dictionary, originals := {}) -> Dictionary:
	var textures := {}
	var effective := {}
	for i in keys.size():
		var key: String = keys[i]
		var record := int(key.get_slice("/",1))
		var archive := Art.model(art,int(key.get_slice("/",0)),record)
		var read: Dictionary = originals[key] if archive == int(key.get_slice("/",0)) and originals.has(key) else pixels(archive,record)
		if not read.ok: return read
		effective[key] = archive
		textures[key] = {"image":read.image,"source_size":sizes[i],"alpha":read.image.detect_alpha()}
	var result := Atlas.dungeon_palette(textures)
	if result.ok: result.effective = effective
	return result

func _boards(items: Array, art: Dictionary) -> Dictionary:
	var profiles := {}
	var placements := []
	var resolved := {}
	for item: Dictionary in items:
		var key := Vector2i(item.original,item.record)
		if not resolved.has(key):
			var read: Dictionary = _av.nature_profile(art.nature,item.record,item.original)
			if not read.ok: return read
			resolved[key] = read.id
			profiles[read.id] = read
		placements.append({"id":item.id,"profile":resolved[key],"anchor":item.anchor})
	var view := Boards.new()
	view.resources = _av
	view.gates = _gates
	view.begin("loc-"+str(get_instance_id()))
	var prepared := view.prepare(placements,view.token(),profiles)
	if prepared.ok: prepared = view.commit(prepared.token)
	if not prepared.ok:
		view.free()
		return prepared
	return {"ok":true,"view":view}

func nature(parent: Node3D, items: Array) -> Dictionary:
	if items.is_empty(): return {"ok":true}
	var built := _boards(items,selection)
	if not built.ok: return built
	parent.add_child(built.view)
	scenery.append({"parent":parent,"view":built.view,"items":items})
	return {"ok":true}

func cancel() -> void:
	for change: Dictionary in _pending.get("boards",[]): change.view.free()
	_pending.clear()

## One exchange may cover several street blocks. The caller discards
## this scratch cache after commit or cancellation. Only immutable pixels,
## atlas data and material templates are shared across separate placements.
func preview(season: String, shared := {}) -> Dictionary:
	cancel()
	if season == _season: return {"ok":true}
	var art := _select(season)
	if not art.ok: return art
	var preset: Dictionary = _av.definition(_av.selected,"preset")
	if not preset.ok: return preset
	if shared.is_empty():
		shared.merge({"palettes":{},"templates":{},"floors":{}})
	var replacements := {}
	var updates := []
	var ctx := context(season)
	for node: MeshInstance3D in models:
		var current: Dictionary = node.get_meta("world_palette")
		var id: int = current.image.get_instance_id()
		if not replacements.has(id):
			var archives := PackedInt32Array()
			var changed := false
			for key: String in current.keys:
				var archive := Art.model(art,int(key.get_slice("/",0)),int(key.get_slice("/",1)))
				archives.append(archive)
				if archive != current.effective[key]: changed = true
			var address := [current.keys,current.source_sizes,archives]
			if changed and not shared.palettes.has(address):
				var next := palette(current.keys,current.source_sizes,art)
				if not next.ok: return next
				shared.palettes[address] = next
			replacements[id] = shared.palettes[address] if changed else current
		var next: Dictionary = replacements[id]
		var binding: Dictionary = _av._bindings.get(node.get_instance_id(),{})
		if binding.is_empty() or binding.node.get_ref()!=node: return {"ok":false,"reason":"Lost exterior model."}
		if next.image == current.image and not current.get("seasonal_variants",false):
			updates.append({"binding":binding,"materials":[]})
			continue
		var key := [next.image.get_instance_id(),ctx.climate]
		var material: ShaderMaterial
		if shared.templates.has(key):
			material = shared.templates[key].duplicate()
		else:
			var built: Dictionary = _av.prepare(node,binding.originals,ctx,preset.value,next)
			if not built.ok: return built
			material = built.materials[0]
			shared.templates[key] = material
		updates.append({"node":node,"binding":binding,"palette":next,"materials":[material]})
	if art.ground != selection.ground:
		if not shared.floors.has(art.ground): shared.floors[art.ground] = {}
		var textures: Dictionary = shared.floors[art.ground]
		for floor_: Dictionary in floors:
			var node: MeshInstance3D = floor_.node
			var binding: Dictionary = _av._bindings[node.get_instance_id()]
			var originals := []
			for record: int in floor_.records:
				if not textures.has(record):
					var read := pixels(art.ground,record)
					if not read.ok: return read
					textures[record] = ImageTexture.create_from_image(read.image)
				var material := StandardMaterial3D.new()
				material.albedo_texture = textures[record]
				originals.append(material)
			var built: Dictionary = _av.prepare(node,originals,ctx,preset.value)
			if not built.ok: return built
			updates.append({"node":node,"binding":binding,"originals":originals,"materials":built.materials})
	_pending = {"updates":updates,"boards":[],"art":art,"season":season,"context":ctx}
	if art.nature != selection.nature:
		for group: Dictionary in scenery:
			var built := _boards(group.items,art)
			if not built.ok:
				cancel()
				return built
			_pending.boards.append({"group":group,"view":built.view})
	return {"ok":true}

func publish() -> void:
	if _pending.is_empty(): return
	for update: Dictionary in _pending.updates:
		if update.has("palette"): update.node.set_meta("world_palette",update.palette)
		elif update.has("originals"): update.binding.originals = update.originals
		update.binding.context = _pending.context
		for i in update.materials.size(): update.node.set_surface_override_material(i,update.materials[i])
	for change: Dictionary in _pending.boards:
		change.group.view.free()
		change.group.view = change.view
		change.group.parent.add_child(change.view)
	_season = _pending.season
	selection = _pending.art
	_pending.clear()
