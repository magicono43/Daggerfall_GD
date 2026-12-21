extends RefCounted
## Immutable session-scoped realized images; DATA/MOD remains source authority.
const Data = preload("res://scripts/data/enemy_visuals.gd")
var definitions: RefCounted
var classic: RefCounted
var media: RefCounted
var _images := {}
var _profiles := {}
var _textures := {}
var _ticket := -1
var decodes := 0
var reused := 0

# A pending replacement must neither populate nor depend on the live session.
func preparation() -> RefCounted:
	var candidate: RefCounted = get_script().new()
	candidate.definitions = definitions
	candidate.classic = classic
	candidate.media = media
	return candidate

func clear() -> void:
	_images.clear(); _profiles.clear(); _textures.clear(); _ticket = -1; decodes = 0; reused = 0
func profile(id: String, prepared: RefCounted = null) -> Dictionary:
	var ticket: int = definitions.content_ticket()
	if ticket < 0: return {"ok":false,"kind":"unpublished_visual"}
	if ticket != _ticket: clear(); _ticket = ticket
	if _profiles.has(id): return _profiles[id]
	var read: Dictionary = definitions.query(Data.DOMAIN,"catalog",id)
	if not read.ok: return read
	var value: Dictionary = read.record.value
	if value.get("kind") != "profile": return {"ok":false,"kind":"wrong_visual_kind"}
	var images := {}
	for state in value.states.values():
		for direction in state.directions:
			for image_id in direction.images:
				if images.has(image_id): continue
				var result := image(image_id,prepared,value.get("spectral",false))
				if not result.ok: return result.merged({"profile":id,"image":image_id,"profile_provider":read.record.winner},true)
				images[image_id] = result
	_profiles[id] = {"ok":true,"value":value,"images":images,"provider":read.record.winner,"content":ticket}
	return _profiles[id]
func image(id: String, prepared: RefCounted = null, spectral := false) -> Dictionary:
	# One image may serve both spectral and ordinary profiles in the same ticket.
	var cache_id := "spectral:"+id if spectral else id
	if _images.has(cache_id): return _images[cache_id]
	var read: Dictionary = definitions.query(Data.DOMAIN,"catalog",id)
	if not read.ok: return read
	var v: Dictionary = read.record.value
	if v.get("kind") != "image": return {"ok":false,"kind":"wrong_visual_kind"}
	var key := JSON.stringify([_ticket,v.source.kind,v.source.archive,v.source.record,v.source.frame]) if v.source.kind == "classic" else JSON.stringify([_ticket,v.source.kind,v.source.provider,v.source.key])
	if spectral and v.source.kind == "classic": key = "spectral:"+key
	# Only the stock classic reader pins archive bytes and palette until
	# restart. Resolve the current DATA winner above and always recheck media
	# exports. Adopt just the textures the actual roster consumes.
	if prepared != null and v.source.kind == "classic" and not _textures.has(key):
		var same_content: bool = prepared._ticket == _ticket and prepared.definitions == definitions
		if same_content and prepared.classic == classic and prepared._textures.has(key) and classic.get_script() == preload("res://scripts/data/classic_access.gd") and classic.ready():
			_textures[key] = prepared._textures[key]
			reused += 1
	if _textures.has(key):
		_images[cache_id] = _textures[key].merged({"size":Vector2(v.world_size[0],v.world_size[1]),"pivot":Vector2(v.pivot[0],v.pivot[1]),"provider":read.record.winner},true)
		return _images[cache_id]
	var selected: Dictionary
	if v.source.kind == "classic" and spectral: selected = classic.mobile_image(int(v.source.archive),int(v.source.record),int(v.source.frame),true)
	elif v.source.kind == "classic": selected = classic.mobile_image(int(v.source.archive),int(v.source.record),int(v.source.frame))
	elif media != null: selected = media.export_resource(v.source.provider,v.source.key,"image")
	else: selected = {"ok":false,"kind":"media_unavailable"}
	if not selected.ok: return selected.merged({"definition":id,"provider":read.record.winner},true)
	var pixels: Image = selected.get("resource",{}).get("image")
	if pixels == null or pixels.is_empty() or pixels.get_width() > 8192 or pixels.get_height() > 8192: return {"ok":false,"kind":"invalid_visual_image","definition":id,"provider":read.record.winner}
	decodes += 1
	_images[cache_id] = {"ok":true,"texture":ImageTexture.create_from_image(pixels),"size":Vector2(v.world_size[0],v.world_size[1]),"pivot":Vector2(v.pivot[0],v.pivot[1]),"provenance":selected.provenance,"provider":read.record.winner}
	_textures[key] = _images[cache_id]
	return _images[cache_id]
