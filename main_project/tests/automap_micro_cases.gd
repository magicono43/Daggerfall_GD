extends RefCounted
## Small assertions called from the ordinary PH map fixtures. Detached
## synthetic cells exercise rasterization without changing LOC knowledge.
const Index = preload("res://scripts/loc/automap_index.gd")
const Overlay = preload("res://scripts/ui/automap_overlay.gd")

const PH_CELLS = {Vector2i.ZERO:false,Vector2i.LEFT:true,Vector2i.RIGHT:true,Vector2i.UP:true,Vector2i.DOWN:true}

static func opening(h: RefCounted) -> void:
	var map: Control = h.shell.automap_view
	var data: Dictionary = map.model.micromap
	var style: Dictionary = map.profile.micromap
	var panel: TextureRect = map._overlay.micromap
	h.check("opening MOVE position maps to the northwest half-block",Vector2i(0,1),data.player)
	var physical: bool = h.stage in ["mod","mod-preview"]
	h.check("physical arrival stays below the opening player",true,not map.model.entrance.is_empty() and Index.half_block(map.model.entrance.position-map.model.origin)==Vector2i(0,1))
	h.check("independent PH start 1135/496 or explicit physical override",Vector2i(0,1) if physical else Vector2i(1,0),data.get("entrance"))
	h.check("initial micromap shows all five PH blocks before exploring the borders",PH_CELLS,data.cells)
	var discovery: Dictionary = h.core.automap.memory.current().discovery
	var earned_only: bool = map._entries.size() == discovery.size()
	for id: String in map._entries:
		if discovery.get(id) != map._entries[id].compatibility or h.core.automap._index.segments[id].source.get_slice("/",0) != "placement-00001":
			earned_only = false
	h.check("opening mesh and picking contain only discovered center-block surfaces",true,earned_only)
	h.check("micromap honors the published visibility",style.enabled,is_instance_valid(panel))
	if style.enabled and is_instance_valid(panel):
		h.check("micromap uses the selected logical rectangle",Rect2(style.rect[0],style.rect[1],style.rect[2],style.rect[3]),panel.get_rect())
		h.check("micromap point sampling ignores hit testing",true,panel.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST and panel.mouse_filter == Control.MOUSE_FILTER_IGNORE)
		var image := Overlay.micro_image(data,style)
		h.check("opening player at 510/1672 wins any overlap",Color(style.player).to_html(),image.get_pixel(4,8).to_html())
		h.check("ordinary start pixel at lower right",Color(style.inner if physical else style.entrance).to_html(),image.get_pixel(5,9).to_html())
		if physical:
			var separated := data.duplicate()
			separated.player = Vector2i.ZERO
			h.check("published arrival color with player clear on detached raster","ee7733ff",Overlay.micro_image(separated,style).get_pixel(4,8).to_html())
		if DisplayServer.get_name() != "headless" and h.timing == null:
			h.check("rendered opening texture matches the full footprint",true,panel.texture.get_image().get_data() == image.get_data())
			var frame: Image = map.get_viewport().get_texture().get_image()
			var rect := panel.get_global_rect()
			for pixel: Vector2 in [Vector2(4,8),Vector2(5,9)]:
				var sample := Vector2i(rect.position+rect.size*(pixel+Vector2.ONE*0.5)/14)
				h.check("final client pixel "+str(sample),image.get_pixelv(Vector2i(pixel)).to_html(false),frame.get_pixelv(sample).to_html(false))
	if h.stage in ["smoke","controls","mod-preview"]:
		_live_reads(h,map)
		_pixels(h,style)
		_wire_edges(h)

static func stable(h: RefCounted, texture_id: int, reason: String) -> void:
	var map: Control = h.shell.automap_view
	var panel: TextureRect = map._overlay.micromap
	h.check("micromap retains north and the same texture across "+reason,true,
		is_instance_valid(panel) and panel.texture.get_instance_id() == texture_id and
		map.model.micromap.cells == PH_CELLS and map.model.micromap.player == Vector2i(0,1) and panel.rotation == 0.0)

static func cave(h: RefCounted) -> void:
	var map: Control = h.shell.automap_view
	var data: Dictionary = map.model.micromap
	var style: Dictionary = map.profile.micromap
	h.check("cave exploration preserves the same footprint",PH_CELLS,data.cells)
	h.check("ordinary walk crosses the half-block toward the cave door",Vector2i.ZERO,data.player)
	h.check("start stays at the arch on cave reopen",Vector2i(1,0),data.get("entrance"))
	var image := Overlay.micro_image(data,style)
	h.check("start stays east of player after the cave walk",true,
		image.get_pixel(5,9).to_html() == Color(style.entrance).to_html() and image.get_pixel(4,9).to_html() == Color(style.player).to_html())

static func _live_reads(h: RefCounted, map: Control) -> void:
	var owner: RefCounted = h.core.automap
	var idle: Dictionary = owner.projection(map.scope,false,map.model)
	h.check("idle poll skips both discovery and footprint copies",true,idle.get("unchanged",false) and not idle.has("entries") and not idle.has("micromap"))
	var prior: Dictionary = map.model.duplicate()
	prior.position = Vector3.ZERO
	var pose: Dictionary = owner.projection(map.scope,false,prior)
	h.check("pose-only refresh corrects a stale player without copying geometry",true,
		pose.get("pose_only",false) and not pose.has("entries") and not pose.micromap.has("cells") and pose.micromap.player == map.model.micromap.player and pose.position == map.model.position)
	prior.mechanisms = -1
	var moved: Dictionary = owner.projection(map.scope,false,prior)
	h.check("mechanism revision refreshes disclosed poses",true,moved.has("entries") and not moved.entries.is_empty() and moved.entries.size() == map.model.entries.size() and not moved.entries[0].has("points"))
	h.check("mechanism refresh preserves footprint",PH_CELLS,moved.micromap.cells)
	moved.micromap.cells.clear()
	prior.revision = -1
	var updated: Dictionary = owner.projection(map.scope,false,prior)
	h.check("changed knowledge receives geometry in the first read",true,updated.has("entries") and not updated.entries.is_empty() and updated.entries.size() == map.model.entries.size() and updated.entries[0].has_all(["edges","points"]))
	h.check("a view cannot erase the layout footprint",PH_CELLS,updated.micromap.cells)
	prior.visit = "obsolete-visit"
	h.check("stale live poll fails",false,owner.projection(map.scope,false,prior).ok)

static func _pixels(h: RefCounted, style: Dictionary) -> void:
	var markers := preload("res://scripts/loc/dungeon_markers.gd").new()
	# Translate a copy of the real placed binding one block west. Keep the
	# identity and source guard intact, with no route or gameplay commitment.
	var assembly: Node = h.shell.dungeon_assembly
	var layout: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/scenarios/ph_geometry_layout.json")).entries[0].value.data.arrivals
	layout.routes = []
	layout.landings = layout.landings.filter(func(entry): return entry.id == "ordinary-start")
	var landing: Dictionary = layout.landings[0]
	var key: String = landing.placement+"/"+landing.record
	var binding: Dictionary = assembly._committed.bindings[key].duplicate(true)
	binding.transform = binding.transform.translated(Vector3(-51.2,0,0))
	var source: Dictionary = assembly._markers.landings[landing.id].source
	var blocks := {landing.guard.block:{"identity":binding.definition,"definition":{"environment_observation":{"source_input":source}}}}
	var input := {"identity":assembly._committed.layout}
	var prepared := markers.prepare(layout,input,{key:binding},blocks,Callable(),Callable())
	h.check("same guarded ID follows changed layout transform",true,prepared.ok and markers.automap_start()==Vector2i(-1,0) and assembly._markers.automap_start()==Vector2i(1,0))
	landing.guard.transform.position[0] += 1
	h.check("mismatched source guard cannot publish a cell","incompatible_marker",markers.prepare(layout,input,{key:binding},blocks,Callable(),Callable()).get("kind"))
	h.check("missing start falls back",null,markers.automap_start())
	markers.landings.a = {"ok":true,"purpose":"dungeon-start","position":Vector3(-25.6,0,-25.6)}
	markers.landings.b = {"ok":false}
	h.check("validated placed start on boundary",Vector2i(-1,1),markers.automap_start())
	markers.landings.b = markers.landings.a.duplicate()
	h.check("ambiguous starts fall back",null,markers.automap_start())
	h.check("half-block floor at negative coordinates",Vector2i(-1,-1),Index.half_block(Vector3(-25.6,0,0.001)))
	h.check("half-block floor beyond negative boundary",Vector2i(-2,1),Index.half_block(Vector3(-25.601,0,-25.6)))
	var placements := {}
	Index.add_block(placements,Transform3D(Basis(Vector3.UP,PI/2),Vector3.ZERO),"B000")
	h.check("rotated block uses its transformed center",{Vector2i.LEFT:true},placements)
	Index.add_block(placements,Transform3D(Basis.IDENTITY,Vector3(-49,10,-1)),"")
	Index.add_block(placements,Transform3D(Basis.IDENTITY,Vector3(-51.2,0,0)),"B000")
	h.check("stacked interior wins over border in either order",{Vector2i.LEFT:false},placements)
	var data := {"cells":PH_CELLS.duplicate(),"player":Vector2i(0,1),"entrance":Vector2i(1,0)}
	var colors := style.duplicate()
	colors.qol = true
	var image := Overlay.micro_image(data,colors)
	h.check("seven-block minimum, two texels per block",Vector2i(14,14),image.get_size())
	var matches := true
	for y in 14:
		for x in 14:
			var expected := Color.TRANSPARENT
			if (x in [4,5] and y in range(6,12)) or (x in range(2,8) and y in [8,9]): expected = Color(colors.border)
			if x in [4,5] and y in [8,9]: expected = Color(colors.inner)
			if x == 4 and y == 8: expected = Color(colors.player)
			if x == 5 and y == 9: expected = Color(colors.entrance)
			if image.get_pixel(x,y).to_html() != expected.to_html(): matches = false
	h.check("controlled full cross matches border, center, pins and clear space",true,matches)
	colors.qol = false
	image = Overlay.micro_image(data,colors)
	h.check("optional uniform yellow style",true,image.get_pixel(2,8) == image.get_pixel(5,8) and image.get_pixel(5,8).to_html() == Color(colors.yellow).to_html())
	data.cells[Vector2i(-7,0)] = false
	h.check("wide footprint grows both axes with padding",Vector2i(20,20),Overlay.micro_image(data,colors).get_size())

static func _wire_edges(h: RefCounted) -> void:
	var leaves := []
	var uv := PackedVector2Array([Vector2.ZERO,Vector2.ZERO,Vector2.ZERO])
	var points := PackedVector3Array([Vector3.ZERO,Vector3(8,0,0),Vector3(0,0,8)])
	var correct := Index.split(points,uv,uv,leaves) and leaves.size() > 2
	for leaf: Dictionary in leaves:
		for i in 3:
			var a: Vector3 = leaf.points[(i+1)%3]
			var b: Vector3 = leaf.points[(i+2)%3]
			var boundary := (a.x == 0 and b.x == 0) or (a.z == 0 and b.z == 0) or (a.x+a.z == 8 and b.x+b.z == 8)
			if bool(leaf.edges & (1 << i)) != boundary: correct = false
	h.check("wireframe mask retains only the original triangle edges",true,correct)
