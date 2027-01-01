extends "res://tests/mod_cases.gd"
## One disposable installation passed between processes. No files in real roots.
const Cache = preload("res://scripts/data/shipped_cache.gd")
const Geography = preload("res://scripts/data/geography_inputs.gd")
class ChangedInventory:
	extends RefCounted
	var inventory_rows := []
	func ready() -> bool: return true
	func inventory() -> Array: return inventory_rows

func patch(id: String, label: String) -> String:
	return JSON.stringify({"domain":"geography.inputs","path":"packs/classic","operation":"patch","entries":[{"id":id,"value":{"data":{"category":"Ocean","name":label,"interpretation":"authored-climate-category-v1"}}}]})

func before_discovery(c: RefCounted, stage: String) -> void:
	var root: String = c.storage.context.root
	var package := root.path_join("Mods/audit")
	var declared := manifest("launch.audit")
	declared.content = ["world.json"]
	write(package.path_join("mod.json"),JSON.stringify(declared))
	write(package.path_join("world.json"),patch("climate-223",stage))
	write(root.path_join("Overrides/world.json"),patch("climate-224","loose-"+stage))
	if stage == "cache-fault":
		var path := root.path_join("cache/"+Cache.VERSION+"-geography.inputs.bin")
		var file := FileAccess.open(path,FileAccess.READ_WRITE)
		if file != null:
			file.store_8(255)
			file.close()
		c.storage.adapter.faults.launch_cache = true
	elif stage == "cache-layout-fault":
		# Exercise the length guard separately from the same-size geography corruption.
		write(root.path_join("cache/"+Cache.VERSION+"-layout.inputs.bin"),"truncated")

func verify(c: RefCounted, stage: String, audit: RefCounted) -> void:
	var registry: RefCounted = c.providers.definitions
	var timings: Dictionary = registry.timings
	audit.observations.cache = timings.get("cache",{})
	audit.observations.cache_generator = timings.get("cache_generator","")
	audit.observations.prepare_usec = timings.get("prepare_usec",0)
	audit.check("fresh independent application ticket",1,timings.get("prepare_serial",-1))
	audit.check("measured generator fingerprint",Cache.GENERATOR_HASH,audit.observations.cache_generator)
	audit.check("two eligible baselines",2,audit.observations.cache.size())
	if audit.observations.cache.size() != 2: return
	var seed := stage == "cache-seed"
	var fault := stage == "cache-fault"
	var geography_hit := stage in ["cache-hit","cache-layout-fault","cache-reopen"]
	var layout_hit := not seed and stage != "cache-layout-fault"
	var metrics: Dictionary = audit.observations.cache
	audit.check("geography intact hit only",geography_hit,metrics[Geography.DOMAIN].hit)
	audit.check("independent layout packet",layout_hit,metrics["layout.inputs"].hit)
	if not geography_hit:
		audit.check("write outcome independent of preparation",not fault,metrics[Geography.DOMAIN].get("written"))
	if not layout_hit:
		audit.check("layout packet published",true,metrics["layout.inputs"].get("written"))
	var path: String = c.storage.context.cache.path_join(Cache.VERSION+"-geography.inputs.bin")
	if not seed:
		audit.check("checked publication despite disposable faults",true,c.menu_entered)
		if not c.menu_entered:
			audit.observations.failure = c.result
			return
		audit.check("published content locked",false,registry.preparation_gate().ok)
	var data: Dictionary = registry._candidate if seed else registry._active
	var records: Dictionary = data.resources["geography.inputs:packs/classic"].records
	audit.check("fresh installed bytes win",stage,records["climate-223"].value.data.name)
	audit.check("fresh loose bytes win","loose-"+stage,records["climate-224"].value.data.name)
	audit.check("winning provenance",["launch.audit","@loose"],[records["climate-223"].winner.provider,records["climate-224"].winner.provider])
	audit.check("no stale stage after recovery",fault,FileAccess.file_exists(path+".staged"))
	if seed or stage == "cache-reopen":
		# Measure the committed files independently of the writer's report.
		audit.observations.packets = {}
		for domain: String in Cache.PINS:
			var packet: String = c.storage.context.cache.path_join(Cache.VERSION+"-"+domain+".bin")
			var file := FileAccess.open(packet,FileAccess.READ)
			var size := file.get_length() if file != null else -1
			if file != null: file.close()
			var pin: Dictionary = Cache.PINS[domain]
			var digest := FileAccess.get_sha256(packet) if size == pin.bytes else ""
			audit.observations.packets[domain] = {"bytes":size,"sha256":digest}
			audit.check(domain+" committed packet",[pin.bytes,pin.hash,false],[size,digest,FileAccess.file_exists(packet+".staged")])
	if stage == "cache-hit":
		var adapter := Geography.new()
		var changed := ChangedInventory.new()
		changed.inventory_rows = c.providers.classic.inventory().duplicate(true)
		for item: Dictionary in changed.inventory_rows:
			if item.source.get_file().to_upper() == "MAPS.BSA":
				item.source = c.storage.context.cache.path_join("MAPS.BSA")
				write(item.source,"different bytes")
		adapter.classic = changed
		var cache := Cache.new(c.storage.adapter)
		var inputs: Array = adapter._generate_baseline(true,cache)
		audit.check("changed source rejects before cached rows",true,inputs[0].has("read") and not inputs[0].read.ok and cache.metrics.is_empty())
	audit.observations.cache_complete = true
