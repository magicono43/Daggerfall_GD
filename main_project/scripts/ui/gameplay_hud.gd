extends Control
## Session UI coordinator: only current projections and unfinished notice work.
const Notices = preload("res://scripts/ui/hud_notices.gd")
const Profiles = preload("res://scripts/data/hud_profiles.gd")
var vital_animation := preload("res://scripts/ui/vital_animation.gd").new()
var _vital_time := 0.0
var shell: RefCounted
var scope := ""
var profile := {}
var provenance := {}
var notices := Notices.new()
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
var _effect_revision := -3
var _effects: Array = []
var _effect_total := 0
var _mode_labels := {}
var _effect_settings := {}

func _ready() -> void:
	name = "GameplayHUD"; z_index = 19
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	process_priority = 110 # Actual view and AV geometry have already resolved.
	shell.core.retiring.connect(retire)
	shell.core.interactions.routine_notice.connect(notify)
	shell.player_combat_input.routine_notice.connect(notify)
	shell.core.casting.routine_notice.connect(notify)
	shell.core.health_effects.applied.connect(_health_applied)
	shell.core.health_effects.resolved.connect(_health_resolved)
	shell.core.conditions.symptom.connect(_condition_symptom)
	set_process(true)
func _condition_symptom(event: Dictionary) -> void:
	if event.get("actor") == shell.core.player_actor:
		notify(event.session,{"key":"magic.ready","context":"condition-symptom","text":event.text,"group":"condition"})
func _health_applied(event: Dictionary) -> void:
	if event.target == shell.core.player_actor and event.action == "heal" and event.pool == "health":
		notify(event.session,{"key":"magic.restored","context":"health-restoration","text":"Restored %d health." % int(event.actual),"group":"magic"})
func _health_resolved(event: Dictionary) -> void:
	if event.caster == shell.core.player_actor and event.kind in ["resisted","chance-failed","ineligible"]:
		var message: String = "The effect was resisted." if event.kind == "resisted" else "The effect failed." if event.kind == "chance-failed" else "No effect."
		notify(event.session,{"key":"magic.ready","context":"effect-outcome","text":message,"group":"magic"})

func bind(session: String) -> bool:
	if scope == session: return true
	var providers: RefCounted = shell.host.controller.providers
	var read: Dictionary = providers.definitions.query("ui.hud","profiles","minimal")
	if not read.ok: return false
	var created: Dictionary = providers.hud_views.create(read.record.value.provider)
	if not created.ok: return false
	retire(scope)
	if is_instance_valid(canvas): canvas.free()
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
	notices.retire(session); scope = ""; _textures.clear(); profile.clear(); _last_packet.clear()
	_effects.clear(); _effect_revision = -3; _effect_total = 0; _mode_labels.clear()
	_effect_settings.clear()
	vital_animation.clear(); _vital_time = 0
	visible = false
	if is_instance_valid(canvas): canvas.free()
	canvas = null # Release the retired actor's packet, including custom views.

func notify(session: String, descriptor: Dictionary) -> String:
	if session != scope or scope.is_empty(): return "stale"
	if not descriptor.get("key") is String: return "invalid"
	var route: String = profile.notices.routes.get(descriptor.key,"off")
	if route == "off": return "filtered"
	descriptor = descriptor.duplicate(true); descriptor.channel = route
	if route == "announcement":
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

func _process(_delta: float) -> void:
	# Expire even while pause/menus/HUD hide prevent drawing or domain updates.
	var now := Time.get_ticks_msec()/1000.0
	notices.advance(now)
	var core: RefCounted = shell.core
	var state: Dictionary = core.snapshot()
	var vitals: Dictionary = shell.vitals_view._model.get("vitals",{})
	if not profile.is_empty() and scope == state.session and not vitals.is_empty():
		vital_animation.observe(vitals,profile.vitals_animation)
		vital_animation.advance(maxf(0,now-_vital_time),profile.vitals_animation)
		_vital_time = now
	visible = state.ready and not core.busy() and scope == state.session and not scope.is_empty() and core.gates.hud_visible()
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
	var config: Dictionary = shell.vitals_view._configuration
	var minimal: bool = composition.configuration.hud_style == "minimal" and config.get("view") == "minimal"
	shell.vitals_view.minimal = minimal
	canvas.visible = true
	var effect_settings := {"capacity":shell.vitals_view.capacity,"visible":config.get("effects_visible",true)}
	if _effect_revision != shell.vitals_view._effects_revision or effect_settings != _effect_settings:
		_effect_settings = effect_settings
		_effect_revision = shell.vitals_view._effects_revision; _effects.clear()
		var groups := {}
		for group: Dictionary in shell.vitals_view._effects_cache.get("groups",[]): groups[group.id] = group
		var order: Array = shell.vitals_view._order
		_effect_total = order.size()
		for id: String in order.slice(0,mini(shell.vitals_view.capacity,16)):
			var group: Dictionary = groups[id]
			var texture: Texture2D
			if group.icon.begins_with("res://") and group.icon.get_extension().to_lower() in ["png","webp","jpg","svg"] and ResourceLoader.exists(group.icon,"Texture2D"):
				texture = load(group.icon) as Texture2D
			elif not group.icon.is_empty() and shell.vitals_view.media != null:
				var art_read: Dictionary = shell.vitals_view.media.resolve(group.icon,"image")
				var bitmap: Image = art_read.get("image")
				if bitmap == null and art_read.get("resource",{}).has("rgba"):
					var data: Dictionary = art_read.resource
					bitmap = Image.create_from_data(data.width,data.height,false,Image.FORMAT_RGBA8,data.rgba)
				if bitmap != null: texture = ImageTexture.create_from_image(bitmap)
			_effects.append({"id":id,"label":group.label,"texture":texture,"warning":shell.vitals_view.warned(group)})
	var art: RefCounted = shell.host.controller.providers.hud_art
	var fallback: Font = get_theme_default_font()
	var font: Font = art.popup_font(fallback) if art != null else fallback
	var packet := {"profile":profile,"frame":frame,"dock":_dock,"scale":scale_,"aim":look.get("aim",frame.get_center()),"aim_valid":look.get("ok",false),"heading":look.get("heading",0.0),"cardinal":look.get("cardinal","N"),"crosshair":composition.configuration.crosshair,"compass":composition.configuration.compass,"mode":core.interactions.mode,"mode_label":_mode_labels.get(core.interactions.mode,core.interactions.mode.capitalize()),"minimal":minimal,"vitals":shell.vitals_view._model.get("vitals",{}),"vital_config":config,"effects":_effects if config.get("effects_visible",true) else [],"effect_total":_effect_total,"textures":_textures,"routine":notices.text_for(notices.current),"announcement":notices.text_for(notices.announcement),"font":font,"fallback_font":fallback}
	packet.labeled_rect = shell.vitals_view.get_global_rect() if not minimal else Rect2()
	packet.vitals_only = shell.windows.top().get("window") == "rest"
	if packet.vitals_only: packet.crosshair = false; packet.compass = false
	packet.routine_rows = notices.rows(); packet.routine_scroll = notices.scroll_fraction()
	packet.vital_layers = vital_animation.projection()
	# Configuration, decoded art and effect details aren't copied/rebuilt per frame.
	if packet != _last_packet:
		canvas.size = area.size
		canvas.present(packet if profile.provider == "stock.minimal-hud-v1" else packet.duplicate(true))
		_last_packet = packet

func release_navigation_focus() -> void: shell.vitals_view.release_navigation_focus()
