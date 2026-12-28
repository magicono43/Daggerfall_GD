extends Node3D
## Derived current projectiles and finite cues. No collider, gameplay RNG or writes.
const Data = preload("res://scripts/data/spell_presentation.gd")
const Math = preload("res://scripts/magic/casting.gd")
var core: RefCounted
var providers: RefCounted
var playback: Node3D
var _scope := ""
var _packet := -1
var _after_sequence := 0
var _policy := {}
var _profiles := {}
var _resources := {} # Immutable selected sequences (including classified failures).
var _audio_prepared := {}
# A shared pixel budget for speculative textures only. Normal cues retain
# the authored size, frame count and their own recovery/diagnostic path.
const PREPARE_PIXELS := 1024*1024
var prepared_pixels := 0
var flights := {} # Current visible owner flight only; removed on contact/expiry.
var impacts := {} # Currently playing one-shot only; removed at its eligible end.
var pending_audio := [] # Genuinely unpresented cues, until submit/expiry/teardown.
var voices := [] # Only active playback IDs; no completed-cue receipts.
var diagnostics := {} # Current profile/resource faults, not per-action history.
var submissions := {"release":0,"impact":0} # Fixture diagnostics, never SAVE/authority.
func bind(owner: RefCounted, source: RefCounted, audio: Node3D) -> void:
	core = owner; providers = source; playback = audio
	core.casting.presentation_cue.connect(present)
	core.casting.changed.connect(_selection_changed)
	core.retiring.connect(retire)
func ensure_scope(scope: String) -> bool:
	if scope.is_empty() or scope != core.snapshot().session or not core.snapshot().ready: return false
	return _bind_policy(scope)

func _bind_policy(scope: String) -> bool:
	if _scope == scope and not _policy.is_empty(): return true
	retire(_scope)
	var read: Dictionary = providers.definitions.query(Data.DOMAIN,"profiles","default")
	if not read.ok: diagnostics["policy"] = read; return false
	_scope = scope; _policy = read.record.value
	return true
func profile(spell: String, element: String) -> Dictionary:
	var id: String = _policy.spells.get(spell,_policy.elements.get(element,""))
	if not _profiles.has(id):
		var read: Dictionary = providers.definitions.query(Data.DOMAIN,"profiles",id)
		if not read.ok or read.record.value.kind != "profile": diagnostics[id] = read; return {}
		_profiles[id] = read.record.value
	return {"id":id,"value":_profiles[id]}
func prepare_resident_spells(scope: String, spells: Array, clips: Array) -> void:
	if scope.is_empty() or scope != core.snapshot().session or not _bind_policy(scope): return
	var seen := {}
	for spell: String in spells:
		# MAGIC resolves both native definitions and converted SPELLS.STD
		# entries. This read does not grant knowledge or begin a cast.
		var read: Dictionary = core.magic.definition(spell)
		if not read.ok: continue
		_prepare_spell(spell,read.spell.element,read.spell.target,seen,clips)
	var art: Dictionary = core.casting.ready_art(core.player_actor)
	if art.get("session") == scope: _prepare_spell(art.spell,art.element,art.target,seen,clips)

func _selection_changed(actor: String) -> void:
	if actor != core.player_actor or not core.casting.readied(actor) or core.casting.casting(actor): return
	var art: Dictionary = core.casting.ready_art(actor)
	if art.is_empty() or not ensure_scope(art.session): return
	var clips := []
	_prepare_spell(art.spell,art.element,art.target,{},clips)
	playback.prepare_combat_sounds(_scope,clips)

func _prepare_spell(spell: String, element: String, target: String, seen: Dictionary, clips: Array) -> void:
	var selected := profile(spell,element)
	if selected.is_empty(): return
	var p: Dictionary = selected.value
	clips.append(p.cast_audio.clip)
	if target in ["projectile","area-range"]: _prepare_sequence(p.flight,seen)
	if target in p.impact_modes:
		clips.append(p.impact_audio.clip)
		_prepare_sequence(p.impact,seen)

func _prepare_sequence(v: Variant, seen: Dictionary) -> void:
	if v == null or prepared_pixels >= PREPARE_PIXELS: return
	var key := JSON.stringify(v.source)
	if seen.has(key) or _resources.has(key): return
	seen[key] = true
	var result := _decode(v,PREPARE_PIXELS-prepared_pixels)
	if not result.ok: return
	for frame: Texture2D in result.textures: prepared_pixels += frame.get_width()*frame.get_height()
	_resources[key] = result

func sequence(v: Dictionary) -> Dictionary:
	var key := JSON.stringify(v.source)
	if not _resources.has(key): _resources[key] = _decode(v)
	return _resources[key]

func _decode(v: Dictionary, budget := -1) -> Dictionary:
	var textures: Array[Texture2D] = []; var provenance := []
	if v.source.kind == "classic" and budget >= 0:
		if not is_instance_valid(providers.classic) or providers.classic.get_script() != preload("res://scripts/data/classic_access.gd"): return {"ok":false}
		var preview: Dictionary = providers.classic.preview_mobile_animation(int(v.source.archive),int(v.source.record),budget,128)
		if not preview.ok: return preview
		for image: Image in preview.images: textures.append(ImageTexture.create_from_image(image))
		provenance = preview.provenance
	elif v.source.kind == "classic":
		var first: Dictionary = providers.classic.mobile_image(int(v.source.archive),int(v.source.record),0)
		if not first.ok: return first
		if int(first.metadata.frames) < 1 or int(first.metadata.frames) > 128:
			return {"ok":false,"kind":"unsupported-spell-sequence"}
		for index in int(first.metadata.frames):
			var frame: Dictionary = first if index == 0 else providers.classic.mobile_image(int(v.source.archive),int(v.source.record),index)
			if not frame.ok: return frame
			textures.append(ImageTexture.create_from_image(frame.resource.image)); provenance.append(frame.provenance)
	else:
		if providers.media == null: return {"ok":false,"kind":"missing_spell_media"}
		for ref: Dictionary in v.source.frames:
			var frame: Dictionary = providers.media.export_resource(ref.provider,ref.key,"image")
			if not frame.ok: return frame
			if budget >= 0:
				budget -= frame.resource.image.get_width()*frame.resource.image.get_height()
				if budget < 0: return {"ok":false}
			textures.append(ImageTexture.create_from_image(frame.resource.image)); provenance.append(frame.provenance)
	return {"ok":true,"textures":textures,"provenance":provenance}
static func _billboard(texture: Texture2D, height: float) -> Sprite3D:
	var node := Sprite3D.new()
	node.billboard = BaseMaterial3D.BILLBOARD_ENABLED; node.shaded = false; node.no_depth_test = false
	node.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	node.layers = 1 << 19 # Same transient layer as settled feedback, excluded from SAVE preview.
	node.texture = texture; node.pixel_size = height/texture.get_height()
	return node
## Exercise the shared flight/impact pipeline in the private setup draw.
## No resident, event, profile, texture decode or gameplay viewport is involved.
static func prepare_surface(view: SubViewport) -> void:
	var image := Image.create(1,1,false,Image.FORMAT_RGBA8)
	image.fill(Color.WHITE)
	var node := _billboard(ImageTexture.create_from_image(image),0.5)
	node.position = Vector3(0,0,-1)
	view.add_child(node)
func sprite(v: Dictionary, frames: Dictionary, point: Vector3) -> Sprite3D:
	var node := _billboard(frames.textures[0],float(v.height_metres))
	add_child(node); node.global_position = point
	return node
func paint(node: Sprite3D, v: Dictionary, frames: Dictionary, age: int) -> void:
	var prefs: RefCounted = providers.combat_preferences
	var steady: bool = v.flashing and prefs.value(prefs.FLASH) != "normal"
	var index: int = int(v.steady_frame) if steady else int(float(age)/1e9*float(v.fps))%frames.textures.size()
	node.texture = frames.textures[index]; node.pixel_size = float(v.height_metres)/node.texture.get_height()
	node.visible = not v.blood or prefs.value(prefs.BLOOD)
func present(event: Dictionary) -> void:
	if not core.casting.cue_current(event) or not ensure_scope(event.session) or int(event.sequence) <= _after_sequence: return
	_after_sequence = int(event.sequence)
	var selected := profile(event.spell,event.element)
	if selected.is_empty(): return
	var p: Dictionary = selected.value
	var id: String = "spell:"+event.cast+":"+event.kind
	# Overlapping impacts of one release own distinct sprites and voices.
	if event.get("event",0)>0: id += ":"+str(event.event)
	if event.kind == "release":
		queue_audio(id,p.cast_audio.clip,p.cast_audio.player if event.caster == core.player_actor else p.cast_audio.npc,int(p.cast_audio.priority),event.source,event,selected.id)
	elif event.kind == "impact" and event.mode in p.impact_modes:
		queue_audio(id,p.impact_audio.clip,p.impact_audio.profile,int(p.impact_audio.priority),event.point,event,selected.id)
		if p.impact != null:
			var loaded := sequence(p.impact)
			if loaded.ok and Math.numeric_vector(event.point):
				if impacts.size() >= int(_policy.budget.impacts):
					# A prepared replacement can retire the oldest cosmetic cue.
					# An unavailable optional asset must not evict valid feedback.
					var oldest: String = impacts.keys()[0]; impacts[oldest].node.free(); impacts.erase(oldest)
				var lifetime: int = mini(int(p.impact.max_ms)*1000000,int(1e9*loaded.textures.size()/float(p.impact.fps)))
				impacts[id] = {"node":sprite(p.impact,loaded,Vector3(event.point[0],event.point[1],event.point[2])),"frames":loaded,"profile":p.impact,"age_ns":0,"lifetime_ns":lifetime,"born":event.interval}
			else: diagnostics[selected.id+":impact"] = loaded
func queue_audio(id: String, sound: Variant, route: String, priority: int, point: Array, event: Dictionary, profile_id: String) -> void:
	if sound == null: return
	if not Math.numeric_vector(point): diagnostics[profile_id+":audio"] = {"kind":"missing-committed-cue-origin"}; return
	if pending_audio.size() >= int(_policy.budget.audio):
		var victim := 0
		for i in pending_audio.size():
			if pending_audio[i].priority < pending_audio[victim].priority: victim = i
		if pending_audio[victim].priority > priority: return
		pending_audio.remove_at(victim)
	pending_audio.append({"id":id,"sound":sound,"route":route,"priority":priority,"point":Vector3(point[0],point[1],point[2]),"born":event.interval,"age_ns":0,"profile":profile_id,"kind":event.kind})
func advance(packet: Dictionary) -> Dictionary:
	if _scope.is_empty() or packet.get("session") != _scope or not core.calendar_interval_current(packet) or not core.calendar.ordinary_interval_settled(packet): return {"ok":false,"kind":"stale-spell-cue-clock"}
	if int(packet.interval) <= _packet: return {"ok":true,"kind":"retained"}
	_packet = int(packet.interval)
	for cue: Dictionary in impacts.values()+pending_audio:
		if _packet > int(cue.born): cue.age_ns += int(packet.elapsed_ns)
	return {"ok":true}
func _process(_delta: float) -> void:
	if core == null: return
	if not core.snapshot().ready:
		if core.snapshot().get("status") == "dead": retire(_scope)
		return
	if not ensure_scope(core.snapshot().session): return
	advance(core._calendar_current)
	var current: Dictionary = core.casting.visible_flights()
	for id: String in flights.keys():
		if not current.has(id): flights[id].node.free(); flights.erase(id)
	var ids: Array = current.keys(); ids.sort()
	for id: String in ids:
		var f: Dictionary = current[id]
		if not flights.has(id):
			if flights.size() >= int(_policy.budget.flights): continue
			var selected := profile(f.spell,f.element)
			if selected.is_empty() or selected.value.flight == null: continue
			var loaded := sequence(selected.value.flight)
			if not loaded.ok: diagnostics[selected.id+":flight"] = loaded; continue
			flights[id] = {"node":sprite(selected.value.flight,loaded,Vector3(f.position[0],f.position[1],f.position[2])),"frames":loaded,"profile":selected.value.flight,"remaining_ns":f.remaining_ns,"age_ns":0}
		var v: Dictionary = flights[id]
		v.age_ns += maxi(0,int(v.remaining_ns)-int(f.remaining_ns)); v.remaining_ns = f.remaining_ns
		v.node.global_position = Vector3(f.position[0],f.position[1],f.position[2]); paint(v.node,v.profile,v.frames,int(v.age_ns))
	for id: String in impacts.keys():
		var cue: Dictionary = impacts[id]
		if int(cue.age_ns) >= int(cue.lifetime_ns): cue.node.free(); impacts.erase(id)
		else: paint(cue.node,cue.profile,cue.frames,int(cue.age_ns))
	if core.gates.simulation() and core.gates.intended_rate > 0:
		for cue: Dictionary in pending_audio:
			if int(cue.age_ns) > int(_policy.queue_ms)*1000000: continue
			var key := JSON.stringify(cue.sound)
			if not _audio_prepared.has(key): _audio_prepared[key] = playback.prepare_sound(cue.sound)
			if not _audio_prepared[key].ok: diagnostics[cue.profile+":audio"] = _audio_prepared[key]; continue
			# Only an already playing cast or impact can finish in a menu.
			# Keep simulation admission and foreground priority for every route.
			var played: Dictionary = playback.play(_scope,cue.id,cue.sound,cue.route,cue.point,Callable(),false,1.0,false,int(cue.priority),false,true)
			if played.ok:
				voices.append(cue.id); submissions[cue.kind] += 1
			else: diagnostics[cue.profile+":audio"] = played
		pending_audio.clear()
	for i in range(voices.size()-1,-1,-1):
		if not playback.voices.has(voices[i]): voices.remove_at(i)
func retire(scope: String) -> void:
	if scope != _scope: return
	for cue in flights.values()+impacts.values(): cue.node.free()
	for id: String in voices:
		if is_instance_valid(playback): playback.stop_source(id)
	flights.clear(); impacts.clear(); pending_audio.clear(); voices.clear(); diagnostics.clear()
	_policy.clear(); _profiles.clear(); _resources.clear(); _audio_prepared.clear()
	_scope = ""; _packet = -1; _after_sequence = 0
	prepared_pixels = 0
	submissions = {"release":0,"impact":0}
