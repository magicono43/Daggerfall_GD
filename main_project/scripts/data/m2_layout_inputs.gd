extends "res://scripts/data/layout_inputs.gd"
## Same DATA owner/validators/override precedence, with the shipping M2 layout.
const Sites = preload("res://scripts/data/classic_locations.gd")
var _sites: RefCounted
var _publication: WeakRef
var _dungeons := {}

func begin_candidate(mods: RefCounted, ticket: int, registry: RefCounted) -> void:
	super.begin_candidate(mods,ticket,registry)
	_publication = weakref(registry)
	_sites = Sites.new()
	_dungeons.clear()

func point_query(ticket: int, request: Dictionary) -> Dictionary:
	if ticket != _ticket or not _index.get("ok",false) or _publication.get_ref() == null:
		return F.fail("Published layout required.",DOMAIN)
	if request.get("op")=="regional-banks":
		return _sites.regional_banks(self,_publication.get_ref(),request.get("region"))
	if request.get("op") not in ["classic-grid","classic-unit","street-input","dungeon-gates"]:
		return F.fail("Unsupported layout query.",DOMAIN)
	return _sites.query(self,_publication.get_ref(),request)

## Private owner bridge. A declared building graph, changed block format
## or unsupported provider keeps the ordinary qualified path.
func street_source(registry: RefCounted, area: Dictionary, block: Dictionary, version: String) -> Dictionary:
	if registry != _publication.get_ref() or registry.content_ticket()!=_ticket or not _index.get("ok",false):
		return F.fail("Stale street source.",area.site)
	var grid: Dictionary = point_query(_ticket,{"op":"classic-grid","site":area.site})
	if not grid.ok: return grid
	if grid.version!=version or block not in grid.blocks or block.id!=area.placement:
		return F.fail("Changed street occurrence.",area.site,area.placement)
	var assembly: Dictionary = _sites._plans[area.site].input.data.location_assembly
	if assembly.has("doorways") or not assembly.streets.models.is_empty() or not assembly.streets.people.is_empty():
		return {"ok":true,"cooperative":true}
	var read := lookup(registry,block.block)
	if not read.ok: return read
	var v: Dictionary = read.record.value
	if v.kind!="block" or v.data.format!="RMB": return F.fail("Expected an RMB.",block.block)
	if v.data.mode!="classic-source": return {"ok":true,"cooperative":true}
	if v.input.payload_sha256!=block.payload: return F.fail("Changed RMB payload.",block.block)
	var raw := _classic_block(read,block.block)
	if not raw.ok: return raw
	var mapping: Dictionary = _blocks[v.data.mapping]
	if raw.bytes.size()>131072 or mapping.records.size()>2048: return {"ok":true,"cooperative":true}
	return {"ok":true,"stage":"rmb","raw":raw,"mapping":mapping.duplicate(true),"read":read,
		"placement":block.duplicate(true),"version":version,"ticket":_ticket,"dungeon":grid.dungeon,"bytes":raw.bytes.size()}

## The file cursor never crosses the thread boundary. Each distinct model
## supplies one detached read for plane inspection and exact LOC geometry.
func street_models(block: Dictionary) -> Dictionary:
	if not _resource_current(block): return F.fail("Stale street models.",DOMAIN)
	var addresses := {}
	for record: Dictionary in block.definition.records:
		if record.type!="model" or addresses.has(record.model_id): continue
		var id: int = record.model_id
		addresses[id] = {"ordinal":Sites.Doors.ambiguous_model("",record.id).ordinal} if id==162 else id
		if addresses.size()>256: return {"ok":true,"cooperative":true}
	return classic.street_models(addresses,1048576)

## Decorative fallback on an already fitted bed. Only automatic, unmodified
## grid semantics can use the header alone. Never infer an authored layout,
## accept a different payload or resolve building metadata out of order.
func street_scenery(registry: RefCounted, variants: RefCounted, site: String, placement: String, version: String) -> Dictionary:
	if registry!=_publication.get_ref() or registry.content_ticket()!=_ticket: return {}
	var grid := point_query(_ticket,{"op":"classic-grid","site":site})
	if not grid.ok or grid.version!=version: return {}
	var plan: Dictionary = _sites._plans[site]
	var input: Dictionary = plan.input
	if not input.derived_art or not plan.by_id.has(placement): return {}
	if variants!=null:
		var choices: Dictionary = variants.assembly_choices(registry,input)
		if not choices.ok or choices.needed: return {}
	var block: Dictionary = plan.by_id[placement]
	var read := lookup(registry,block.block)
	if not read.ok or block.payload.is_empty(): return {}
	var v: Dictionary = read.record.value
	if v.kind!="block" or v.data.mode!="classic-source" or v.data.format!="RMB" or v.input.payload_sha256!=block.payload: return {}
	var raw := _classic_block(read,block.block)
	if not raw.ok or raw.bytes.size()<F.RMB_HEADER or raw.bytes.size()>131072 or raw.bytes[0]>32: return {}
	# The scenery layer immediately precedes the automap in F.rmb.
	const IMAGE := F.RMB_HEADER-429-4096
	for p: Dictionary in input.data.placements:
		if p.id==placement and p.block==block.block:
			return {"identity":input.identity.duplicate(),"placement":p.duplicate(true),
				"archive":input.data.location_assembly.nature_archive,"bytes":raw.bytes.slice(IMAGE-256,IMAGE)}
	return {}

func accept_street(registry: RefCounted, area: Dictionary, prepared: Dictionary) -> Dictionary:
	if registry != _publication.get_ref() or registry.content_ticket()!=_ticket or prepared.block.content_context.ticket!=_ticket:
		return F.fail("Stale street delivery.",area.site)
	# Recheck the effective winner and actual archive after the wait.
	var current := street_source(registry,area,prepared.placement,prepared.version)
	if not current.ok: return current
	if current.has("cooperative") or current.read.record.winner!=prepared.block.winner:
		return F.fail("Changed street winner.",area.site)
	var unit: Dictionary = _sites.query(self,registry,{"op":"classic-unit","site":area.site,"placement":area.placement},prepared)
	return {"ok":true} if unit.ok else unit

func location_inputs(registry: RefCounted, ref_: String) -> Dictionary:
	if registry != _publication.get_ref() or not ref_.begins_with(BASE_PATH+"#place-"):
		return super.location_inputs(registry,ref_)
	if _dungeons.has(ref_) and registry.content_ticket() == _ticket:
		if not _sites.maps_current(self): return Sites.failure("MAPS source changed. Restart with the published edition.",ref_)
		return _dungeons[ref_].duplicate(true)
	var input := super.location_inputs(registry,ref_)
	if not input.ok or not input.data.get("dungeon",{}).get("present",false): return input
	var found: Dictionary = registry.point_query("world.arrivals",{"layout":ref_,"side":"dungeon"})
	if not found.ok: return found
	if not found.has("rules"): return input
	var generated := preload("res://scripts/data/classic_dungeon_layout.gd").build(self,registry,input,found)
	if generated.ok: Sites.remember(_dungeons,ref_,generated.duplicate(true),4)
	return generated

func _generate_baseline(direct: bool, cache: RefCounted = null) -> Array:
	var contributions: Array = super._generate_baseline(direct,cache)
	contributions.append({"root":"res://content/scenarios","file":"m2_layout.json","version":VERSION,"bytes":FileAccess.get_file_as_bytes("res://content/scenarios/m2_layout.json")})
	contributions.append({"root":"res://content/scenarios","file":"ph_geometry_layout.json","version":VERSION,"bytes":FileAccess.get_file_as_bytes("res://content/scenarios/ph_geometry_layout.json")})
	contributions.append({"root":"res://content/scenarios","file":"gothway_layout.json","version":VERSION,"bytes":FileAccess.get_file_as_bytes("res://content/scenarios/gothway_layout.json")})
	return contributions
