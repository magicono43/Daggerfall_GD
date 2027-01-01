extends Control
## Session UI coordinator: only current projections and unfinished notice work.
const Book = preload("res://scripts/ui/spellbook_text.gd")
const Notices = preload("res://scripts/ui/hud_notices.gd")
const Profiles = preload("res://scripts/data/hud_profiles.gd")
const SkillOrder = preload("res://scripts/data/actor_baseline.gd")
const Text = preload("res://scripts/save/presentation.gd")
var vital_animation := preload("res://scripts/ui/vital_animation.gd").new()
var _vital_time := 0.0
var shell: RefCounted
var scope := ""
var profile := {}
var provenance := {}
var notices := Notices.new()
# Required notices use the announcement surface only when it is free.
# They cannot age out, merge, or evict a routine HUD row while waiting.
var _quest_notice := {}
var canvas: Control
var _sample: SubViewportContainer
var _viewport: SubViewport
var _textures := {}
var _pixelated := false
var _raster := Vector2i(320,200)
var _scale := 1.0
var _dock := Rect2()
var hud_effective_shrink := 1
var _last_packet := {}
var submitted := 0 # Count only, never retained descriptors/results.
var _mode_labels := {}
var _pending_skills := {} # Undelivered skill id -> also reached mastery.
var _skill_labels := {}
var _label_ticket := -1
var _label_source := 0

func _ready() -> void:
	name = "GameplayHUD"; z_index = 19
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	process_priority = 110 # Actual view and AV geometry have already resolved.
	shell.core.retiring.connect(retire)
	shell.core.interactions.routine_notice.connect(notify)
	shell.player_combat_input.routine_notice.connect(notify)
	shell.core.player_combat.hand_equipped.connect(_hand_equipped)
	shell.core.casting.routine_notice.connect(notify)
	shell.core.casting.ready_cleared.connect(_clear_aim)
	shell.core.items.utility.possession_expired.connect(_possession_expired)
	shell.core.object_spells.door_result.connect(_door_result)
	shell.core.object_spells.souls.settled.connect(_soul_settled)
	shell.core.health_effects.applied.connect(_health_applied)
	shell.core.sensing.language_pacified.connect(_language_pacified)
	shell.core.health_effects.resolved.connect(_health_resolved)
	shell.core.conditions.symptom.connect(_condition_symptom)
	shell.core.actors.advancement.increased.connect(_skill_gains)
	set_process(true)

## DFU checks both current hand anchors on inventory exit, even when this
## visit changed nothing. A two-handed reservation has just one anchor.
func inventory_closed(requester: Object, context: Dictionary) -> void:
	if scope.is_empty() or context.get("session") != scope or not is_instance_valid(requester): return
	if profile.notices.routes.get("combat.equipping") == "off": return
	var delay: Dictionary = shell.core.player_combat.hand_preparation(scope,context.actor)
	if delay.is_empty() or (delay.right == 0 and delay.left == 0): return
	var items: RefCounted = shell.core.items
	var equipment: Dictionary = items.equipment.projection(requester,context)
	if not equipment.ok or equipment.pending: return
	var presentation: RefCounted = shell.host.controller.providers.presentation
	var locale: String = presentation.locale if presentation != null else "en"
	for hand: String in ["right","left"]:
		if delay[hand] == 0: continue
		for entry: Dictionary in equipment.items.values():
			if equipment.slots[entry.slot].hand != hand: continue
			var item: Dictionary = items.inspect(scope,entry.id)
			if not item.ok: break
			# DFU uses the equipped item's base template, independent of
			# material disclosure. A mod profile can reuse another template.
			var template: String = item.record.get("definition",{}).get("record",item.record.profile)
			var base: Dictionary = items.definitions.query("item-spell.inputs","catalog",template)
			if not base.ok: break
			var line := Text.text(items.definitions,locale,"combat.equipping","Equipping {item:string:plain}",{"item":base.record.value.data.name},"hud")
			notify(scope,{"key":"combat.equipping","context":hand,"text":line})
			break

func _hand_equipped(session: String, hand: String) -> void:
	if session != scope or scope.is_empty() or profile.notices.routes.get("combat.equipped") == "off": return
	var presentation: RefCounted = shell.host.controller.providers.presentation
	var locale: String = presentation.locale if presentation != null else "en"
	var fallback := "Right hand equipped." if hand == "right" else "Left hand equipped."
	var line := Text.text(shell.core.items.definitions,locale,"combat.equipped."+hand,fallback,{},"hud")
	notify(session,{"key":"combat.equipped","context":hand,"text":line})

func _skill_gains(session: String, gains: Dictionary, mastery: Array, _pending: int) -> void:
	if session != scope or scope.is_empty() or profile.notices.routes.get("character.skills") == "off": return
	# Rest draws vitals only and automatic allocation hides the HUD. Start
	# scrolling on the first drawable frame, without pausing existing notices.
	for id: String in gains:
		_pending_skills[id] = id in mastery or _pending_skills.get(id,false)

## The career record also contains every race, answer and trait. Keep just
## its 35 labels after the first named event in this content publication.
func _career_labels(definitions: RefCounted) -> Dictionary:
	var ticket: int = definitions.content_ticket()
	if ticket >= 0 and ticket == _label_ticket and definitions.get_instance_id() == _label_source:
		return _skill_labels
	_clear_labels()
	if ticket < 0: return _skill_labels
	var read: Dictionary = definitions.query("char.career","policy","stock")
	if not read.ok or definitions.content_ticket() != ticket: return _skill_labels
	var skills: Dictionary = read.record.value.skills
	for id: String in skills:
		_skill_labels[id] = skills[id].label
	_label_source = definitions.get_instance_id()
	_label_ticket = ticket
	return _skill_labels

func _clear_labels() -> void:
	_skill_labels.clear()
	_label_ticket = -1
	_label_source = 0

func _show_skill_gains() -> void:
	var definitions: RefCounted = shell.core.actors.definitions
	var locale: String = shell.host.controller.providers.presentation.locale
	var labels := _career_labels(definitions)
	# DFU presents in skill index order. Keep any additional ids as well.
	var ordered := []
	for id: String in SkillOrder.SKILLS:
		if _pending_skills.has(id): ordered.append(id)
	for id: String in _pending_skills:
		if id not in SkillOrder.SKILLS: ordered.append(id)
	for id: String in ordered:
		var label: String = labels[id] if labels.has(id) else id.capitalize()
		var line := Text.text(definitions,locale,"skill.improved","Your {skill:string:plain} skill has improved.",{"skill":label},"character")
		notify(scope,{"key":"character.skills","context":"gain/"+id,"text":line})
		if _pending_skills[id]:
			var mastery := Text.text(definitions,locale,"skill.mastered","You have mastered {skill:string:plain}.",{"skill":label},"character")
			notify(scope,{"key":"character.skills","context":"mastery/"+id,"text":mastery})
	_pending_skills.clear()

func _feedback(session: String, key: String, hold := 1.0, fallback := "") -> void:
	if scope.is_empty() or session != scope: return
	var locale: String = shell.host.controller.providers.presentation.locale
	var line := Book.text(shell.core.magic.definitions,locale,"feedback."+key,fallback)
	notify(session,{"key":"magic.ready","context":key,"text":line,"group":"magic","hold_scale":hold})

func _possession_expired(session: String, key: String) -> void:
	if session != scope or scope.is_empty(): return
	var locale: String = shell.host.controller.providers.presentation.locale
	var line := Book.text(shell.core.magic.definitions,locale,"create.expired","A summoned item has vanished.")
	notify(session,{"key":"magic.ready","context":"expired-"+key,"text":line,"supersedes":"created-"+key})

func _soul_settled(session: String, outcome: String) -> void:
	_feedback(session,outcome,1.5 if outcome in ["trap-success","trap-fail"] else 1.0)

func _condition_symptom(event: Dictionary) -> void:
	if event.get("actor") == shell.core.player_actor:
		var hold := 2.5 if event.family == "disease" else 1.0
		if event.text == "You feel unwell.": _feedback(event.session,"condition-symptom",hold,event.text)
		else: notify(event.session,{"key":"magic.ready","context":"condition-symptom","text":event.text,"group":"condition","hold_scale":hold})
func _language_pacified(session: String, subject: String, skill: String, sequence: int) -> void:
	if scope.is_empty() or session != scope or profile.notices.routes.get("encounter.pacified") == "off": return
	var definitions: RefCounted = shell.core.actors.definitions
	var locale: String = shell.host.controller.providers.presentation.locale
	var label := ""
	if not subject.is_empty():
		label = _career_labels(definitions).get(skill,"")
	var line: String
	if label.strip_edges().is_empty():
		line = Text.text(definitions,locale,"encounter.unseen","You have pacified an enemy.",{},"spellbook")
	else:
		line = Text.text(definitions,locale,"encounter.pacified","Pacified {enemy:string:plain} using {skill:string:plain} skill.",{"enemy":subject,"skill":label},"spellbook")
	notify(session,{"key":"encounter.pacified","context":"language-"+str(sequence),"text":line,"hold_scale":5.0})

func _health_applied(event: Dictionary) -> void:
	if event.target != shell.core.player_actor: return
	# Periodic heals and damage report a vital delta without source admission.
	if event.get("accepted",false) and event.actual > 0:
		match event.action:
			"shadow": _feedback(event.session,"shade",1.5)
			"invisibility","chameleon","slow-fall","silence","paralysis": _feedback(event.session,event.action,1.5)
			"drain-attribute": _feedback(event.session,"drain")
	if event.action == "heal" and event.pool == "health":
		notify(event.session,{"key":"magic.restored","context":"health-restoration","text":"Restored %d health." % int(event.actual),"group":"magic"})
func _health_resolved(event: Dictionary) -> void:
	var player: String = shell.core.player_actor
	if event.get("recipient") == player and event.get("health_start",false):
		_feedback(event.session,"regeneration",1.5)
	if not event.get("observed",false) and event.get("recipient") != player: return
	if event.action == "soul-trap" and event.caster == player:
		if event.kind == "applied": _feedback(event.session,"trap-active",1.5)
		if event.kind == "ineligible": _feedback(event.session,"trap-ineligible",1.5)
	match event.kind:
		"absorbed": _feedback(event.session,"absorbed")
		"resisted":
			match event.get("defense",""):
				"save": _feedback(event.session,"save")
				"immune": _feedback(event.session,"no-effect")
				_: _feedback(event.session,"resisted")
		"chance-failed": _feedback(event.session,"failed")
		"ineligible":
			if event.action != "soul-trap": _feedback(event.session,"no-effect")
		"immune","protected","reflection-dissipated","no-effect","no-condition","zero-duration":
			_feedback(event.session,"no-effect")
	if event.get("reflected",false): _feedback(event.session,"reflected")

func bind(session: String) -> bool:
	if scope == session: return true
	retire(scope)
	var providers: RefCounted = shell.host.controller.providers
	var read: Dictionary = providers.definitions.query("ui.hud","profiles","minimal")
	if not read.ok: return false
	var created: Dictionary = providers.hud_views.create(read.record.value.provider)
	if not created.ok: return false
	canvas = created.view; canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	canvas.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED
	if _viewport != null: _viewport.add_child(canvas)
	else: add_child(canvas)
	scope = session; profile = read.record.value; provenance = read.record.winner
	profile.notices = Profiles.notice_policy(profile.notices)
	profile.vitals_animation = Profiles.animation_policy(profile.get("vitals_animation",{}))
	_vital_time = Time.get_ticks_msec()/1000.0
	var modes: Dictionary = providers.definitions.query("move.interactions","profiles","ordinary")
	_mode_labels = modes.record.value.mode_labels if modes.ok else {}
	notices.bind(session,profile.notices)
	_textures.clear()
	if providers.hud_art != null:
		for key: String in profile.assets:
			if profile.assets[key].is_empty(): continue
			var art: Dictionary = providers.hud_art.resolve(profile.assets[key])
			if art.ok: _textures[key] = art.texture
	_last_packet.clear()
	return true

func retire(session: String) -> void:
	if scope != session: return
	_quest_notice = {}
	notices.retire(session); scope = ""; _textures.clear(); profile.clear(); _last_packet.clear()
	provenance = {}
	_mode_labels.clear()
	_pending_skills.clear()
	_clear_labels()
	vital_animation.clear(); _vital_time = 0
	visible = false
	if is_instance_valid(canvas): canvas.free()
	canvas = null # Release the retired actor's packet, including custom views.

func _clear_aim(session: String) -> void:
	if session != scope: return
	notices.clear_aim(Time.get_ticks_msec()/1000.0)

func _door_result(session: String, action: String, result: Dictionary, cast: String) -> void:
	notify(session,{"key":"magic.door","context":result.kind,"action":action,"order":int(cast.trim_prefix("cast-")),"text":result.get("reason","")})

func door_text(action: String, kind: String, fallback: String) -> String:
	if kind == "lock-failed": kind = "already"
	var key := "door."+action+"."+kind
	if kind in ["protected","busy","miss"]: key = "door."+kind
	if kind == "already" and action == "lock" and fallback.is_empty():
		var loc: Node = shell.dungeon_assembly.mechanism_owner()
		if loc != null: fallback = loc._text("lock_failed")
	var locale: String = shell.host.controller.providers.presentation.locale
	var read := preload("res://scripts/data/text_catalog.gd").lookup(shell.core.magic.definitions,"spellbook",key,locale)
	# A translated or overridden string wins. Otherwise keep the LOC
	# profile's literal success / power line, including custom wording.
	if not fallback.is_empty() and (not read.ok or (read.resolved_locale == "en" and str(read.winner.provider).begins_with("@shipped/"))): return fallback
	return preload("res://scripts/ui/spellbook_text.gd").text(shell.core.magic.definitions,locale,key,"You must target a door.")

func notify(session: String, descriptor: Dictionary) -> String:
	if session != scope or scope.is_empty(): return "stale"
	if not descriptor.get("key") is String: return "invalid"
	var fallback := "off"
	if descriptor.key in ["quest.reward","character.skills","combat.equipping","combat.equipped","encounter.pacified","interaction.building","interaction.person","travel.indoors","quick-use.empty","quick-use.pending"]: fallback = "routine"
	elif descriptor.key in ["magic.door","magic.choice","interaction.mechanism.protected","guild.recruitment","quest.notice","session.save_wait"]: fallback = "announcement"
	var route: String = profile.notices.routes.get(descriptor.key,fallback)
	if route == "off": return "filtered"
	descriptor = descriptor.duplicate(true); descriptor.channel = route
	if descriptor.key == "combat.ammunition":
		var locale: String = shell.host.controller.providers.presentation.locale
		descriptor.text = Text.text(shell.core.items.definitions,locale,"combat.ammunition","You have no arrows.",{},"hud")
	if descriptor.has("casting_result"):
		var locale: String = shell.host.controller.providers.presentation.locale
		descriptor.text = Book.casting_line(shell.core.magic.definitions,locale,descriptor.casting_result,descriptor.text)
		if descriptor.casting_result == "readied":
			descriptor["aim"] = true; descriptor["hold_scale"] = 0.4
	if descriptor.key == "combat.blocked" and descriptor.get("context") in ["ready","hand"]:
		descriptor.text = shell.recovery.label("weapon" if descriptor.context == "ready" else "hand",descriptor.text)
	if descriptor.has("prepared_action"):
		descriptor.text = door_text(descriptor.prepared_action,descriptor.key.trim_prefix("interaction.mechanism."),descriptor.text)
	if descriptor.key == "magic.door":
		descriptor["aim"] = descriptor.context == "ready"
		descriptor.text = door_text(descriptor.action,descriptor.context,descriptor.get("text",""))
		descriptor.context = descriptor.action+"-"+descriptor.context+"-"+str(descriptor.order)
		descriptor.group = "door-cast"
		descriptor.supersedes = "door-cast"
	elif descriptor.key == "character.skills":
		descriptor.group = "skills"
	elif descriptor.key == "encounter.pacified":
		descriptor.group = "encounter"
	elif descriptor.key in ["combat.equipping","combat.equipped"]:
		descriptor.group = "equipment"
	elif descriptor.key == "magic.choice":
		descriptor.group = descriptor.context if str(descriptor.context).begins_with("created-") else "magic-choice"
	elif route == "announcement":
		descriptor.group = "current-interaction"; descriptor.supersedes = "current-interaction"
	if descriptor.has("mode") and not profile.is_empty():
		descriptor = descriptor.duplicate(true)
		descriptor.text = str(profile.notices.mode_template).replace("{mode}",descriptor.text)
	elif descriptor.has("hand"):
		descriptor = descriptor.duplicate(true)
		descriptor.text = str(profile.notices.hand_template).replace("{hand}",descriptor.hand)
	elif descriptor.has("drawn"):
		descriptor = descriptor.duplicate(true)
		descriptor.text = profile.notices.drawn_text if descriptor.drawn else profile.notices.holstered_text
	var outcome := notices.submit(session,descriptor,Time.get_ticks_msec()/1000.0)
	if outcome not in ["stale","invalid"]: submitted += 1
	return outcome

func configure_composition(pixelated: bool, raster: Vector2i, ui_scale: float, dock := Rect2()) -> void:
	_pixelated = pixelated; _raster = raster; _scale = ui_scale; _dock = dock
	shell.vitals_view.configure_composition(pixelated,raster,ui_scale,dock)
	if pixelated and _sample == null:
		_sample = SubViewportContainer.new(); _sample.name = "MinimalHUDTarget"; _sample.stretch = true
		_sample.mouse_filter = Control.MOUSE_FILTER_IGNORE; _sample.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		add_child(_sample)
		_viewport = SubViewport.new(); _viewport.disable_3d = true; _viewport.transparent_bg = true; _viewport.use_hdr_2d = false; _viewport.gui_disable_input = true
		_sample.add_child(_viewport)
		if is_instance_valid(canvas): canvas.reparent(_viewport,false)
	elif not pixelated and _sample != null:
		if is_instance_valid(canvas): canvas.reparent(self,false)
		_sample.queue_free(); _sample = null; _viewport = null
	_last_packet.clear()

static func warning_hidden(config: Dictionary, warning: bool, simulating: bool, now: float) -> bool:
	return warning and config.get("blink",false) and simulating and int(now*4)%2 == 1

func _process(_delta: float) -> void:
	# Expire even while pause/menus/HUD hide prevent drawing or domain updates.
	var now := Time.get_ticks_msec()/1000.0
	notices.advance(now)
	var core: RefCounted = shell.core
	var state: Dictionary = core.snapshot()
	var ui: Control = shell.vitals_view
	var vitals: Dictionary = ui._model.get("vitals",{}) if ui.scope == scope else {}
	if not profile.is_empty() and scope == state.session and not vitals.is_empty():
		vital_animation.observe(vitals,profile.vitals_animation)
		vital_animation.advance(maxf(0,now-_vital_time),profile.vitals_animation)
		_vital_time = now
	visible = state.ready and not core.busy() and scope == state.session and not scope.is_empty() and not vitals.is_empty() and core.gates.hud_visible()
	if not visible or not is_instance_valid(canvas): return
	var composition: Node = shell.host.controller.providers.view_composition
	var area := get_viewport_rect()
	var frame: Rect2 = composition.geometry.get("frame",area)
	var look: Dictionary = shell.view.hud_projection(scope)
	var scale_ := minf(frame.size.x/320.0,frame.size.y/240.0)*_scale
	if _sample != null:
		_sample.size = area.size
		hud_effective_shrink = mini(maxi(1,floori(9*scale_/8)),maxi(1,roundi(area.size.y/_raster.y)))
		_sample.stretch_shrink = hud_effective_shrink
		_viewport.size_2d_override = Vector2i(area.size); _viewport.size_2d_override_stretch = true
	var config: Dictionary = ui._configuration
	var minimal: bool = composition.configuration.hud_style == "minimal" and config.get("view") == "minimal"
	if ui.minimal != minimal: ui.minimal = minimal
	canvas.visible = true
	var art: RefCounted = shell.host.controller.providers.hud_art
	var fallback: Font = get_theme_default_font()
	var font: Font = art.popup_font(fallback) if art != null else fallback
	var vitals_only: bool = shell.windows.top().get("window") == "rest"
	if not vitals_only and not _pending_skills.is_empty(): _show_skill_gains()
	var routine_rows := notices.rows()
	var blink: bool = warning_hidden(config,ui.has_warning,ui.has_warning and core.gates.simulation(),now)
	var packet := {"blink_off":blink,"profile":profile,"frame":frame,"dock":_dock,"scale":scale_,"aim":look.get("aim",frame.get_center()),"aim_valid":look.get("ok",false),"heading":look.get("heading",0.0),"cardinal":look.get("cardinal","N"),"crosshair":composition.configuration.crosshair,"compass":composition.configuration.compass,"mode":core.interactions.mode,"mode_label":_mode_labels.get(core.interactions.mode,core.interactions.mode.capitalize()),"minimal":minimal,"vitals":vitals,"vital_config":config,"effects":ui.passive_effects if config.get("effects_visible",true) else [],"effect_total":ui._order.size(),"textures":_textures,"routine":routine_rows[0] if not routine_rows.is_empty() else "","announcement":notices.text_for(notices.announcement),"font":font,"fallback_font":fallback}
	if core.world.residency.waiting(): packet.announcement = core.world.residency.loading
	elif not _quest_notice.is_empty() or not core.quests.episodes.notices.is_empty():
		_announce_quest(core.quests,packet,now,vitals_only)
	packet.labeled_rect = ui.get_global_rect() if not minimal else Rect2()
	packet.vitals_only = vitals_only
	if packet.vitals_only: packet.crosshair = false; packet.compass = false
	if packet.compass and is_instance_valid(shell.utility_presentation):
		packet.tracking = shell.utility_presentation.markers
	packet.routine_rows = routine_rows; packet.routine_scroll = notices.scroll_fraction()
	packet.vital_layers = vital_animation.projection()
	# Configuration, decoded art and effect details aren't copied/rebuilt per frame.
	if packet != _last_packet:
		canvas.size = area.size
		_last_packet = packet
		canvas.present(packet if profile.provider == "stock.minimal-hud-v1" else packet.duplicate(true))

func _announce_quest(quests: RefCounted, packet: Dictionary, now: float, covered: bool) -> void:
	var book: RefCounted = quests.episodes
	if not _quest_notice.is_empty():
		var current: Dictionary = book.fault(_quest_notice.id)
		if current.get("episode")!=_quest_notice.episode or now>=_quest_notice.until or not quests.current():
			_quest_notice = {}
	if covered or not packet.announcement.is_empty() or not quests._eligible() or not shell.windows.top().is_empty(): return
	if _quest_notice.is_empty() and not book.notices.is_empty():
		var id: int = book.notices.front()
		var value: String = quests.journal.label("notice",{"number":str(id)})
		_quest_notice = {"id":id,"episode":book.fault(id).episode,"text":value,"until":INF,"pending":false}
	if _quest_notice.is_empty(): return
	packet.announcement = _quest_notice.text
	if not _quest_notice.pending and _quest_notice.until==INF:
		_quest_notice.pending = true
		_confirm_quest(book.control(_quest_notice.id))

func _confirm_quest(token: Dictionary) -> void:
	if DisplayServer.get_name()=="headless": await get_tree().process_frame
	else: await RenderingServer.frame_post_draw
	if not is_inside_tree() or _quest_notice.get("episode")!=token.get("episode") or scope!=token.get("session"): return
	_quest_notice.pending = false
	if not is_visible_in_tree() or not is_instance_valid(canvas) or not canvas.is_visible_in_tree(): return
	if _last_packet.get("announcement")!=_quest_notice.text or not shell.windows.top().is_empty(): return
	if not canvas.has_method("announcement_visible") or not canvas.announcement_visible(_quest_notice.text): return
	if shell.core.quests.episodes.acknowledge(self,token):
		_quest_notice.until = Time.get_ticks_msec()/1000.0+float(profile.notices.announcement_duration)

func release_navigation_focus() -> void: shell.vitals_view.release_navigation_focus()
