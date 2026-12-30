extends RefCounted
## Native-pixel compositor derived from pinned DFU PaperDollRenderer (MIT).
## DATA supplies placement/morphology; ITEM supplies bindings; CHAR supplies identity.
var _art: WeakRef
var _key := ""
var _last := {}
var builds := 0
var _surface: Image
var _hits := PackedInt32Array()
var _origin := Vector2i.ZERO
var _entries: Array = []
var _layers: Array = []

func _init(art: RefCounted) -> void:
	_art = weakref(art)
func failure(reason: String) -> Dictionary:
	return {"ok":false,"reason":reason}
func blit(source: Dictionary, hit := -1, from_y := 0, to_y := -1) -> void:
	var image: Image = source.image
	var offset: Vector2i = source.offset-_origin
	var end := image.get_height() if to_y < 0 else mini(to_y,image.get_height())
	var mask: PackedByteArray = source.get("mask",PackedByteArray())
	for y in range(from_y,end):
		for x in image.get_width():
			var target := offset+Vector2i(x,y)
			if target.x < 0 or target.y < 0 or target.x >= _surface.get_width() or target.y >= _surface.get_height(): continue
			var index := target.y*_surface.get_width()+target.x
			if not mask.is_empty() and mask[y*image.get_width()+x] != 0:
				_surface.set_pixelv(target,Color.TRANSPARENT); _hits[index] = -1
				continue
			var color := image.get_pixel(x,y)
			if color.a == 0: continue
			_surface.set_pixelv(target,color if color.a == 1 else _surface.get_pixelv(target).blend(color))
			_hits[index] = hit

func compose(core: RefCounted, context: Dictionary, equipment: Dictionary) -> Dictionary:
	var actor: Dictionary = core.actors.appearance_projection(context.session,context.actor)
	if not actor.ok: return actor
	# Inspect only the bounded equipped set. Visual changes must invalidate the
	# composite even when an owner preserves the slot-binding revision.
	var appearances: Array = []
	for entry in equipment.items.values():
		var inspected: Dictionary = core.items.inspect(context.session,entry.id)
		if not inspected.ok: return inspected
		appearances.append([entry.id,inspected.record.profile,inspected.record.visual])
	var place := {}
	if not actor.has("form") and core.world != null:
		place = core.world.spatial.location_classification(context.session)
	var key := JSON.stringify([actor,context.layout,equipment.revision,appearances,place])
	if key == _key: return _last
	var started := Time.get_ticks_usec()
	var result := build(core,context,equipment,actor,place)
	result["build_usec"] = Time.get_ticks_usec()-started
	_key = key; _last = result; builds += 1
	return result

## Pinned PaperDoll.GetPaperDollBackground / PlayerGPS.IsPlayerInTown(true).
## WORLD supplies a location type only for a committed footprint.
static func geographic_file(policy: Dictionary, place: Dictionary) -> String:
	if not policy.get("geographic_backgrounds",false): return ""
	var mapping: Dictionary = policy.backgrounds
	var region: int = place.get("region",-1)
	if region < 0 or region >= mapping.regions.size(): return ""
	var index: int = mapping.regions[region]
	if place.location_type in [0,1,2,3,5,6,8]: index = mapping.town
	elif place.area == "dungeon": index = mapping.dungeon
	elif place.location_type == 12: index = mapping.graveyard
	return "SCBG%02dI0.IMG" % index

func build(core: RefCounted, context: Dictionary, equipment: Dictionary, actor: Dictionary, place := {}) -> Dictionary:
	var art: RefCounted = _art.get_ref()
	if art == null: return failure("Paper-doll art unavailable.")
	var definitions: RefCounted = core.items.definitions
	var read: Dictionary = definitions.query("item.equipment","profiles","paperdoll-"+str(context.layout))
	if not read.ok: return failure("Paper-doll layout unavailable.")
	var policy: Dictionary = read.record.value
	var overrides: Dictionary = policy.get("equipped_records",{})
	if not policy.morphologies.has(actor.race): return failure("Character morphology is not mapped.")
	var sources: Dictionary = art.appearance_sources(actor,geographic_file(policy,place))
	if not sources.ok: return sources
	var background: Dictionary = sources.background
	var body: Dictionary = sources.body
	var clothed: Dictionary = sources.clothed
	var head: Dictionary = sources.head
	var face: int = sources.face
	var dimensions := Vector2i(int(policy["size"][0]),int(policy["size"][1]))
	_surface = Image.create(dimensions.x,dimensions.y,false,Image.FORMAT_RGBA8)
	_hits.resize(dimensions.x*dimensions.y); _hits.fill(-1)
	_origin = Vector2i(int(policy.origin[0]),int(policy.origin[1]))
	_entries = []; _layers = []
	var diagnostics: Array = []
	var occupied := {}
	var body_id: String = actor.gender+"-"+str(policy.morphologies[actor.race])
	for item: Dictionary in equipment.items.values():
		var inspected: Dictionary = core.items.inspect(context.session,item.id)
		if not inspected.ok: return failure("Equipped item is no longer current.")
		var record: Dictionary = inspected.record
		for slot in item.reserves: occupied[slot] = true
		if equipment.slots[item.slot].region == "accessory": continue
		var construction: Dictionary = definitions.query("item.construction","profiles",record.profile)
		if not construction.ok: continue
		var profile: Dictionary = construction.record.value
		var base: Dictionary = definitions.query("item-spell.inputs","catalog",profile.template)
		if not base.ok: continue
		var visual: Dictionary = record.visual.duplicate(true)
		if profile.visual.archives.has(body_id): visual.archive = profile.visual.archives[body_id]
		# One-handed weapons have a second source record for the right hand.
		if item.hand_role == "weapon" and equipment.slots[item.slot].hand == "right": visual.record = int(visual.record)+1
		var drawn_record: Dictionary = record.duplicate(true); drawn_record.visual = visual
		var image: Dictionary = art.paperdoll_icon(drawn_record,overrides)
		if not image.ok:
			diagnostics.append({"id":record.id.duplicate(),"reason":"Equipped image unavailable; use its slot or carried target."})
			continue
		# Record the effective source on our detached layer, never on ITEM.
		visual.record = image.record
		image = image.duplicate()
		for correction in policy.offset_corrections:
			if int(visual.archive) != int(correction.archive) or image.offset != Vector2i(correction.expected[0],correction.expected[1]): continue
			if visual.record == correction.records[0] or visual.record == correction.records[1]:
				image.offset = Vector2i(correction.position[0],correction.position[1])
		var index := _entries.size()
		_entries.append({"id":record.id.duplicate(),"slot":item.slot,"profile":record.profile,"archive":int(visual.archive),"record":int(visual.record)})
		_layers.append({"image":image,"index":index,"order":int(base.record.value.data.drawOrderOrEffect),"slot":item.slot,"base":base.record.value.data,"drawn":drawn_record})
	# Only the outermost occupied cloak supplies the interior, as in DFU.
	var interior_slot := ""
	for slot in policy.cloaks:
		var found := false
		for layer in _layers:
			if layer.slot != slot: continue
			var interior_record: Dictionary = layer.drawn.duplicate(true)
			interior_record.visual.record = int(layer.base.playerTextureRecord)
			var interior: Dictionary = art.paperdoll_icon(interior_record,overrides)
			if interior.ok: blit(interior,layer.index)
			interior_slot = slot
			found = true; break
		if found: break
	# Original clothed source is used only on uncovered halves, preventing a
	# baked undershirt/loincloth from protruding around equipped clothes.
	var upper: bool = policy.upper_cover.any(func(slot): return occupied.has(slot))
	var lower: bool = policy.lower_cover.any(func(slot): return occupied.has(slot))
	blit(body)
	if not upper: blit(clothed,-1,0,int(policy.waist))
	if not lower: blit(clothed,-1,int(policy.waist))
	blit(head)
	_layers.sort_custom(func(a,b): return a.order < b.order if a.order != b.order else str(a.slot) < str(b.slot))
	# Reorder only the occupied hand layers within their existing draw positions.
	# Other clothing/armor layers keep their source ordering. This also determines
	# pixel-hit ownership where the two hand images overlap.
	var hand_order: Array = policy.get("hand_order",[])
	var hands: Array = _layers.filter(func(layer): return layer.slot in hand_order)
	hands.sort_custom(func(a,b): return hand_order.find(a.slot) < hand_order.find(b.slot))
	var hand_index := 0
	for index in _layers.size():
		if _layers[index].slot in hand_order:
			_layers[index] = hands[hand_index]; hand_index += 1
	for layer in _layers: blit(layer.image,layer.index)
	var crop: Array = policy.background_crop
	var source_background: Image = background.image
	if source_background.get_width() < crop[0]+crop[2] or source_background.get_height() < crop[1]+crop[3]: return failure("Paper-doll background crop is unavailable.")
	var final := source_background.get_region(Rect2i(crop[0],crop[1],crop[2],crop[3]))
	if actor.has("form") and actor.form.head.ends_with(".IMG"):
		_hits.fill(-1)
		_layers.clear()
	else: final.blend_rect(_surface,Rect2i(Vector2i.ZERO,dimensions),Vector2i.ZERO)
	var bounds := {}
	for y in dimensions.y:
		for x in dimensions.x:
			var index: int = _hits[y*dimensions.x+x]
			if index < 0: continue
			var point := Rect2(x,y,1,1)
			bounds[index] = bounds[index].merge(point) if bounds.has(index) else point
	return {"ok":true,"texture":ImageTexture.create_from_image(final),"background_file":sources.background_file,
		"hits":_hits.duplicate(),"entries":_entries.duplicate(true),"bounds":bounds,"policy":policy,"morphology":body_id,"face":face,"layers":_layers.size(),"image":final,"interior":interior_slot,"draw_order":_layers.map(func(layer): return layer.slot),"diagnostics":diagnostics}

func dispose() -> void:
	_last.clear(); _layers.clear(); _entries.clear(); _hits.clear(); _surface = null; _art = null
