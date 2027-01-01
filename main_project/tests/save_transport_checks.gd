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
	repeated_inputs(h,p)

## Only detached slot data is edited. A successful first validation
## must never become the verdict for the next owner payload.
static func repeated_inputs(h: RefCounted, payloads: Dictionary) -> void:
	var core: RefCounted = h.core
	var world: Dictionary = payloads["base/world"]
	marker_inputs(h,world.layout)
	var validate_world: Callable = core.world.capture_validator()
	h.check("first source pass",true,validate_world.call(world).ok)
	var source: Dictionary = world.treasure.values().back()
	var definition: String = source.definition
	source.definition = "changed"
	h.check("second pass checks the saved source","dungeon_treasure_unavailable",validate_world.call(world).get("kind"))
	source.definition = definition
	var member: Dictionary = world.population.sources.values().back()
	definition = member.definition
	member.definition = "changed"
	h.check("changed population rejected","dungeon_population_unavailable",core.world.save_validate(world).get("kind"))
	member.definition = definition
	h.check("fresh WORLD validation recovers",true,core.world.save_validate(world).ok)
	var items: Dictionary = payloads["base/item"]
	var validate_item: Callable = core.items.persistence.validate_payload
	h.check("first ITEM pass",true,validate_item.call(items).ok)
	var nested := {"category":"stack","number":"18446744073709551615"}
	items.references.append([{"inner":[nested]}])
	h.check("deeply nested excess claim","invalid_identity",validate_item.call(items).get("kind"))
	items.references.pop_back()
	for key in ["definition","compatibility","state","provenance","visual"]:
		h.check("mod data is not a claim "+key,true,core.items.persistence._claims({key:[[nested]]},items.counters))
	var last: Dictionary = items.possessions.filter(func(r): return r.has("visual")).back()
	last.visual.record += 1
	h.check("second pass rechecks appearance","invalid_reference",validate_item.call(items).get("kind"))
	last.visual.record -= 1
	h.check("fresh ITEM validation recovers",true,core.items.persistence.validate_payload(items).ok)
	var actors: Dictionary = payloads["base/character"]
	var seen := {}
	var repeated := {}
	for entry: Dictionary in actors.records.values():
		if entry.kind != "enemy": continue
		var record: Dictionary = entry.record
		var key := str(record.career,"/",record.enemy.assignment.level)
		if seen.has(key): repeated = record
		seen[key] = true
	h.check("repeated enemy level",true,not repeated.is_empty())
	if repeated.is_empty(): return
	h.observations.enemy_inputs = [actors.records.size()-1,seen.size()]
	var owner: RefCounted = core.actors.persistence
	repeated.skills.destruction += 1
	h.check("later enemy skill rejected","invalid_character",owner.save_validate(actors).get("kind"))
	repeated.skills.destruction -= 1
	var health: int = repeated.enemy.assignment.health.total
	repeated.enemy.assignment.health.total = 0
	h.check("later enemy assignment rejected","invalid_character",owner.save_validate(actors).get("kind"))
	repeated.enemy.assignment.health.total = health
	h.check("fresh CHAR validation recovers",true,owner.save_validate(actors).ok)

## Copy one published block into a disposable reader. Corrupt only that
## fixture between reads, never the installation or the live DATA owner.
class BlockSource:
	extends RefCounted
	var raw: Dictionary
	var reads := 0
	func read_record(_file: String, _record: Variant) -> Dictionary:
		reads += 1
		return raw.duplicate(true)

static func marker_inputs(h: RefCounted, layout: String) -> void:
	const Layout = preload("res://scripts/data/layout_inputs.gd")
	var assembly: Node = h.core.placement.assembly
	var registry: RefCounted = assembly.registry
	var live: RefCounted = assembly.layouts
	var input: Dictionary = live.location_inputs(registry,layout)
	const Hash = preload("res://scripts/data/variant_resolution.gd")
	var authored := {"z":[{"ß":"quote\"","a":-1.25},false,null],"a":{"東京":1.0,"b":7}}
	h.check("nested mod definition fingerprint",Hash.digest(authored),Hash.digest_plain(authored))
	h.check("published layout fingerprint",Hash.digest(input.data),Hash.digest_plain(input.data))
	var same := true
	for s: Dictionary in input.data.population.sources:
		for placement: Dictionary in input.data.placements:
			if placement.id == s.placement and placement.block == s.guard.block:
				var pair := [s,placement]
				same = same and Hash.digest(pair) == Hash.digest_plain(pair)
	h.check("population definition fingerprints",true,same)
	var source: Dictionary = input.data.treasure.filter(func(s): return s.enabled).front()
	var ref_: String = source.guard.block
	var read := Layout.lookup(registry,ref_)
	var key: String = read.record.value.data.mapping
	var fixture := Layout.new()
	fixture._ticket = registry.content_ticket()
	fixture._index = {"ok":true}
	fixture._blocks[key] = live._blocks[key].duplicate(true)
	var provider := BlockSource.new()
	provider.raw = live._classic_block(read,ref_)
	fixture.classic = provider
	var reader := fixture.marker_reader()
	var first: Dictionary = reader.call(registry,ref_)
	h.check("published block marker available",true,first.ok)
	if not first.ok: return
	first.definition.records.clear()
	var second: Dictionary = reader.call(registry,ref_)
	h.check("marker inputs detached and source reopened",true,second.ok and not second.definition.records.is_empty() and provider.reads==2)
	reader = fixture.marker_reader()
	h.check("new marker pass",true,reader.call(registry,ref_).ok)
	provider.raw.bytes[0] ^= 1
	h.check("changed source fails before reuse",false,reader.call(registry,ref_).ok)
	provider.raw.bytes[0] ^= 1
	h.check("repaired source",true,reader.call(registry,ref_).ok)
	fixture._blocks[key].records.clear()
	h.check("changed address mapping rejects",false,reader.call(registry,ref_).ok)
	h.check("each validation rereads source",6,provider.reads)
