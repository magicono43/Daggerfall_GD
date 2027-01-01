extends RefCounted
## Regression checks for the native grammar and cross-owner copy boundaries.
## Synthetic packets model current participants only, never game state.
const Plain = preload("res://scripts/save/bounded_json.gd")
const Bundle = preload("res://scripts/save/generation_bundle.gd")

static func grammar(h: RefCounted) -> void:
	preload("res://tests/native_number_cases.gd").new().run(h)
	round_trip(h)
	var parser := Plain.new()
	var sample := {"quote\"\\":[true,false,null,"é東\t","",0,14,-999999999999999,9007199254740991],"next":1.25}
	var bytes := Bundle.json_bytes(sample)
	var read := parser.decode(bytes)
	h.check("escaped strings and exact values",true,read.ok and Bundle.json_bytes(read.value)==bytes)
	if not read.ok: return
	for sign in [1,-1]:
		var exact_limit: int = sign*9007199254740991
		h.check("last safe integer",exact_limit,parser.decode(str(exact_limit).to_utf8_buffer()).get("value"))
		h.check("unsafe neighbor","malformed_json",parser.decode(str(exact_limit+sign).to_utf8_buffer()).get("kind"))
	h.check("value budget includes children","json_limit",parser.decode(bytes,read.values-1).kind)
	h.check("escaped duplicate","duplicate_json_key",parser.decode('{"a":0,"\\u0061":2}'.to_utf8_buffer()).kind)
	h.check("plain duplicate after escaped token","duplicate_json_key",parser.decode('{"a":"\\n","a":1}'.to_utf8_buffer()).kind)
	for invalid in ["-","-0","01","-01","1--9","+1","1.e0","[1,]","[false null]","true!","\"\\q\"","\"a\tb\"","{\"a\":0,}"]:
		h.check("malformed token "+invalid.c_escape(),"malformed_json",parser.decode(invalid.to_utf8_buffer()).get("kind"))
	var exact := {"k".repeat(1024):"a".repeat(65536)}
	h.check("limits inclusive",true,parser.decode(Bundle.json_bytes(exact)).ok)
	h.check("key length","json_limit",parser.decode(Bundle.json_bytes({"k".repeat(1025):0})).kind)
	h.check("value length","json_limit",parser.decode(Bundle.json_bytes("v".repeat(65537))).kind)
	h.check("depth before allocation","json_limit",parser.decode(("[".repeat(33)+"0"+"]".repeat(33)).to_utf8_buffer()).kind)
	var shared := {"value":[1]}
	var graph := [shared,shared]
	h.check("aliases within budget",true,Plain.plain(graph,0,[],[Plain.MAX_VALUES-7]))
	h.check("repeated aliases count",false,Plain.plain(graph,0,[],[Plain.MAX_VALUES-6]))
	shared.cycle = graph
	h.check("cyclic child",false,Plain.plain(graph))
	shared.erase("cycle")
	h.check("owner keys",true,Plain.plain({&"key":true},0,[],[0],true) and not Plain.plain({&"key":true}))
	var budget := [0]
	h.check("shared aliases charged per occurrence",true,Plain.plain(graph,0,[],budget) and budget==[7])
	h.check("ancestor supplied by caller",false,Plain.plain(graph,0,[shared]))
	h.check("empty at depth limit",true,Plain.plain({"leaf":[]},Plain.MAX_DEPTH-1))
	h.check("scalar beyond depth limit",false,Plain.plain({"leaf":[1]},Plain.MAX_DEPTH-1))
	var wide := []
	wide.resize(65536)
	h.check("full width",true,Plain.plain(wide))
	wide.append(null)
	h.check("excess width",false,Plain.plain(wide))
	for bad: Variant in [NAN,INF,-INF,9007199254740992,-9007199254740992,9007199254740992.0,&"name",Vector2.ZERO,"x".repeat(65537),{"k".repeat(1025):0},{2:0}]:
		h.check("invalid scalar or key in either container",false,Plain.plain([bad]) or Plain.plain({"leaf":bad}))
	var numbers := {"a":[0.0,1.25,null,{"id":"98","b":-1.0}]}
	var expected := {"a":[0,1.25,null,{"id":"98","b":-1}]}
	h.check("normalize only exact integral numbers",var_to_bytes(expected),var_to_bytes(Plain.normalize(numbers)))

static func round_trip(h: RefCounted) -> void:
	var bundle := Bundle.new()
	var records := {}
	var contracts := {}
	for id in Bundle.MANDATORY+["mod/example"]:
		var record := {"schema":"test-v1","required":true,"recovery":"","payload":{"name":id,"count":2}}
		var bytes := Bundle.json_bytes(record.payload)
		contracts[id] = Bundle._attestation(record,bytes)
		bytes.clear()
		records[id] = record
	var snapshot := {"identity":{"character":"1","slot":"2","generation":"3"},"compatibility":{},"records":records,
		"metadata":{"character_name":"A","slot_name":"B","utc_unix_ms":"1","game_clock":records["base/time"].payload}}
	var candidate := bundle.encode_captured(snapshot,{})
	var independent := bundle.encode(snapshot,contracts)
	h.check("captured bytes match independent contracts",true,candidate.ok and independent.ok and candidate.bytes==independent.bytes and not candidate.committed)
	if not candidate.ok: return
	var entries: Dictionary = Bundle.Zip.decode(candidate.bytes).entries
	entries["mod/example.json"] = Bundle.json_bytes({"name":"mod/example","count":3})
	var changed := Bundle.Zip.encode(entries)
	h.check("repacked mod payload fails manifest digest","corrupt_required",bundle.decode(changed.bytes,contracts,{},snapshot.identity).get("kind"))
	records["mod/example"].payload.count = 3
	h.check("valid new archive fails old attestation","invalid_payload",bundle.encode(snapshot,contracts).get("kind"))
	records["mod/example"].payload.count = 9007199254740992
	h.check("unsafe captured payload fails","invalid_snapshot",bundle.encode_captured(snapshot,{}).get("kind"))

static func links(h: RefCounted) -> void:
	var core: RefCounted = h.core
	var profile: Dictionary = core.provider.save_capture_profile(core.gates.session)
	var inputs := {"mod/other":{"rows":[-1]}}
	for id: String in profile.keys()+["base/time","base/item"]:
		inputs[id] = {"rows":[{"nested":[1]}]}
	var read := Bundle.link_reader(inputs)
	var first := {}
	var isolated := true
	var shared := 0
	var calls := 0
	var copies := 0
	var readers := {}
	for id: String in profile:
		var owner: Object = profile[id].owner
		if not owner.has_method("save_validate_links") or id==Bundle.QUEST: continue
		var packet := Bundle.link_input(id,inputs,owner)
		h.check("detached relevant records "+id,true,packet.has(id) and not packet.has("mod/other"))
		var actual: Dictionary = read.call(id,owner)
		isolated = isolated and actual==packet
		for key in actual:
			var row: Dictionary = actual[key]
			isolated = isolated and not is_same(row.rows,inputs[key].rows)
			if first.has(key):
				shared += 1
				isolated = isolated and is_same(first[key],row) and row.is_read_only() and row.rows.is_read_only() and row.rows[0].is_read_only() and row.rows[0].nested.is_read_only()
			else: first[key] = row
		actual.clear()
		for record in packet: packet[record].rows.clear()
		calls += 1
		copies += packet.size()
		for record in packet: readers[record] = readers.get(record,0)+1
	h.check("native checks isolate unrelated notebook growth",1,readers.get("base/notebook"))
	h.check("native copy volume",true,calls>0 and copies*2<calls*(inputs.size()-1))
	h.check("read-only repeated inputs, private packets",true,isolated and shared>0 and first.size()+shared==copies)
	h.observations.link_reuse = [first.size(),shared]
	h.observations.link_readers = readers
	h.observations.link_work = [calls,copies,calls*(inputs.size()-1)]
	var custom := Bundle.link_input("base/notebook",inputs,h)
	h.check("replacement validator receives all records",inputs,custom)
	custom["mod/other"].rows.clear()
	var replacement: Dictionary = read.call("base/notebook",h)
	h.check("replacement sees full mutable data",true,inputs==replacement and not replacement["base/character"].rows[0].nested.is_read_only())
	replacement["base/character"].rows[0].nested.clear()
	var mismatched: Dictionary = read.call("base/world",core.notebook)
	h.check("wrong participant never shares",true,mismatched==inputs and not mismatched["base/character"].is_read_only())
	var next: Dictionary = read.call("base/notebook",core.notebook)
	h.check("mutation cannot affect next owner",true,next["base/character"].rows[0].nested==[1] and not next["base/notebook"].rows.is_read_only())
	inputs["base/character"].rows[0].nested[0] = 2
	var fresh: Dictionary = Bundle.link_reader(inputs).call("base/notebook",core.notebook)
	h.check("each join pass gets new values",true,fresh["base/character"].rows[0].nested==[2] and next["base/character"].rows[0].nested==[1])
	h.check("no packet aliases input",true,inputs.values().all(func(r): return r.rows.size()==1))
	var notebook := {"base/notebook":{"actor":"player","notes":[{"created":3}]},"base/time":{"timestamp":"2"},"base/character":{"player":"player"}}
	var packet := Bundle.link_input("base/notebook",notebook,core.notebook)
	h.check("future note still rejected",false,core.notebook.save_validate_links(packet).ok)
	packet["base/time"].timestamp = "3"
	h.check("valid boundary allowed",true,core.notebook.save_validate_links(packet).ok)
	packet["base/character"].player = "other"
	h.check("foreign note still rejected",false,core.notebook.save_validate_links(packet).ok)

## After the measured fault, corrupt only decoded copies of the preserved
## slot. Exercise real joins independently of local schema rejection.
static func custody(h: RefCounted, entries: Dictionary, actor: String) -> void:
	var core: RefCounted = h.core
	var p := {}
	for id in ["base/character","base/corpse","base/item","base/mechanisms","base/npc","base/world","base/movement","base/quest"]:
		var result := Plain.new().decode(entries[id+".json"])
		h.check("custody input "+id,true,result.ok)
		if not result.ok: return
		p[id] = result.value
	var corpses: RefCounted = core.corpses.persistence
	var enemies: RefCounted = core.enemies.persistence
	var items: Dictionary = p["base/item"]
	var world: Dictionary = p["base/world"]
	var treasure: RefCounted = core.world.treasure
	h.check("current custody joins",true,corpses.save_validate_links(p).ok and enemies.save_validate_links(p).ok and treasure.validate_links(world,items).ok)
	var death: Dictionary = p["base/corpse"].deaths[actor]
	var npc: Dictionary = p["base/npc"].records[p["base/npc"].actors[actor]]
	var inventory: Dictionary = items.containers.filter(func(c): return c.id==npc.inventory).front()
	items.containers.append(inventory.duplicate(true))
	h.check("duplicate inventory rejected",false,enemies.save_validate_links(p).ok)
	items.containers.pop_back()
	npc.inventory["extra"] = true
	h.check("same number with foreign NPC identity",false,enemies.save_validate_links(p).ok)
	npc.inventory.erase("extra")
	death.container["extra"] = true
	h.check("same number with foreign corpse identity",false,corpses.save_validate_links(p).ok)
	death.container.erase("extra")
	var member: Dictionary = items.possessions.filter(func(r): return r.custody.get("container")==death.container).front()
	var custody_before: Dictionary = member.custody
	member.custody = {"owner":actor,"context":actor,"container":death.source.inventory}
	h.check("unfinished transfer rejected",false,corpses.save_validate_links(p).ok)
	member.custody = custody_before
	death.empty = true
	h.check("false empty claim rejected",false,corpses.save_validate_links(p).ok)
	death.empty = false
	var source: Dictionary = world.treasure.values().filter(func(r): return r.status=="assigned").front()
	var chest: Dictionary = items.containers.filter(func(c): return c.id==source.container).front()
	chest.context = actor
	h.check("wrong treasure context rejected",false,treasure.validate_links(world,items).ok)
	chest.context = source.id
	h.check("no retained index after rejection",true,corpses.save_validate_links(p).ok and enemies.save_validate_links(p).ok and treasure.validate_links(world,items).ok)
