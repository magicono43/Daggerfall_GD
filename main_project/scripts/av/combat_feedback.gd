extends Node3D
## Optional settled-result observer; isolated AV RNG and retained cue choices.
const Data = preload("res://scripts/data/combat_feedback.gd")
const DEFAULT_SHIELD_MELEE := {}
var playback: Node3D
var _after_cue := 0
var core: RefCounted
var providers: RefCounted
var preferences: RefCounted
var decisions := {}
var _operations := {}
var _swing_id := ""
var _draw_serial := 0 # Unique active playback IDs, not a receipt/dedup history.
var diagnostics := {}
var explanation := ""
var _scope := ""
var _policy := {}
var _rng := RandomNumberGenerator.new()
var _blood_frames := {}
var measure_preparation := false
var preparation_costs := {}
var _blood := []
var _voices := []
var _packet := -1
var _flash: ColorRect
var _flash_remaining := 0.0
var _flash_born := -1
var _required_hold := 0
signal ineffective_material(message: String)
signal recovery(result: Dictionary)
func resource_failure(id: String, profile: Dictionary, result: Dictionary) -> void:
	diagnostics["required-recovery" if profile.required else id] = result.duplicate(true)
	if profile.required and _required_hold == 0:
		_required_hold = core.gates.acquire("combat-feedback-art",_scope,["simulation","input","save"])
		recovery.emit(result.duplicate(true))
func bind(owner: RefCounted, source: RefCounted) -> void:
	core = owner; providers = source; preferences = providers.get("combat_preferences")
	if preferences == null: preferences = preload("res://scripts/av/combat_preferences.gd").new()
	# Independent entropy boundary: no gameplay stream/derivation/snapshot changes.
	var entropy := Crypto.new().generate_random_bytes(8)
	if entropy.size() == 8: _rng.seed = int(entropy.decode_u64(0))
	else: _rng.seed = 0; diagnostics["presentation-rng"] = {"kind":"entropy-unavailable","fallback":"deterministic-presentation-only"}
	core.physical.component_settled.connect(present)
	core.physical.attack_settled.connect(_attack_settled)
	core.combat.melee_missed.connect(_melee_missed)
	core.physical.environment_struck.connect(present_environment)
	core.archery.presentation_cue.connect(_arrow_cue)
	core.physical.operation_released.connect(release_operation)
	core.player_combat.weapon_readied.connect(weapon_readied)
	core.enemies.actor_defeated.connect(_silence_defeated)
	core.movement.falls.landed.connect(_npc_landing)
	var corpses: Object = core.get("corpses")
	if corpses != null and corpses.has_signal("remains_ready"): corpses.remains_ready.connect(_remains_ready)
	core.retiring.connect(retire)
	_flash = ColorRect.new(); _flash.mouse_filter = Control.MOUSE_FILTER_IGNORE; _flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_flash.hide()
	_attach_flash.call_deferred()
func _attach_flash() -> void:
	get_parent().add_child(_flash)
	get_parent().move_child(_flash,2) # World-facing effects precede HUD/menu.
func ensure_scope(scope: String) -> bool:
	if _scope == scope and not _policy.is_empty(): return true
	retire(_scope); _scope = scope; _after_cue = 0
	var read: Dictionary = providers.definitions.query(Data.DOMAIN,"profiles","stock")
	if not read.ok: diagnostics["policy"] = read; return false
	_policy = read.record.value
	return true
func _arrow_cue(event: Dictionary) -> void:
	if not core.archery.cue_current(event) or not ensure_scope(event.session): return
	var clips: Array = _policy.get("swing_sources",{}).get(event.source.get("profile",""),[]) if event.kind == "release" else _policy.get("environment",{}).get("weapon",[]) if event.target.is_empty() else []
	if clips.is_empty(): return
	var audio: Dictionary = _policy.get("audio",{})
	var profile: String = audio.get("swing","player-swing") if event.actor == core.player_actor and event.kind == "release" else audio.get("impact","world-impact")
	_sound("arrow:"+event.id+":"+event.kind,clips[0],int(_policy.priorities.swing),false,false,Vector3(event.point[0],event.point[1],event.point[2]),profile,"",event.actor != core.player_actor)

func _melee_missed(session: String, actor: String, attack: String, profile: String) -> void:
	if session != core.snapshot().session or not ensure_scope(session): return
	var options: Array = _policy.get("swing_sources",{}).get(profile,_policy.swing)
	if options.is_empty(): return
	var pose: Dictionary = core.enemies.placement.projection(session,actor)
	if not pose.ok: return
	# A geometric miss has no physical operation to retain or release.
	var id := "enemy-swing:"+attack
	_sound(id,options[_rng.randi_range(0,options.size()-1)],int(_policy.priorities.swing),false,false,pose.position,_policy.get("audio",{}).get("impact","world-impact"),actor)
	if diagnostics.has(id): diagnostics["enemy-swing"] = diagnostics[id]; diagnostics.erase(id)
	else: diagnostics.erase("enemy-swing")

func retire(scope: String) -> void:
	if scope != _scope: return
	if _required_hold != 0: core.gates.release(_required_hold,"combat-feedback-art"); _required_hold = 0
	for cue in _blood: cue.node.free()
	for voice in _voices:
		if is_instance_valid(playback): playback.stop_source(voice.source)
	_blood.clear(); _voices.clear(); _blood_frames.clear(); _policy.clear(); decisions.clear(); _operations.clear(); _swing_id = ""; diagnostics.clear(); _scope = ""; _packet = -1; explanation = ""
	_draw_serial = 0
	preparation_costs.clear()
	_flash_remaining = 0
	if is_instance_valid(_flash): _flash.hide()
static func heavy(loss: int, maximum: int, numerator := 1, denominator := 4) -> bool: return maximum > 0 and loss > 0 and denominator*loss >= numerator*maximum
static func classification(c: Dictionary) -> String:
	if c.kind == "ineffective": return "ineffective"
	if c.actual_loss > 0: return "lethal-injury" if c.death else "injury"
	if c.get("restored",0) > 0: return "prevention"
	return c.kind if c.kind in ["miss","zero","interrupted"] else "no-physical-loss"
func weapon_readied(event: Dictionary) -> void:
	if event.get("session") != core.snapshot().session or event.get("actor") != core.player_actor or not core.player_combat.drawn_intent(): return
	if not event.get("source") is Dictionary or event.source.get("kind") != "weapon": return
	var selected: Dictionary = core.player_combat.source()
	if not selected.ok or not core.player_combat.same_source(event.source,selected.source) or not ensure_scope(event.session): return
	if providers.inventory_art == null or not is_instance_valid(playback): return
	# DFU GetEquipSound supplies both equip and unsheathe. Reuse that validated
	# family mapping and its existing media target; natural hands remain silent.
	var key: String = providers.inventory_art.equip_sound({"kind":"weapon","profile":event.source.profile},"")
	if key.is_empty(): return
	_draw_serial += 1
	var id := "weapon-draw:"+str(_draw_serial)
	var point: Vector3 = playback.listener.global_position if is_instance_valid(playback.listener) else Vector3.ZERO
	var audio: Dictionary = _policy.get("audio",{})
	var submitted: Dictionary = playback.play(event.session,id,{"target":"inventory.equip."+key},audio.get("draw",audio.get("swing","player-swing")),point,Callable(),false,1.0,false,int(_policy.priorities.swing))
	if submitted.ok:
		diagnostics.erase("weapon-draw")
		_voices.append({"source":id,"voice":false,"player_voice":false,"actor":""})
	else: diagnostics["weapon-draw"] = submitted # One useful current fault only.
func present_environment(event: Dictionary) -> void:
	# LOC already publishes its ordinary door-bash cue. Do not layer a second
	# impact over it or turn an open/moving/direct-only mechanism into a wall.
	if event.get("kind") != "static-impact": return
	if not core.physical.environment_feedback_current(event) or not ensure_scope(event.session): return
	var id: String = "environment:"+event.operation
	if decisions.has(id): return
	# Source class is trustworthy; no wall/door surface material is inferred.
	var family := "natural" if event.source.kind == "natural" else "weapon"
	var options: Array = _policy.get("environment",{}).get(family,[])
	var decision := {"kind":event.kind,"sound":null,"point":event.contact.point}
	decisions[id] = decision; _operations[event.operation] = [id]
	if not options.is_empty():
		decision.sound = options[_rng.randi_range(0,options.size()-1)]
		_sound(id,decision.sound,int(_policy.priorities.impact),false,false,event.contact.point,_policy.get("audio",{}).get("impact","world-impact"))
func present(event: Dictionary) -> void:
	if event.session != core.snapshot().session: return
	if not ensure_scope(event.session): return
	var id := JSON.stringify([event.operation,event.component.id,event.target])
	if event.get("cue_sequence",-1) <= _after_cue: return
	_after_cue = event.cue_sequence
	if decisions.has(id): return
	var player: bool = event.target == core.player_actor
	# Like DFU's hitEnemy, a reached enemy owns feedback even on a failed
	# roll. Consume only the free swing for this attack. Cleave components
	# keep their own choices, including intentional silence.
	if event.get("actor") == core.player_actor and core.physical.player_melee_outcome(event):
		_consume_swing("swing:"+event.attack)
	var kind := classification(event.component)
	var decision := {"kind":kind,"voice":null,"sound":null,"heavy":false,"blood":false}
	decisions[id] = decision # Reserve through delivery, independently of playback.
	if not _operations.has(event.operation): _operations[event.operation] = []
	_operations[event.operation].append(id)
	var model_id: String = event.get("model_id","")
	var profile_id := _impact_profile(model_id,event.model)
	if profile_id.is_empty(): diagnostics[id] = {"kind":"unmapped-anatomy","model":event.model,"model_id":model_id}; return
	decision["profile"] = profile_id
	var p: Dictionary = _policy.profiles[profile_id]
	var c: Dictionary = event.component
	# Read the committed debit, even when it exhausted the last point of
	# Shield. A live effect lookup could miss it or misclassify a real miss.
	var shield: Dictionary = _policy.get("shield_melee",DEFAULT_SHIELD_MELEE)
	var protected_melee: bool = player and c.has("physical") and c.physical.has("shield") \
		and c.physical.attribution.cause == "physical-melee" and shield.get("enabled",true)
	var hit: bool = c.actual_loss > 0 or protected_melee
	var swings: Array = _policy.get("swing_sources",{}).get(event.get("source",{}).get("profile","natural"),_policy.swing)
	# DFU's ParrySounds belongs to the defender of an armed attack. Natural
	# attacks and NPC misses against the player use their source swing/miss cue.
	var parry: bool = not player and event.get("source",{}).get("kind","natural") != "natural" and not p.parry.is_empty()
	var options: Array = p.impact if hit else p.parry if parry else swings
	if protected_melee:
		options = shield.get("impact",options)
		if event.source.kind == "natural": options = shield.get("natural_impact",options)
	if not options.is_empty(): decision.sound = options[_rng.randi_range(0,options.size()-1)]
	var shield_voice: bool = protected_melee and shield.get("voice",true)
	if (c.actual_loss > 0 or shield_voice) and not c.death and p.humanoid:
		var threshold: Dictionary = p.heavy_threshold
		# Use DFU's incoming amount with the project's exact fractional threshold.
		var severity: int = c.physical.requested if shield_voice else c.actual_loss
		decision.heavy = heavy(severity,int(c.physical.get("maximum",0)),int(threshold.numerator),int(threshold.denominator))
		var voices: Array = p.heavy_voice if decision.heavy else p.light_voice
		if player:
			var appearance: Dictionary = core.actors.appearance_projection(_scope,event.target)
			var mapping: Dictionary = _policy.get("player_voices",{}).get(str(appearance.get("race",""))+":"+str(appearance.get("gender","")),{})
			voices = mapping.get("heavy" if decision.heavy else "light",[])
		if _rng.randi_range(0,99) < int(p.voice_chance) and not voices.is_empty(): decision.voice = voices[_rng.randi_range(0,voices.size()-1)]
	if kind == "ineffective" and event.get("actor") == core.player_actor:
		var explanation_id: String = "ineffective:"+event.attack
		if not decisions.has(explanation_id):
			# Cleave releases each target before issuing the next. Only the
			# explanation spans targets. Impact sounds remain per component.
			decisions[explanation_id] = true
			if not core.physical.player_melee_outcome(event):
				_operations[event.operation].append(explanation_id)
			explanation = "The material of the weapon you are using is ineffective."
			ineffective_material.emit(explanation)
	var point: Vector3 = event.get("swing_origin",event.point) if not hit and not parry else event.point
	if decision.sound != null: _sound(id+":impact",decision.sound,int(_policy.priorities.impact),false,false,point,_policy.get("audio",{}).get("impact","world-impact"),event.get("actor","") if event.get("actor","") != core.player_actor else "")
	if decision.voice != null and preferences.value(preferences.PLAYER_VOICES if player else preferences.VOICES): _sound(id+":voice",decision.voice,int(_policy.priorities.voice),player,true,event.point,(_policy.get("audio",{}).get("player_voice","interface") if player else _policy.get("audio",{}).get("voice","creature-voice")),"" if player else event.target)
	if player and (c.actual_loss > 0 or (protected_melee and shield.get("flash",true))):
		_flash_remaining = float(_policy.player_flash.duration)
		_flash_born = int(core._calendar_current.get("interval",-1))
	if not player and c.actual_loss > 0 and (p.blood.record >= 0 or p.blood.has("images")):
		decision.blood = true
		_spawn_blood(id,p.blood,event.point)
func _npc_landing(event: Dictionary) -> void:
	if not event.hard or event.session != core.snapshot().session or not ensure_scope(event.session): return
	var policy: Dictionary = providers.definitions.query("move.feedback","policy","player")
	if not policy.ok: return
	var sound: int = policy.record.value.damage_clip if event.loss > 0 else policy.record.value.hard_clip
	if sound < 0: return
	# Reuse landing clips at the actual world impact, never the listener bus.
	var id: String = event.actor+":"+event.id
	_sound(id,sound,int(_policy.priorities.impact),false,false,event.position,_policy.get("audio",{}).get("impact","world-impact"),"",true)
	if diagnostics.has(id): diagnostics["npc-landing"] = diagnostics[id]; diagnostics.erase(id)
	else: diagnostics.erase("npc-landing")

func _remains_ready(fact: Dictionary) -> void:
	if not fact.get("ready",false) or not core.corpses.current(fact.session,fact.actor) or not ensure_scope(fact.session): return
	var source: Dictionary = core.items.definitions.query("npc.archetypes","catalog",fact.source.archetype.record)
	if not source.ok: return
	var model: String = source.record.value.get("physical","")
	var profile: String = _policy.models.get(model,"")
	var options: Array = _policy.profiles.get(profile,{}).get("body_fall",[])
	if options.is_empty(): return
	var point := Vector3(fact.placement.position[0],fact.placement.position[1],fact.placement.position[2])
	# No receipt/dedup history: CORPSE publishes this live transition once.
	# Playback owns the finite voice; reconstruction binds ready state silently.
	var id: String = "remains:"+fact.corpse
	_sound(id,options[_rng.randi_range(0,options.size()-1)],int(_policy.priorities.impact),false,false,point,_policy.get("audio",{}).get("impact","world-impact"),"",true)
	# One useful optional-fault diagnostic, released on the next success or
	# retirement. A missing clip must not create a per-death processing history.
	if diagnostics.has(id): diagnostics["body-fall"] = diagnostics[id]; diagnostics.erase(id)
	else: diagnostics.erase("body-fall")
func _silence_defeated(fact: Dictionary) -> void:
	if fact.session != _scope: return
	for index in range(_voices.size()-1,-1,-1):
		if _voices[index].get("actor","") != fact.actor: continue
		if is_instance_valid(playback): playback.stop_source(_voices[index].source)
		_voices.remove_at(index)
func _sound(id: String, sound: Variant, priority: int, player_voice := false, voice_cue := false, point := Vector3.ZERO, profile_id := "", actor := "", finish_in_menu := false) -> void:
	if not is_instance_valid(playback): return
	if not actor.is_empty() and core.actors.terminal_projection(_scope,actor).get("dead",false): return
	if profile_id.is_empty():
		profile_id = _policy.get("audio",{}).get("swing","player-swing")
		if is_instance_valid(playback.listener): point = playback.listener.global_position
	var result: Dictionary
	if finish_in_menu or not actor.is_empty():
		result = playback.play_enemy(_scope,id,sound,profile_id,point,priority)
	else:
		result = playback.play(_scope,id,sound,profile_id,point,Callable(),false,1.0,false,priority)
	if not result.ok: diagnostics[id] = result
	elif voice_cue or not actor.is_empty(): _voices.append({"source":id,"voice":voice_cue,"player_voice":player_voice,"actor":actor})
## Speculative texture storage only. Larger mod effects still load on
## demand. Cache art by source, independent of size, playback and policy.
const PREPARE_PIXELS := 512*512
static func _blood_key(p: Dictionary) -> String:
	return JSON.stringify(p.images if p.has("images") else [p.archive,p.record])

func _impact_profile(id: String, model: String) -> String:
	return _policy.models.get(id,_policy.models.get(model,""))

func prepare_resident_effects(scope: String, models: Array, clips: Variant = null) -> void:
	var started := Time.get_ticks_usec() if measure_preparation else 0
	if models.is_empty() or not ensure_scope(scope): return
	var remaining := PREPARE_PIXELS
	var seen := {}
	var profiles := {}
	if clips != null:
		clips.append_array(_policy.swing)
		for sounds in _policy.get("swing_sources",{}).values(): clips.append_array(sounds)
		for sounds in _policy.get("environment",{}).values(): clips.append_array(sounds)
		var shield: Dictionary = _policy.get("shield_melee",{})
		if shield.get("enabled",true):
			for key in ["impact","natural_impact"]: clips.append_array(shield.get(key,[]))
		var appearance: Dictionary = core.actors.appearance_projection(scope,core.player_actor)
		var voice: Dictionary = _policy.get("player_voices",{}).get(str(appearance.get("race",""))+":"+str(appearance.get("gender","")),{})
		for sounds in voice.values(): clips.append_array(sounds)
	for id: String in models:
		var model: Dictionary = providers.definitions.query(preload("res://scripts/data/physical_combat.gd").DOMAIN,"profiles",id)
		if not model.ok or model.record.value.get("kind") != "model": continue
		var profile := _impact_profile(model.record.identity.record,model.record.value.model)
		if profile.is_empty() or profiles.has(profile): continue
		profiles[profile] = true
		var selected: Dictionary = _policy.profiles[profile]
		if clips != null:
			for field in ["impact","parry","light_voice","heavy_voice","body_fall"]:
				clips.append_array(selected.get(field,[]))
		if remaining <= 0: continue
		var p: Dictionary = selected.blood
		if p.record < 0 and not p.has("images"): continue
		var key := _blood_key(p)
		if seen.has(key) or _blood_frames.has(key): continue
		seen[key] = true
		# An unavailable cue still belongs to the actual hit. Never emit a
		# recovery hold, consume a cue decision or retain partial frames here.
		var loaded := _load_blood(p,remaining)
		if loaded.ok:
			_blood_frames[key] = loaded.frames
			remaining -= loaded.pixels
	if measure_preparation:
		preparation_costs = {"usec":Time.get_ticks_usec()-started,"models":models.size(),"distinct":seen.size(),"prepared":_blood_frames.size(),"pixels":PREPARE_PIXELS-remaining}

func _load_blood(p: Dictionary, budget := -1) -> Dictionary:
	var frames: Array[Texture2D] = []
	var pixels := 0
	if p.has("images"):
		for reference in p.images:
			var frame: Dictionary = providers.media.export_resource(reference.provider,reference.key,"image") if providers.media != null else {"ok":false,"kind":"media-unavailable"}
			if not frame.ok: return frame
			var image: Image = frame.resource.image
			pixels += image.get_width()*image.get_height()
			if budget >= 0 and pixels > budget: return {"ok":false}
			frames.append(ImageTexture.create_from_image(image))
	elif budget >= 0:
		if not is_instance_valid(providers.classic) or providers.classic.get_script() != preload("res://scripts/data/classic_access.gd"): return {"ok":false}
		var preview: Dictionary = providers.classic.preview_mobile_animation(int(p.archive),int(p.record),budget)
		if not preview.ok: return preview
		for image: Image in preview.images:
			pixels += image.get_width()*image.get_height()
			frames.append(ImageTexture.create_from_image(image))
	else:
		# Keep on-demand conversion streaming for large or custom sources.
		var loaded: Dictionary = providers.classic.mobile_image(int(p.archive),int(p.record),0)
		if not loaded.ok: return loaded
		frames.append(ImageTexture.create_from_image(loaded.resource.image))
		for index in range(1,int(loaded.metadata.frames)):
			var frame: Dictionary = providers.classic.mobile_image(int(p.archive),int(p.record),index)
			if not frame.ok: return frame
			frames.append(ImageTexture.create_from_image(frame.resource.image))
	return {"ok":true,"frames":frames,"pixels":pixels}

func _spawn_blood(id: String, p: Dictionary, point: Vector3) -> void:
	if _blood.size() >= 16: diagnostics[id] = {"kind":"visual-budget-omitted"}; return
	var key := _blood_key(p)
	if not _blood_frames.has(key):
		var loaded := _load_blood(p)
		if not loaded.ok: resource_failure(id,p,loaded); return
		_blood_frames[key] = loaded.frames
	var frames: Array[Texture2D] = _blood_frames[key]
	var sprite := Sprite3D.new(); sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED; sprite.no_depth_test = false; sprite.shaded = false
	sprite.layers = 1 << 19 # Transient world feedback excluded from SAVE world-only readback.
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST; sprite.texture = frames[0]; sprite.pixel_size = float(p.size)/frames[0].get_height()
	add_child(sprite); sprite.global_position = point
	_blood.append({"node":sprite,"frames":frames,"elapsed":0.0,"profile":p.duplicate(true),"born":int(core._calendar_current.get("interval",-1))})
## Consume each settled eligible packet once, including when a later UI hold
## precedes rendering. New cues start at the packet boundary, not before intake.
func advance(packet: Dictionary) -> Dictionary:
	if core == null or packet.get("session") != _scope or packet != core._calendar_current or not core.calendar.ordinary_interval_settled(packet): return {"ok":false,"kind":"stale-feedback-clock"}
	if int(packet.get("interval",-1)) <= _packet: return {"ok":true,"kind":"retained"}
	_packet = int(packet.interval)
	var elapsed := float(packet.elapsed_ns)/1e9
	for cue in _blood:
		if _packet > int(cue.born): cue.elapsed += elapsed
	if _packet > _flash_born: _flash_remaining = maxf(0,_flash_remaining-elapsed)
	return {"ok":true,"kind":"advanced"}
func _consume_swing(id: String) -> void:
	if not _swing_id.is_empty(): diagnostics.erase(_swing_id)
	_swing_id = id

func _process(_delta: float) -> void:
	if core == null: return
	if core.physical.available() and core.snapshot().ready and not core.snapshot().session.is_empty():
		if not ensure_scope(core.snapshot().session): return
		if core.player_combat.current():
			var projection: Dictionary = core.player_combat.presentation()
			var attack: Dictionary = projection.get("attack",{})
			var id: String = "swing:"+str(attack.get("id",""))
			if attack.get("marker",false) and not attack.get("bow",false) and _swing_id != id:
				_consume_swing(id)
				var swings: Array = _policy.get("swing_sources",{}).get(projection.get("source",{}).get("profile","natural"),_policy.swing)
				if not swings.is_empty(): _sound(id,swings[_rng.randi_range(0,swings.size()-1)],int(_policy.priorities.swing))
	# Fallback for a newly attached view. Normal composition calls advance after
	# every settled owner interval, so skipped renders cannot lose eligible time.
	advance(core._calendar_current)
	for index in range(_blood.size()-1,-1,-1):
		var cue: Dictionary = _blood[index]
		var frame := int(cue.elapsed*float(cue.profile.fps))
		if frame >= cue.frames.size(): cue.node.free(); _blood.remove_at(index); continue
		cue.node.texture = cue.frames[frame]
		cue.node.visible = (not cue.profile.blood or preferences.value(preferences.BLOOD)) and (not cue.profile.flashing or preferences.value(preferences.FLASH) == "normal")
	for index in range(_voices.size()-1,-1,-1):
		var voice: Dictionary = _voices[index]
		if not is_instance_valid(playback) or not playback.voices.has(voice.source): _voices.remove_at(index); continue
		if voice.voice and not preferences.value(preferences.PLAYER_VOICES if voice.player_voice else preferences.VOICES): playback.stop_source(voice.source)
	if is_instance_valid(_flash):
		var flash: Dictionary = _policy.get("player_flash",{})
		_flash.visible = not flash.is_empty() and _flash_remaining > 0 and preferences.value(preferences.FLASH) != "off"
		if not flash.is_empty():
			var alpha: float = flash.reduced_alpha if preferences.value(preferences.FLASH) == "reduced" else float(flash.normal_alpha)*_flash_remaining/float(flash.duration)
			_flash.color = Color(0.7,0,0,alpha)

func _attack_settled(event: Dictionary) -> void:
	if event.session == _scope and not decisions.is_empty():
		decisions.erase("ineffective:"+event.attack)

func release_operation(operation: String) -> void:
	for id: String in _operations.get(operation,[]):
		decisions.erase(id)
		for key: String in diagnostics.keys():
			if key.begins_with(id): diagnostics.erase(key)
	_operations.erase(operation)
