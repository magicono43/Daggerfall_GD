extends RefCounted
## First defeat in a fresh, focused session with the real dungeon actor, loot
## handoff, selected remains image and HUD. The fixture controls placement,
## initial HP and pursuit. The image observer delegates to the real provider.
class ImpactImages:
	var original: RefCounted
	var samples := []
	var classic: RefCounted:
		get: return self
	var definitions: RefCounted:
		get: return original.definitions
	var inventory_art: RefCounted:
		get: return original.inventory_art
	var media: RefCounted:
		get: return original.media
	func mobile_image(archive: int, record: int, frame: int) -> Dictionary:
		var start := Time.get_ticks_usec()
		var image: Dictionary = original.classic.mobile_image(archive,record,frame)
		samples.append([archive,record,frame,Time.get_ticks_usec()-start])
		return image

func preference(t: RefCounted, scope: String) -> bool:
	var settings: RefCounted = t.host.controller.settings
	var pref: RefCounted = t.host.controller.providers.combat_preferences
	t.check("new profiles default off",false,pref.value(pref.DEATH_TEXT))
	if t.stage == "fall-death-bat": return true
	t.shell.windows.open("settings",scope)
	t.shell.render()
	var window: Dictionary = t.shell.windows.top()
	var toggle := t.host.find_child("DeathText",true,false) as CheckButton
	t.check("stock death message control",true,toggle != null and not toggle.button_pressed)
	if toggle == null: return false
	toggle.button_pressed = true
	t.check("enabled immediately and saved",true,pref.value(pref.DEATH_TEXT) and settings.load_config(settings.path).get_value("combat","death_text",false))
	var disk := FileAccess.get_file_as_string(settings.path)
	settings.adapter.faults.settings_stage = true
	toggle.button_pressed = false
	t.check("disk failure keeps live selection and last saved choice",true,not pref.value(pref.DEATH_TEXT) and disk == FileAccess.get_file_as_string(settings.path))
	settings.adapter.faults.clear()
	t.check("invalid type rejected",true,not pref.select(pref.DEATH_TEXT,"true").ok and not pref.value(pref.DEATH_TEXT))
	toggle.button_pressed = true
	t.shell.windows.close(window.id)
	t.shell.render()
	return pref.value(pref.DEATH_TEXT)

func inspect(t: RefCounted) -> void:
	var scope: String = t.core.snapshot().session
	if not preference(t,scope): return
	var visuals: Node = t.shell.corpse_visuals
	await t.equip_population_weapon("dfu-item-113","daedric")
	var metrics := {"before_decodes":visuals.resources.decodes}
	t.observations.first_death = metrics
	var times := {}
	var images := ImpactImages.new()
	var prepared: Array = []
	var sequences := {}
	if t.stage == "fall-death-bat":
		var feedback: Node = t.shell.combat_feedback
		sequences = feedback._blood_frames.duplicate()
		t.check("stock impact frames ready before the first swing",true,not sequences.is_empty())
		var model: Dictionary = t.core.physical.model(t.opponent)
		var profile: String = feedback._impact_profile(model.identity.record,model.value.model)
		var blood: Dictionary = feedback._policy.profiles[profile].blood
		prepared = feedback._blood_frames.get(feedback._blood_key(blood),[])
		t.check("all five impact frames ready before the killing blow",5,prepared.size())
	images.original = t.shell.combat_feedback.providers
	t.shell.combat_feedback.providers = images
	var observer := func(e: Dictionary):
		if e.target == t.opponent:
			times.settled = Time.get_ticks_usec()
			t.hit_events.append(e.component.duplicate(true))
	t.core.physical.component_settled.connect(observer)
	var defeated := func(_fact: Dictionary): times.defeated = Time.get_ticks_usec()
	var ready := func(_fact: Dictionary): times.ready = Time.get_ticks_usec()
	t.core.enemies.actor_defeated.connect(defeated)
	t.core.corpses.remains_ready.connect(ready)
	visuals.set_process(false)
	await t.strike()
	t.shell.combat_feedback.providers = images.original
	metrics.frames = images.samples
	t.core.physical.component_settled.disconnect(observer)
	t.core.enemies.actor_defeated.disconnect(defeated)
	t.core.corpses.remains_ready.disconnect(ready)
	t.observations.contact = t.hit_events
	metrics.timestamps = times
	metrics.engine = t.observations.update_phases.duplicate()
	t.check("ordinary lethal contact produces ready remains",true,times.has("ready") and times.has("defeated") and t.core.corpses.current(scope,t.opponent))
	metrics.preexisting = visuals.instances.has(t.opponent)
	var started := Time.get_ticks_usec()
	visuals.synchronize()
	metrics.create_usec = Time.get_ticks_usec()-started
	metrics.decodes = visuals.resources.decodes
	metrics.hud = t.shell.gameplay_hud.notices.current.duplicate(true)
	metrics.queue = t.shell.gameplay_hud.notices.queued.duplicate(true)
	started = Time.get_ticks_usec()
	for i in 30: visuals.synchronize()
	metrics.repeat_30_usec = Time.get_ticks_usec()-started
	visuals.set_process(true)
	t.check("first visual created once",true,not metrics.preexisting and visuals.instances.has(t.opponent) and metrics.decodes == 1 and visuals.resources.decodes == 1)
	if not times.has("ready"): return
	if t.stage == "fall-death-bat":
		var current: Dictionary = t.shell.combat_feedback._blood_frames
		t.check("swings keep prepared impact frames",true,sequences.size() == current.size() and sequences.keys().all(func(key): return is_same(sequences[key],current.get(key))))
		t.check("no repeated impact decoding during defeat",[],images.samples)
		t.check("lethal cue uses the prepared sequence",true,t.shell.combat_feedback._blood.any(func(cue): return is_same(cue.frames,prepared)))
	var notices: RefCounted = t.shell.gameplay_hud.notices
	var rows: Array = [notices.current,notices.announcement]+notices.queued
	var alerts := rows.filter(func(n): return n.get("key") == "interaction.remains_ready")
	if t.stage == "fall-death-bat":
		t.check("disabled death message stays silent",true,alerts.is_empty())
	else:
		var wanted := "Skeletal Warrior just died."
		if t.stage == "fall-death-mod": wanted = "Defeated Ash {Guardian}!"
		if t.stage == "fall-death-unknown": wanted = "An enemy just died."
		t.check("one visible death message, including after repeated sync",true,alerts.size() == 1 and alerts[0].text == wanted and alerts[0].count == 1 and alerts[0].context == t.opponent)
		if DisplayServer.get_name() != "headless": await t.capture(t.host,"named-death")
		t.write(t.sandbox.path_join("population-expected.json"),JSON.stringify({"death_setting":true}))
	await t.tick(6)
