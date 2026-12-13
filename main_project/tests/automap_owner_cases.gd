extends SceneTree
## Small maintained owner/index/schema checks. No PH journey or publication.
const Memory = preload("res://scripts/loc/automap_memory.gd")
const Index = preload("res://scripts/loc/automap_index.gd")
const Profile = preload("res://scripts/data/automap_profile.gd")
const View = preload("res://scripts/ui/automap_view.gd")
const Owner = preload("res://scripts/loc/automap.gd")
var failures = []
var count = 0
func check(label: String, expected: Variant, actual: Variant) -> void:
	count += 1
	if expected != actual: failures.append({"label":label,"expected":str(expected),"actual":str(actual)})
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/ui/automap.json"))
	var profile: Dictionary = raw.entries[0].value; var validator = Profile.new()
	check("stock profile validates","",validator.validate_record("default",profile))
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
	check("sixth evicts actual least-recent visit",["dungeon-2","dungeon-3","dungeon-4","dungeon-1","dungeon-5"],memory.state.recency)
	check("eviction forgets geometry",{},memory.state.maps["dungeon-0"].discovery)
	check("eviction preserves authored text","remember me",memory.state.maps["dungeon-0"].notes["map-note-1"].text)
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
	route.status = "failed"; check("failed route not learned",false,memory.learned_route(route).ok)
	route.status = "committed"; var endpoint: Dictionary = route.source; route.source = route.destination; route.destination = endpoint
	memory.learned_route(route); check("reverse is distinct directed knowledge",2,memory.routes(bindings).size())
	check("final native notes/routes validate",true,memory.validate(memory.state).ok)
	var factory = preload("res://scripts/ui/automap_views.gd").new(); var made: Dictionary = factory.create("stock.automap-v1")
	check("stock replacement contract",true,made.ok)
	if made.ok: made.view.free()
	var result = {"ok":failures.is_empty(),"count":count,"failures":failures}
	print(JSON.stringify(result)); quit(0 if result.ok else 1)

