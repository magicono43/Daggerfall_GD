extends Node2D
## Retain the 16x16 and 64x64 indices verbatim. Pan and zoom only move
## the canvas layers. No mesh, collision or expanded per-pixel arrays.
const SIDE := preload("res://scripts/loc/settlement_map.gd").SIDE
const Paint = preload("res://scripts/ui/place_tiles.gdshader")
var tiles := []
var placements: Array

func build(model: Dictionary, ground: bool, settings: Dictionary, landmarks: bool) -> void:
	# Draw commands have independent block transforms. The shared origin
	# can be well outside the clip when centered on an eastern street.
	RenderingServer.canvas_item_set_custom_rect(get_canvas_item(),true,model.bounds)
	placements = model.placements
	var width := 16 if ground else 64
	for data: Dictionary in model.tiles:
		var indices: PackedByteArray = data.ground if ground else data.pixels
		tiles.append(null if indices.is_empty() else ImageTexture.create_from_image(Image.create_from_data(width,width,false,Image.FORMAT_R8,indices)))
	var palette := Image.create(256,1,false,Image.FORMAT_RGBA8)
	palette.fill(Color.TRANSPARENT)
	var colors: Dictionary = settings.colors
	# Only the optional ground plane packs rotation and flip into the high bits.
	# Normalize validated JSON numbers before comparing against byte indices.
	var roads := PackedInt32Array(settings.road_records) if ground else PackedInt32Array()
	for index in 256:
		var kind := ""
		if ground:
			if (index & 63) in roads: kind = "road"
		elif index in [1,3,4,6,7,9,10,11,13,14]: kind = "shop"
		elif index in [12,15]: kind = "temple"
		elif index==16: kind = "tavern"
		elif index in [25,117,224,250,251]:
			if landmarks: kind = "landmark"
		elif index!=0: kind = "common"
		if not kind.is_empty(): palette.set_pixel(index,0,Color(colors[kind]))
	var paint := ShaderMaterial.new()
	paint.shader = Paint
	paint.set_shader_parameter("palette",ImageTexture.create_from_image(palette))
	material = paint

func _draw() -> void:
	for placement: Dictionary in placements:
		var texture: Texture2D = tiles[placement.tile]
		if texture==null: continue
		draw_set_transform_matrix(placement.transform)
		draw_texture_rect(texture,Rect2(0,0,SIDE,SIDE),false)
