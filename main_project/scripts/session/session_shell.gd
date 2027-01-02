extends RefCounted
var update_costs := {} # Last frame diagnostics only; overwritten, never saved.
## Stock title/pause/modal presentation in the existing application shell.
const Lifecycle = preload("res://scripts/session/session_lifecycle.gd")
const Windows = preload("res://scripts/session/window_stack.gd")
const Actions = preload("res://scripts/input/action_input.gd")
var core: SessionLifecycle
var windows: Windows
var action_input: Actions
var view: RefCounted
var view_camera: Camera3D
signal gameplay_edge(edge: Dictionary)
signal gameplay_cancelled(report: Dictionary)
var host: Control
var _counter := 0
var _focus_hold := 0
var _quit_hold := 0
var _recovery_hold := 0
var _recovery_inputs: Dictionary = {}
var quit_phase := ""
var quit_consent_scope := ""
var setup_pending := false
var message := ""
var _title_focus := "new_game" # Used until the title and its children give way to a session.
var _save_feedback_text := ""
var _save_diagnostic := ""
var _render_pending := false
var _prompt_owners: Dictionary = {}
var _startup_route := ""
var _synchronizing_startup := false
var music_playback: Node
var dungeon_music: Node
var environment_audio: Node
var video_playback: Control
var creation_cinematics := preload("res://scripts/session/creation_cinematics.gd").new()
var ambience_requests := preload("res://scripts/av/ambience_requests.gd").new()
var _media_shutdown_started := false
var binding_editor: RefCounted
var _ui_controller_down: Dictionary = {}
var _ui_triggers: Dictionary = {}
var _keyboard_layout := -1
var dungeon_assembly: Node
var placement: Node3D
var ground: RefCounted
var movement_audio: AudioStreamPlayer
var movement_audio_preferences: RefCounted
var _movement_audio_cue: Callable
var _movement_audio_ready: Callable
var recovery: RefCounted
var _interval_recovery := {} # One unfinished stage before the next TIME packet.
var vitals_view: Control
var gameplay_hud: Control
var creation_view: RefCounted
var inventory_view: RefCounted
var save_picker: RefCounted
var rest_view: Control
var status_view: Control
var character_view: Control
var spellbook_view: Control
var quick_use: Control
var lantern_picker: Control
var automap_view: Control
var place_map: Control

func open_map_link(owner: Object, link: Dictionary) -> Dictionary:
	if owner==null or owner!=core.provider or windows.top().get("window")!="journal" or not core.quests.journal.attests(link): return {"ok":false}
	return place_map.open(link.precision=="exact" and not link.building.is_empty(),owner,link)

var player_magic_input: RefCounted
const STOCK_MAP := "stock.automap-v1"
var _opening_automap := false

func open_automap(stock_fallback := false) -> Dictionary:
	if _opening_automap or not windows.top().is_empty() or automap_view.active(): return {"ok":false,"kind":"busy"}
	if core.world.outdoors(): return place_map.open(true)
	var read: Dictionary = core.automap.profile()
	if not read.ok: return read
	var selected: String = STOCK_MAP if stock_fallback else read.value.view
	if selected == STOCK_MAP and automap_view.get_meta("provider","") == STOCK_MAP:
		return automap_view.open()
	_opening_automap = true
	var result := _present_map(selected)
	_opening_automap = false
	return result

# Keep the last usable view until the new one's layer and input hold have
# actually been published. A rejected open can have already called windows.open.
func _present_map(selected: String) -> Dictionary:
	var scope: String = core.snapshot().session
	var generation := windows.context_generation
	var previous := automap_view
	var validate := func() -> Dictionary:
		if core.busy() or not core.snapshot().ready or core.snapshot().session != scope:
			return {"ok":false,"kind":"stale_session"}
		return {"ok":true}
	var made: Dictionary = host.controller.providers.automap_views.create(selected)
	var result := made
	if made.ok:
		var candidate: Control = made.view
		candidate.bind(self)
		if is_instance_valid(candidate) and not candidate.is_queued_for_deletion():
			candidate.set_meta("provider",selected)
			host.add_child(candidate)
		result = {"ok":false,"kind":"invalid_view"}
		if is_instance_valid(candidate) and not candidate.is_queued_for_deletion() and generation == windows.context_generation and validate.call().ok:
			automap_view = candidate
			var prepare := func() -> Dictionary:
				var opened: Variant = candidate.open()
				if not opened is Dictionary or not opened.get("ok") is bool:
					return {"ok":false,"kind":"invalid_view"}
				if opened.ok and (not is_instance_valid(candidate) or candidate.is_queued_for_deletion() or not candidate.active()):
					return {"ok":false,"kind":"inactive_view"}
				return opened
			result = windows.present_child("automap",scope,prepare,validate)
			if result.ok:
				previous.queue_free()
				return result
		automap_view = previous
		if is_instance_valid(candidate): candidate.retire(scope)
		if is_instance_valid(candidate): candidate.free()
	if selected == STOCK_MAP or generation != windows.context_generation or not validate.call().ok: return result
	var ready: Dictionary = core.automap.ensure()
	if not ready.ok: return ready
	var prompt := windows.open("automap-view-recovery",scope,{"provider":selected})
	if prompt.kind != "applied": return {"ok":false,"kind":prompt.kind}
	schedule_render()
	return {"ok":false,"kind":"view_unavailable","reason":"Automap replacement failed. Choose built-in view or Cancel."}

func _recover_automap(id: String) -> void:
	if windows.top().get("id") != id or windows.close(id,true).kind != "applied": return
	var result := open_automap(true)
	if not result.ok: message = result.get("reason","Automap unavailable.")
	schedule_render()

var _opening_spellbook := false
var _carried_light: OmniLight3D

func _retire_light(_scope: String) -> void:
	if is_instance_valid(_carried_light): _carried_light.free()

func sync_carried_light() -> void:
	if core.items.light.active.is_empty():
		if is_instance_valid(_carried_light): _carried_light.free()
		return
	if not is_instance_valid(view_camera): return
	var light: Dictionary = core.items.light.presentation()
	if not is_instance_valid(_carried_light):
		_carried_light = OmniLight3D.new()
		_carried_light.name = "CarriedLight"
		_carried_light.light_bake_mode = Light3D.BAKE_DISABLED
		_carried_light.light_specular = 0
		view_camera.add_child(_carried_light)
	_carried_light.light_color = Color.from_string(light.color,Color.WHITE)
	_carried_light.omni_range = light.range
	_carried_light.light_energy = light.energy*((0.85+0.2*cos(Time.get_ticks_msec()*0.0012))/1.25 if light.low else 1.0)
const STOCK_BOOK := "stock.spellbook-v1"
const SpellbookView = preload("res://scripts/ui/spellbook_view.gd")

func open_spellbook(stock_fallback := false) -> Dictionary:
	return _begin_spellbook(stock_fallback,null,{})

## Shared stock/mod inventory entry. ITEM resolves the declared action and
## MAGIC validates the selected source before UI opens the existing selector.
func inventory_use_current(target: Dictionary) -> bool:
	return item_window_current(target,"inventory")

func item_window_current(target: Dictionary, window: String) -> bool:
	var top := windows.top()
	return not target.is_empty() and top.get("window") == window and top.id == target.get("layer") and top.scope == target.get("session") and target.get("render_generation") == host.render_generation and target.get("window_generation") == windows.context_generation

func use_inventory_item(owner: Object, target: Dictionary, stock_fallback := false) -> Dictionary:
	if _opening_spellbook: return {"ok":false,"kind":"opening"}
	if target.has("lantern") or lantern_picker.active() or not inventory_use_current(target):
		return {"ok":false,"kind":"stale_ui","reason":"Select a current Inventory item."}
	_opening_spellbook = true
	var result: Dictionary = core.items.use_item(owner,target,target.get("use_action",""),self)
	if result.ok and result.get("kind") == "choose_lantern":
		if lantern_picker.choose(owner,target,result):
			result = {"ok":true,"kind":"choosing"}
		else: result = {"ok":false,"kind":"unavailable"}
	elif result.ok and result.get("window") == "spellbook":
		result = _open_spellbook(stock_fallback,owner,target)
	elif result.ok:
		_finish_item_use(target,result,false)
	if target.get("portable","") != "" and not target.has("use_action") and result.get("kind") != "choosing":
		var line := preload("res://scripts/ui/portable_light_text.gd").feedback(self,result,target.get("label",""))
		if result.ok:
			result.message = line
			sync_carried_light()
		else: result.reason = line
	_opening_spellbook = false
	return result

func confirm_lantern(sender: Control, epoch: int) -> Dictionary:
	var stale := {"ok":false,"kind":"stale_ui"}
	if sender != lantern_picker or _opening_spellbook: return stale
	var choice: Dictionary = lantern_picker.take_assignment(epoch)
	if choice.is_empty() or not inventory_use_current(choice.target): return stale
	_opening_spellbook = true
	host.controller.providers.creation_art.play_dialog_click(host)
	var result: Dictionary = stale
	if inventory_use_current(choice.target) and lantern_picker.active():
		result = core.items.use_item(choice.owner.get_ref(),choice.target,"refuel",self)
	_opening_spellbook = false
	if result.ok: sync_carried_light()
	return result

func lantern_feedback(result: Dictionary, label := "") -> void:
	if inventory_view == null or not inventory_view.active(): return
	var line := preload("res://scripts/ui/portable_light_text.gd").feedback(self,result,label)
	if inventory_view.has_method("portable_feedback"): inventory_view.portable_feedback(line)
	elif inventory_view.has_method("feedback_message"): inventory_view.feedback_message(line)
	else: message = line

## This entry accepts only the live selector's single current assignment.
## ITEM repeats admission at the mutation boundary, including exact action.
func use_quick_item(sender: Control, epoch: int) -> Dictionary:
	var stale := {"ok":false,"kind":"stale_ui"}
	if sender != quick_use or _opening_spellbook: return stale
	var assignment: Dictionary = quick_use.take_assignment(epoch)
	if assignment.is_empty(): return stale
	var target: Dictionary = assignment.target
	var owner: Object = assignment.owner.get_ref()
	var top := windows.top()
	if not is_instance_valid(owner) or top.get("window") != "magic_item" or top.id != target.layer or top.scope != target.session or target.render_generation != host.render_generation or target.window_generation != windows.context_generation or target.content != core.items.definitions.content_ticket(): return stale
	if target.use_action not in ["enchantment","potion"]: return stale
	_opening_spellbook = true
	var result: Dictionary = core.items.resolve_use(owner,target,target.use_action)
	if result.ok and result.action == target.use_action:
		host.controller.providers.spellbook_art.play(host,"confirm")
		if quick_use.active() and windows.context_generation == target.window_generation and host.render_generation == target.render_generation:
			result = core.items.use_item(owner,target,target.use_action,self)
			if result.ok: _finish_item_use(target,result,true)
		else: result = stale
	elif result.ok: result = stale
	_opening_spellbook = false
	return result

func _finish_item_use(target: Dictionary, result: Dictionary, quick: bool) -> void:
	if target.session != core.gates.session: return
	if quick and quick_use.layer == target.layer: quick_use.close()
	if result.get("kind") in ["star-empty","star-release","oghma","summon-empty","summon-blocked"]:
		var fallback: String = {"star-empty":"There is no soul in the Star.","star-release":"The soul has been released.","oghma":"Open your Character Sheet to distribute your attribute points.","summon-empty":"There are no enemies nearby.","summon-blocked":"There is no room to summon an ally."}[result.kind]
		result.message = _magic_text("feedback."+result.kind,fallback)
		if quick: _choice_notice(target.session,result.kind,result.message)
	if result.get("kind") == "readied":
		if not quick:
			inventory_view.close()
			if character_view.active(): character_view.close()
			action_input.native_handoff()
		if result.automatic: core.casting.automatic_handoff.call_deferred(result.handoff.duplicate(true))
		else: core.casting.feedback(target.actor,result,result.handoff.session)
	elif result.has("cue") and is_instance_valid(local_audio):
		local_audio.play(target.session,"inventory-use-"+target.request,{"classic_id":result.cue},"interface",view_camera.global_position,Callable(),false,1.0,true)

func _begin_spellbook(stock: bool, owner: Object, target: Dictionary) -> Dictionary:
	if _opening_spellbook: return {"ok":false,"kind":"opening"}
	# Capture both at row creation. A covered row expires even if Back and a
	# late callback arrive before the next deferred paint.
	if not target.is_empty() and (target.get("render_generation") != host.render_generation or target.get("window_generation") != windows.context_generation):
		return {"ok":false,"kind":"stale_ui","reason":"Select a current Inventory item."}
	_opening_spellbook = true
	var result := _open_spellbook(stock,owner,target)
	_opening_spellbook = false
	return result

func _book_source(owner: Object, target: Dictionary) -> Dictionary:
	var resolved: Dictionary = core.items.resolve_use(owner,target)
	if not resolved.ok: return resolved
	if resolved.window != "spellbook" or resolved.inventory != "yield":
		return {"ok":false,"kind":"unsupported_use","reason":"This item action has no available view."}
	if target.get("template",resolved.template) != resolved.template:
		return {"ok":false,"kind":"stale_item","reason":"The selected spellbook has changed."}
	var allowed: Dictionary = core.magic.physical_book_access(target.session,target.actor,resolved.template)
	return resolved if allowed.ok else allowed

func _open_spellbook(stock_fallback: bool, owner: Object, target: Dictionary) -> Dictionary:
	var top := windows.top()
	var scope: String = core.snapshot().session
	var generation := windows.context_generation
	var paint: int = host.render_generation
	if not target.is_empty() and (top.get("window") != "inventory" or top.id != target.get("layer") or top.scope != target.get("session")):
		return {"ok":false,"kind":"stale_ui","reason":"The original inventory is no longer open."}
	if spellbook_view.active() or core.magic.definitions == null: return {"ok":false,"kind":"unavailable","reason":"Magic selector is unavailable."}
	if target.is_empty() and not top.is_empty() and top.get("window") != "character-sheet":
		return {"ok":false,"kind":"busy","reason":"Close the current menu before opening the Spellbook."}
	var source := {}
	if not target.is_empty():
		var resolved := _book_source(owner,target)
		if not resolved.ok: return resolved
		source = {"layer":top.id,"session":scope,"actor":target.actor,"context":target.context,
			"inventory":target.inventory.duplicate(true),"id":target.id.duplicate(true),
			"item_revision":target.item_revision,"template":resolved.template}
	var validate := func() -> Dictionary:
		if core.busy() or not core.snapshot().ready or core.snapshot().session != scope:
			return {"ok":false,"kind":"stale_session"}
		if not source.is_empty() and paint != host.render_generation: return {"ok":false,"kind":"stale_ui"}
		return {"ok":true} if source.is_empty() else _book_source(owner,source)
	var read: Dictionary = core.magic.definitions.query("ui.spellbook","profiles","default")
	if not read.ok: return read
	var selected: String = STOCK_BOOK if stock_fallback else read.record.value.view
	var previous := spellbook_view
	# A replacement gets a fresh instance. Keep the inactive prior view until
	# the candidate has actually opened, including its synchronous callbacks.
	if selected != STOCK_BOOK or previous.get_meta("provider","") != selected:
		var made: Dictionary = host.controller.providers.spellbook_views.create(selected)
		if not made.ok:
			if selected == STOCK_BOOK: return made
			return _offer_spellbook(selected,scope,generation,source,validate)
		made.view.bind(self)
		if not is_instance_valid(made.view): return _offer_spellbook(selected,scope,generation,source,validate)
		made.view.set_meta("provider",selected)
		host.add_child(made.view)
		var checked: Dictionary = validate.call()
		if generation != windows.context_generation or not checked.ok:
			made.view.free()
			return checked if not checked.ok else {"ok":false,"kind":"stale_ui"}
		spellbook_view = made.view
	if selected == STOCK_BOOK: spellbook_view.built_in = stock_fallback
	var prepare := func() -> Dictionary:
		var result: Dictionary = spellbook_view.open()
		if result.get("ok",false) and (not is_instance_valid(spellbook_view) or spellbook_view.is_queued_for_deletion() or not spellbook_view.active()):
			return {"ok":false,"kind":"inactive_view"}
		return result
	# The first menu gate fires before the window is published. Only a
	# direct, pausing spellbook can retain an existing player-held bow.
	var keep_draw: bool = top.is_empty() and not windows.no_ui_pause and core.player_combat.held_bow()
	if keep_draw: action_input.suspend_book_attack()
	var opened := windows.present_child("spellbook",scope,prepare,validate)
	if keep_draw: action_input.bind_book_attack(windows.top().id if opened.ok else "")
	if opened.ok:
		if previous != spellbook_view: previous.queue_free()
		if spellbook_view is SpellbookView: spellbook_view.presented()
		return opened
	var failed := spellbook_view
	spellbook_view = previous
	if is_instance_valid(failed): failed.retire(scope)
	if is_instance_valid(failed) and failed != previous: failed.free()
	if selected == STOCK_BOOK or generation != windows.context_generation: return opened
	return _offer_spellbook(selected,scope,generation,source,validate)

func _offer_spellbook(provider: String, scope: String, generation: int, source: Dictionary, validate: Callable) -> Dictionary:
	if generation != windows.context_generation: return {"ok":false,"kind":"stale_ui"}
	var checked: Dictionary = validate.call()
	if not checked.ok: return checked
	# A missing knowledge definition or owner refusal cannot be repaired by UI.
	var available: Dictionary = core.magic.browse(scope,core.player_actor)
	if not available.ok: return available
	var data := {"provider":provider,"item_use":source}
	if source.is_empty(): data.parent = windows.top().get("id","")
	var offered := _spellbook_prompt("spellbook-view-recovery",scope,data,validate)
	if not offered.ok: return offered
	return {"ok":false,"kind":"view_unavailable","reason":"Spellbook view failed (%s). Choose built-in view or Cancel." % provider}

func _spellbook_prompt(window: String, scope: String, data: Dictionary, validate: Callable) -> Dictionary:
	var prepare := func() -> Dictionary:
		return {"ok":windows.open(window,scope,data).get("kind") == "applied"}
	return windows.present_child(window,scope,prepare,validate)

func _recover_spellbook(id: String) -> void:
	var layer := windows.top()
	if _opening_spellbook or layer.get("id") != id or layer.window != "spellbook-view-recovery": return
	_opening_spellbook = true
	var generation := windows.context_generation
	var closed := windows.close(layer.id,true)
	if closed.kind == "applied" and generation+1 == windows.context_generation and layer.scope == core.snapshot().session:
		_retry_spellbook(layer)
	_opening_spellbook = false
	schedule_render()

func _retry_spellbook(layer: Dictionary) -> void:
	var target: Dictionary = layer.data.item_use
	var origin := windows.top()
	if origin.get("id","") != target.get("layer",layer.data.get("parent","")): return
	var owner: Object
	if not target.is_empty():
		var binding: Dictionary = core.interactions.player_inventory_context(layer.scope,target.actor)
		if binding.ok: owner = binding.requester.get_ref()
	var outcome := _open_spellbook(true,owner,target)
	if outcome.ok or core.busy() or layer.scope != core.snapshot().session or origin.get("id") != windows.top().get("id"): return
	var reason: String = outcome.get("reason","The selected spellbook is no longer available.")
	if not target.is_empty() and inventory_view.has_method("feedback_message"):
		inventory_view.feedback_message(reason)
	elif origin.is_empty():
		core.diagnostic.emit(reason)
		recovery.notify(layer.scope,"session.unavailable","spellbook",recovery.label("spellbook","Spellbook is unavailable."))
	else:
		var scope: String = layer.scope
		_spellbook_prompt("message",scope,{"text":reason},func() -> Dictionary:
			return {"ok":not core.busy() and core.snapshot().ready and core.snapshot().session == scope})

func open_character(stock_fallback := false) -> Dictionary:
	if character_view.active() or not windows.top().is_empty(): return {"ok":false,"kind":"busy"}
	var read: Dictionary = core.actors.definitions.query("ui.character","profiles","default")
	if not read.ok: return read
	var selected: String = "stock.character-v1" if stock_fallback else read.record.value.view
	if character_view.get_meta("provider","") != selected:
		var made: Dictionary = host.controller.providers.character_views.create(selected)
		if not made.ok:
			var recovery: Dictionary = windows.open("character-view-recovery",core.snapshot().session,{"provider":selected})
			if recovery.kind != "applied": return {"ok":false,"reason":"Character Sheet view is unavailable."}
			return {"ok":false,"reason":"Character Sheet replacement failed. Choose built-in view or Cancel."}
		made.view.bind(self); made.view.set_meta("provider",selected); host.add_child(made.view)
		character_view.free(); character_view = made.view
	return character_view.open()
func open_vitals() -> Dictionary:
	vitals_view.open_details()
	return {"ok":windows.top().get("window") == "vitals_details"}

var _status_failed_provider := ""
func open_status(stock_fallback := false) -> Dictionary:
	if status_view.active() or not windows.top().is_empty(): return {"ok":false,"kind":"busy"}
	if core.actors.definitions == null: return {"ok":false,"kind":"unavailable"}
	var read: Dictionary = core.actors.definitions.query("ui.status","profiles","default")
	if not read.ok: return read
	var selected: String = "stock.status-v1" if stock_fallback else read.record.value.view
	# Only the optional stock shortcut consults disclosure. Recovery and
	# the Status button in Details always go directly to the messages.
	if selected == "stock.status-v1" and not stock_fallback and read.record.value.get("details_first",false):
		if vitals_view.has_disclosed_effects(): return open_vitals()
	if status_view.get_meta("provider","") != selected:
		var created: Dictionary = host.controller.providers.status_views.create(selected)
		if not created.ok:
			_status_failed_provider = selected
			windows.open("status-view-recovery",core.snapshot().session,{"required_choice":true})
			return {"ok":false,"reason":"The selected Status view failed. Recovery controls are available."}
		created.view.bind(self); created.view.set_meta("provider",selected)
		host.add_child(created.view); status_view.free(); status_view = created.view
	_status_failed_provider = ""
	return status_view.open()
var _rest_failed_provider := ""
func open_rest(stock_fallback := false) -> Dictionary:
	var read: Dictionary = core.actors.definitions.query("time.rest","policies","dungeon")
	if not read.ok: return read
	var selected: String = "stock.rest-v1" if stock_fallback else read.record.value.view
	if rest_view.get_meta("provider","") != selected:
		if rest_view.active(): return {"ok":false,"kind":"busy"}
		var created: Dictionary = host.controller.providers.rest_views.create(selected)
		if not created.ok:
			_rest_failed_provider = selected
			windows.open("rest-view-recovery",core.snapshot().session,{"required_choice":true})
			return {"ok":false,"reason":"The selected rest view failed. Use the available recovery controls."}
		created.view.bind(self); created.view.set_meta("provider",selected)
		host.add_child(created.view); rest_view.free(); rest_view = created.view
	_rest_failed_provider = ""
	return rest_view.open()
var _disclosure_request := {}
var _disclosure_timer: SceneTreeTimer
var _native_reveal_scope := ""

func m2_walking() -> bool:
	return core.provider.has_method("fresh_active") and core.provider.fresh_active()

var _arrival_layer: CanvasLayer
var _arrival_cover: ColorRect
var _travel_label: Label

## Keep the scene covered behind recovery and quit, with a usable pointer.
func cover_travel(loading: bool) -> void:
	_arrival_layer.layer = 110 if loading else -1
	view.cover_travel(loading)

func travel_progress(value: String, ink: String) -> void:
	if not is_instance_valid(_travel_label):
		_travel_label = Label.new()
		_arrival_cover.add_child(_travel_label)
		_travel_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_travel_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_travel_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_arrival_cover.resized.connect(_fit_travel_progress)
		_fit_travel_progress()
	_travel_label.text = place_map.letters(_travel_label,value)
	_travel_label.add_theme_color_override("font_color",Color(ink))

func _fit_travel_progress() -> void:
	var area := _arrival_cover.size
	var factor := maxf(1.0,minf(area.x/320.0,area.y/200.0))
	_travel_label.size = area/factor
	_travel_label.scale = Vector2.ONE*factor

func clear_travel_progress() -> void:
	if not is_instance_valid(_travel_label): return
	_arrival_cover.resized.disconnect(_fit_travel_progress)
	_travel_label.free()
	_travel_label = null

func travel_arrival(scope: String) -> bool:
	if core.travel.phase()!="presentation": return false
	return _exterior_arrival(scope)

func quest_arrival(ticket: Dictionary) -> bool:
	if not core.crossing_current(ticket) or core.world.crossing.placement_cause()!="scripted": return false
	return _exterior_arrival(ticket.scope) and core.timed_effects.career.refresh_environment().ok

func _exterior_arrival(scope: String) -> bool:
	if scope!=core.gates.session or not core.climate.establish(scope): return false
	var lighting: Node = core.provider._lighting
	if not is_instance_valid(lighting) or not lighting.has_method("apply"): return false
	if not _prepare_gameplay_view().ok: return false
	lighting.apply(core.climate.view,true)
	if not lighting.get_node("Immersion").snap(): return false
	environment_audio.refresh(true)
	core.civilians.arrival(scope)
	interaction_targets.synchronize()
	corpse_visuals.synchronize()
	return true
var greeting: Control
var dungeon_message: Control
var _staged_question: Control
var talk_view: Control

func show_greeting(ticket: Dictionary, text: String) -> void:
	begin_crossing()
	_arrival_cover.color = Color.TRANSPARENT
	greeting = preload("res://scripts/ui/shop_greeting.gd").new()
	_arrival_layer.add_child(greeting)
	greeting.open(self,ticket,text)

func cover_greeting() -> void:
	action_input.native_handoff()
	if is_instance_valid(greeting):
		greeting.hide()
		greeting.queue_free()
	greeting = null
	_arrival_cover.color = Color.BLACK

func begin_crossing() -> void:
	action_input.native_handoff()
	player_combat_input.reset()
	view.clear_pending()
	_arrival_layer = CanvasLayer.new()
	_arrival_layer.layer = 110
	_arrival_cover = ColorRect.new()
	_arrival_cover.color = Color.BLACK
	_arrival_layer.add_child(_arrival_cover)
	host.add_child(_arrival_layer)
	_arrival_cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func present_arrival(ticket: Dictionary, kind: String, layout: Dictionary) -> Dictionary:
	if not core.crossing_current(ticket): return {"ok":false}
	var prepared: Dictionary = core.provider.arrival_lighting(ticket.scope,kind,layout)
	if not prepared.ok: return prepared
	prepared = _prepare_gameplay_view()
	if not prepared.ok: return prepared
	interaction_targets.synchronize()
	corpse_visuals.synchronize()
	var people: Dictionary = core.placed_people.arrive(layout,kind)
	if not people.ok: return people
	if kind=="exterior": core.civilians.arrival(ticket.scope)
	# announce_visit already delivered the prepared appearance to enemy_visuals.
	if kind == "dungeon": _prepare_combat_media(ticket.scope)
	return {"ok":true}

func reveal_arrival(seconds: float, ready: Callable) -> bool:
	# Do not charge the first process delta (geometry and owner work) to
	# the visible transition. Presentation uses its own unscaled clock.
	var cover := _arrival_cover
	var start := Time.get_ticks_usec()
	while is_instance_valid(cover) and cover == _arrival_cover:
		# A lost destination must never be exposed by the next fade frame.
		if not ready.call():
			cover.color = Color.BLACK
			return false
		var elapsed := (Time.get_ticks_usec()-start)*0.000001
		if elapsed >= seconds:
			cover.color.a = 0.0
			return true
		cover.color.a = 1.0-elapsed/seconds
		await host.get_tree().process_frame
	return false

func end_crossing(feedback: String) -> void:
	view.cover_travel(false)
	clear_travel_progress()
	if is_instance_valid(_arrival_layer): _arrival_layer.free()
	_arrival_layer = null
	greeting = null
	_arrival_cover = null
	action_input.native_handoff()
	view.clear_pending()
	if not feedback.is_empty(): recovery.notify(core.gates.session,"interaction.blocked","crossing",feedback)

func crossing_recovery() -> void:
	_arrival_cover.color = Color.BLACK
	# Preserve the CORE hold. The only allowed handoff here is explicit
	# replacement of this unusable session. Never resume partial owner state.
	var panel := VBoxContainer.new()
	var center := CenterContainer.new()
	_arrival_cover.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.add_child(panel)
	var text := Label.new()
	text.text = recovery.label("arrival_failed","Location unavailable. Load a saved game from the title screen.")
	panel.add_child(text)
	var button := Button.new()
	button.text = recovery.label("arrival_title","Discard unsaved progress and return to title")
	button.pressed.connect(func(): core.world.crossing.return_to_title(),CONNECT_DEFERRED)
	panel.add_child(button)
	button.grab_focus()

func prepare_fresh_entry(owner: Object, ticket: Dictionary, actor: String, layout: Dictionary, appearance: RefCounted) -> Dictionary:
	if not core.fresh_entry_current(owner,ticket) or not core.world.projection(ticket.scope).get("ok",false) or not placement.placement_ready(layout,ticket.scope) or not ground.reason.is_empty(): return {"ok":false,"reason":"Actual fresh WORLD, MOVE and runtime readiness required."}
	if not vitals_view.bind(ticket.scope,actor) or not gameplay_hud.bind(ticket.scope): return {"ok":false,"reason":"Required fresh HUD unavailable."}
	vitals_view.visible = false
	action_input.native_handoff()
	player_combat_input.reset()
	view.clear_pending()
	host.get_viewport().gui_release_focus()
	for identity in _ui_controller_down: _ui_controller_down[identity].consumed = true
	var result := _prepare_gameplay_view()
	if not result.ok or not core.fresh_entry_current(owner,ticket): return {"ok":false,"reason":"Required fresh presentation unavailable."}
	if is_instance_valid(enemy_visuals):
		enemy_visuals.synchronize(ticket,appearance); enemy_visuals.render()
		if not enemy_visuals.failures.is_empty(): return {"ok":false,"reason":"Required fresh enemy art unavailable."}
		_prepare_combat_media(ticket.scope)
	_native_reveal_scope = ticket.scope
	return {"ok":true}

func _prepare_gameplay_view() -> Dictionary:
	var mechanisms: Node = dungeon_assembly.mechanism_owner()
	if mechanisms != null and mechanisms.motion_provider != null and (ground.mechanisms.provider == null or ground.mechanisms.provider.get_ref() != mechanisms.motion_provider):
		var bound: Dictionary = ground.bind_mechanism(mechanisms.motion_provider,"source-mechanism-motion",mechanisms.motion_provider.policy_id)
		if not bound.ok: return bound
	if mechanisms != null and not mechanisms.cue.is_connected(_mechanism_cue): mechanisms.cue.connect(_mechanism_cue)
	if mechanisms != null and not mechanisms.status.is_connected(_mechanism_status): mechanisms.status.connect(_mechanism_status)
	view.place_origin(ground.placement_view_position(placement.snapshot()))
	view_camera.reset_physics_interpolation()
	var composition: Node = host.controller.providers.get("view_composition")
	if is_instance_valid(composition):
		if composition.world == null:
			var composed: Dictionary = composition.recover_saved()
			if not composed.ok: return {"ok":false,"reason":"Required view target is unavailable."}
		composition.reset_temporal()
	return {"ok":true}

func _mechanism_cue(key: String, kind: String, point: Vector3) -> void:
	var mechanisms: Node = dungeon_assembly.mechanism_owner()
	if mechanisms == null: return
	var cue: Dictionary = mechanisms.audio_projection(key,kind)
	if cue.ok and (cue.sound is Dictionary or int(cue.sound) > 0):
		var session: String = core.snapshot().session
		var source := "mechanism-"+key+"-"+str(cue.revision)+"-"+kind
		var weak: WeakRef = weakref(mechanisms)
		var anchor := func() -> Dictionary:
			var owner: Node = weak.get_ref()
			return owner.audio_anchor(key,session,source) if is_instance_valid(owner) else {}
		local_audio.play(session,source,cue.sound,"door",point,anchor)
func _mechanism_status(key: String, text: String) -> void:
	var mechanisms: Node = dungeon_assembly.mechanism_owner()
	if mechanisms != null and mechanisms.live(): gameplay_hud.notify(core.snapshot().session,{"key":"mechanism.status","context":key,"text":text})

func native_gameplay_view() -> bool:
	var state := core.snapshot()
	return state.ready and not core.busy() and state.session == _native_reveal_scope and windows.top().is_empty() and quit_phase.is_empty() and not action_input.disconnect_pending()

func show_native_loaded(result: Dictionary) -> void:
	gameplay_hud.notify(result.session,{"key":"session.loaded","context":str(result.id),"text":save_text("result.loaded","Game loaded.")})

func begin_load_disclosure(ticket: Dictionary, consequences: Array) -> void:
	if _disclosure_request == ticket: return
	_end_disclosure()
	_disclosure_request = ticket.duplicate(true)
	var characters := 0
	for value: Dictionary in consequences: characters += value.text.length()
	# Presentation reading interval only, never a preflight timeout or an owner
	# acknowledgement. Cancel remains first; Continue may shorten this interval.
	await host.get_tree().process_frame
	if _disclosure_request != ticket: return
	_disclosure_timer = host.get_tree().create_timer(clampf(float(characters)/55.0,4.0,30.0))
	_disclosure_timer.timeout.connect(_disclosure_elapsed,CONNECT_ONE_SHOT)

func _end_disclosure() -> void:
	if _disclosure_timer != null and _disclosure_timer.timeout.is_connected(_disclosure_elapsed):
		_disclosure_timer.timeout.disconnect(_disclosure_elapsed)
	_disclosure_timer = null
	_disclosure_request = {}

func _disclosure_elapsed() -> void:
	var ticket := _disclosure_request
	_end_disclosure()
	if quit_phase.is_empty() and core.busy() and core.ticket() == ticket and core.snapshot().phase == "disclosure": core.continue_disclosure(ticket)
var _npc_preferences_loaded := false
var _world_preset_ticket := -1
var _attack_recovery_hold := 0
var _attack_recovery_packet := {}
var player_combat_input: RefCounted
var arrow_visuals: Node3D
var corpse_visuals: Node3D
var interaction_targets: Node3D
var enemy_visuals: Node3D
var first_person_visuals: Control
var local_audio: Node3D
var spell_presentation: Node3D
var utility_presentation: Node3D
var _magic_choice_layer := ""

func presentation_frame_ready() -> bool:
	for root: Node in [view_camera,interaction_targets,local_audio,arrow_visuals,enemy_visuals,corpse_visuals,spell_presentation,utility_presentation,combat_feedback]:
		if not is_instance_valid(root) or not root.is_inside_tree(): return false
	return true

## These roots are independent of LOC and of each other. Camera children
## (including held light) inherit the corrected eye. Preserve playback time.
func translate_presentation(delta: Vector3, offset: Vector3) -> void:
	for root: Node3D in [interaction_targets,arrow_visuals,enemy_visuals,corpse_visuals,spell_presentation,utility_presentation,combat_feedback]:
		for child: Node in root.get_children():
			if child is Node3D:
				child.global_position += delta
				child.force_update_transform()
				child.reset_physics_interpolation()
	for cue: Dictionary in spell_presentation.pending_audio: cue.point += delta
	for subject: Dictionary in utility_presentation._subjects: subject.position += delta
	for voice: Dictionary in local_audio.voices.values():
		if voice.node is AudioStreamPlayer3D:
			voice.point += delta
			voice.node.global_position = voice.point
			voice.node.reset_physics_interpolation()
	if is_instance_valid(movement_audio): movement_audio.placement_serial = placement.placement_serial()
	var light: Node = core.provider._lighting
	if is_instance_valid(light) and light.has_method("update_anchor"):
		light.position = offset
		light.reset_physics_interpolation()
	elif is_instance_valid(light) and light.has_node("Openings"):
		light.get_node("Openings").global_position = offset
		light.get_node("Openings").reset_physics_interpolation()
	view.committed_eye += delta
	view_camera.global_position += delta
	view_camera.reset_physics_interpolation()

## Only committed paid choices are offered here. Owner operation IDs, never
## row indexes, fence stale controls. The required layer owns UI suspension.
func sync_magic_choices() -> void:
	if not core.snapshot().ready or core.busy() or core.player_actor.is_empty(): return
	var read: Dictionary = core.health_effects.counter.choice_projection(core.snapshot().session,core.player_actor)
	if core.world.crossing.busy(): return
	var recall_choice: Dictionary = core.recall.choice_projection()
	var object_choice: Dictionary = core.object_spells.choice_projection()
	if not read.ok or not object_choice.ok or (read.get("operation","").is_empty() and not recall_choice.get("active",false) and not object_choice.get("active",false)): return
	if not _magic_choice_layer.is_empty():
		if windows.layers().any(func(l: Dictionary): return l.id == _magic_choice_layer): return
		_magic_choice_layer = ""
	var data := {"required_choice":true,"kind":"dispel","operation":read.operation,"choices":read.choices} if not read.operation.is_empty() else {"required_choice":true,"kind":"recall","token":recall_choice.token,"anchor":recall_choice.anchor}
	if read.operation.is_empty() and not recall_choice.get("active",false): data = object_choice.merged({"required_choice":true},true)
	var opened: Dictionary = windows.open("magic-choice",core.snapshot().session,data)
	if opened.kind == "applied": _magic_choice_layer = opened.id; schedule_render()

func _magic_text(key: String, fallback: String, values := {}) -> String:
	return preload("res://scripts/ui/spellbook_text.gd").text(core.magic.definitions,host.controller.providers.presentation.locale,key,fallback,values)
func summoned_duration(remaining_ms: int) -> String:
	if remaining_ms < 60000: return _magic_text("create.soon","less than a minute")
	var minutes := (remaining_ms+59999)/60000
	return _magic_text("create.minute","1 minute") if minutes == 1 else _magic_text("create.minutes","{count:string:plain} minutes",{"count":str(minutes)})

func _choice_notice(session: String, kind: String, text: String) -> void:
	if not text.is_empty(): gameplay_hud.notify(session,{"key":"magic.choice","context":kind,"text":text})

func _recall_resolved(session: String, result: Dictionary) -> void:
	if result.get("reason") != "cancelled":
		_choice_notice(session,result.feedback,_magic_text("recall."+result.feedback,"Recall unavailable."))

func respond_magic_choice(top: Dictionary, selected: String) -> Dictionary:
	if windows.top().get("id") != top.get("id"): return {"ok":false,"reason":"This choice is no longer current."}
	if top.data.kind in ["identify","create-item","door"]: return respond_object_choice(top,[] if selected.is_empty() else [selected],selected.is_empty())
	var counter: RefCounted = core.health_effects.counter
	var r: Dictionary
	if top.data.kind == "recall": r = core.recall.choose(top.data.token,"cancel" if selected.is_empty() else selected)
	else: r = counter.cancel(top.scope,core.player_actor,top.data.operation) if selected.is_empty() else counter.choose(top.scope,core.player_actor,top.data.operation,selected)
	if r.ok or (top.data.kind == "recall" and not core.recall.choice_projection().get("active",false)):
		windows.close(top.id,true); _magic_choice_layer = ""; action_input.native_handoff()
		if top.data.kind == "recall":
			if r.get("kind") == "pending":
				schedule_render()
				return r
			var outcome: String = r.get("feedback",r.get("kind",""))
			message = "" if selected.is_empty() else _magic_text("recall."+outcome,r.get("reason","Recall unavailable."))
			_choice_notice(top.scope,outcome,message)
		else:
			message = ""
			if r.kind in ["chance-failed","dispelled"]:
				var line := _magic_text("dispel.failed","Dispel magic failed...") if r.kind == "chance-failed" else _magic_text("dispel.success","Dispel magic was a success...")
				_choice_notice(top.scope,r.kind,line)
	else: windows.update_data(top.id,{"notice":r.get("reason","The selection is unavailable.")})
	schedule_render()
	return r
func respond_object_choice(top: Dictionary, selected: Array, cancel := false) -> Dictionary:
	if windows.top().get("id") != top.get("id"): return {"ok":false,"reason":"This choice is no longer current."}
	var result: Dictionary = core.object_spells.cancel(top.data.token) if cancel else core.object_spells.choose(top.data.token,selected)
	if result.ok or not core.object_spells.choice_projection().get("active",false):
		windows.close(top.id,true); _magic_choice_layer = ""; action_input.native_handoff()
		message = "" if cancel else result.get("reason",result.get("kind","Complete"))
		sync_magic_choices()
		if result.get("kind") == "identified":
			message = _magic_text("identify.result","{identified:string:plain} out of {attempted:string:plain} identified.",{"identified":str(result.identified),"attempted":str(result.attempted)})
			if windows.top().get("data",{}).get("kind") == "identify": windows.update_data(windows.top().id,{"notice":message})
			else: _choice_notice(top.scope,"identified",message)
		elif result.ok and result.get("kind") == "created":
			message = ""
			for row: Dictionary in top.data.choices:
				if selected != [row.id]: continue
				var remaining := maxi(0,int(result.expiry)-int(core.calendar.query().timestamp))
				var duration := summoned_duration(remaining)
				_choice_notice(top.scope,"created-"+core.items._id_key(result.item),_magic_text("create.result","You have created {item:string:plain}. It will vanish in {time:string:plain}.",{"item":row.label,"time":duration}))
				break
		elif top.data.kind == "door" and not cancel:
			if result.has("prepared_action"): message = gameplay_hud.door_text(result.prepared_action,result.kind,message)
			_choice_notice(top.scope,"door",message)
	else:
		var current: Dictionary = core.object_spells.choice_projection()
		windows.update_data(top.id,current.merged({"notice":result.get("reason","This operation needs recovery.")},true))
	schedule_render()
	return result

func render_magic_choice(top: Dictionary) -> void:
	if top.data.kind in ["identify","create-item","door"]:
		render_object_choice(top); return
	if top.data.kind == "recall":
		host.label(_magic_text("recall.title","Recall"),24)
		host.label(_magic_text("recall.prompt","Do you want to Teleport or Set an Anchor? Canceling will not restore your spell points."))
		if top.data.anchor.is_empty(): host.label(_magic_text("recall.empty","No anchor is set."))
		if top.data.has("notice"): host.label(top.data.notice)
		host.button(_magic_text("recall.set","Set Anchor"),func(): respond_magic_choice(top,"anchor"))
		host.button(_magic_text("recall.teleport","Teleport"),func(): respond_magic_choice(top,"teleport"))
		host.button(_magic_text("labels.cancel","Cancel"),func(): respond_magic_choice(top,""))
		return
	host.label(_magic_text("dispel.title","Dispel Magic"),24)
	host.label(_magic_text("dispel.prompt","Choose a spell to dispel. Your own spells need no roll. Canceling will not restore your spell points."))
	if top.data.choices.is_empty(): host.label(_magic_text("dispel.empty","No eligible active spells."))
	if top.data.has("notice"): host.label(top.data.notice)
	var scroll := ScrollContainer.new(); scroll.custom_minimum_size = Vector2(320,200); scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var choices := VBoxContainer.new(); choices.size_flags_horizontal = Control.SIZE_EXPAND_FILL; scroll.add_child(choices); host.panel.add_child(scroll)
	for row: Dictionary in top.data.choices:
		var button := Button.new(); button.text = row.label; choices.add_child(button)
		button.pressed.connect(func(): respond_magic_choice(top,row.id))
	host.button(_magic_text("labels.cancel","Cancel"),func(): respond_magic_choice(top,""))
func render_object_choice(top: Dictionary) -> void:
	var kind: String = top.data.kind
	host.label(_magic_text("identify.title","Identify") if kind == "identify" else _magic_text("create.title","Create Item") if kind == "create-item" else "Prepared door magic",24)
	if kind == "identify":
		var cost := int(top.data.get("cost",0))
		var available := int(top.data.get("available",0))
		if top.data.has("batch_limit"):
			host.label(_magic_text("identify.limit","Choose up to {limit:string:plain} items. Chance applies to each item.",{"limit":str(top.data.batch_limit)}))
		host.label(_magic_text("identify.funds","{cost:string:plain} per batch. You have {available:string:plain} magicka.",{"cost":str(cost),"available":str(available)}))
		if cost > available and not top.data.get("pending",false): host.label(_magic_text("identify.short","Insufficient magicka for this batch."))
	else: host.label(_magic_text("create.prompt","Choose one temporary item. Canceling will not restore your spell points.") if kind == "create-item" else "Choose one prepared spell for this door. Cancel preserves both preparations.")
	if top.data.has("notice"): host.label(top.data.notice)
	if top.data.get("pending",false) and kind != "door":
		host.button(_magic_text("labels.retry","Try again"),func(): respond_object_choice(top,top.data.selection))
	else:
		var scroll := ScrollContainer.new(); scroll.custom_minimum_size = Vector2(320,200); scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var rows := VBoxContainer.new(); rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL; scroll.add_child(rows); host.panel.add_child(scroll)
		var selected := {}
		for id: String in top.data.get("draft",[]): selected[id] = true
		for row: Dictionary in top.data.choices:
			if kind == "identify":
				var box := CheckBox.new(); box.text = row.label; box.set_meta("item_id",row.id); rows.add_child(box)
				box.button_pressed = selected.has(row.id)
				box.toggled.connect(func(enabled: bool):
					if enabled: selected[row.id] = true
					else: selected.erase(row.id)
					windows.update_data(top.id,{"draft":selected.keys()}))
			else:
				var button := Button.new(); button.text = row.label; button.set_meta("choice_id",row.id); rows.add_child(button)
				button.pressed.connect(func(): respond_object_choice(top,[row.id]))
		if top.data.choices.is_empty(): host.label(_magic_text("identify.empty","No eligible carried items.") if kind == "identify" else _magic_text("create.empty","No choices available.") if kind == "create-item" else "No choices available.")
		if kind == "identify": host.button(_magic_text("identify.submit","Identify selected"),func(): respond_object_choice(top,selected.keys()))
	host.button("Cancel" if kind == "door" else _magic_text("labels.cancel","Cancel"),func(): respond_object_choice(top,[],true))
var combat_feedback: Node3D
var _player_recovery_packet := {}
var _player_recovery_hold := 0
var _enemy_spell_recovery_packet := {}

## Mode/entry providers bind an actual admitted actor inventory. This creates
## no possessions and grants no broader access to remote collections.
func bind_inventory(requester: Object, context: Dictionary) -> Dictionary:
	if windows.layers().any(func(entry: Dictionary): return entry.window in ["inventory","inventory-quantity"]): return {"ok":false,"kind":"inventory_context_busy"}
	var read: Dictionary = core.items.definitions.query("item.equipment","profiles","stock-view")
	if not read.ok: return read
	var created: Dictionary = host.controller.providers.inventory_views.create(read.record.value.provider,self)
	if not created.ok: return created
	var candidate: RefCounted = created.view
	var bound: Variant = candidate.bind(requester,context)
	if not bound is Dictionary or typeof(bound.get("ok")) != TYPE_BOOL:
		candidate.dispose()
		return {"ok":false,"kind":"inventory_view_failure"}
	if not bound.ok:
		candidate.dispose()
		return bound
	if inventory_view != null: inventory_view.dispose()
	inventory_view = candidate
	core.interactions.bind_player(requester,context)
	return {"ok":true}

func open_inventory() -> Dictionary:
	if inventory_view == null: return {"ok":false,"kind":"unavailable","reason":"An admitted actor inventory is unavailable."}
	var result: Variant = inventory_view.open()
	return result if result is Dictionary and typeof(result.get("ok")) == TYPE_BOOL else {"ok":false,"kind":"inventory_view_failure"}

func validate_native_ui() -> Dictionary:
	var read: Dictionary = core.items.definitions.query("item.equipment","profiles","stock-view")
	if not read.ok: return read
	var candidate: Dictionary = host.controller.providers.inventory_views.create_native(read.record.value.provider,self)
	if not candidate.ok: return candidate
	candidate.view.dispose()
	return {"ok":true}

func stage_quest_prompt(packet: Dictionary, plan: Dictionary) -> bool:
	if not core.completion.participant_current(core.provider,packet,"ui") or is_instance_valid(_staged_question): return false
	var top := windows.top()
	if not top.get("data",{}).get("authored",false) or not _prompt_owners.has(top.id): return false
	_staged_question = preload("res://scripts/ui/dungeon_message.gd").new()
	host.add_child(_staged_question)
	return _staged_question.stage_native(self,top,_prompt_owners[top.id],plan)

func _question_ready(scope: String) -> bool:
	var messages = core.quests.messages
	if messages.active==0: return not is_instance_valid(_staged_question)
	if not is_instance_valid(_staged_question): return false
	var ticket: Dictionary = _staged_question.layer
	return ticket.scope==scope and ticket.id==messages.pending[messages.active].prompt and windows.settled_prompt(ticket.id) and _staged_question.bound_context==windows.context_generation and _prompt_owners.get(ticket.id)==messages.respond

func prepare_native_ui(owner: Object, packet: Dictionary, context: Dictionary) -> Dictionary:
	if not core.completion.participant_current(owner,packet,"ui"): return {"ok":false}
	if save_picker != null:
		var retired: Dictionary = save_picker.prepare_native(owner,packet)
		if not retired.ok: return retired
	var read: Dictionary = core.items.definitions.query("item.equipment","profiles","stock-view")
	if not read.ok: return read
	var made: Dictionary = host.controller.providers.inventory_views.create_native(read.record.value.provider,self)
	if not made.ok: return made
	var candidate: RefCounted = made.view
	var bound: Variant = candidate.bind_native(owner,context,packet)
	if not bound is Dictionary or typeof(bound.get("ok")) != TYPE_BOOL or not bound.ok or not core.completion.participant_current(owner,packet,"ui"):
		candidate.dispose(); return {"ok":false,"reason":"Native inventory preparation failed."}
	if inventory_view != null: inventory_view.dispose()
	inventory_view = candidate
	core.interactions.bind_player(owner,context)
	if not vitals_view.bind(packet.ticket.scope,context.actor) or not gameplay_hud.bind(packet.ticket.scope): return {"ok":false,"reason":"Required restored HUD unavailable."}
	vitals_view.visible = false
	interaction_targets.synchronize()
	if not core.quests.messages.prepare_native(packet): return {"ok":false,"reason":"Required quest presentation could not be restored."}
	return {"ok":core.completion.attest(self,packet)}

func prepare_native_input(owner: Object, packet: Dictionary) -> Dictionary:
	if not core.completion.participant_current(owner,packet,"input"): return {"ok":false}
	action_input.native_handoff()
	player_combat_input.reset()
	view.clear_pending()
	if windows.top().is_empty(): host.get_viewport().gui_release_focus()
	for identity in _ui_controller_down: _ui_controller_down[identity].consumed = true
	return {"ok":core.completion.attest(self,packet)}

func prepare_native_presentation(owner: Object, packet: Dictionary) -> Dictionary:
	if not core.completion.participant_current(owner,packet,"presentation"): return {"ok":false}
	var layout: Dictionary = core.world.native_layout_ticket(packet.geometry.layout)
	if not placement.persistence.placement_ready(layout,packet.ticket.scope): return {"ok":false,"reason":"Saved placement is no longer ready."}
	var prepared_view := _prepare_gameplay_view()
	if not prepared_view.ok: return prepared_view
	if is_instance_valid(enemy_visuals):
		enemy_visuals.synchronize(packet); enemy_visuals.render()
		if not enemy_visuals.failures.is_empty(): return {"ok":false,"reason":"Required restored enemy art is unavailable."}
		_prepare_combat_media(packet.ticket.scope)
	if is_instance_valid(corpse_visuals): corpse_visuals.synchronize()
	var art: Dictionary = first_person_visuals.prepare_native(owner,packet)
	if not art.ok: return art
	var utility: Dictionary = utility_presentation.prepare_native(packet)
	if not utility.ok: return utility
	if not _question_ready(packet.ticket.scope): return {"ok":false,"reason":"Required question was withdrawn."}
	_native_reveal_scope = packet.ticket.scope
	return {"ok":core.completion.attest(self,packet)}
func _prepare_combat_media(scope: String) -> void:
	if not is_instance_valid(combat_feedback): return
	var measure: bool = combat_feedback.measure_preparation
	var start := Time.get_ticks_usec() if measure else 0
	var cues: Dictionary = enemy_visuals.resident_cues(scope)
	if is_instance_valid(spell_presentation):
		spell_presentation.prepare_resident_spells(scope,cues.spells,cues.clips)
	var spells_done := Time.get_ticks_usec() if measure else 0
	combat_feedback.prepare_resident_effects(scope,enemy_visuals.impact_models(),cues.clips)
	var effects_done := Time.get_ticks_usec() if measure else 0
	if is_instance_valid(local_audio): local_audio.prepare_combat_sounds(scope,cues.clips)
	if measure:
		var stop := Time.get_ticks_usec()
		combat_feedback.preparation_costs.merge({"total_usec":stop-start,"spell_usec":spells_done-start,"sound_usec":stop-effects_done,
			"spells":cues.spells.size(),"sequences":spell_presentation._resources.size(),"spell_pixels":spell_presentation.prepared_pixels,"clips":local_audio._prepared_count})

var death_view: ColorRect
var _death_movie_ticket: Dictionary = {}
const STARTUP_MOVIE := {"session":"","operation":"startup","attempt":"startup-1"}

func _startup_current(scope: Dictionary) -> bool:
	return scope==STARTUP_MOVIE and host.controller.route=="startup_movie" and not host.controller.startup_resolved

func _startup_finished() -> void:
	if not host.controller.finish_startup_movie(): return
	# An absent source finishes synchronously inside the current render.
	# Publish readiness here since nested render requests are coalesced.
	if _synchronizing_startup and core.startup_route_changed(host.controller.route):
		_startup_route = host.controller.route
	else: schedule_render()
var _stock_provider_composed := false

func progress_exhaustion() -> void:
	var scope: String = core.gates.session
	var collapse: Dictionary = core.resource_consequences.progress()
	if core.gates.session != scope: return
	if not collapse.ok:
		recovery.collapse_failed(scope,collapse)
	elif collapse.get("incapacitated",false) and windows.top().is_empty() and not _render_pending:
		schedule_render()

func advance_calendar(delta: float) -> bool:
	if core.enemies!=null and core.enemies.ambient.summons.pending():
		core.enemies.ambient.summons.recover()
		return false
	update_costs.clear()
	if not _enemy_spell_recovery_packet.is_empty() or not _interval_recovery.is_empty(): return false
	if core.travel.active():
		if quit_phase.is_empty(): core.travel.advance(delta)
		return false
	if core.rest.active():
		core.rest.advance(delta,rest_view != null and rest_view.active() and quit_phase.is_empty())
		if not core.rest.active() and not quit_phase.is_empty(): advance_shutdown()
		return false # No ordinary interval or MOVE debt for a rest-owned frame.
	if core.resource_consequences.active() and (not core.calendar.pending() or core.resource_consequences.owns_calendar()):
		if not recovery.collapse_stopped(): progress_exhaustion()
		return false # Protected collapse owns this frame; no ordinary MOVE interval.
	var phase_started := Time.get_ticks_usec()
	# Legacy controlled startup fixtures explicitly omit DATA/TIME. A real
	# composed clock is required before any eligible physical work can follow.
	if core.calendar.definitions == null: return true
	if not _attack_recovery_packet.is_empty(): return false
	if not _player_recovery_packet.is_empty(): return false
	if not core.gates.simulation() and core.physical.available():
		var attack: String = core.physical.continuation_attack()
		if not attack.is_empty() and core.physical.continuation_time_allowed(attack):
			var ns: int = clampi(int(delta*core.gates.intended_rate*1000000000.0),1,1000000000)
			var packet: Dictionary = core.combat_continuation_interval(self,attack,ns)
			var result: Dictionary = core.player_combat.advance_continuation(packet)
			if not result.ok:
				_player_recovery_packet = packet
				_player_recovery_hold = core.gates.acquire("player-attack-recovery",core.snapshot().session,["simulation","input","save"])
				core.diagnostic.emit("Committed strike continuation: "+str(result.get("kind","unavailable")))
				schedule_render()
			return false
	if not core.calendar.pending() and not core.gates.simulation(): return true
	if core.calendar.pending() and (core.busy() or core.calendar.scheduler.operation.failed): return false
	if core.calendar.committing(): return false
	var original_scope: String = core.gates.session
	var checked: Dictionary = core.advance_calendar_frame(self,delta)
	# A required owner can retire the scope inside this call. Its stale result
	# cannot fail the replacement session or donate an old frame to its MOVE.
	if core.gates.session != original_scope: return false
	if checked.get("kind") in ["pending-budget","interrupted"]: return false
	# A continuation frame contains no new eligible physical interval. Even its
	# final handoff must not apply the current frame's delta to MOVE.
	if checked.get("required_due_work",false) and checked.ok:
		if not core.calendar._continuous_effects or not core.continue_continuous_calendar_interval(self).ok: return false
	if checked.get("required_due_work",false) and checked.get("kind") == "failed":
		core.diagnostic.emit(checked.get("reason","Required calendar settlement needs owner reconciliation."))
		schedule_render()
		return false
	if not checked.ok:
		core.diagnostic.emit(checked.get("reason","Required calendar accounting failed."))
		core.required_service_lost(original_scope,"calendar-clock")
		return false
	update_costs.calendar_usec = Time.get_ticks_usec()-phase_started
	return _after_calendar_interval(original_scope)

func _after_calendar_interval(original_scope: String) -> bool:
	if core.snapshot().session != original_scope: return false
	var phase_started := Time.get_ticks_usec()
	if core.sensing._provider != null and core.gates.simulation():
		var perception: Dictionary = core.sensing.advance(core._calendar_current.duplicate(true))
		if not perception.ok:
			core.diagnostic.emit("NPC sensing: "+str(perception.get("kind","unavailable")))
			core.required_service_lost(original_scope,"npc-sensing")
			return false
	update_costs.sensing_usec = Time.get_ticks_usec()-phase_started
	phase_started = Time.get_ticks_usec()
	if core.enemy_spells.available() and core.gates.simulation():
		var tactical: Dictionary = core.enemy_spells.advance(core._calendar_current.duplicate(true))
		if core.snapshot().session != original_scope: return false
		if not tactical.ok:
			core.diagnostic.emit("Enemy spell decision: "+str(tactical.get("kind","unavailable")))
			if core.enemy_spells._hold == 0:
				core.required_service_lost(original_scope,"npc-spellcasting")
				return false
			_enemy_spell_recovery_packet = core._calendar_current.duplicate(true)
			schedule_render(); return false
	update_costs.enemy_spells_usec = Time.get_ticks_usec()-phase_started
	return _after_enemy_spell_decisions(original_scope,core._calendar_current.duplicate(true))

func _after_enemy_spell_decisions(original_scope: String, packet: Dictionary) -> bool:
	if packet != core._calendar_current or core.snapshot().session != original_scope: return false
	var phase_started := Time.get_ticks_usec()
	if core.combat.available() and core.gates.simulation():
		var attacks: Dictionary = _advance_enemy_attack(core._calendar_current.duplicate(true))
		if core.gates.session != original_scope: return false
		if not attacks.ok:
			core.diagnostic.emit("Enemy attack: "+str(attacks.get("kind","unavailable")))
			_attack_recovery_packet = core._calendar_current.duplicate(true)
			_attack_recovery_hold = core.gates.acquire("enemy-attack-recovery",original_scope,["simulation","input","save"])
			schedule_render()
			return false
	update_costs.enemy_combat_usec = Time.get_ticks_usec()-phase_started
	return _after_enemy_attacks(original_scope,packet)

func _after_enemy_attacks(original_scope: String, packet: Dictionary) -> bool:
	if packet != core._calendar_current or core.snapshot().session != original_scope: return false
	var phase_started := Time.get_ticks_usec()
	# Player timing joins after enemy COMBAT and before NPC MOVE. Existing enemy
	# sensing/cadence order stays intact; each owner sees the same settled packet.
	if core.player_combat.available() and core.gates.simulation():
		var player: Dictionary = _advance_player_attack(core._calendar_current.duplicate(true))
		if core.snapshot().session != original_scope: return false
		if not player.ok:
			_player_recovery_packet = core._calendar_current.duplicate(true)
			_player_recovery_hold = core.gates.acquire("player-attack-recovery",original_scope,["simulation","input","save"])
			core.diagnostic.emit("Player timing: "+str(player.get("kind","unavailable")))
			schedule_render(); return false
		player_combat_input.after_interval(core._calendar_current.duplicate(true))
	update_costs.player_combat_usec = Time.get_ticks_usec()-phase_started
	return _after_player_attacks(original_scope,packet)

func _after_player_attacks(original_scope: String, packet: Dictionary) -> bool:
	if packet != core._calendar_current or core.snapshot().session != original_scope: return false
	if core.gates.simulation():
		if ground != null and core.archery.requires_actor_boundary():
			var performed: Dictionary = ground.retry_activity()
			if not performed.ok: return _retain_interval("before_arrows",packet,performed)
		var arrows_started := Time.get_ticks_usec()
		var arrows: Dictionary = core.archery.advance(packet)
		update_costs.arrows_usec = Time.get_ticks_usec()-arrows_started
		if not arrows.ok: return _owner_failed(original_scope,"arrows",arrows,core.archery._hold)
	return _after_arrows(original_scope,packet)

func _after_arrows(original_scope: String, packet: Dictionary) -> bool:
	if packet != core._calendar_current or core.snapshot().session != original_scope: return false
	if core.magic.definitions != null and core.gates.simulation():
		var magic_started := Time.get_ticks_usec()
		var needs_boundary: bool = core.casting.requires_actor_boundary() if core.casting.has_method("requires_actor_boundary") else (not core.casting._casts.is_empty() or not core.casting._flights.is_empty())
		if ground != null and needs_boundary:
			var settled: Dictionary = ground.retry_activity()
			if not settled.ok: return _retain_interval("before_magic",packet,settled)
		var magic_tick: Dictionary = core.casting.advance(packet)
		update_costs.magic_usec = Time.get_ticks_usec()-magic_started
		if not magic_tick.ok: return _owner_failed(original_scope,"magic",magic_tick,core.casting._hold)
	return _after_magic_interval(original_scope,packet)

func _owner_failed(scope: String, role: String, result: Dictionary, hold: int) -> bool:
	if scope != core.gates.session: return false
	core.diagnostic.emit(role+": "+str(result.get("reason",result.get("kind","unavailable"))))
	if hold == 0: core.required_service_lost(scope,role)
	schedule_render()
	return false

# A failed precondition has no arrow/casting step to retry yet. Retain only
# the admitted interval and the first owner that hasn't run. The same fence
# protects failed retirement of already-applied effects.
func _retain_interval(stage: String, packet: Dictionary, result: Dictionary) -> bool:
	if packet.get("session") != core.gates.session or packet != core._calendar_current: return false
	var token := core.gates.acquire("interval-recovery",packet.session,["simulation","input","save"])
	if packet.session != core.gates.session: return false
	_interval_recovery = {"stage":stage,"packet":packet.duplicate(true),"token":token}
	return _owner_failed(packet.session,stage,result,token)

func retry_interval() -> void:
	if _interval_recovery.is_empty(): return
	var packet: Dictionary = _interval_recovery.packet
	if packet != core._calendar_current or packet.session != core.gates.session: return
	var stage: String = _interval_recovery.stage
	if core.gates.blocked_except_scoped("simulation",["interval-recovery"],packet.session,{"interval-recovery":_interval_recovery.token}): return
	core.gates.release(_interval_recovery.token,"interval-recovery")
	_interval_recovery = {}
	if stage == "before_arrows": _after_player_attacks(packet.session,packet)
	elif stage == "before_magic": _after_arrows(packet.session,packet)
	else: _after_magic_interval(packet.session,packet)
	schedule_render()

func retry_enemy_spell_decisions() -> void:
	var packet: Dictionary = _enemy_spell_recovery_packet.duplicate(true)
	if packet.is_empty() or packet.get("session") != core.gates.session: return
	var recovered: Dictionary = core.enemy_spells.retry()
	if packet.session != core.gates.session: return
	if recovered.ok:
		_enemy_spell_recovery_packet.clear()
		_after_enemy_spell_decisions(packet.session,packet)
	else: core.diagnostic.emit(recovered.get("reason",recovered.get("kind","Enemy spell decision remains unfinished.")))
	schedule_render()

func retry_physical_arrows() -> void:
	var packet: Dictionary = core.archery._step.get("packet",{}).duplicate(true)
	if packet.is_empty() or packet.get("session") != core.gates.session: return
	var result: Dictionary = core.archery.retry()
	if packet.session != core.gates.session: return
	if result.ok: _after_arrows(packet.session,packet)
	else: core.diagnostic.emit(result.get("kind","Arrow recovery remains unfinished."))
	schedule_render()

func _after_magic_interval(original_scope: String, packet: Dictionary) -> bool:
	if original_scope != core.gates.session or packet != core._calendar_current: return false
	var retired: Dictionary = core.timed_effects.drain_retirements()
	if not retired.ok: return _retain_interval("effects",packet,retired)
	sync_magic_choices()
	var phase_started := Time.get_ticks_usec()
	if core.movement._provider != null and core.gates.simulation():
		# A confirmed defeat during COMBAT can retire this exact sensing packet.
		# Never move on stale intent. A landing that retired its own actor
		# may still owe CHAR the release of that exact delivery.
		var motion: Dictionary = core.movement.finish_retired_landing(packet) if core.sensing.interval_retired(packet) else core.movement.advance(packet)
		if not motion.ok:
			if not core.movement.falls.pending.is_empty(): return _retain_interval("npc-landing",packet,motion)
			core.diagnostic.emit("NPC movement: "+str(motion.get("kind","unavailable")))
			core.required_service_lost(original_scope,"npc-movement")
			return false
	update_costs.movement_usec = Time.get_ticks_usec()-phase_started
	phase_started = Time.get_ticks_usec()
	if is_instance_valid(enemy_visuals): enemy_visuals.advance(packet)
	if is_instance_valid(combat_feedback): combat_feedback.advance(packet)
	if is_instance_valid(spell_presentation): spell_presentation.advance(packet)
	if not core.items.light.active.is_empty():
		var light_notice: Dictionary = core.items.light.advance(packet)
		if core.items.light.active.is_empty():
			sync_carried_light()
			if windows.top().get("window") == "inventory": schedule_render()
		if not light_notice.is_empty() and is_instance_valid(gameplay_hud):
			var line := preload("res://scripts/ui/portable_light_text.gd").depletion(core.items.definitions,host.controller.providers.presentation.locale,light_notice)
			gameplay_hud.notify(original_scope,{"key":"mechanism.status","context":"light","text":line})
	core.enemy_spells.finish_interval(self,packet)
	core.quests.advance(self,packet)
	if core.gates.session!=original_scope: return false
	update_costs.presentation_usec = Time.get_ticks_usec()-phase_started
	return true

func retry_magic_timing() -> void:
	var scope := core.gates.session
	var packet: Dictionary = core.casting._step.get("packet",{}).duplicate(true)
	var result: Dictionary = core.casting.retry_timing()
	if scope != core.gates.session: return
	if result.ok and not packet.is_empty(): _after_magic_interval(scope,packet)
	elif not result.ok: core.diagnostic.emit(result.get("reason","Magic recovery remains pending."))
	schedule_render()

func _advance_enemy_attack(packet: Dictionary) -> Dictionary:
	# Incoming hits also write the player's CHAR record. Retire performed MOVE
	# custody before commitment, preserving batching while cadence is waiting.
	if ground != null and core.combat.requires_actor_boundary(packet):
		var settled: Dictionary = ground.retry_activity()
		if not settled.get("ok",false): return {"ok":false,"kind":"enemy_target_motion_unsettled","reason":settled.get("reason","")}
	return core.combat.advance(packet)

func _advance_player_attack(packet: Dictionary) -> Dictionary:
	if ground != null and core.player_combat.requires_actor_boundary(packet):
		var settled: Dictionary = ground.retry_activity()
		if not settled.get("ok",false): return {"ok":false,"kind":"player_motion_unsettled","reason":settled.get("reason","")}
	return core.player_combat.advance(packet)

func retry_player_attacks() -> Dictionary:
	if _player_recovery_packet.is_empty() or _player_recovery_packet.session != core.snapshot().session: return {"ok":false,"kind":"obsolete_player_recovery"}
	core.gates.release(_player_recovery_hold,"player-attack-recovery"); _player_recovery_hold = 0
	var result: Dictionary = core.player_combat.advance_continuation(_player_recovery_packet) if _player_recovery_packet.get("contract") == "combat-continuation-v1" else _advance_player_attack(_player_recovery_packet)
	if _player_recovery_packet.get("session") != core.snapshot().session: return result
	if result.ok:
		var packet := _player_recovery_packet.duplicate(true)
		_player_recovery_packet.clear(); message = ""
		if packet.get("contract") != "combat-continuation-v1":
			player_combat_input.after_interval(packet)
			_after_player_attacks(packet.session,packet)
	else: _player_recovery_hold = core.gates.acquire("player-attack-recovery",core.snapshot().session,["simulation","input","save"])
	schedule_render()
	return result

func retry_enemy_attacks() -> Dictionary:
	if _attack_recovery_packet.is_empty() or _attack_recovery_packet.session != core.snapshot().session: return {"ok":false,"kind":"obsolete_attack_recovery"}
	var original_scope: String = core.snapshot().session
	core.gates.release(_attack_recovery_hold,"enemy-attack-recovery")
	_attack_recovery_hold = 0
	var result: Dictionary = _advance_enemy_attack(_attack_recovery_packet)
	if core.snapshot().session != original_scope: return result
	if result.ok:
		# Later owners finish this exact admitted TIME interval once.
		var settled_packet := _attack_recovery_packet.duplicate(true)
		_attack_recovery_packet.clear(); message = ""
		if not _after_enemy_attacks(original_scope,settled_packet): result = {"ok":false,"kind":"later_owner_recovery","reason":message}
	else:
		_attack_recovery_hold = core.gates.acquire("enemy-attack-recovery",core.snapshot().session,["simulation","input","save"])
		core.diagnostic.emit("Enemy attack recovery remains pending: "+str(result.get("kind","unavailable")))
	schedule_render()
	return result

func retire_attack_recovery(scope: String) -> void:
	if _interval_recovery.get("packet",{}).get("session") == scope:
		core.gates.release(_interval_recovery.token,"interval-recovery")
		_interval_recovery = {}
	if _attack_recovery_packet.get("session") != scope: return
	core.gates.release(_attack_recovery_hold,"enemy-attack-recovery")
	_attack_recovery_hold = 0; _attack_recovery_packet.clear()

func retry_calendar_settlement() -> Dictionary:
	if not core.calendar.pending() or not core.calendar.scheduler.operation.failed: return {"ok":false,"kind":"rejected","reason":"No retained calendar failure to reconcile."}
	var original_scope: String = core.gates.session
	var scheduler: RefCounted = core.calendar.scheduler
	var result: Dictionary = scheduler.recover(self,scheduler.ticket()) if scheduler.operation.owner.get_ref() == self else core.calendar.continue_pending(self,scheduler.ticket())
	if core.gates.session != original_scope: return result
	if not result.ok: core.diagnostic.emit(result.get("reason","Calendar recovery remains pending."))
	if result.ok and result.get("kind") == "completed" and core.calendar._continuous_effects:
		var approved: Dictionary = core.continue_continuous_calendar_interval(self)
		if not approved.ok: result = approved
		elif not _after_calendar_interval(original_scope): result = {"ok":false,"kind":"later_owner_recovery"}
	schedule_render()
	return result

## Narrow AV lifetime boundary. Recreated consumers get effective preferences,
## prepared resources and a current sequence floor; old callbacks cannot replay.
func replace_movement_audio() -> Dictionary:
	if ground == null or ground._busy: return {"ok":false,"reason":"Movement audio replacement requires a settled presentation boundary."}
	if movement_audio_preferences == null:
		movement_audio_preferences = preload("res://scripts/av/movement_audio_preferences.gd").new()
		if not host.controller.controls.attach(movement_audio_preferences): return {"ok":false,"reason":"Movement audio preference consumer rejected the current configuration."}
	if is_instance_valid(movement_audio):
		if _movement_audio_cue.is_valid() and ground.feedback.cue.is_connected(_movement_audio_cue): ground.feedback.cue.disconnect(_movement_audio_cue)
		if _movement_audio_ready.is_valid() and ground.feedback_ready.is_connected(_movement_audio_ready): ground.feedback_ready.disconnect(_movement_audio_ready)
		if ground.presentation_reset.is_connected(movement_audio.reset_delivery): ground.presentation_reset.disconnect(movement_audio.reset_delivery)
		if core.retiring.is_connected(movement_audio.retire): core.retiring.disconnect(movement_audio.retire)
		movement_audio.retire(movement_audio.scope)
		movement_audio.free()
	movement_audio = preload("res://scripts/av/movement_audio.gd").new()
	host.add_child(movement_audio)
	movement_audio.playback = local_audio
	movement_audio_preferences.attach(movement_audio)
	_movement_audio_ready = func(session: String, policy: Dictionary):
		var state: Dictionary = placement.snapshot()
		movement_audio.prepare(session,policy,host.controller.providers.classic,state.get("serial",-1) if state.get("session") == session else -1,ground.feedback.cue_sequence)
	_movement_audio_cue = func(event: Dictionary):
		movement_audio.present(event)
	ground.feedback_ready.connect(_movement_audio_ready)
	ground.presentation_reset.connect(movement_audio.reset_delivery)
	ground.feedback.cue.connect(_movement_audio_cue)
	core.retiring.connect(movement_audio.retire)
	if not ground.scope.is_empty() and not ground.feedback.policy.is_empty(): _movement_audio_ready.call(ground.scope,ground.feedback.policy)
	return {"ok":true,"native_save_ready":false}

func advance_actor_presentation(delta: float) -> void:
	if not core.items.light.active.is_empty() or is_instance_valid(_carried_light): sync_carried_light()
	sync_magic_choices()
	if is_instance_valid(utility_presentation): utility_presentation.refresh()
	death_view.advance(delta)
	if is_instance_valid(movement_audio): movement_audio.advance(delta*core.gates.intended_rate,core.gates.simulation() and core.gates.intended_rate > 0.0)
	# Hydrated actor facts are queryable before gameplay readiness. They must not
	# bind/reveal a new HUD over the covered reconstruction or recovery screen.
	if not core.snapshot().ready or core.busy():
		vitals_view.visible = false
		return
	if not core.player_actor.is_empty() and vitals_view.scope != core.snapshot().session:
		vitals_view.bind(core.snapshot().session,core.player_actor)
		gameplay_hud.bind(core.snapshot().session)
	vitals_view.refresh()

func death_movie(value: Dictionary) -> Dictionary:
	if video_playback == null: return {"ok":true,"outcome":"Failed"}
	_death_movie_ticket = value.duplicate(true)
	var context := {"session":"","operation":value.id,"attempt":"death-"+str(value.generation)}
	var current := func(_context: Dictionary): return core.ticket() == value and core.snapshot().phase == "presentation"
	var begun: Dictionary = video_playback.request_death_classic(host.controller.providers.classic,context,current)
	if not begun.ok: _death_movie_ticket = {}
	return {"pending":true} if begun.ok else {"ok":true,"outcome":"Failed","reason":begun.get("reason","")}

func refresh_control_labels() -> void:
	if windows.top().get("window") != "controls" or DisplayServer.get_name() == "headless": return
	var layout := DisplayServer.keyboard_get_current_layout()
	if layout != _keyboard_layout:
		_keyboard_layout = layout
		schedule_render()

func open_controls() -> void:
	if windows.top().get("window") == "controls" or not quit_phase.is_empty(): return
	if binding_editor == null:
		binding_editor = preload("res://scripts/input/binding_editor.gd").new(host.controller.controls,action_input,self)
	host.controller.controls.begin()
	windows.open("controls",core.snapshot().session)
	if host.controller.route == "optional_setup": host.clear()

func close_controls() -> void:
	if windows.top().get("window") != "controls": return
	if binding_editor != null: binding_editor.stop_capture()
	host.controller.controls.cancel()
	windows.close(windows.top().id,true)
	host.clear()

func route_controls(event: InputEvent) -> bool:
	if event is InputEventKey and event.echo and event.is_action("ui_accept") and _on_title(): return true
	if binding_editor != null and windows.top().get("window") == "controls" and binding_editor.route(event):
		if event is InputEventJoypadButton or (event is InputEventJoypadMotion and event.axis in [JOY_AXIS_TRIGGER_LEFT,JOY_AXIS_TRIGGER_RIGHT]):
			var value: Dictionary = binding_editor.event_value(event)
			var identity := "%d:%s:%d" % [value.device,value.kind,value.code]
			if value.pressed: _ui_controller_down[identity] = {"consumed":true}
			else: _ui_controller_down.erase(identity)
		return true
	# Capture gets first refusal. Otherwise reserve Back before a focused
	# binding widget can consume it without leaving the editor.
	if event is InputEventKey and event.keycode == KEY_ESCAPE and windows.top().get("window") == "controls" and quit_phase.is_empty():
		capture_recovery(event.pressed,event.echo)
		return true
	# Controller UI mappings do not alter Godot's global InputMap or text entry.
	# Intercept legacy Confirm/Back as well, so cleared slots stay cleared.
	var kind := "button"
	var code := -1
	var pressed := false
	if event is InputEventJoypadButton:
		code = event.button_index
		pressed = event.pressed
	elif event is InputEventJoypadMotion and event.axis in [JOY_AXIS_TRIGGER_LEFT,JOY_AXIS_TRIGGER_RIGHT]:
		kind = "trigger"
		code = event.axis
		var trigger_id := "%d:%d" % [event.device,code]
		pressed = _ui_triggers.get(trigger_id,false)
		if event.axis_value >= 0.55: pressed = true
		elif event.axis_value <= 0.45: pressed = false
		_ui_triggers[trigger_id] = pressed
	else: return false
	var identity := "%d:%s:%d" % [event.device,kind,code]
	if not pressed:
		var consumed: bool = _ui_controller_down.get(identity,{}).get("consumed",false)
		_ui_controller_down.erase(identity)
		return consumed
	if _ui_controller_down.has(identity): return _ui_controller_down[identity].consumed
	_ui_controller_down[identity] = {"consumed":false}
	if windows.top().is_empty() and core.gates.gameplay_input(): return false
	if kind == "button" and code == JOY_BUTTON_START: return false # Independent recovery.
	var action: String = host.controller.controls.resolve_ui(kind,code)
	if inventory_view != null and inventory_view.has_method("set_navigation") and windows.top().get("window") in ["inventory","inventory-quantity"]: inventory_view.set_navigation(true)
	if action.is_empty() and not (kind == "button" and code in [JOY_BUTTON_A,JOY_BUTTON_B]): return false
	_ui_controller_down[identity].consumed = true
	if _focus_hold != 0: return true
	if action_input.selected_controller >= 0 and event.device != action_input.selected_controller and core.gates.session.is_empty(): return true
	if action == "ui_back":
		if not host.close_editor(): options()
	elif action == "ui_confirm":
		var focused := host.get_viewport().gui_get_focus_owner()
		if focused is Button and not focused.disabled:
			# A signal alone skips BaseButton's toggle and its live consumer.
			if focused is CheckBox: focused.button_pressed = not focused.button_pressed
			if is_instance_valid(focused): focused.pressed.emit()
		elif windows.top().get("window") == "inventory-quantity" and inventory_view != null and inventory_view.has_method("confirm_quantity"): inventory_view.confirm_quantity()
	return true

func _init(shell: Control, material_provider: Callable = Callable()) -> void:
	core = Lifecycle.new(material_provider)
	if shell.controller.providers.get("inventory_views") != null:
		shell.controller.providers.inventory_views.stock = preload("res://scripts/ui/inventory_view.gd")
	core.saves.storage = shell.controller.storage
	core.saves.definitions = shell.controller.providers.definitions
	core.saves.progress.connect(func(value: Dictionary):
		if value.kind=="quest_deferred" and value.session==core.gates.session:
			if save_picker!=null and save_picker.active():
				save_picker.set_feedback(value)
				schedule_render()
			else:
				gameplay_hud.notify(value.session,{"key":"session.save_wait","context":value.operation,"text":save_outcome(value)})
		if not quit_phase.is_empty(): host.call_deferred("advance_shutdown"))
	core.saves.cleanup_changed.connect(func(result: Dictionary):
		if result.root != host.controller.storage.adapter.root: return
		message = save_outcome(result)
		schedule_render())
	core.saves.terminal.connect(func(result: Dictionary):
		if result.get("session",core.gates.session) != core.gates.session: return
		# The live shortcut presents its own outcome once the await returns.
		# Do not retain a second copy that surfaces in the next unrelated menu.
		if core.saves.publishing_quicksave() and result.session == _native_reveal_scope and result.get("warnings",[]).is_empty() and quit_phase.is_empty(): return
		message = save_outcome(result)
		if not result.get("warnings",[]).is_empty(): message += " "+save_text("result.cleanup_pending","File cleanup is pending. Retry file cleanup.")
		schedule_render()
		if not quit_phase.is_empty(): host.call_deferred("advance_shutdown"))
	core.retiring.connect(retire_attack_recovery)
	windows = Windows.new(core)
	core.actors.rewards.windows = weakref(windows)
	action_input = Actions.new(core,windows)
	host = shell
	core.civilians.bind(self)
	core.placed_people.shell = weakref(self)
	core.factions.membership.recruitment.notice.connect(_guild_notice)
	core.quests.ports.shell = weakref(self)
	recovery = preload("res://scripts/session/gameplay_recovery.gd").new(self)
	core.completion.presentation_owner = weakref(self)
	view_camera = Camera3D.new()
	view_camera.name = "ResolvedLookCamera"
	host.add_child(view_camera)
	view_camera.current = true
	local_audio = preload("res://scripts/av/local_audio.gd").new()
	host.add_child(local_audio)
	local_audio.bind(core,host.controller.providers,view_camera)
	core.saves.preview_view = weakref(host.controller.providers.view_composition)
	first_person_visuals = preload("res://scripts/av/first_person_visuals.gd").new()
	first_person_visuals.name = "FirstPersonVisuals"
	host.add_child(first_person_visuals)
	host.move_child(first_person_visuals,1) # Above world backdrop, below HUD/menu.
	first_person_visuals.bind(core,host.controller.providers)
	first_person_visuals.recovery.connect(func(result: Dictionary):
		core.diagnostic.emit("Required first-person art: "+str(result.get("kind","resource failure")))
		schedule_render())
	combat_feedback = preload("res://scripts/av/combat_feedback.gd").new()
	host.add_child(combat_feedback)
	combat_feedback.playback = local_audio
	combat_feedback.bind(core,host.controller.providers)
	spell_presentation = preload("res://scripts/av/spell_presentation.gd").new()
	host.add_child(spell_presentation); spell_presentation.bind(core,host.controller.providers,local_audio)
	arrow_visuals = preload("res://scripts/av/arrow_visuals.gd").new()
	host.add_child(arrow_visuals); arrow_visuals.bind(core)
	utility_presentation = preload("res://scripts/av/utility_magic.gd").new()
	host.add_child(utility_presentation); utility_presentation.bind(core,self)
	combat_feedback.ineffective_material.connect(func(text: String):
		recovery.notify(combat_feedback._scope,"combat.ineffective","material",recovery.label("material_ineffective",text)))
	combat_feedback.recovery.connect(func(result: Dictionary):
		core.diagnostic.emit("Required combat effect: "+str(result.get("kind","resource failure")))
		schedule_render())
	view = preload("res://scripts/input/view_cursor.gd").new(action_input,host.get_viewport(),view_camera)
	core.automap.bind_view(view)
	action_input.pointer_guard = Callable(view,"_pointer_allowed")
	var composition: Node = host.controller.providers.get("view_composition")
	if is_instance_valid(composition):
		host.add_child(composition)
		composition.bind(host,view_camera,first_person_visuals,local_audio)
		view.composition = composition
		core.retiring.connect(composition.reset_temporal)
	core.interactions.attach(self)
	core.interactions.changed.connect(schedule_render)
	interaction_targets = preload("res://scripts/move/interaction_targets.gd").new()
	host.add_child(interaction_targets); interaction_targets.bind(core)
	player_combat_input = preload("res://scripts/input/player_combat_input.gd").new(core.player_combat,action_input,view)
	core.retiring.connect(func(scope: String):
		if _enemy_spell_recovery_packet.get("session") == scope: _enemy_spell_recovery_packet.clear()
		if _player_recovery_packet.get("session") == scope:
			core.gates.release(_player_recovery_hold,"player-attack-recovery")
			_player_recovery_hold = 0; _player_recovery_packet.clear())
	vitals_view = preload("res://scripts/char/vitals_view.gd").new()
	vitals_view.core = core
	vitals_view.windows = windows
	host.add_child(vitals_view)
	rest_view = preload("res://scripts/ui/rest_view.gd").new()
	rest_view.shell = self; host.add_child(rest_view)
	rest_view.set_meta("provider","stock.rest-v1")
	status_view = preload("res://scripts/ui/status_view.gd").new()
	status_view.bind(self); status_view.set_meta("provider","stock.status-v1"); host.add_child(status_view)
	character_view = preload("res://scripts/ui/character_sheet_view.gd").new()
	character_view.bind(self); character_view.set_meta("provider","stock.character-v1"); host.add_child(character_view)
	spellbook_view = SpellbookView.new()
	spellbook_view.bind(self); spellbook_view.set_meta("provider",STOCK_BOOK); host.add_child(spellbook_view)
	quick_use = preload("res://scripts/ui/quick_use_picker.gd").new()
	quick_use.shell = self
	host.add_child(quick_use)
	lantern_picker = preload("res://scripts/ui/lantern_picker.gd").new()
	lantern_picker.shell = self
	host.add_child(lantern_picker)
	core.retiring.connect(_retire_light)
	place_map = preload("res://scripts/ui/place_map_view.gd").new()
	place_map.bind(self)
	host.add_child(place_map)
	automap_view = preload("res://scripts/ui/automap_view.gd").new()
	automap_view.bind(self); automap_view.set_meta("provider","stock.automap-v1"); host.add_child(automap_view)
	core.casting.world = preload("res://scripts/combat/magic_contact_world.gd").new(self)
	player_magic_input = preload("res://scripts/input/player_magic_input.gd").new(self)
	gameplay_hud = preload("res://scripts/ui/gameplay_hud.gd").new()
	gameplay_hud.shell = self; host.add_child(gameplay_hud)
	if is_instance_valid(composition): composition.hud = gameplay_hud
	death_view = preload("res://scripts/char/death_presentation.gd").new()
	death_view.shell = self
	host.add_child(death_view)
	core.actors.lethal_committed.connect(death_view.observe)
	core.retiring.connect(vitals_view.retire)
	core.retiring.connect(death_view.retire)
	Input.joy_connection_changed.connect(controller_connection_changed)
	action_input.controller_changed.connect(_controller_changed)
	action_input.cancelled.connect(func(report: Dictionary): gameplay_cancelled.emit(report))
	action_input.failure.connect(func(report: Dictionary):
		core.diagnostic.emit(report.reason)
		recovery.notify(core.gates.session,"session.input_cancelled","overflow",recovery.label("input","Too many inputs. Release the controls and try again.")))
	core.formulas = host.controller.providers.formulas
	core.calendar.definitions = host.controller.providers.definitions
	core.bind_calendar_source(self)
	core.actors.definitions = host.controller.providers.definitions
	core.actors.forms.media_provider = weakref(host.controller.providers)
	core.items.definitions = host.controller.providers.definitions
	if host.controller.providers.magic_data != null: core.magic.definitions = host.controller.providers.definitions
	core.gates.changed.connect(schedule_render)
	core.corpses.changed.connect(_corpse_changed)
	core.state_changed.connect(_session_state_changed)
	core.terminal.connect(func(result: Dictionary):
		message = save_outcome(result) if core.last_intent.get("selection",{}).get("schema") == "native-load-selection-v1" else str(result.reason) if result.kind == "Failed" else ""
		if result.get("loaded") == true: show_native_loaded(result)
		if result.kind == "Failed" and core.last_intent.get("selection",{}).get("origin") == "quick" and core.snapshot().ready and windows.top().is_empty():
			windows.open("message",result.session,{"text":message})
		if save_picker != null: save_picker.operation_finished(result)
		schedule_render()
		if not quit_phase.is_empty():
			host.call_deferred("advance_shutdown")
		if setup_pending:
			setup_pending = false
			if result.kind == "Succeeded" and core.snapshot().session.is_empty() and not core.cleanup_blocked():
				host.controller.open_setup()
				schedule_render())
	windows.changed.connect(schedule_render)
	windows.changed.connect(func():
		var layers := windows.layers()
		first_person_visuals.spellbook_open = not windows.no_ui_pause and layers.any(func(layer: Dictionary): return layer.window == "spellbook")
		var active := layers.map(func(layer: Dictionary): return layer.id)
		var talk: RefCounted = core.conversation
		if (talk.window!="" and not active.has(talk.window)) or (talk.prompt!="" and not active.has(talk.prompt)): talk.close()
		var guild: RefCounted = core.placed_people.guild
		if not guild.prompt.is_empty() and not active.has(guild.prompt):
			guild.prompt = ""
			guild.close()
		for id: String in _prompt_owners.keys():
			if not active.has(id):
				var owner: Callable = _prompt_owners[id]
				if owner.is_valid() and owner.get_object()!=null and owner.get_object().get_script() in [preload("res://scripts/quest/message_delivery.gd"),preload("res://scripts/quest/social_offers.gd")]:
					owner.get_object().interrupted(id)
				_prompt_owners.erase(id))
	core.diagnostic.connect(func(reason: String): host.controller.logger.message("WARNING", reason))
	core.retiring.connect(func(_scope: String):
		_prompt_owners.clear()
		if is_instance_valid(_staged_question):
			_staged_question.queue_free()
			_staged_question = null)

func _guild_notice(scope: String, id: String, kind: String) -> void:
	if not core.factions.current(scope) or gameplay_hud==null: return
	var definition: Dictionary = core.factions._read("organization",id)
	if not definition.ok: return
	var messages := {"initiated":"You have been admitted to {guild:string:plain}.",
		"blocked":"The invitation from {guild:string:plain} could not be delivered. Its quest is unavailable.",
		"failed":"Your invitation from {guild:string:plain} has ended."}
	var providers: RefCounted = host.controller.providers
	var text := preload("res://scripts/save/presentation.gd").text(providers.definitions,providers.presentation.locale,"guild."+kind,messages[kind],{"guild":definition.name},"hud")
	gameplay_hud.notify(scope,{"key":"guild.recruitment","context":id,"text":text})

func show_prompt(data: Dictionary, owner: Callable) -> String:
	var opening := data.duplicate(true)
	opening.required_choice = true
	var opened := windows.open("prompt", core.snapshot().session, opening)
	if opened.kind != "applied":
		return ""
	_prompt_owners[opened.id] = owner
	return opened.id

func schedule_render() -> void:
	if _synchronizing_startup:
		return # The startup caller is already committing this rendered view.
	if not _render_pending:
		_render_pending = true
		host.call_deferred("render")

func _corpse_changed(fact: Dictionary) -> void:
	if fact.get("session") != core.gates.session: return
	if fact.get("ready",false) and inventory_view!=null and inventory_view.active() and inventory_view.context.get("remote",{}).get("inventory")==fact.container:
		inventory_view.refresh()
	if fact.get("state")=="failed-with-recovery" and windows.top().is_empty():
		recovery.notify(fact.session,"interaction.remains_pending",fact.corpse,recovery.label("remains","Remains aren't ready. Retry from the pause menu."))
	if windows.top().get("window") == "pause": schedule_render()

func synchronize_startup() -> void:
	if host.controller.providers.magic_data != null: core.magic.definitions = host.controller.providers.definitions
	var world_materials: RefCounted = host.controller.providers.get("world_materials")
	if world_materials != null:
		world_materials.media = host.controller.providers.media
		var content: int = world_materials.definitions.content_ticket()
		if content >= 0 and content != _world_preset_ticket:
			var applied: Dictionary = world_materials.recover_saved()
			if applied.ok: _world_preset_ticket = content
			else: message = "World presentation unavailable: "+str(applied)
			if not world_materials.notices.is_empty(): message = world_materials.notices[-1]
	if not _npc_preferences_loaded and host.controller.settings != null:
		# Recovery can leave a candidate accepted before its first successful
		# publish. Only initialize the owners from the effective settings.
		var effective: Dictionary = host.controller.settings.effective
		var id := StartupController.ALTERNATE_RANDOM_ENEMY_SELECTION
		if effective.has(id) and core.world != null and core.world.population != null:
			if core.world.population.apply_settings({id:effective[id]}):
				_npc_preferences_loaded = core.sensing.apply_settings({"npc/infighting":effective.get("npc/infighting",false),"npc/enhanced_combat_ai":effective.get("npc/enhanced_combat_ai",true)})
	vitals_view.locale = host.controller.providers.presentation.locale
	vitals_view.media = host.controller.providers.get("media")
	vitals_view.spellbook_art = host.controller.providers.get("spellbook_art")
	if host.controller.providers.get("layouts") != null and dungeon_assembly == null:
		dungeon_assembly = preload("res://scripts/loc/location_assembly.gd").new()
		dungeon_assembly.layouts = host.controller.providers.layouts
		dungeon_assembly.registry = host.controller.providers.definitions
		dungeon_assembly.geography = host.controller.providers.geography
		dungeon_assembly.variants = host.controller.providers.variants
		dungeon_assembly.presentation = host.controller.providers.world_materials
		dungeon_assembly.core = core
		core.world.crossing.bind(self)
		core.recall.arrival_resolved.connect(_recall_resolved)
		host.add_child(dungeon_assembly)
		core.retiring.connect(dungeon_assembly.retire_scope)
		core.terminal.connect(dungeon_assembly.operation_terminal)
		var scenery_audio := preload("res://scripts/av/dungeon_scenery_audio.gd").new()
		scenery_audio.name = "DungeonSceneryAudio"
		local_audio.add_child(scenery_audio)
		scenery_audio.bind(local_audio,dungeon_assembly,ambience_requests)
		var ambience := preload("res://scripts/av/dungeon_ambience.gd").new()
		ambience.name = "DungeonAmbience"
		local_audio.add_child(ambience)
		ambience.bind(local_audio,dungeon_assembly,ambience_requests)
		environment_audio = preload("res://scripts/av/environment_audio.gd").new()
		environment_audio.name = "EnvironmentAudio"
		local_audio.add_child(environment_audio)
		environment_audio.bind(local_audio,ambience_requests)
		placement = preload("res://scripts/move/placement_authority.gd").new()
		placement.core = core
		placement.assembly = dungeon_assembly
		core.placement = placement
		host.add_child(placement)
		core.retiring.connect(placement.retire_scope)
		var enemy_placement := preload("res://scripts/move/actor_placement.gd").new()
		enemy_placement.name = "EnemyPlacement"
		placement.add_child(enemy_placement)
		enemy_placement.bind(core,dungeon_assembly)
		core.enemies.placement = enemy_placement
		enemy_visuals = preload("res://scripts/av/enemy_visuals.gd").new()
		enemy_visuals.name = "EnemyVisuals"
		enemy_placement.add_child(enemy_visuals)
		enemy_visuals.bind(core,host.controller.providers)
		enemy_visuals.playback = local_audio
		corpse_visuals = preload("res://scripts/av/corpse_visuals.gd").new()
		enemy_placement.add_child(corpse_visuals)
		corpse_visuals.bind(core,host.controller.providers)
		corpse_visuals.visible_death.connect(recovery.enemy_death)
		enemy_visuals.recovery.connect(func(actor: String, result: Dictionary):
			recovery.enemy_art(enemy_visuals._scope,actor,result))
		dungeon_assembly.geometry_committed.connect(core.enemies.geometry_changed)
		dungeon_assembly.geometry_committed.connect(core.sensing.geometry_changed)
		core.retiring.connect(enemy_placement.retire_scope)
		ground = preload("res://scripts/move/ground_coordinator.gd").new(core,action_input,view,placement)
		placement.persistence.bind_collaborators(ground,view)
		local_audio.obstruction = func(scope: String, start: Vector3, end: Vector3):
			var state: Dictionary = placement.snapshot()
			if state.get("session") != scope: return {"supported":false}
			var excluded: Array[RID] = []
			if is_instance_valid(placement._actor): excluded.append(placement._actor.get_rid())
			for body: Dictionary in enemy_placement._bodies.values():
				if is_instance_valid(body.node): excluded.append(body.node.get_rid())
			return dungeon_assembly.audio_path(state.get("ticket",{}),start,end,excluded)
		replace_movement_audio()
		host.controller.controls.attach(ground)
		ground.committed.connect(func(result: Dictionary):
			first_person_visuals.movement(result)
			view.place_origin(result.get("view_position",result.position),result.get("cosmetic_offset",Vector3.ZERO)))
		ground.failed.connect(func(result: Dictionary):
			core.diagnostic.emit(result.reason)
			schedule_render())
		placement.pose_committed.connect(core.world.placed)
		placement.pose_committed.connect(func(state: Dictionary):
			view.place_facing(state.session,{"version":1,"yaw":rad_to_deg(atan2(state.forward.x,-state.forward.z)),"pitch":0.0})
			view.place_origin(ground.placement_view_position(state))
			view_camera.reset_physics_interpolation())
	if host.controller.providers.get("media") != null and music_playback == null:
		music_playback = preload("res://scripts/av/music_playback.gd").new()
		music_playback.media = host.controller.providers.media
		music_playback.core = core
		music_playback.preferences = host.controller.providers.media_preferences
		host.add_child(music_playback)
		core.retiring.connect(music_playback.retire_scope)
		if host.controller.providers.get("dungeon_music_data") != null:
			dungeon_music = preload("res://scripts/av/dungeon_music.gd").new()
			host.add_child(dungeon_music)
			dungeon_music.bind(core,dungeon_assembly,host.controller.providers.layouts,
				host.controller.providers.definitions,host.controller.providers.media_preferences,music_playback)
		video_playback = preload("res://scripts/av/video_playback.gd").new()
		video_playback.media = host.controller.providers.media
		video_playback.core = core
		video_playback.windows = windows
		video_playback.preferences = host.controller.providers.media_preferences
		video_playback.ambience = ambience_requests
		host.add_child(video_playback)
		video_playback.input_released.connect(func(event: InputEvent):
			action_input.observe(event)
			if creation_view != null: creation_view.observe_release(event))
		core.retiring.connect(video_playback.retire_scope)
		video_playback.terminal.connect(func(result: Dictionary):
			if result.get("scope",{})==STARTUP_MOVIE:
				_startup_finished()
				return
			if not _death_movie_ticket.is_empty() and result.get("scope",{}).get("operation") == _death_movie_ticket.id:
				var original := _death_movie_ticket
				_death_movie_ticket = {}
				core.complete_presentation(original,result))
		creation_cinematics.bind(core,video_playback,host.controller.settings)
	if not _stock_provider_composed:
		_stock_provider_composed = true
		if core.provider.get_script() == preload("res://scripts/session/session_provider.gd"):
			core.provider = preload("res://scripts/session/m2_entry_provider.gd").new(self)
	core.provider.death_video = death_movie
	core.provider.creation_video = creation_cinematics.start
	core.provider.cancel_creation_video = creation_cinematics.cancel
	if host.controller.providers.get("preferences") != null and core.preferences == null:
		core.preferences = host.controller.providers.preferences
		core.preferences.register_boundary("next_session", core)
	if _startup_route != host.controller.route:
		_synchronizing_startup = true
		if core.startup_route_changed(host.controller.route):
			_startup_route = host.controller.route
			if _startup_route=="startup_movie":
				if not is_instance_valid(video_playback): _startup_finished()
				else:
					var started: Dictionary = video_playback.request_startup_classic(host.controller.providers.classic,STARTUP_MOVIE,_startup_current)
					if not started.ok and not video_playback.owns_scope(STARTUP_MOVIE): _startup_finished()
		_synchronizing_startup = false

func open_creation() -> Dictionary:
	if creation_view == null: creation_view = preload("res://scripts/char/creation_view.gd").new(self)
	var checked: Dictionary = creation_view.open()
	if not checked.ok: message = checked.reason; schedule_render()
	return checked

func save_text(key: String, fallback: String, values: Dictionary = {}) -> String:
	var presentation: RefCounted = host.controller.providers.get("presentation")
	return preload("res://scripts/save/presentation.gd").text(host.controller.providers.get("definitions"),presentation.locale if presentation != null else "en",key,fallback,values)

func save_outcome(value: Dictionary) -> String:
	var presentation: RefCounted = host.controller.providers.get("presentation")
	_save_feedback_text = preload("res://scripts/save/presentation.gd").outcome(value,host.controller.providers.get("definitions"),presentation.locale if presentation != null else "en")
	_save_diagnostic = str(value.get("reason",""))
	if value.get("completion_failure") is Dictionary: _save_diagnostic += " "+str(value.completion_failure.get("reason",""))
	return _save_feedback_text

func _session_state_changed(_old: Dictionary, current: Dictionary, _reason: String) -> void:
	if not _disclosure_request.is_empty() and (current.phase != "disclosure" or core.ticket() != _disclosure_request): _end_disclosure()
	if not current.session.is_empty(): _title_focus = "new_game"
	if current.application == "recovery" and core.world.residency.failed: message = ""
	if core.last_intent.get("selection",{}).get("schema") == "native-load-selection-v1":
		if current.phase == "preflight": message = save_outcome({"kind":"pending"})
		elif current.phase in ["confirmation","disclosure"]:
			message = ""
			_save_feedback_text = ""
			_save_diagnostic = ""
	schedule_render()

func open_save_picker(mode: String) -> Dictionary:
	if save_picker == null: save_picker = preload("res://scripts/save/slot_picker.gd").new(self)
	var checked: Dictionary = save_picker.open(mode)
	if not checked.ok: message = save_outcome(checked); schedule_render()
	return checked

func quicksave() -> void:
	var origin: String = core.snapshot().session
	var checked: Dictionary = await core.saves.quicksave()
	if core.snapshot().session != origin: return
	if checked.get("committed",false):
		gameplay_hud.notify(origin,{"key":"session.saved","context":str(checked.get("operation","quick")),"text":save_outcome(checked)})
	else: required_save_feedback(checked)

func quickload() -> Dictionary:
	if core.busy() or core.saves.pending():
		required_save_feedback({"kind":"busy"})
		return {"kind":"busy","reason":_save_feedback_text}
	var catalog: RefCounted = core.saves.publication_catalog()
	if catalog == null:
		required_save_feedback({"kind":"storage_unavailable"})
		return {"kind":"unavailable","reason":message}
	var recovered: Dictionary = catalog.recover()
	if not recovered.ok: required_save_feedback(recovered); return recovered
	var target: Dictionary = core.saves.quick_target()
	if not target.ok: required_save_feedback(target); return target
	var selected: Dictionary = core.saves.load_selection(target.reference.identity,target.revision,"quick")
	if not selected.ok: required_save_feedback(selected); return selected
	var result := request("load",selected.selection)
	if result.kind in ["busy","unavailable","stale"]: required_save_feedback(result)
	return result

func required_save_feedback(value: Dictionary) -> void:
	var scope := core.gates.session
	var feedback := save_outcome(value)
	var kind: String = value.get("kind","")
	if value.get("pending",false) and core.saves.publication_state().get("recovery_required",false):
		recovery.notify(scope,"session.quick_blocked","storage",recovery.label("storage","Save unconfirmed. Retry storage recovery in Pause."))
		if windows.top().get("window") == "pause": schedule_render()
		return
	# CORE-018 distinguishes ordinary refusals from actual write/load
	# failures. Never cover a prompt or picker with a shortcut result.
	if kind in ["missing_quicksave","busy","unsettled"] or (kind == "required_capture_failed" and (core.interactions.has_pending_followups() or not core.corpses.recovery_preparations(scope).is_empty())):
		if kind in ["unsettled","required_capture_failed"] and value.get("blocker")!="quest_state":
			feedback = recovery.label("save_wait","Can't save yet. Check Pause for unfinished actions.")
		if scope == _native_reveal_scope and not scope.is_empty():
			recovery.notify(scope,"session.quick_blocked",kind,feedback)
			return
	message = feedback
	if not core.busy() and windows.top().is_empty(): windows.open("message",scope,{"text":message})
	schedule_render()

func request(mode: String, selection: Dictionary = {}) -> Dictionary:
	return _request_session(mode,selection,false)

func _retry_session(failed: Dictionary) -> void:
	if core.busy() or core.snapshot().application!="recovery" or core.last_intent!=failed: return
	# Never promote a failed private review to a playable retry. Revalidate
	# the selection and the provider's isolated fixture on the new request.
	_request_session(str(failed.get("mode","new")),failed.get("selection",{}),failed.get("reconstruction_course")=="phase-only-v1")

func _request_session(mode: String, selection: Dictionary, review: bool) -> Dictionary:
	if mode in ["new", "load"] and host.controller.route != "main_menu":
		return {"kind": "unavailable", "reason": "Complete required startup checks first."}
	_counter += 1
	var intent := {"id":"shell-%d" % _counter,"mode":mode,"selection":selection.duplicate(true),"origin":core.snapshot().session}
	if review and mode=="load": intent["reconstruction_course"] = "phase-only-v1"
	return core.request(intent)

func return_to_setup() -> void:
	if core.snapshot().session.is_empty():
		host.controller.open_setup()
		schedule_render()
	else:
		setup_pending = true
		var checked := request("return")
		if checked.kind != "pending":
			setup_pending = false

func dispose() -> void:
	_end_disclosure()
	if player_magic_input != null: player_magic_input.dispose()
	if save_picker != null: save_picker.dispose()
	if creation_view != null: creation_view.dispose()
	if inventory_view != null: inventory_view.dispose()
	if ground != null:
		host.controller.controls.detach(ground)
		ground.dispose()
	if is_instance_valid(movement_audio): movement_audio.free()
	if is_instance_valid(spell_presentation): spell_presentation.retire(spell_presentation._scope); spell_presentation.free()
	if is_instance_valid(utility_presentation): utility_presentation.retire(utility_presentation._scope); utility_presentation.free()
	if is_instance_valid(local_audio): local_audio.retire(local_audio.scope); local_audio.free()
	if is_instance_valid(interaction_targets): interaction_targets.free()
	if movement_audio_preferences != null:
		host.controller.controls.detach(movement_audio_preferences)
		movement_audio_preferences.dispose()
		movement_audio_preferences = null
	_movement_audio_cue = Callable()
	_movement_audio_ready = Callable()
	death_view.free()
	if is_instance_valid(rest_view): rest_view.free()
	if is_instance_valid(status_view): status_view.free()
	if is_instance_valid(character_view): character_view.free()
	if is_instance_valid(spellbook_view): spellbook_view.free()
	if is_instance_valid(quick_use): quick_use.free()
	if is_instance_valid(lantern_picker): lantern_picker.free()
	if is_instance_valid(place_map): place_map.free()
	if is_instance_valid(automap_view): automap_view.free()
	gameplay_hud.free()
	vitals_view.free()
	if is_instance_valid(placement): placement.free()
	if is_instance_valid(dungeon_assembly):
		dungeon_assembly.dispose()
		dungeon_assembly.free()
	Input.joy_connection_changed.disconnect(controller_connection_changed)
	host.controller.controls.detach(action_input)
	host.controller.controls.detach(view)
	host.controller.controls.detach(player_combat_input)
	player_combat_input.dispose()
	view.dispose()
	if is_instance_valid(view_camera): view_camera.free()
	if binding_editor != null: binding_editor.dispose()
	host.controller.controls.dispose()
	action_input.dispose()
	creation_cinematics.dispose()
	if is_instance_valid(video_playback): video_playback.free()
	if is_instance_valid(dungeon_music):
		dungeon_music.retire(core.snapshot().session)
		dungeon_music.free()
	if is_instance_valid(music_playback): music_playback.free()
	_prompt_owners.clear()
	for connection: Dictionary in windows.changed.get_connections():
		windows.changed.disconnect(connection.callable)
	var notice: Signal = core.factions.membership.recruitment.notice
	if notice.is_connected(_guild_notice): notice.disconnect(_guild_notice)
	core.dispose()

func _controller_changed() -> void:
	# Selection/reconnection can prime held hardware without a preceding UI press.
	for value: Dictionary in action_input.physical_down():
		if value.device >= 0:
			_ui_controller_down["%d:%s:%d" % [value.device,value.kind,value.code]] = {"consumed":true}
	if not _on_title(): schedule_render()

func controller_connection_changed(device: int, connected: bool) -> void:
	action_input.connection_changed(device,connected)
	# Before explicit device selection, any controller can operate startup.
	# ActionInput primes the selected device only. Fence other held UI inputs
	# until their up event as well, without polling hardware on idle frames.
	if connected and action_input.selected_controller < 0 and Input.get_connected_joypads().has(device):
		for code in JOY_BUTTON_MAX:
			if Input.is_joy_button_pressed(device,code):
				_ui_controller_down["%d:button:%d" % [device,code]] = {"consumed":true}
		for axis: int in [JOY_AXIS_TRIGGER_LEFT,JOY_AXIS_TRIGGER_RIGHT]:
			if Input.get_joy_axis(device,axis) > 0.45:
				_ui_controller_down["%d:trigger:%d" % [device,axis]] = {"consumed":true}
				_ui_triggers["%d:trigger:%d" % [device,axis]] = true
	if not connected:
		for table: Dictionary in [_ui_controller_down,_ui_triggers]:
			for key: String in table.keys():
				if key.begins_with("%d:" % device): table.erase(key)
		for identity: String in _recovery_inputs.keys():
			if identity.begins_with("joy:%d:" % device): capture_recovery(false,false,identity)

func focus_changed(focused: bool) -> void:
	if not focused and _focus_hold == 0:
		if is_instance_valid(quick_use): quick_use.interrupt()
		if is_instance_valid(lantern_picker): lantern_picker.interrupt()
		if binding_editor != null and not binding_editor.capture.is_empty():
			host.controller.controls.status = "Capture cancelled on focus loss; slot unchanged."
			binding_editor.stop_capture()
		_focus_hold = core.gates.acquire("focus", "", ["simulation", "input", "music"])
	elif focused and _focus_hold != 0:
		action_input.reconcile_focus_return()
		for identity: String in _recovery_inputs.keys():
			var down := Input.is_physical_key_pressed(KEY_ESCAPE)
			if identity.begins_with("joy:"):
				var parts := identity.split(":")
				down = Input.is_joy_button_pressed(int(parts[1]),int(parts[2]))
			if not down: capture_recovery(false,false,identity)
		core.gates.release(_focus_hold, "focus")
		_focus_hold = 0
	schedule_render()

func pause() -> void:
	if core.snapshot().ready and windows.top().is_empty() and recovery.kind().is_empty():
		windows.open("pause", core.snapshot().session)

func capture_recovery(pressed: bool, echo := false, identity := "escape") -> void:
	if echo: return
	if pressed and core.world.crossing.dismiss(): return
	if not pressed:
		_recovery_inputs.erase(identity)
		if _recovery_inputs.is_empty(): windows.capture("options",false)
		return
	if _recovery_inputs.has(identity): return
	_recovery_inputs[identity] = true
	if _recovery_inputs.size() != 1: return
	windows.capture("options",true)
	if _recovery_hold == 0:
		_recovery_hold = core.gates.acquire("recovery-input","",["input"])

func finish_recovery_dispatch() -> void:
	if _recovery_hold != 0:
		var token := _recovery_hold
		_recovery_hold = 0
		core.gates.release(token,"recovery-input")

func deliver_input() -> Array[Dictionary]:
	var shortcuts: Array = []
	var context := windows.context_generation
	var scope := core.gates.session
	var results: Array[Dictionary] = action_input.deliver(func(edge: Dictionary) -> Dictionary:
		if edge.action in ["center_view","cursor_toggle"]:
			if edge.kind == "started":
				if edge.action == "center_view": view.center()
				else: view.toggle()
			return {"kind":"view_consumed"}
		if Windows.PRIORITY.has(edge.action):
			if edge.kind == "started": shortcuts.append(edge)
			return {"kind":"shortcut_candidate"}
		if edge.action == "hud_toggle" and edge.kind == "started":
			core.gates.hud_preference = not core.gates.hud_preference
			schedule_render()
			return {"kind":"applied"}
		if player_combat_input.edge(edge): return {"kind":"player_combat_request","result":player_combat_input.last_result.duplicate(true)}
		if player_magic_input.edge(edge): return {"kind":"magic_request","result":player_magic_input.last_result.duplicate(true)}
		if core.interactions.edge(edge): return {"kind":"world_interaction","result":core.interactions.last_result.duplicate(true)}
		if ground != null and ground.edge(edge): return {"kind":"ground_request"}
		edge.make_read_only()
		gameplay_edge.emit(edge)
		return {"kind":"intent_delivered"})
	if shortcuts.is_empty(): return results
	if context == windows.context_generation and scope == core.gates.session and action_input.context_current(shortcuts[0]):
		var selected := windows.dispatch_actions(shortcuts.map(func(edge: Dictionary): return edge.action))
		if selected.kind == "dispatch":
			var opened: Dictionary
			match selected.action:
				"quicksave": quicksave(); return results
				"quickload": quickload(); return results
				"inventory": opened = open_inventory()
				"status": opened = open_status()
				"vitals": opened = open_vitals()
				"character": opened = open_character()
				"spellbook": opened = open_spellbook()
				"magic_item": opened = quick_use.open()
				"notebook": opened = core.world.readables.notebook(self)
				"automap": opened = open_automap()
				"travel": opened = place_map.open(false)
				"rest": opened = open_rest()
				"journal": opened = core.quests.present_journal()
				_: opened = {"ok":false,"kind":"unsupported"}
			if scope != core.gates.session: return results
			if opened.ok: message = ""
			elif selected.action == "magic_item" and opened.get("kind") == "quick_notice":
				gameplay_hud.notify(scope,{"key":opened.key,"context":"magic-item","text":opened.text})
			elif selected.action=="travel" and opened.get("kind")=="travel_indoors":
				gameplay_hud.notify(scope,{"key":"travel.indoors","context":"world-map","text":opened.text})
			elif windows.top().is_empty():
				if opened.has("reason"): core.diagnostic.emit(opened.reason)
				var fallback := "%s is unavailable." % str(selected.action).capitalize()
				if scope == _native_reveal_scope:
					recovery.notify(scope,"session.unavailable",selected.action,recovery.label(selected.action,fallback))
				else: message = fallback; schedule_render()
		elif not windows.last_feedback.is_empty():
			if scope == _native_reveal_scope:
				recovery.notify(scope,"session.quick_blocked","conflict",recovery.label("conflict",windows.last_feedback))
			else: message = windows.last_feedback; schedule_render()
	return results

func options() -> void:
	var top := windows.top()
	if top.get("window")=="talk": core.conversation.close(true); return
	if top.get("window") == "magic-choice": respond_magic_choice(top,""); return
	if top.get("window") in ["journal","journal-edit"] and is_instance_valid(core.quests.journal.view): core.quests.journal.view.back(); return
	if top.get("window") == "reading": core.world.readables.back(); return
	if top.get("window") == "spellbook" and not core.busy(): spellbook_view.back(); return
	if top.get("window") == "magic_item" and not core.busy(): quick_use.close(); return
	if top.get("window") in ["place-map","place-map-child"] and not core.busy(): place_map.back(); return
	if top.get("window") in ["automap","automap-child"] and not core.busy(): automap_view.back(); return
	if top.get("window") in ["rest","rest-blocked"]: rest_view.back(); return
	if top.get("window") == "status-info" and not core.busy(): status_view.back(); return
	if top.get("window") == "character-sheet" and not core.busy(): character_view.back(); return
	if top.get("window") == "save-picker" and save_picker != null:
		if core.busy() and core.snapshot().phase in ["preflight","confirmation","disclosure"]: core.cancel(core.ticket())
		else: save_picker.back()
		return
	if top.get("window") == "inventory-quantity" and inventory_view != null:
		inventory_view.cancel_quantity()
		return
	if top.get("window") == "inventory" and inventory_view != null:
		if lantern_picker.active(): lantern_picker.close(); return
		inventory_view.close()
		return
	if top.get("window") == "creation" and creation_view != null:
		if creation_view.cancel_nested(): return
		# Leaving cancellable admitted creation must also cancel CORE's captured
		# operation; discarding the runtime draft alone cannot abandon live work.
		if core.busy() and core.snapshot().phase == "preflight": core.cancel(core.ticket())
		elif core.busy() and core.snapshot().phase == "confirmation": core.confirm(core.ticket(),false)
		creation_view.exit()
		return
	if top.get("window") == "controls":
		close_controls()
		return
	if top.is_empty() and host.controller.menu_entered and host.controller.route == "optional_setup" and quit_phase.is_empty():
		host.controller.cancel_setup()
		host.render()
		return
	if not top.is_empty():
		if top.window == "prompt":
			if top.data.get("authored",false):
				if is_instance_valid(dungeon_message): dungeon_message.back()
				return
			var response := "cancel" if top.data.get("responses", []).has("cancel") else "ok" if top.data.get("kind") == "information" else ""
			if not response.is_empty():
				windows.respond(top.id, response, func(choice: String, data: Dictionary) -> Dictionary:
					return _prompt_owners[top.id].call({"prompt": top.id, "response": choice, "text": data.get("draft", "")}))
		else:
			if windows.close(top.id).kind == "blocked" and top.window == "settings":
				windows.open("discard_settings", core.snapshot().session, {"required_choice": true})
	else:
		pause()

func _on_title() -> bool:
	return host.controller.route == "main_menu" and windows.top().is_empty() and quit_phase.is_empty() and not core.busy() and core.snapshot().application == "menu"

func show_controller_choices() -> void:
	for device: int in action_input.controllers():
		if device != action_input.selected_controller:
			var name := Input.get_joy_name(device)
			var suffix := " %d" % device
			if not name.is_empty(): suffix += " · "+name
			var item: Button = host.menu_button("controller",func(): action_input.select_controller(device))
			item.set_meta("focus_id","controller-%d" % device)
			item.set_meta("menu_suffix",suffix)
			item.text += suffix

func _activate_title(key: String, context: int) -> void:
	# Windows change synchronously, before deferred paint removes the old buttons.
	if context != windows.context_generation or not _on_title() or _focus_hold != 0: return
	_title_focus = key
	match key:
		"new_game": open_creation()
		"load_game": open_save_picker("load")
		"settings":
			host.controller.open_setup()
			host.render()
		"quit": request_quit()

func _render_title(view_scale: float) -> void:
	# Center in the existing focus-following scroll parent, allowing overflow.
	host.panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	host.panel.alignment = BoxContainer.ALIGNMENT_CENTER
	host.label(host.menu_text("heading"),36)
	var heading: Label = host.panel.get_child(-1)
	heading.set_meta("menu_key","heading")
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# ScrollContainer reveals the control rect, excluding the stock focus
	# style's outer expansion. Keep the whole ring inside at either limit.
	var outline := host.get_theme_stylebox("focus","Button") as StyleBoxFlat
	if outline != null:
		outline = outline.duplicate()
		outline.set_expand_margin_all(0)
	for key: String in ["new_game","load_game","settings","quit"]:
		var action := _activate_title.bind(key,windows.context_generation)
		if key == "quit": host.essential_button("quit",action)
		else: host.menu_button(key,action)
		var item: Button = host.panel.get_child(-1)
		if outline != null: item.add_theme_stylebox_override("focus",outline)
		item.set_meta("title_action",key)
		item.set_meta("focus_id",key)
		item.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		# Leave room for the focus outline and scrollbar at 640 px minimum.
		item.custom_minimum_size = Vector2(minf(372*view_scale,528),46*view_scale)
		item.add_theme_font_size_override("font_size",ceili(18*view_scale))

func render() -> void:
	# Reconcile against the current owner state, never the callback that
	# queued this render. Fold the recovery window's own signals into it.
	_render_pending = true
	recovery.synchronize()
	var backdrop := host.get_node_or_null("StartupBackdrop")
	if backdrop != null: backdrop.visible = not core.snapshot().ready or core.busy() or core.gates.session.is_empty() or not windows.top().is_empty()
	_render_pending = false
	host.clear()
	var native_view := native_gameplay_view()
	var margin: MarginContainer = host.panel.get_parent().get_parent()
	var top_window: String = windows.top().get("window","")
	var top_prompt := windows.top()
	var dungeon_text: bool = top_window == "prompt" and top_prompt.data.get("dungeon",false) and quit_phase.is_empty() and (not core.busy() or (core.quests.opening.current() and core.quests.messages.current(top_prompt.id)))
	if is_instance_valid(dungeon_message) and (not dungeon_text or dungeon_message.layer.id != top_prompt.id):
		dungeon_message.hide()
		dungeon_message.queue_free()
		dungeon_message = null
	if is_instance_valid(talk_view) and talk_view.layer!=core.conversation.window:
		talk_view.hide()
		talk_view.queue_free()
		talk_view = null
	if is_instance_valid(talk_view): talk_view.visible = top_window=="talk" and quit_phase.is_empty()
	if top_window=="talk" and quit_phase.is_empty() and not core.busy():
		if backdrop!=null: backdrop.visible = false
		margin.visible = false
		if not is_instance_valid(talk_view):
			talk_view = preload("res://scripts/ui/talk_view.gd").new()
			host.add_child(talk_view)
			talk_view.open(self,top_prompt.id)
		view._sync()
		return
	if dungeon_text:
		if backdrop != null: backdrop.visible = false
		margin.visible = false
		if is_instance_valid(_staged_question) and _staged_question.layer.id==top_prompt.id:
			dungeon_message = _staged_question
			_staged_question = null
			dungeon_message.reveal_native()
		elif not is_instance_valid(dungeon_message):
			dungeon_message = preload("res://scripts/ui/dungeon_message.gd").new()
			host.add_child(dungeon_message)
			dungeon_message.open(self,top_prompt,_prompt_owners[top_prompt.id])
		view._sync()
		return
	var picker_on_top := top_window == "magic_item"
	var standalone := top_window in ["status-info","character-sheet","spellbook","magic_item","reading","journal","journal-edit","automap","automap-child","place-map","place-map-child"] and not core.busy()
	if picker_on_top and (action_input.disconnect_pending() or core.busy() or not quit_phase.is_empty()):
		quick_use.interrupt()
		standalone = false
	if quit_phase.is_empty() and (standalone or top_window in ["rest","rest-blocked"]):
		if top_window not in ["rest","character-sheet"] and backdrop != null: backdrop.visible = false
		if picker_on_top: quick_use.synchronize()
		margin.visible = false
		view._sync()
		return
	margin.visible = not native_view
	if windows.top().get("window") == "magic-choice" and core.snapshot().ready and not core.busy():
		if backdrop != null: backdrop.visible = false
		host.panel.add_theme_constant_override("separation",12)
		render_magic_choice(windows.top())
		view._sync()
		return
	if native_view:
		host.logging_status = null
		host.get_viewport().gui_release_focus()
		vitals_view.release_navigation_focus()
		view._sync()
		return
	var showing_creation: bool = creation_view != null and creation_view.active() and windows.top().get("window") == "creation" and not core.busy()
	var showing_inventory: bool = windows.top().get("window") in ["inventory","inventory-quantity"] and not core.busy()
	var showing_picker: bool = windows.top().get("window") == "save-picker" and not core.busy()
	var view_scale: float = host.controller.providers.view_composition.effective_ui_scale() if host.controller.providers.get("view_composition") != null else 1.0
	host.panel.add_theme_constant_override("separation",0 if showing_inventory else roundi(14*view_scale))
	for side in ["top","bottom","left","right"]:
		margin.add_theme_constant_override("margin_"+side,0 if showing_inventory or showing_creation else (24 if showing_picker else 36))
	var title := _on_title()
	if not title and not showing_creation and not showing_inventory and not showing_picker: host.label("Daggerfall GD", 30)
	host.logging_status = Label.new()
	host.logging_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	host.panel.add_child(host.logging_status)
	host.update_logging_warning()
	if (showing_inventory or showing_picker) and host.logging_status.text.is_empty(): host.logging_status.hide()
	var state := core.snapshot()
	if host.controller.settings != null and host.controller.settings.accepted != null:
		host.controller.controls.attach(action_input)
		host.controller.controls.attach(view)
		host.controller.controls.attach(player_combat_input)
	if not message.is_empty() and not showing_inventory and not showing_picker and windows.top().get("window") != recovery.WINDOW:
		host.label(message)
		if not _save_feedback_text.is_empty() and message.begins_with(_save_feedback_text): host.panel.get_child(host.panel.get_child_count()-1).tooltip_text = _save_diagnostic
	if action_input.disconnect_pending():
		host.label("Selected controller disconnected. Reconnection requires explicit Continue.")
		if action_input.controllers().has(action_input.selected_controller):
			host.button("Continue with Controller", func(): action_input.continue_controller())
		host.button("Continue with Keyboard / Mouse", action_input.continue_keyboard)
		if picker_on_top and not core.busy() and quit_phase.is_empty():
			view._sync()
			return
	elif not title and top_window != "controls":
		show_controller_choices()
	if not quit_phase.is_empty():
		render_quit()
		return
	if windows.top().get("window") == recovery.WINDOW and not core.busy() and state.ready and state.status == "alive":
		recovery.render(windows.top())
		restore_focus()
		view._sync()
		return
	if windows.top().get("window") == "vitals_details":
		host.label(vitals_view.effect_text.title)
		host.button(vitals_view.effect_text.close,vitals_view.close_details)
		host.button(vitals_view.effect_text.status,func(): vitals_view.close_details(); open_status(true))
		restore_focus()
		return
	if windows.top().get("window") == "controls":
		binding_editor.render(host)
		restore_focus()
		return
	if core.cleanup_blocked():
		host.label(save_text("load.cleanup_blocked","Cleanup incomplete. New sessions remain blocked."))
		host.button(save_text("load.retry_cleanup","Retry Cleanup"), func(): core.retry_cleanup(); schedule_render())
		host.essential_button("quit", request_quit)
		return
	if core.busy():
		var operation_ticket := core.ticket()
		host.label(save_text("load.operation","Session operation: {phase:string:plain}",{"phase":save_text("load.phase."+state.phase,state.phase)}))
		var operation_details := core.operation_details()
		var reconstruction_phase: String = operation_details.reconstruction.get("phase","")
		var completion_phase: String = operation_details.get("completion","")
		if not completion_phase.is_empty():
			host.label(save_text("load.complete."+completion_phase,"Preparing restored runtime and interface. Gameplay remains suspended."))
		elif not reconstruction_phase.is_empty() and state.phase != "reconstruction":
			host.label(save_text("load.reconstruct."+reconstruction_phase,"Restoring saved owner state. Gameplay remains unavailable."))
		if operation_details.selection.get("schema") == "native-load-selection-v1":
			var presentation: RefCounted = host.controller.providers.get("presentation")
			host.label(preload("res://scripts/save/presentation.gd").details(operation_details.selection.reference.metadata,operation_details.selection.reference.identity,host.controller.providers.get("definitions"),presentation.locale if presentation != null else "en"))
		for consequence: Dictionary in operation_details.consequences: host.label(consequence.text)
		if state.phase == "confirmation":
			host.label(save_text("load.confirmation","Discard unsaved progress? No automatic save will be made."))
			host.button(save_text("load.keep","Keep Playing"), func(): core.confirm(operation_ticket, false))
			host.button(save_text("load.discard","Discard and Continue"), func(): core.confirm(operation_ticket, true))
		elif state.phase == "preflight":
			host.essential_button("cancel", func(): core.cancel(operation_ticket))
		elif state.phase == "disclosure":
			host.label(save_text("load.disclosure","Prepared recovery consequences are shown above. You may cancel before replacement."))
			host.essential_button("cancel",func(): core.cancel(operation_ticket))
			host.button(save_text("load.continue","Continue loading"),func(): core.continue_disclosure(operation_ticket))
			begin_load_disclosure(operation_ticket,operation_details.consequences)
		elif state.phase == "reconstruction":
			host.label(save_text("load.reconstruction_gated","Reconstruction review complete. Gameplay remains unavailable until final load readiness is implemented."))
			host.button(save_text("load.end_review","Clean up reconstruction review"),func(): core.end_reconstruction_review(operation_ticket))
		else:
			host.label(save_text("load.replacing","Replacement has started. Wait for completion or recovery."))
			if core.last_intent.get("reconstruction_course") == "phase-only-v1" and state.phase in ["baseline","initializing"]:
				host.button(save_text("load.end_review","Clean up reconstruction review"),func(): core.end_reconstruction_review(operation_ticket))
		host.essential_button("quit", request_quit)
		restore_focus()
		return
	if state.application != "recovery" and windows.top().get("window") == "save-picker" and save_picker != null:
		var picker_view := preload("res://scripts/save/slot_picker_view.gd").new()
		host.panel.add_child(picker_view)
		picker_view.bind(save_picker,self)
		view._sync()
		return
	if state.application == "recovery":
		if not state.session.is_empty():
			if core.world.residency.failed:
				host.label(recovery.label("arrival_failed","Location unavailable. Load a saved game from the title screen."))
			else:
				host.label(recovery.label("service","A required game service stopped. Return to the title screen to start again or load a save."))
			host.button(recovery.label("title","Return to Title"),func(): request("return"))
		else:
			host.label(save_text("load.recovery","Session unavailable. Safe recovery required. Retry starts a fresh request."))
			host.essential_button("retry",_retry_session.bind(core.last_intent.duplicate(true)))
			host.button(save_text("load.main_menu","Return to Main Menu"), func(): core.recover_menu())
			host.essential_button("return_setup", return_to_setup)
	elif state.status == "dead":
		host.label("You have died.",24)
		host.button("Return to Title",func(): request("return"))
	elif state.session.is_empty():
		if windows.top().get("window") == "creation" and creation_view != null and creation_view.active():
			creation_view.render()
			return
		_render_title(view_scale)
		restore_focus()
		view._sync()
		return
	else:
		# Save feedback was already rendered above with its diagnostic tooltip.
		if top_window == "message" and not message.is_empty() and message == _save_feedback_text and top_prompt.data.get("text") == message:
			host.button("OK", func():
				message = ""
				windows.close(top_prompt.id))
			restore_focus()
			view._sync()
			return
		if not showing_inventory:
			host.label("Active session", 18)
			host.label("HUD" if core.gates.hud_visible() else "")
		var top := windows.top()
		if top.is_empty():
			if core.gates.hud_visible(): host.label("Mode: "+core.interactions.mode_label())
			host.label("Session ready.")
			host.button("Pause", pause)
		elif top.window == "pause":
			host.label("Paused", 24)
			host.button("Resume", func(): windows.close(top.id))
			if core.world.projection(state.session).get("state",{}).get("scenario",{}).get("capability") == "dungeon-geometry-native-v1":
				host.label("Geometry review: source doors are closed; mechanisms, population, treasure and exterior travel are deferred. Walking saves preserve this review composition.",15)
				host.label(core.world.projection(state.session).state.knowledge.label+"\nPhysical position (metres): "+str(placement.snapshot().position),15)
			elif m2_walking(): host.label("Finish your swing and close inventory before saving." if core.physical.available() else "Save/load is available. Combat, opponents and loot are pending.",15)
			recovery.render_pause(top)
			if not core.corpses.recovery_preparations(state.session).is_empty(): render_remains_recovery(state.session)
			host.button("Save",func(): open_save_picker("save"))
			host.button("Load",func(): open_save_picker("load"))
			host.label("Sound and presentation controls are available in Settings.", 15)
			host.button("Settings", func(): windows.open("settings", state.session))
			host.button("Return to Title", func(): request("return"))
			host.essential_button("return_setup", return_to_setup)
		elif top.window == "settings":
			render_settings(top)
		elif top.window == "magic-choice":
			render_magic_choice(top)
		elif top.window == "inventory" and inventory_view != null:
			inventory_view.render()
			return
		elif top.window == "character-view-recovery":
			host.label("The selected Character Sheet view is unavailable.")
			host.button("Use built-in Character Sheet for this opening",func(): windows.close(top.id,true); open_character(true))
			host.button("Cancel",func(): windows.close(top.id,true))
		elif top.window == "spellbook-view-recovery":
			host.label("Spellbook view failed (%s). Choose the built-in view or Cancel." % top.data.provider)
			host.button("Use built-in Spellbook for this opening",_recover_spellbook.bind(top.id))
			host.button("Cancel",windows.close.bind(top.id,true))
		elif top.window == "automap-view-recovery":
			host.label("Automap replacement is unavailable. Repair the selected view or choose the built-in view for this opening.")
			host.button("Use built-in Automap for this opening",_recover_automap.bind(top.id))
			host.button("Cancel",func(): windows.close(top.id,true); schedule_render())
		elif top.window == "status-view-recovery":
			host.label("Status view unavailable: "+_status_failed_provider)
			host.button("Use built-in Status for this opening",func(): windows.close(top.id,true); open_status(true); schedule_render())
			host.button("Cancel",func(): windows.close(top.id,true); schedule_render())
		elif top.window == "rest-view-recovery":
			host.label("Rest view unavailable: "+_rest_failed_provider)
			host.button("Use built-in Rest for this opening",func(): windows.close(top.id,true); open_rest(true); schedule_render())
			host.button("Back",func(): windows.close(top.id,true))
		elif top.window == "inventory-quantity" and inventory_view != null:
			inventory_view.render_quantity()
			return
		elif top.window == "discard_settings":
			host.label("Unapplied preference edit")
			host.button("Keep Editing", func(): windows.close(top.id, true))
			host.button("Apply", func():
				windows.close(top.id, true)
				var parent := windows.top()
				var checked: Dictionary = host.controller.settings.apply({"startup/show_setup": parent.data.get("draft", false)})
				message = "Accepted; pending next launch." if checked.ok else "Accepted but not saved. Retry Save."
				windows.update_data(parent.id, {"required_choice": false})
				schedule_render())
			host.button("Discard", func():
				windows.close(top.id, true)
				windows.close(windows.top().id, true))
		elif top.window == "message":
			host.label(str(top.data.get("text", "")))
			host.button("OK", func(): windows.close(top.id))
		elif top.window == "prompt":
			var prompt := preload("res://scripts/session/session_prompt.gd").new()
			host.panel.add_child(prompt)
			prompt.bind(windows, top, _prompt_owners[top.id],host.controller.providers.get("presentation"))
	host.essential_button("quit", request_quit)
	if host.controller.providers.get("preferences") != null:
		host.button("Mod Preferences", host.open_preferences)
		host.button("Translation Import / Export", host.open_authoring)
	if host.controller.providers.get("presentation") != null:
		host.show_language_settings()
	restore_focus()
	view._sync()

func restore_focus() -> void:
	if windows.top().get("window") == "magic_item": return
	if windows.top().get("window") == "save-picker" and not core.busy(): return
	if windows.top().get("window") in ["inventory","inventory-quantity"]: return
	if windows.top().get("window") == "creation": return # Creation owns nested controls and text focus by stable action identity.
	if windows.top().is_empty() and core.gates.gameplay_input():
		# Returning to gameplay must not leave Space/Enter or controller Confirm
		# armed on the placeholder shell's Pause button. Menus retain UI focus.
		host.get_viewport().gui_release_focus()
		vitals_view.release_navigation_focus()
		return
	# Stock safe initial focus; restored identity is independent of the old Control.
	if windows.top().get("window") == "prompt":
		return # Prompt owns its safe choice, unarmed choice or active text field.
	var focus_id := str(windows.top().get("focus", ""))
	if _on_title(): focus_id = _title_focus
	var layer_id := str(windows.top().get("id", ""))
	var fallback: Control
	var candidates: Array = host.panel.get_children()
	for parameter: SpinBox in host.panel.find_children("ViewParameter*","SpinBox",true,false): candidates.append(parameter.get_line_edit())
	for child in candidates:
		if child is Button or (child is LineEdit and child.has_meta("focus_id")) or (child is HSlider and child.has_meta("focus_id")):
			if fallback == null:
				fallback = child
			var identity := str(child.get_meta("focus_id",child.text if child is Button or child is LineEdit else ""))
			if identity == focus_id:
				fallback = child
			if not child.has_meta("focus_bound"):
				child.set_meta("focus_bound", true)
				if child.has_meta("title_action"):
					child.focus_entered.connect(func(): _title_focus = identity)
				else:
					child.focus_entered.connect(func(): windows.remember_focus(layer_id, identity))
	if fallback != null:
		fallback.grab_focus()

func unavailable(text: String, reason: String) -> void:
	var button := Button.new()
	button.text = text + " · unavailable"
	button.disabled = true
	button.tooltip_text = reason
	host.panel.add_child(button)

func render_remains_recovery(scope: String) -> void:
	var id: String = windows.top().id
	var outstanding: Array = core.corpses.recovery_preparations(scope)
	if outstanding.is_empty(): return
	var fact: Dictionary = core.corpses.projection(scope,outstanding.front())
	var expected := {"actor":fact.actor,"corpse":fact.corpse,"revision":fact.revision}
	host.label(recovery.label("remains_pause","Some remains are not ready to inspect."))
	host.button(recovery.label("retry_remains","Retry remains preparation"),func():
		if core.busy() or core.gates.session != scope or windows.top().get("id") != id: return
		var checked: Dictionary = core.corpses.retry_preparations(scope,expected)
		if core.gates.session != scope or windows.top().get("id") != id: return
		windows.update_data(id,{"feedback":recovery.label("ready","Remains are ready.") if checked.ok else recovery.label("not_ready","Remains are still unavailable.")})
		schedule_render())

func _render_music_mix(window_id: String, generation: int) -> void:
	var preferences: RefCounted = host.controller.providers.media_preferences
	var mute := CheckButton.new()
	mute.name = "MusicMute"
	mute.text = "Mute music"
	mute.button_pressed = preferences.music_muted()
	mute.set_meta("focus_id",preferences.MUSIC_MUTE)
	host.panel.add_child(mute)
	host.label("Music volume")
	var slider := HSlider.new()
	slider.name = "MusicVolume"
	slider.max_value = 100
	slider.step = 1
	slider.value = preferences.music_percent()
	slider.tooltip_text = "Music volume"
	slider.set_meta("focus_id",preferences.MUSIC_VOLUME)
	host.panel.add_child(slider)
	var status := Label.new()
	status.hide()
	host.panel.add_child(status)
	var apply := func(key: String, value: Variant):
		if host.render_generation != generation or windows.top().get("id") != window_id: return
		var result: Dictionary = preferences.select_music_mix(key,value)
		status.show()
		if result.get("application") != "accepted":
			status.text = "Music preference rejected."
			slider.set_value_no_signal(preferences.music_percent())
			mute.set_pressed_no_signal(preferences.music_muted())
		else:
			status.text = "Music preference saved." if result.ok else "Music preference applied. Retry Save to keep it after restart."
	var drag := {"active":false}
	mute.toggled.connect(func(value: bool): apply.call(preferences.MUSIC_MUTE,value))
	slider.drag_started.connect(func(): drag.active = true)
	slider.drag_ended.connect(func(changed: bool):
		drag.active = false
		if changed: apply.call(preferences.MUSIC_VOLUME,slider.value))
	slider.value_changed.connect(func(value: float):
		if not drag.active: apply.call(preferences.MUSIC_VOLUME,value))

func render_settings(top: Dictionary) -> void:
	var audio_preferences: RefCounted = host.controller.providers.local_audio_preferences
	var audio_generation: int = host.render_generation
	for key: String in ["audio/mute","audio/world_muffling"]:
		var toggle := CheckButton.new(); toggle.name = "SoundMute" if key == "audio/mute" else "WorldSoundMuffling"
		toggle.text = "Mute sound effects" if key == "audio/mute" else "World Sound Muffling"
		toggle.button_pressed = audio_preferences.value(key); toggle.set_meta("focus_id",key); host.panel.add_child(toggle)
		toggle.toggled.connect(func(enabled: bool):
			if host.render_generation == audio_generation and windows.top().get("id") == top.id:
				message = audio_preferences.message(audio_preferences.select(key,enabled)); schedule_render())
	host.label("Sound effects volume")
	var sound_gain := HSlider.new(); sound_gain.name = "SoundEffectsVolume"; sound_gain.min_value = 0; sound_gain.max_value = 100; sound_gain.step = 1
	sound_gain.set_meta("focus_id","audio/effects_percent")
	sound_gain.value = audio_preferences.value("audio/effects_percent"); sound_gain.tooltip_text = "Sound effects volume"; host.panel.add_child(sound_gain)
	sound_gain.value_changed.connect(func(value: float):
		if host.render_generation == audio_generation and windows.top().get("id") == top.id:
			message = audio_preferences.message(audio_preferences.select("audio/effects_percent",value)); schedule_render())
	if is_instance_valid(dungeon_music): _render_music_mix(top.id,audio_generation)
	var composition: Node = host.controller.providers.get("view_composition")
	var window_id: String = top.get("id","")
	host.show_fps_setting(func(): return windows.top().get("id","") == window_id)
	if is_instance_valid(composition): composition.render_settings(host.panel,func(text: String): message = text; schedule_render(),func(): return windows.top().get("id","") == window_id)
	var world_materials: RefCounted = host.controller.providers.get("world_materials")
	if world_materials != null:
		var preset := OptionButton.new()
		preset.name = "WorldMaterialPreset"
		var index: Dictionary = world_materials.definitions.domain_index("av.world-presentation")
		var choices: Array = index.get("presets",[])
		for choice in choices:
			preset.add_item(choice.label)
			if choice.id == world_materials.selected: preset.select(preset.item_count-1)
		preset.item_selected.connect(func(index: int):
			var result: Dictionary = world_materials.select(choices[index].id)
			message = "Material preset saved." if result.ok else "Material preset applied, not saved. Retry Save." if result.get("application") == "accepted" else "Material preset rejected: "+str(result.get("kind","unavailable"))
			schedule_render())
		host.panel.add_child(preset)
	host.show_npc_settings(func(): return windows.top().get("id","") == window_id)
	var combat_preferences: RefCounted = host.controller.providers.get("combat_preferences")
	if combat_preferences == null: combat_preferences = preload("res://scripts/av/combat_preferences.gd").new()
	for preference: String in [combat_preferences.BLOOD,combat_preferences.VOICES,combat_preferences.PLAYER_VOICES,combat_preferences.DEATH_TEXT]:
		var toggle := CheckButton.new()
		toggle.name = "DeathText" if preference == combat_preferences.DEATH_TEXT else "BloodEffects" if preference == combat_preferences.BLOOD else "PlayerPainVoices" if preference == combat_preferences.PLAYER_VOICES else "PainVoices"
		toggle.text = "Enemy death messages" if preference == combat_preferences.DEATH_TEXT else "Blood Effects" if preference == combat_preferences.BLOOD else "Player Pain Voices" if preference == combat_preferences.PLAYER_VOICES else "NPC pain voices"
		toggle.button_pressed = combat_preferences.value(preference)
		host.panel.add_child(toggle)
		toggle.toggled.connect(func(enabled: bool):
			message = combat_preferences.message(combat_preferences.select(preference,enabled)); schedule_render())
	var flashing := OptionButton.new()
	flashing.name = "FlashingEffects"
	var flash_values := ["normal","reduced","off"]
	for value in flash_values:
		flashing.add_item("Flashing Effects: "+value.capitalize())
		if value == combat_preferences.value(combat_preferences.FLASH): flashing.select(flashing.item_count-1)
	host.panel.add_child(flashing)
	flashing.item_selected.connect(func(index: int):
		message = combat_preferences.message(combat_preferences.select(combat_preferences.FLASH,flash_values[index])); schedule_render())
	host.label("Settings · startup", 24)
	host.menu_button("controls",open_controls)
	var check := CheckBox.new()
	check.text = "Show setup at startup (next launch)"
	check.button_pressed = top.data.get("draft", host.controller.settings.value(host.controller.settings.accepted, "startup/show_setup"))
	host.panel.add_child(check)
	check.toggled.connect(func(value: bool):
		# Window holds a private draft; no setting is applied by navigation.
		windows.update_data(top.id, {"draft": value, "required_choice": true}))
	host.button("Apply", func():
		var checked: Dictionary = host.controller.settings.apply({"startup/show_setup": check.button_pressed})
		message = "Accepted; pending next launch." if checked.ok else "Accepted but not saved. Retry Save."
		windows.update_data(top.id, {"required_choice": false})
		schedule_render())
	host.button("Retry Save", func():
		var saved: Dictionary = host.controller.settings.save_accepted()
		if saved.ok: host.npc_setting_message = ""
		message = "Saved." if saved.ok else "Accepted but not saved."
		schedule_render())
	var banks: RefCounted = host.controller.providers.get("media_preferences")
	if banks != null:
		host.show_startup_video_setting()
		var intro := CheckButton.new()
		intro.text = "Character creation introductory videos"
		intro.button_pressed = host.controller.settings.effective.get("media/creation_videos",true)
		host.panel.add_child(intro)
		intro.toggled.connect(func(enabled: bool):
			var checked: Dictionary = banks.select_creation_videos(enabled)
			message = banks.creation_videos_message(checked)
			schedule_render())
		host.label("MIDI instrument bank (applies to the next playback)")
		var selector := OptionButton.new()
		var choices: Array = banks.choices()
		var current := str(host.controller.settings.effective.get(banks.SETTING,""))
		for index in choices.size():
			selector.add_item(choices[index].label)
			var reference := "" if choices[index].provider.is_empty() else JSON.stringify({"provider":choices[index].provider,"key":choices[index].key})
			if reference==current: selector.select(index)
		host.panel.add_child(selector)
		host.button("Apply MIDI Bank",func():
			var choice: Dictionary = choices[selector.selected]
			var checked: Dictionary = banks.select_bank(choice.provider,choice.key)
			message = "Bank selected for the next MIDI request." if checked.ok else checked.get("reason","Accepted bank preference is unsaved; Retry Save.")
			schedule_render())
		host.label("Cinematic skip input (startup and death always accept any fresh press)")
		var skip_selector := OptionButton.new()
		var skip_values := ["authored","any","skip","back"]
		for value: String in skip_values:
			skip_selector.add_item(value.capitalize())
			if value==host.controller.settings.effective.get(banks.SKIP_SETTING,"authored"): skip_selector.select(skip_selector.item_count-1)
		host.panel.add_child(skip_selector)
		host.button("Apply Cinematic Skip",func():
			var checked: Dictionary = banks.select_skip(skip_values[skip_selector.selected])
			message = banks.skip_message(checked)
			schedule_render())
	host.button("Cancel / Back", func():
		if windows.close(top.id).kind == "blocked":
			windows.open("discard_settings", core.snapshot().session, {"required_choice": true}))

func request_quit() -> void:
	if core.rest.active(): core.rest.stop(core.rest.projection().activity)
	if creation_view != null and creation_view.active() and core.busy() and core.snapshot().phase == "preflight": core.cancel(core.ticket())
	if creation_view != null and creation_view.active(): creation_view.exit()
	if not quit_phase.is_empty():
		return
	if core.travel.active() and is_instance_valid(_arrival_layer): cover_travel(false)
	_quit_hold = core.gates.acquire("shutdown", "", ["simulation", "input", "admission", "music"])
	quit_phase = "waiting"
	advance_shutdown()

func cancel_quit() -> void:
	if quit_phase not in ["waiting", "confirmation"]:
		return
	quit_phase = ""
	quit_consent_scope = ""
	if core.travel.active() and not core.travel.failed() and is_instance_valid(_arrival_layer): cover_travel(true)
	core.gates.release(_quit_hold, "shutdown")
	schedule_render()

func advance_shutdown() -> void:
	if quit_phase.is_empty():
		return
	if core.rest.pending():
		quit_phase = "waiting"
	elif core.busy() or core.saves.pending():
		quit_phase = "waiting"
	elif core.cleanup_blocked():
		quit_phase = "cleanup_failed"
	elif not core.snapshot().session.is_empty():
		if core.snapshot().status == "alive" and quit_consent_scope != core.snapshot().session:
			quit_phase = "confirmation"
		else:
			quit_phase = "teardown"
			# Session coordinator performs the same current-scope consent validation.
			request("shutdown")
			if core.snapshot().phase == "confirmation":
				core.confirm(core.ticket(), true)
	else:
		quit_phase = "preferences"
		var saved: bool = host.controller.settings == null or host.controller.settings.save_accepted().ok
		if saved and host.controller.providers.get("preferences") != null:
			saved = host.controller.providers.preferences.save_all()
		if saved: finish_quit()
	schedule_render()

func finish_quit() -> void:
	if is_instance_valid(music_playback):
		if not _media_shutdown_started:
			_media_shutdown_started = true
			quit_phase = "media_cleanup"
			host.call_deferred("settle_media_shutdown")
	else:
		quit_phase = "ready"
		host.get_tree().quit()

func settle_media_shutdown() -> void:
	var video_checked := {"ok":true}
	if is_instance_valid(video_playback): video_checked = await video_playback.shutdown()
	var checked: Dictionary = await music_playback.shutdown()
	if checked.ok and video_checked.ok:
		quit_phase = "ready"
		host.get_tree().quit()
	else:
		_media_shutdown_started = false
		quit_phase = "media_cleanup_failed"
		message = checked.reason if not checked.ok else video_checked.reason
		schedule_render()

func render_quit() -> void:
	host.label("Quit · " + quit_phase, 24)
	match quit_phase:
		"media_cleanup":
			host.label("Releasing media playback.")
		"media_cleanup_failed":
			host.label(message)
			host.button("Retry Media Cleanup",advance_shutdown)
		"waiting":
			host.label("Finishing current operation. No write or replacement will be forcibly interrupted.")
			if core.rest.active() and core.rest.projection().phase == "failed":
				host.label("Rest settlement requires recovery before shutdown.")
				host.button("Retry rest settlement",func(): core.rest.retry(); advance_shutdown())
			if core.saves.publication_state().get("recovery_required",false):
				host.label("Save commitment needs storage recovery before shutdown can release this root.")
				if not message.is_empty(): host.label(message)
				host.button("Retry Save Recovery",func():
					var checked: Dictionary = core.saves.retry_recovery()
					message = checked.get("reason","")
					advance_shutdown())
			host.button("Cancel Quit", cancel_quit)
			if core.snapshot().phase == "preflight":
				host.button("Cancel preflight", func(): core.cancel(core.ticket()); advance_shutdown())
		"confirmation":
			host.label("Discard unsaved progress and quit? No automatic save will be made.")
			host.button("Keep Playing", cancel_quit)
			host.button("Discard and Quit", func(): quit_consent_scope = core.snapshot().session; advance_shutdown())
		"cleanup_failed":
			host.label("Cleanup failed. Quit does not mean cleanup succeeded.")
			host.button("Retry Cleanup", func(): core.retry_cleanup(); advance_shutdown())
			host.button("Quit after cleanup failure", finish_quit)
		"preferences":
			host.label("Preferences could not be saved. Quitting without saving may lose accepted changes.")
			host.essential_button("retry", advance_shutdown)
			host.button("Quit Without Saving Preferences", finish_quit)
