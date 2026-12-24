extends SceneTree
## Small maintained owner/index/schema checks. No PH journey or publication.
const Memory = preload("res://scripts/loc/automap_memory.gd")
const Index = preload("res://scripts/loc/automap_index.gd")
const Profile = preload("res://scripts/data/automap_profile.gd")
const View = preload("res://scripts/ui/automap_view.gd")
const Owner = preload("res://scripts/loc/automap.gd")
const Overlay = preload("res://scripts/ui/automap_overlay.gd")
const Controls = preload("res://scripts/ui/automap_controls.gd")
const Binding = preload("res://scripts/input/binding_configuration.gd")

# Complete loc.automap:profiles#default from c16413c. Preserve the original
# colors, plain keys, hit regions, help and labels independently of stock.
const LEGACY_V1 = {
	"schema":"automap-profile-v1","view":"stock.automap-v1","background":"stone",
	"mode_labels":{"cutout":"Cutout","wireframe":"Wireframe","transparent":"Transparent"},
	"scan":{"range_m":18,"down_m":4,"interval_s":0.25,"protection_m":0.04},
	"retention":{"cap":5,"unlimited":false,"discovery_carryover":true,"highlight_carryover":false},
	"notes":{"max_chars":500},
	"camera":{"distance_m":18,"minimum_m":2,"maximum_m":180,"pitch_deg":55,"pan_mps":14,"rotate_dps":65,"height_mps":8,"slice_bias_m":2.0},
	"controls":{"compass":[3,172,73,17],"grid":[78,171,27,19],"forward":[105,171,21,19],"backward":[126,171,21,19],"left":[149,171,21,19],"right":[170,171,21,19],"rotate_left":[193,171,21,19],"rotate_right":[214,171,21,19],"up":[237,171,21,19],"down":[258,171,21,19],"exit":[281,171,37,19],"mode":[152,3,49,11],"note":[203,3,34,11],"inspect":[239,3,39,11],"help":[280,3,36,11]},
	"labels":{"compass":"Recenter","grid":"Top / 3D","forward":"Forward","backward":"Back","left":"Left","right":"Right","rotate_left":"Rotate left","rotate_right":"Rotate right","up":"Raise","down":"Lower","exit":"Exit","mode":"Cutout","note":"Notes","inspect":"Inspect","help":"Help"},
	"help":{
		"compass":"Left click: focus player. Right click: reset view, slice and pivot. Home: recenter. Red arrow: player/facing. Blue cross: rotation pivot. Notes appear only on disclosed geometry.",
		"grid":"Left click: switch top / 3D view. Right click: reset rotation pivot to player. Wheel over this button: change 3D perspective. G: switch view.",
		"forward":"Hold left button: pan forward. Hold right button: move rotation pivot forward. Arrow keys: pan. Shift + arrows: move pivot.",
		"backward":"Hold left button: pan backward. Hold right button: move rotation pivot backward. Arrow keys: pan. Shift + arrows: move pivot.",
		"left":"Hold left button: pan left. Hold right button: move rotation pivot left. Drag left button on map to pan.",
		"right":"Hold left button: pan right. Hold right button: move rotation pivot right. Shift + arrows: move pivot.",
		"rotate_left":"Hold left button: orbit dungeon left around pivot. Hold right button: turn camera left around its viewpoint. Q / E: orbit. Shift + Q / E: turn camera.",
		"rotate_right":"Hold left button: orbit dungeon right around pivot. Hold right button: turn camera right around its viewpoint. Drag right button on map to orbit and tilt.",
		"up":"Hold left button: raise viewpoint. Hold right button: raise slice ceiling. Page Up / Down: height. [ / ]: slice. Middle drag: slice.",
		"down":"Hold left button: lower viewpoint. Hold right button: lower slice ceiling. Cutout, wireframe and transparent modes show only earned geometry.",
		"exit":"Close map. Escape / the remapped Automap action: Back. Closing fully resets the camera; returning from a note keeps the view.",
		"mode":"Cycle Cutout / Wireframe / Transparent. R: cycle. Current visit: solid texture and edges. Prior visits: grayscale with diagonal hatching. No mode reveals unexplored geometry.",
		"note":"Double-click disclosed geometry to add/edit a note. Double right-click a note to remove it. N: edit selection; otherwise browse your notes, including unresolved text. Cancel discards the draft.",
		"inspect":"Select a disclosed surface or note. I: inspect. Tab: control focus. Controller X switches map/control focus; D-pad pans map or navigates controls. Shoulders cycle disclosed surfaces on map; Y inspects, Confirm opens a note. On controls, hold Confirm for primary or shoulder for secondary action. Triggers zoom. No inspection grants discovery.",
		"help":"Mouse wheel: zoom. Left drag: pan. Right drag: orbit/tilt. Middle drag: slice. Double right-click surface: set pivot. Double middle-click: center selected point. Keyboard shortcuts shown here follow the published map profile."
	},
	"keys":{"forward":4194320,"backward":4194322,"left":4194319,"right":4194321,"rotate_left":81,"rotate_right":69,"up":4194323,"down":4194324,"slice_up":93,"slice_down":91,"zoom_in":61,"zoom_out":45,"grid":71,"recenter":4194317,"mode":82,"note":78,"inspect":73,"help":72},
	"colors":{"background":"282c30","current":"e1c69c","prior":"a6a6a6","player":"ff5b3c","pivot":"69a9ff","note":"ffc64c","ink":"f4e7af"},
	"art":{"frame":"automap.frame","grid":"automap.grid","compass":"hud.compass","compass_strip":"hud.compass-strip"}
}

class ShortcutShell:
	extends RefCounted
	var host := {"controller":{"controls":Binding.new()}}

var failures = []
var count = 0
func check(label: String, expected: Variant, actual: Variant) -> void:
	count += 1
	if expected != actual: failures.append({"label":label,"expected":str(expected),"actual":str(actual)})
func _initialize() -> void:
	call_deferred("run")

func _profile_checks(profile: Dictionary, validator: RefCounted) -> void:
	var legacy: Dictionary = JSON.parse_string(JSON.stringify(LEGACY_V1))
	var issue: String = validator.validate_record("default",legacy)
	check("original complete v1 profile validates","",issue)
	check("DFU sight, support, cadence and protection settings",true,profile.scan == {"range_m":30.0,"down_m":3.0,"interval_s":0.2,"protection_m":0.1})
	check("stock uses classic discovery pieces","classic-pieces",profile.discovery)
	check("triangle discovery remains selectable","",validator.validate_record("default",validator.patch_record(profile,{"discovery":"triangles"}).value))
	check("unknown grouping rejected",false,validator.validate_record("default",validator.patch_record(profile,{"discovery":"block"}).value).is_empty())
	_unit_checks()
	if not issue.is_empty(): return
	var resolved := Profile.resolved(legacy)
	check("legacy profile retains plain shortcuts and original geometry",true,
		resolved.keys == legacy.keys and resolved.camera == legacy.camera and resolved.controls == legacy.controls)
	check("legacy profile retains explicit colors and receives new groups",true,
		resolved.colors.current == "e1c69c" and resolved.colors.has("entrance") and
		resolved.micromap.enabled and resolved.text.has("save") and resolved.navigation.has("mode"))
	check("legacy defaults do not modify the original record",false,legacy.has("micromap") or legacy.colors.has("entrance"))
	check("legacy portal defaults",true,resolved.text.teleporter_in=="teleporter (entrance)" and resolved.colors.connection=="6e57d9")
	var prior := profile.duplicate(true)
	prior.text.erase("teleporter_in")
	check("reject incomplete portal captions",false,validator.validate_record("default",prior).is_empty())
	prior.text.erase("teleporter_out")
	prior.colors.erase("connection")
	check("earlier v1 text and palette","",validator.validate_record("default",prior))
	var patched: Dictionary = validator.patch_record(profile,{"keys":legacy.keys,"colors":legacy.colors})
	check("old key and palette patches remain compatible with new stock","",validator.validate_record("default",patched.value))
	var old_bad := legacy.duplicate(true)
	old_bad.keys.forward = KEY_Q | KEY_MASK_SHIFT
	check("legacy shortcut cannot use modifier chords",false,validator.validate_record("default",old_bad).is_empty())
	old_bad.keys.forward = KEY_SPACE
	check("legacy profile still reserves focused Space",false,validator.validate_record("default",old_bad).is_empty())
	_legacy_keys(resolved)

	for group in ["navigation","optional_controls","micromap","text","tooltip","shortcut_labels"]:
		var invalid := profile.duplicate(true)
		invalid[group] = 1
		check("malformed automap group "+group,false,validator.validate_record("default",invalid).is_empty())
	for fields: Array in [
		["tooltip","delay_s",-1],["tooltip","ink","yellow"],["tooltip","background","000000"],
		["shortcut_labels","zoom_out",""],["navigation","mode","unknown"],["navigation","fov",INF],["navigation","top_m",0],
		["micromap","enabled",1],["micromap","qol","yes"],["micromap","rect",[0,52,28.5,28]],
		["micromap","rect",[0,154,28,28]],["micromap","rect",[300,52,28,28]],
		["micromap","border","fflg11ff"],["micromap","player","ff0000"],
		["text","teleporter_out"," "],["colors","connection","bad"],["text","cancel","  "],["text","save",42],["colors","camera_clear","xyzxyz"],
		["keys","turn_left",KEY_MASK_SHIFT | KEY_TAB],["keys","tilt_up",KEY_KP_ENTER],
	]:
		var invalid := profile.duplicate(true)
		invalid[fields[0]][fields[1]] = fields[2]
		check("invalid profile "+str(fields),false,validator.validate_record("default",invalid).is_empty())
	for list: Array in [["mode","mode"],["exit"],["unknown"]]:
		var invalid := profile.duplicate(true)
		invalid.optional_controls = list
		check("invalid optional map buttons "+str(list),false,validator.validate_record("default",invalid).is_empty())
	var moved := profile.duplicate(true)
	moved.controls.grid = moved.controls.mode.duplicate()
	check("hidden optional controls reserve no hits","",validator.validate_record("default",moved))
	moved.optional_controls = ["mode"]
	check("enabled overlap rejects",false,validator.validate_record("default",moved).is_empty())
	_micromap_override(profile,validator)

func _unit_checks() -> void:
	var assembly = preload("res://scripts/loc/dungeon_assembly.gd")
	var tags := {"classification":"dfu-rdb-door-tags-v1","description":"CLM"}
	var binding := {"record":{"door_metadata":tags},"attack_handling":"static-impact","solidity":"solid"}
	var prototype := {"kind":"classic","bounds":AABB(Vector3.ZERO,Vector3(2,19,2))}
	check("a narrow classic column is one model","model",assembly._discovery_unit(binding,prototype))
	prototype.bounds.size = Vector3(12,20,12)
	check("a column tag alone cannot reveal a room","planes",assembly._discovery_unit(binding,prototype))
	prototype.kind = "replacement"
	check("replacement mesh has no implied classic grouping","triangles",assembly._discovery_unit(binding,prototype))
	prototype.kind = "classic"
	binding.attack_handling = "owner-required"
	check("mechanism has no static disclosure bounds","triangles",assembly._discovery_unit(binding,prototype))
	binding.attack_handling = "static-impact"
	tags.classification = "authored-rdb-door-tags-v1"
	check("authored model has no implicit grouping","triangles",assembly._discovery_unit(binding,prototype))

func _legacy_keys(resolved: Dictionary) -> void:
	# Exercise the stock key interpreter with a detached, non-rendering view.
	var view := View.new()
	view.profile = resolved
	view.shell = ShortcutShell.new()
	view.shell.host.controller.controls._effective = Binding.defaults()
	var controls := Controls.new()
	controls._view = view
	controls._bind_keys()
	var event := InputEventKey.new()
	event.pressed = true
	event.physical_keycode = KEY_Q
	for shift in [false,true]:
		event.shift_pressed = shift
		var handled := controls.key_input(event,"test-key")
		check("legacy Q retains Shift alternate "+str(shift),true,handled and
			view._held.get("test-key",{}) == {"id":"rotate_left","alternate":shift})
		view._held.clear()
	check("legacy turn help names the effective alternate","Shift-"+controls.binding_text("rotate_left"),controls.binding_text("turn_left"))
	controls.clear()
	# Move Confirm to X and Automap to Tab. Both displaced controls
	# should have actual alternatives in this opening's effective list.
	controls._view = view
	var remapped := Binding.defaults()
	remapped.actions.ui_confirm.controller[0].code = JOY_BUTTON_X
	remapped.actions.automap.keyboard[0].code = KEY_TAB
	view.shell.host.controller.controls._effective = remapped
	controls._bind_keys()
	check("controller focus gesture moves to vacated Confirm",JOY_BUTTON_X,controls._pad.get("button:"+str(JOY_BUTTON_A)))
	check("Tab has an effective focus alternative",true,controls._shortcuts.values().has("_step") and not controls.additional_help().is_empty())
	controls.clear()
	view.free()

func _micromap_override(profile: Dictionary, validator: RefCounted) -> void:
	var style: Dictionary = profile.micromap.duplicate(true)
	style.rect = [74,20,42,42]
	style.inner = "12345680"
	style.border = "993355ff"
	style.player = "4433ffff"
	style.entrance = "dd4499ff"
	var data := {"cells":{Vector2i.ZERO:false,Vector2i.RIGHT:true},"player":Vector2i(0,1),"entrance":Vector2i(1,0)}
	for enabled in [false,true]:
		style.enabled = enabled
		var patched: Dictionary = validator.patch_record(profile,{"micromap":style}).value
		var issue: String = validator.validate_record("default",patched)
		check("micromap settings validate "+str(enabled),"",issue)
		if not issue.is_empty(): continue
		var view := View.new()
		view.profile = Profile.resolved(patched)
		view.model = {"micromap":data}
		view._canvas = Control.new()
		view.add_child(view._canvas)
		var overlay := Overlay.new()
		overlay.view = view
		view._canvas.add_child(overlay)
		overlay.setup()
		check("selected micromap presence "+str(enabled),enabled,is_instance_valid(overlay.micromap))
		if enabled and is_instance_valid(overlay.micromap):
			check("selected micromap position and size",Rect2(74,20,42,42),overlay.micromap.get_rect())
			var image := Overlay.micro_image(data,view.profile.micromap)
			check("custom micromap colors include alpha and both markers",true,
				image.get_pixel(2,11).to_html() == style.inner and image.get_pixel(4,11).to_html() == style.border and
				image.get_pixel(2,10).to_html() == style.player and image.get_pixel(3,11).to_html() == style.entrance)
		view.free()

func _media_projection(profile: Dictionary) -> void:
	# Isolate the actual dependency selector. Media validates the exported
	# bytes and provider separately during full candidate preparation.
	var registry := preload("res://scripts/data/definition_registry.gd").new()
	var adapter := Profile.new()
	adapter.views = preload("res://scripts/ui/automap_views.gd").new()
	adapter.media = preload("res://scripts/data/media_replacements.gd").new()
	var registered: Dictionary = registry.register_adapter(adapter,"",[])
	check("register automap dependencies",true,registered.ok)
	if not registered.ok: return
	var key := "asset.automap.fixture.grid"
	var value := profile.duplicate(true)
	for slot in value.art: value.art[slot] = key
	var target := {"kind":"target","type":"image","asset":{"provider":"automap.fixture","key":"grid"}}
	var resources := {
		"loc.automap:profiles":{"records":{"default":{"value":value}}},
		"media.assets:targets":{"records":{key:{"value":target},"unrelated":{"value":target}}}
	}
	var projected := registry.reference_projection(resources,adapter.declaration())
	var selected: Dictionary = projected.get("media.assets:targets",{}).get("records",{})
	check("only the winning profile's art target is projected",[key],selected.keys())
	check("package-defined image is available to map validation",[],adapter.validate_references(projected))
	if not selected.has(key): return
	selected[key].value.type = "audio"
	check("wrong-type image target is rejected",false,adapter.validate_references(projected).is_empty())
	check("selected rows are detached from publication candidates","image",target.type)

func _scoped_layouts(policy: Dictionary, id: String, signature: String) -> void:
	var memory := Memory.new()
	var a := {"site":"town","layout":"first","visit":"v1"}
	var b := {"site":"town","layout":"second","visit":"v1"}
	memory.visit("player",a,policy)
	memory.discover(id,signature)
	memory.note(id,signature,Vector3.ZERO,"first note",500)
	var legacy := memory.state.duplicate(true)
	legacy.erase("scopes")
	var row: Dictionary = legacy.maps[Memory.address(a)]
	row.erase("site")
	row.erase("interior")
	legacy.maps = {"town":row}
	legacy.recency = ["town"]
	check("original v1 single layout stays scoped",true,memory.validate(legacy).ok and Memory.scoped(legacy) == memory.state)
	memory.visit("player",b,policy)
	check("second layout starts hidden",true,not memory.disclosed(id,signature) and memory.current().notes.is_empty())
	memory.discover(id,signature)
	var recency: Array = memory.state.recency.duplicate()
	for instance: String in ["left","right"]:
		var room := b.merged({"interior":instance})
		memory.visit("player",room,policy)
		check("separate interior "+instance,false,memory.disclosed(id,signature))
		memory.discover(id,signature)
		memory.note(id,signature,Vector3.ZERO,instance,500)
	memory.visit("player",b.merged({"interior":"left","visit":"alias"},true),policy)
	check("another door into left retrieves only left",["left"],memory.current().notes.values().map(func(n): return n.text))
	check("interior excludes dungeon capacity",recency,memory.state.recency)
	check("scoped rooms validate",true,memory.validate(memory.state).ok)
	var invalid := memory.state.duplicate(true)
	invalid.maps[Memory.address(a)].layout = "second"
	check("layout substitution refused",false,memory.validate(invalid).ok)
	memory.visit("player",a.merged({"visit":"v2"},true),policy)
	check("compatible return has only its original note and no old highlight",true,memory.disclosed(id,signature) and memory.current().notes.size() == 1 and memory.current().highlights.is_empty())
	memory.discover(id,signature)
	var reset := policy.merged({"discovery_carryover":false,"highlight_carryover":true},true)
	memory.depart(reset)
	memory.visit("player",a.merged({"visit":"v3"},true),reset)
	check("highlight cannot outlive a reset segment",true,memory.current().highlights.is_empty() and memory.current().discovery.is_empty() and memory.current().notes.size() == 1 and memory.validate(memory.state).ok)

func run() -> void:
	var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/ui/automap.json"))
	var profile: Dictionary = raw.entries[0].value; var validator = Profile.new()
	check("stock profile validates","",validator.validate_record("default",profile))
	_profile_checks(profile,validator)
	_media_projection(profile)
	for path in [["scan","range_m"],["scan","interval_s"],["camera","distance_m"],["notes","max_chars"]]:
		for value in [-1.0,INF,NAN]:
			var invalid = profile.duplicate(true); invalid[path[0]][path[1]] = value
			check("invalid finite range "+str(path)+str(value),false,validator.validate_record("default",invalid).is_empty())
	var bad = profile.duplicate(true); bad.keys.forward = KEY_ESCAPE
	check("reserved map key rejected",false,validator.validate_record("default",bad).is_empty())
	bad = profile.duplicate(true); bad.keys.forward = KEY_SPACE
	check("focused activation key cannot be shadowed by a mod",false,validator.validate_record("default",bad).is_empty())
	bad = profile.duplicate(true); bad.keys.forward = bad.keys.left
	check("duplicate key rejected",false,validator.validate_record("default",bad).is_empty())
	var memory = Memory.new(); var policy: Dictionary = profile.retention
	var id = "segment-"+"a".repeat(64); var signature = "b".repeat(64)
	for i in 5:
		check("committed visit "+str(i),true,memory.visit("player",{"site":"dungeon-"+str(i),"layout":"layout-"+str(i),"visit":"visit-"+str(i)},policy).ok)
		memory.discover(id,signature)
		if i == 0: check("note committed",true,memory.note(id,signature,Vector3.ZERO,"remember me",500).ok)
	check("five retained",5,memory.state.recency.size())
	memory.visit("player",{"site":"dungeon-1","layout":"layout-1","visit":"visit-1b"},policy)
	check("reentry resets highlight",{},memory.current().highlights)
	check("reentry retains discovery",signature,memory.current().discovery[id])
	memory.visit("player",{"site":"dungeon-5","layout":"layout-5","visit":"visit-5"},policy)
	check("sixth evicts actual least-recent visit",["dungeon-2","dungeon-3","dungeon-4","dungeon-1","dungeon-5"],memory.state.recency.map(func(k): return memory.state.maps[k].site))
	check("eviction forgets geometry",{},memory.dungeon("dungeon-0","layout-0").discovery)
	check("eviction preserves authored text","remember me",memory.dungeon("dungeon-0","layout-0").notes["map-note-1"].text)
	_scoped_layouts(policy,id,signature)
	var order = memory.state.recency.duplicate()
	memory.visit("player",memory.state.active,policy)
	check("same committed visit does not reorder",order,memory.state.recency)
	check("native current state validates",true,memory.validate(memory.state).ok)
	var transport: Dictionary = preload("res://scripts/save/bounded_json.gd").new().decode(preload("res://scripts/save/generation_bundle.gd").json_bytes(memory.state))
	check("controlled six-dungeon state uses actual native JSON codec",true,transport.ok and memory.validate(transport.value).ok and preload("res://scripts/data/actor_input_formats.gd").equal_input(memory.state,transport.value))
	var copy = Memory.new(); copy.state = memory.state.duplicate(true)
	check("restore is current facts only",memory.state,copy.state)
	check("wrong character rejected",false,memory.visit("other",{"site":"dungeon-x","layout":"layout-x","visit":"visit-x"},policy).ok)
	var unlimited = policy.duplicate(); unlimited.unlimited = true
	for i in 8: copy.visit("player",{"site":"unlimited-"+str(i),"layout":"layout-u","visit":"visit-u"+str(i)},unlimited)
	check("unlimited preserves all remembered",13,copy.state.recency.size())
	var capped = policy.duplicate(); capped.cap = 2; copy.trim(capped)
	check("configurable retention cap",2,copy.state.recency.size())
	var input = {"ok":true,"sources":{}}
	var points = PackedVector3Array([Vector3.ZERO,Vector3(8,0,0),Vector3(0,0,8)])
	var shape = ConcavePolygonShape3D.new(); shape.set_faces(points)
	var prototype = {"shape":shape,"points":points,"kind":"replacement","climb_mesh":preload("res://scripts/loc/climb_mesh.gd").new(points)}
	for key in ["placement-a/record-1","placement-b/record-1"]: input.sources[key] = {"prototype":prototype,"transform":Transform3D.IDENTITY}
	var index = Index.new(); var built = index.prepare(input)
	check("index builds",true,built.ok)
	check("large model subdivided",true,index.segments.size() > 2)
	var bounded_leaves = []
	check("subdivision fails before exceeding declared resource capacity",false,Index.split(points,PackedVector2Array([Vector2.ZERO,Vector2.ZERO,Vector2.ZERO]),PackedVector2Array([Vector2.ZERO,Vector2.ZERO,Vector2.ZERO]),bounded_leaves,1))
	check("failed subdivision never accumulates excess leaves",true,bounded_leaves.size() <= 1)
	check("Jolt no-face-index collision point resolves",false,index.hit_segment({"ok":true,"found":true,"record":{"placement":"placement-a","record":"record-1"},"face":-1,"local_position":Vector3(1,0,1)}).is_empty())
	for s: Dictionary in index.segments.values():
		for at in 3: check("segment has bounded three-metre edges",true,s.points[at].distance_to(s.points[(at+1)%3]) <= 3.00001)
	# Compare against the original full-array wire format, independently of
	# the builder. Include an escaped key and a nontrivial second placement.
	var special := "mod/雪\\\"room"
	var turned := Transform3D(Basis(Vector3.UP,0.32),Vector3(-0.125,1.25,-18.17))
	var shared = Index.new()
	var checked: Dictionary = shared.prepare({"ok":true,"sources":{special:{"prototype":prototype,"transform":turned},"other":input.sources["placement-b/record-1"]}})
	check("placed prototype prepared",true,checked.ok)
	if checked.ok:
		var exact := true
		for segment_id: String in shared.segments:
			var part: Dictionary = shared.segments[segment_id]
			var pose: Transform3D = turned if part.source == special else Transform3D.IDENTITY
			var vertices := Index.canonical(part.points)
			if segment_id != "segment-"+Index.Hash.digest([part.source,vertices]) or part.compatibility != Index.Hash.digest([Index.VERSION,Index.Frame.FRAME,part.source,Index.C.vector(pose.origin),Index.C.vector(pose.basis.x),Index.C.vector(pose.basis.y),Index.C.vector(pose.basis.z),vertices]):
				exact = false
		check("v1 segment and compatibility hashes are byte exact",true,exact and shared.segments.size() == index.segments.size())
	var staged := Index.new()
	var worker := Thread.new()
	var started := worker.start(staged.build.bind(Index.capture(input)))
	check("standalone index worker started",OK,started)
	if started == OK:
		var produced: Dictionary = worker.wait_to_finish()
		check("detached index matches ordinary geometry",true,produced.ok and staged.segments == index.segments)
		var modified: Dictionary = input.duplicate(true)
		modified.sources["placement-a/record-1"].transform = turned
		check("changed pose rejects detached geometry",false,staged.attach_sources(modified))
		modified = input.duplicate(true)
		modified.sources["placement-a/record-1"].discovery_unit = "model"
		check("changed eligibility rejects detached geometry",false,staged.attach_sources(modified))
		modified = input.duplicate(true)
		modified.sources["placement-a/record-1"].prototype.shape = ConcavePolygonShape3D.new()
		check("changed shape rejects detached geometry",false,staged.attach_sources(modified))
		modified = input.duplicate(true)
		modified.sources["placement-a/record-1"].prototype.climb_mesh = null
		check("changed collision rejects detached geometry",false,staged.attach_sources(modified))
		check("current providers attach",true,staged.attach_sources(input) and staged.sources == index.sources)
	var reordered = input.duplicate(); reordered.sources = {"placement-b/record-1":input.sources["placement-b/record-1"],"placement-a/record-1":input.sources["placement-a/record-1"]}
	var second = Index.new(); second.prepare(reordered)
	var first_ids: Array = index.segments.keys(); first_ids.sort(); var second_ids: Array = second.segments.keys(); second_ids.sort()
	check("segment identities survive occurrence reorder",first_ids,second_ids)
	var rotated_points = PackedVector3Array([points[1],points[2],points[0]])
	var rotated_shape = ConcavePolygonShape3D.new(); rotated_shape.set_faces(rotated_points)
	var rotated = input.duplicate(true)
	for key: String in rotated.sources:
		rotated.sources[key].prototype = {"shape":rotated_shape,"points":rotated_points,"kind":"replacement","climb_mesh":preload("res://scripts/loc/climb_mesh.gd").new(rotated_points)}
	var third = Index.new(); third.prepare(rotated)
	var third_ids: Array = third.segments.keys(); third_ids.sort()
	check("canonical longest-edge ties survive triangle vertex reorder",first_ids,third_ids)
	var a: String = first_ids[0]; var s: Dictionary = index.segments[a]
	memory.visit("player",{"site":"dungeon-0","layout":"layout-0","visit":"visit-return"},policy)
	check("evicted note remains undisclosed",false,memory.disclosed(id,signature))
	memory.discover(a,s.compatibility); memory.note(a,s.compatibility,s.points[0],"stable",500)
	check("rediscovery restores current highlight",true,memory.current().highlights.has(a))
	memory.reconcile(second); check("compatible segment retains knowledge",true,memory.current().discovery.has(a))
	second.segments.erase(a); memory.reconcile(second)
	check("unmatched segment loses disclosure",false,memory.current().discovery.has(a))
	check("unmatched note text preserved","stable",memory.current().notes["map-note-2"].text)
	check("note cannot grant discovery",false,memory.note(id,signature,Vector3.ZERO,"hidden",500).ok)
	memory.discover(id,signature)
	check("control text rejected",false,memory.note(id,signature,Vector3.ZERO,"bad\u0001",500).ok)
	check("oversized text rejected",false,memory.note(id,signature,Vector3.ZERO,"a".repeat(501),500).ok)
	var destination = "segment-"+"c".repeat(64)
	var route = {"status":"committed","authored_route":"route-1","route_compatibility":signature,"visit":"visit-return","source":{"segment":id,"compatibility":signature,"anchor":[0,0,0]},"destination":{"segment":destination,"compatibility":signature,"anchor":[0,0,0]}}
	var bindings = {"route-1":signature}
	check("committed directed seam",true,memory.learned_route(route).ok)
	check("hidden route endpoint suppresses entire line",[],memory.routes(bindings))
	memory.discover(destination,signature); check("disclosed endpoints show line",1,memory.routes(bindings).size())
	memory.learned_route(route); check("repeat traversal retains one fact",1,memory.routes(bindings).size())
	check("unknown route definition never discloses a line",[],memory.routes())
	check("changed route under same ID hides old knowledge",[],memory.routes({"route-1":"f".repeat(64)}))
	check("completed traversal envelope is released",false,memory.current().routes.values()[0].has("status") or memory.current().routes.values()[0].has("visit"))
	for reason in ["failed","cancelled","recall"]:
		check(reason+" cannot teach a link",false,memory.learned_route(route.merged({"status":reason,"authored_route":"other"},true)).ok)
	check("stale visit cannot refresh",false,memory.learned_route(route.merged({"visit":"expired"},true)).ok)
	route.status = "committed"; var endpoint: Dictionary = route.source; route.source = route.destination; route.destination = endpoint
	route.authored_route = "return-gate"
	bindings["return-gate"] = signature
	memory.learned_route(route); check("reverse is distinct directed knowledge",2,memory.routes(bindings).size())
	check("final native notes/routes validate",true,memory.validate(memory.state).ok)
	route.authored_route = "shared"
	bindings.shared = signature
	memory.learned_route(route)
	check("shared landing keeps independent origins",3,memory.routes(bindings).size())
	route.source = route.source.merged({"segment":"segment-"+"e".repeat(64)},true)
	memory.learned_route(route)
	check("changed support replaces only that binding",true,memory.current().routes.size()==3 and memory.routes(bindings).size()==2)
	memory.discover(route.source.segment,signature)
	check("newly disclosed support",3,memory.routes(bindings).size())
	var broken: Dictionary = memory.state.duplicate(true)
	var row: Dictionary = broken.maps[Memory.address(broken.active)]
	row.routes.values()[0].source.compatibility = "z".repeat(64)
	check("malformed support signature",false,memory.validate(broken).ok)
	broken = memory.state.duplicate(true)
	row = broken.maps[Memory.address(broken.active)]
	row.notes.values()[0].segment = "segment-unknown"
	check("bad dormant note identity",false,memory.validate(broken).ok)
	var cap_one: Dictionary = policy.merged({"cap":1},true)
	var earlier: Dictionary = memory.state.active.duplicate()
	memory.visit("player",{"site":"elsewhere","layout":"other","visit":"visit-7"},cap_one)
	memory.visit("player",earlier.merged({"visit":"visit-8"},true),cap_one)
	memory.discover(id,signature)
	memory.discover(destination,signature)
	check("forgotten link cannot reappear from discovery",true,memory.routes(bindings).is_empty() and not memory.current().notes.is_empty())
	memory.learned_route(route.merged({"visit":"visit-8","source":endpoint},true))
	check("only newly used direction returns",1,memory.current().routes.size())
	var factory = preload("res://scripts/ui/automap_views.gd").new(); var made: Dictionary = factory.create("stock.automap-v1")
	check("stock replacement contract",true,made.ok)
	if made.ok: made.view.free()
	var result = {"ok":failures.is_empty(),"count":count,"failures":failures}
	print(JSON.stringify(result)); quit(0 if result.ok else 1)

