extends Control
## A view-only world-facing layer below stock HUD/menu controls. It has no
## gameplay notifications. Every frame samples COMBAT's captured eligible time.
const Data = preload("res://scripts/data/first_person_visuals.gd")
var core: RefCounted
var providers: RefCounted
var diagnostic := {}
var _scope := ""
var _ticket := -1
var _profile := {}
var _textures := {}
var _texture: Texture2D
var _rect := Rect2()
var _mirror := false
var _last_key := ""
var _model: SubViewport
var _model_key := ""
var _models := {}
var _sway_distance := 0.0
var _sway := Vector2.ZERO
var _required_hold := 0
var _failed_profiles := {}
var faults := {} # Failure-only qualification seam, never an application setting.
var casting_hands: Control
var spellbook_open := false
const Frames = preload("res://scripts/av/hand_frame_preparation.gd")
var _frames := Frames.new()
var _prepare_dirty := true
var _prepared_art := ""
var _replacements := []
var _replacement_pixels := 0
signal recovery(result: Dictionary)
func retry() -> void:
	_reset_frames()
	_textures.clear(); _models.clear(); _failed_profiles.clear(); _model_key = ""; diagnostic.clear()
	# Keep the gate until the current presentation actually resolves. A failed
	# retry must not expose an eligible physics tick between two render frames.
	if _required_hold != 0 and core.player_combat.current():
		var state: Dictionary = core.player_combat.presentation()
		if state.ok and not state.visible: _release_required()
		else: _sample(state,0.0)
func _release_required() -> void:
	if _required_hold != 0: core.gates.release(_required_hold,"first-person-art"); _required_hold = 0
func _unavailable(p: Dictionary) -> void:
	diagnostic["required"] = p.required
	_failed_profiles[JSON.stringify(p)] = diagnostic.duplicate(true)
	if p.required and _required_hold == 0:
		_required_hold = core.gates.acquire("first-person-art",_scope,["simulation","input","save"])
		recovery.emit(diagnostic.duplicate(true))
func movement(result: Dictionary) -> void:
	if result.get("session") != _scope: return
	_sway_distance = fposmod(_sway_distance+float(result.get("surface_distance",0)),TAU)
func bind(owner: RefCounted, source: RefCounted) -> void:
	core = owner; providers = source
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	core.retiring.connect(retire)
	core.player_combat.input_reset.connect(_source_changed)
	casting_hands = preload("res://scripts/av/casting_hands.gd").new()
	add_child(casting_hands); casting_hands.bind(core,providers)
func retire(scope: String) -> void:
	if scope != _scope: return
	_release_required()
	_reset_frames()
	_scope = ""; _ticket = -1; _profile.clear(); _textures.clear(); _texture = null; _last_key = ""; diagnostic.clear(); queue_redraw()
	_models.clear(); _model_key = ""; _sway_distance = 0; _sway = Vector2.ZERO
	_failed_profiles.clear()
	if is_instance_valid(_model): _model.free(); _model = null
static func sample(attack: Dictionary, frames: int, strike: int) -> int:
	if attack.is_empty() or attack.get("cancelled",false) or attack.get("phase") == "finished": return 0
	var elapsed := float(attack.elapsed_ns)
	var marker := float(attack.marker_ns)
	if elapsed < marker: return mini(strike-1,int(floor(elapsed/maxf(1,marker)*strike)))
	var recovery := maxf(1,float(attack.duration_ns)-marker)
	return mini(frames-1,strike+int(floor((elapsed-marker)/recovery*(frames-strike))))
func _process(seconds: float) -> void:
	_texture = null
	if is_instance_valid(_model): _model.render_target_update_mode = SubViewport.UPDATE_DISABLED
	if core == null or providers == null or not core.player_combat.current(): queue_redraw(); return
	if spellbook_open:
		# DFU skips weapon drawing while paused. Finish pending frame
		# preparation without sampling a hidden weapon or losing its cache.
		_publish_frames()
		queue_redraw()
		return
	var state: Dictionary = core.player_combat.presentation()
	_sample(state,seconds)

func prepare_native(owner: Object, packet: Dictionary) -> Dictionary:
	if not core.completion.participant_current(owner,packet,"presentation"): return {"ok":false}
	var state: Dictionary = core.player_combat.native_presentation(owner,packet)
	if not state.ok: return state
	_sample(state,0.0)
	casting_hands.prepare(core.casting.ready_art(core.player_actor))
	return {"ok":not state.visible or diagnostic.get("ok",false) or diagnostic.get("required") == false,"reason":"Required restored first-person presentation is unavailable."}

func _source_changed() -> void:
	# ITEM can still be completing an equip transaction. Read the current
	# hand through the normal detached presentation on the next frame.
	_prepare_dirty = true

func _reset_frames() -> void:
	_frames.clear()
	_prepared_art = ""; _prepare_dirty = true
	_replacements.clear(); _replacement_pixels = 0

func _exit_tree() -> void:
	_frames.clear()

func _remap(source: Dictionary) -> Array:
	var material: String = source.get("material","none")
	var appearance: Dictionary = source.get("appearance",{})
	if not appearance.is_empty() and appearance.dye != appearance.default_dye:
		var adapter: Dictionary = appearance.dye_adapter
		return preload("res://scripts/data/classic_dye.gd").weapon_remap(int(adapter.get("code",-1))) if adapter.get("provider") == "classic-dye-v1" else []
	return _profile.materials.get(material,[])

func _prepare_frames(state: Dictionary, p: Dictionary) -> void:
	_prepare_dirty = false
	var material: String = state.source.get("material","none")
	var art := JSON.stringify([state.hand,state.source.profile,state.source.get("enchanted",false),material,state.source.get("appearance",{})])
	if art == _prepared_art: return
	_prepared_art = art
	_replacements.clear()
	_frames.request({},[])
	if p.get("kind") == "model": return
	if p.get("kind") == "sprite":
		var seen := {}
		for sequence: Array in p.sequences.values():
			for ref: Dictionary in sequence:
				var key := JSON.stringify(ref)
				if not seen.has(key) and not _textures.has(key):
					seen[key] = true
					_replacements.append(ref)
					if _replacements.size() >= 64: return
		return
	if not is_instance_valid(providers.classic) or providers.classic.get_script() != Frames.Classic: return
	if not _profile.materials.has(material): return
	var colors := _remap(state.source)
	if colors.is_empty(): return
	var requests := []
	var seen := {}
	var bow: bool = state.source.get("role") == "bow"
	# First frames for every supported direction precede later frames.
	for index in (7 if bow else 5):
		for direction: String in p.directions:
			if direction == "idle" and index != 0: continue
			var record := int(p.directions[direction])
			var key := JSON.stringify([p.file,record,index,material,colors])
			if seen.has(key) or _textures.has(key): continue
			seen[key] = true
			requests.append({"record":record,"index":index,"key":key})
	if not requests.is_empty(): _frames.request(providers.classic.weapon_source(p.file,colors,true),requests)

func _publish_frames() -> void:
	if _frames.busy():
		for frame: Dictionary in _frames.take():
			if not _textures.has(frame.key):
				_textures[frame.key] = {"texture":ImageTexture.create_from_image(frame.image),"provenance":frame.provenance}
	if _replacements.is_empty() or providers.media == null: return
	var ref: Dictionary = _replacements.pop_front()
	var key := JSON.stringify(ref)
	if _textures.has(key): return
	var loaded: Dictionary = providers.media.export_resource(ref.provider,ref.key,"image")
	if not loaded.ok: return
	var image: Image = loaded.resource.image
	var pixels := image.get_width()*image.get_height()
	if pixels+_replacement_pixels > Frames.MAX_PIXELS: _replacements.clear(); return
	_replacement_pixels += pixels
	_textures[key] = {"texture":ImageTexture.create_from_image(image),"provenance":loaded.provenance}

func _sample(state: Dictionary, seconds: float) -> void:
	if not state.ok or not state.has("source"): queue_redraw(); return
	var ticket: int = providers.definitions.content_ticket()
	if _scope != state.session or ticket != _ticket:
		_reset_frames()
		_textures.clear(); _last_key = ""; _scope = state.session; _ticket = ticket
		var read: Dictionary = providers.definitions.query(Data.DOMAIN,"profiles","stock")
		if not read.ok: diagnostic = read; queue_redraw(); return
		_profile = read.record.value
	if not state.visible and not _prepare_dirty:
		_publish_frames()
		queue_redraw(); return
	var source: String = state.source.profile
	if state.source.get("enchanted",false) and _profile.get("sources",{}).has(source+"-enchanted"): source += "-enchanted"
	if not _profile.get("sources",{}).has(source): diagnostic = {"ok":false,"kind":"unmapped_first_person_source","source":source}; queue_redraw(); return
	var mapping: Variant = _profile.sources[source]
	var p: Dictionary = _profile.profiles[mapping[state.hand] if mapping is Dictionary else mapping]
	if _prepare_dirty: _prepare_frames(state,p)
	_publish_frames()
	if not state.visible: queue_redraw(); return
	var active: bool = not state.attack.is_empty() and not state.attack.cancelled and state.attack.phase != "finished"
	var direction: String = state.attack.direction if active else "idle"
	if _failed_profiles.has(JSON.stringify(p)):
		diagnostic = _failed_profiles[JSON.stringify(p)].duplicate(true)
		if p.has("fallback") and not p.required: p = _profile.profiles[p.fallback]
		else: _unavailable(p); queue_redraw(); return
	if not binds_direction(p,direction):
		if not p.required and p.has("fallback") and binds_direction(_profile.profiles[p.fallback],direction): p = _profile.profiles[p.fallback]
		else:
			diagnostic = {"ok":false,"kind":"unmapped_first_person_direction","direction":direction,"source":source,"hand":state.hand,"required":p.required}
			if p.required: _unavailable(p)
			queue_redraw(); return
	if faults.get("art_unavailable",false):
		diagnostic = {"ok":false,"kind":"controlled-art-unavailable","controlled":true}
		_unavailable(p); queue_redraw(); return
	if core.gates.simulation():
		var sway: Dictionary = p.get("sway",_profile.sway)
		var phase: String = state.attack.get("phase","idle")
		phase = "idle" if phase in ["idle","finished","cancelled"] else "windup" if phase == "windup" else "recovery"
		var amplitude := float(sway.amplitude)*float(sway.get("phase_weights",{}).get(phase,1.0))
		_sway = Vector2.ZERO if float(sway.amplitude) == 0 or float(sway.response) == 0 else _sway.lerp(Vector2(sin(_sway_distance*4),cos(_sway_distance*8))*amplitude,1.0-exp(-float(sway.response)*seconds))
	if p.get("kind") in ["sprite","model"]:
		_media(p,state)
		if diagnostic.get("ok",false): _release_required()
		else: _unavailable(p)
		queue_redraw(); return
	var record := int(p.directions[direction])
	# Idle includes the bow's first frame. COMBAT owns the release clock.
	var frame := mini(6,int(state.attack.elapsed_ns/state.attack.frame_ns)) if active and state.attack.get("bow",false) else sample(state.attack,5,2) if active else 0
	var material: String = state.source.get("material","none")
	if not _profile.materials.has(material): diagnostic = {"ok":false,"kind":"unmapped_first_person_material","material":material}; _unavailable(p); queue_redraw(); return
	var remap := _remap(state.source)
	if remap.is_empty(): diagnostic = {"ok":false,"kind":"unsupported_first_person_dye"}; _unavailable(p); queue_redraw(); return
	var key := JSON.stringify([p.file,record,frame,material,remap])
	if not _textures.has(key):
		var loaded: Dictionary = providers.classic.weapon_image(p.file,record,frame,remap)
		if not loaded.ok: diagnostic = loaded; _unavailable(p); queue_redraw(); return
		_textures[key] = {"texture":ImageTexture.create_from_image(loaded.resource.image),"provenance":loaded.provenance}
	_texture = _textures[key].texture; _last_key = key
	_mirror = state.hand == "left" and direction in p.mirror_left
	var slot: Variant = Data.CLASSIC_DIRECTIONS.find(direction) if p.alignment is Array else direction
	var alignment: String = p.alignment[slot]
	if _mirror and alignment != "center": alignment = "left" if alignment == "right" else "right"
	var extent := _texture.get_size()*Vector2(size.x/320.0,size.y/200.0)
	var x := (size.x-extent.x)*0.5 if alignment == "center" else size.x*float(p.offset[slot]) if alignment == "left" else size.x*(1.0-float(p.offset[slot]))-extent.x
	_rect = Rect2(Vector2(x,size.y-extent.y)+_sway*size,extent)
	diagnostic = {"ok":true,"key":key,"hand":state.hand,"source":source,"provenance":_textures[key].provenance}
	_release_required()
	queue_redraw()

static func binds_direction(p: Dictionary, direction: String) -> bool:
	var bindings: Dictionary = p.clips if p.get("kind") == "model" else p.sequences if p.get("kind") == "sprite" else p.directions
	return bindings.has(direction)

static func progress(attack: Dictionary, strike: float) -> float:
	if attack.is_empty() or attack.get("cancelled",false) or attack.get("phase") == "finished": return 0
	var elapsed := float(attack.elapsed_ns); var marker := float(attack.marker_ns)
	if elapsed < marker: return clampf(elapsed/maxf(1,marker),0,1)*strike
	return strike+clampf((elapsed-marker)/maxf(1,float(attack.duration_ns)-marker),0,1)*(1.0-strike)
func _media(p: Dictionary, state: Dictionary) -> void:
	var active: bool = not state.attack.is_empty() and not state.attack.cancelled and state.attack.phase != "finished"
	var direction: String = state.attack.direction if active else "idle"
	var placement: Dictionary = p.placements[state.hand]
	if p.kind == "sprite":
		var sequence: Array = p.sequences[direction]
		var frame := mini(sequence.size()-1,int(progress(state.attack,float(p.strike))*sequence.size())) if active else 0
		var reference: Dictionary = sequence[frame]
		var key := JSON.stringify(reference)
		if not _textures.has(key):
			var loaded: Dictionary = providers.media.export_resource(reference.provider,reference.key,"image") if providers.media != null else {"ok":false,"kind":"media-unavailable"}
			if not loaded.ok: diagnostic = loaded; return
			_textures[key] = {"texture":ImageTexture.create_from_image(loaded.resource.image),"provenance":loaded.provenance}
		_texture = _textures[key].texture; _mirror = placement.mirror
		var extent := _texture.get_size()*(size.y/200.0)*float(placement.scale)
		_rect = Rect2(Vector2(placement.anchor[0]*size.x,placement.anchor[1]*size.y)-extent*0.5+_sway*size,extent)
		diagnostic = {"ok":true,"kind":"sprite","key":key,"frame":frame,"provenance":_textures[key].provenance}
	else:
		var key := JSON.stringify(p.asset)
		if not _models.has(key):
			var loaded: Dictionary = providers.media.export_resource(p.asset.provider,p.asset.key,"model") if providers.media != null else {"ok":false,"kind":"media-unavailable"}
			if not loaded.ok: diagnostic = loaded; return
			if loaded.resource.get("converter") != "animated-view-glb-v1": diagnostic = {"ok":false,"kind":"unqualified-animated-model"}; return
			for name in p.clips.values():
				if not loaded.resource.animations.has(name): diagnostic = {"ok":false,"kind":"missing-view-clip","clip":name}; return
			_models[key] = loaded
		if not is_instance_valid(_model): _model = preload("res://scripts/av/first_person_model.gd").new(); add_child(_model)
		if key != _model_key: _model.build(_models[key].resource,float(p.fov)); _model_key = key
		_model.camera.fov = float(p.fov) # Profile state is independent of shared mesh identity.
		_model.size = Vector2i(maxi(1,int(size.x)),maxi(1,int(size.y)))
		_model.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		_model.sample(p.clips[direction],progress(state.attack,float(p.strike)),placement,_sway)
		_texture = _model.get_texture(); _mirror = false; _rect = Rect2(Vector2.ZERO,size)
		diagnostic = {"ok":true,"kind":"animated-model","key":key,"clip":p.clips[direction],"provenance":_models[key].provenance}
func _draw() -> void:
	if _texture == null: return
	var target := _rect
	if _mirror: target.position.x += target.size.x; target.size.x = -target.size.x
	draw_texture_rect(_texture,target,false)
