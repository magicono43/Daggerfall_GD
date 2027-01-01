extends Node
## AV-010. Keep only eligible programs, audible tails and one pending cue
## per spot. Animation and delay run on presentation seconds, never TIME.
const Layers = preload("res://scripts/data/environment_layers.gd")
var audio: Node3D
var requests: RefCounted
var scope := ""
var live := {}
var failures := {}
var mix := 1.0
var random := RandomNumberGenerator.new()
var flash: DirectionalLight3D
var _queued := false
var _place := []
var _immersed := false

func bind(owner: Node3D, gains: RefCounted) -> void:
	audio = owner
	requests = gains
	random.randomize()
	set_process(false)
	var c: RefCounted = audio.core
	c.retiring.connect(retire)
	c.world.context_changed.connect(_changed)
	c.world.boundary_changed.connect(_boundary)
	c.climate.environment_changed.connect(_changed)
	c.gates.changed.connect(_gate)
	gains.changed.connect(_mix)

func _gate() -> void:
	if audio.core.gates.ready and scope.is_empty(): _changed()
	if not audio.core.gates.simulation() and not audio.core.calendar.weather_split(scope,"simulation"): _cancel_spots()

func _boundary(_previous: Dictionary, _current: Dictionary) -> void:
	refresh(true)

func immersion(value: bool) -> void:
	_immersed = value
	_changed()

func _changed(_change := {}) -> void:
	if _queued: return
	_queued = true
	refresh.call_deferred()

func refresh(covered := false) -> void:
	_queued = false
	var c: RefCounted = audio.core
	var session: String = c.world._scope
	if session.is_empty() or c.climate.policy.is_empty() or not c.world._source.is_empty(): return
	var place: Dictionary = c.world.music_context(session,true)
	if place.is_empty(): return
	place.layout = c.world._state.layout
	var identity := [session,place.layout,c.world._state.area.get("visit","")]
	if identity!=_place:
		retire(scope)
		_place = identity
		scope = session
		covered = true
	var layers := Layers.STOCK.merged(c.climate.policy.layers,true)
	var chosen := {}
	var exclusive := {}
	var ids := layers.keys()
	ids.sort()
	for id: String in ids:
		var d: Dictionary = layers[id]
		if not Layers.eligible(d,c.climate.view,place,_immersed): continue
		var group: String = d.get("exclusive","")
		if group!="":
			if exclusive.has(group):
				var prior: String = exclusive[group]
				if layers[prior].get("priority",0)>=d.get("priority",0): continue
				chosen.erase(prior)
			exclusive[group] = id
		chosen[id] = d
	for id: String in live.keys():
		if chosen.has(id): continue
		var layer: Dictionary = live[id]
		layer.pending.clear()
		if not layer.loop or covered or layer.seconds==0: _stop(id)
		elif layer.target>0: _retarget(layer,0)
	_mix()
	for id: String in chosen:
		var d: Dictionary = chosen[id]
		var gain := float(d.get("gain",1.0))
		if not live.has(id):
			var layer := {"source":"environment:"+id,"definition":d,"loop":d.get("loop",false),
				"gain":0.0,"target":gain,"seconds":float(d.get("blend",0.5)),"pending":{},"remaining":0.0}
			if not layer.loop: _wait(layer)
			live[id] = layer
		var layer: Dictionary = live[id]
		if layer.target!=gain or not layer.has("rate"): _retarget(layer,gain)
		if covered or not layer.loop or layer.seconds==0: layer.gain = gain
		if layer.loop and not audio.voices.has(layer.source): _play(id,layer,d.sounds[0])
		else: audio.set_gain(layer.source,layer.gain*mix)
	set_process(not live.is_empty() or is_instance_valid(flash))

func _retarget(layer: Dictionary, gain: float) -> void:
	layer.rate = absf(layer.gain-gain)/layer.seconds if layer.seconds>0 else 0.0
	layer.target = gain

func _play(id: String, layer: Dictionary, sound: int) -> void:
	var d: Dictionary = layer.definition
	var point := Vector3.ZERO
	var profile := "environment"
	var anchor := Callable()
	if d.has("anchor"):
		point = Vector3(d.anchor[0],d.anchor[1],d.anchor[2])
		anchor = _anchor.bind(layer.source,point)
		point += audio.core.world.spatial.translation
		profile = "world-impact"
	var result: Dictionary = audio.play(scope,layer.source,sound,profile,point,anchor,layer.loop,
		layer.gain*mix,false,d.get("priority",0),true)
	if not result.ok: failures[id] = result.kind
	else: failures.erase(id)

func _anchor(source: String, local: Vector3) -> Dictionary:
	return {"session":scope,"source":source,"position":local+audio.core.world.spatial.translation}

func _mix() -> void:
	mix = requests.effective(scope)
	for layer: Dictionary in live.values(): audio.set_gain(layer.source,layer.gain*mix)
	if mix<=0: _cancel_spots()

func _wait(layer: Dictionary) -> void:
	var t: Array = layer.definition.get("wait",[4,34])
	layer.remaining = random.randf_range(t[0],t[1])

func _cancel_spots() -> void:
	if is_instance_valid(flash): flash.free()
	for layer: Dictionary in live.values():
		if layer.loop: continue
		# A submitted one-shot may still be paused in the mixer. Retire it
		# with the occurrence so it cannot resume after a silent cinematic.
		if audio.voices.has(layer.source): audio.stop_source(layer.source)
		if not layer.pending.is_empty():
			layer.pending.clear()
			_wait(layer)

func _process(delta: float) -> void:
	var c: RefCounted = audio.core
	if mix<=0 or c.busy() or c.gates.intended_rate<=0 or c.travel.active() or c.world.crossing.busy():
		_cancel_spots()
		return
	if not c.gates.simulation():
		if not c.calendar.weather_split(scope,"simulation"): _cancel_spots()
		return
	if is_instance_valid(flash):
		var mode: String = audio.providers.combat_preferences.value("combat/flashing")
		flash.light_energy = minf(flash.light_energy,0 if mode=="off" else (0.25 if mode=="reduced" else 2.0))
		flash.light_energy = move_toward(flash.light_energy,0,delta*9)
		if flash.light_energy<=0: flash.free()
	for id: String in live.keys():
		var layer: Dictionary = live[id]
		if layer.loop:
			if layer.target>0 and not audio.voices.has(layer.source) and audio.voices.size()<audio.MAX_VOICES and failures.get(id,"audio-budget-omitted")=="audio-budget-omitted":
				_play(id,layer,layer.definition.sounds[0])
			if layer.gain!=layer.target:
				layer.gain = move_toward(layer.gain,layer.target,delta*layer.rate)
				audio.set_gain(layer.source,layer.gain*mix)
			if layer.target==0 and layer.gain==0: _stop(id)
			continue
		_spot(id,layer,delta)
	if live.is_empty() and not is_instance_valid(flash): set_process(false)

func _spot(id: String, layer: Dictionary, delta: float) -> void:
	var d: Dictionary = layer.definition
	if layer.pending.is_empty():
		layer.remaining -= delta
		if layer.remaining>0: return
		var sound := int(d.sounds[random.randi_range(0,d.sounds.size()-1)])
		layer.pending = {"sound":sound,"delay":d.get("delay",1.7 if sound==350 else 0.0)}
		if d.get("flash",false): layer.pending.flash = d.get("flash_delay",0.0)
		delta = 0
	var cue: Dictionary = layer.pending
	if cue.has("flash"):
		cue.flash -= delta
		if cue.flash<=0:
			cue.erase("flash")
			var mode: String = audio.providers.combat_preferences.value("combat/flashing")
			if mode!="off":
				if not is_instance_valid(flash):
					flash = DirectionalLight3D.new()
					flash.rotation_degrees = Vector3(-65,-40,0)
					flash.light_color = Color(0.83,0.91,1)
					add_child(flash)
				flash.light_energy = 0.25 if mode=="reduced" else 2.0
	if cue.has("delay"):
		cue.delay -= delta
		if cue.delay<=0:
			cue.erase("delay")
			_play(id,layer,cue.sound)
	if cue.size()==1:
		cue.clear()
		_wait(layer)

func _stop(id: String) -> void:
	audio.stop_source(live[id].source)
	live.erase(id)
	failures.erase(id)

func retire(session: String) -> void:
	if session!=scope: return
	_cancel_spots()
	for id: String in live.keys(): _stop(id)
	_place = []
	scope = ""
	set_process(false)
