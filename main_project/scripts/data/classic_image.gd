extends RefCounted
## Indexed, top-left-first classic imagery; palette/alpha interpretation is explicit.
const Cursor = preload("res://scripts/data/media_cursor.gd")
const VERSION = "classic-image-v1"
const RCI_SIZES = {"FACES.CIF": Vector2i(64,64), "CHLD00I0.RCI": Vector2i(64,64),
	"TFAC00I0.RCI": Vector2i(64,64), "BUTTONS.RCI": Vector2i(32,16),
	"MPOP.RCI": Vector2i(17,17), "NOTE.RCI": Vector2i(44,9), "SPOP.RCI": Vector2i(22,22)}
const EMBEDDED = ["CHGN00I0.IMG", "DIE_00I0.IMG", "PICK02I0.IMG", "PICK03I0.IMG", "PRIS00I0.IMG", "TITL00I0.IMG"]
const HEADERLESS = {289: Vector2i(17,17), 441: Vector2i(49,9), 512: Vector2i(32,16),
	720: Vector2i(9,80), 990: Vector2i(45,22), 1720: Vector2i(43,40), 2140: Vector2i(107,20),
	2916: Vector2i(81,36), 3200: Vector2i(40,80), 3938: Vector2i(179,22), 4280: Vector2i(107,40),
	4508: Vector2i(322,14), 20480: Vector2i(320,64), 26496: Vector2i(184,144),
	64000: Vector2i(320,200), 64768: Vector2i(320,200), 68800: Vector2i(320,215), 112128: Vector2i(512,219)}

func failure(reason: String, offset := 0, kind := "malformed_or_unsupported") -> Dictionary:
	return {"ok":false,"kind":kind,"reason":reason,"position":offset,"converter":VERSION}

func palette(bytes: PackedByteArray, six_bit := false) -> Dictionary:
	if bytes.size() not in [768,776]: return failure("Palette must contain 768 RGB bytes, optionally with an 8-byte COL header.")
	var rgb := bytes.slice(bytes.size() - 768)
	if six_bit:
		for index in rgb.size():
			if rgb[index] > 63: return failure("Six-bit palette component exceeds 63.",index)
			rgb[index] *= 4
	return {"ok":true,"domain":"palette","rgb":rgb,"entries":256,"component_encoding":"rgb-u8"}

func rgba(image: Dictionary, colors: Dictionary, alpha_index: int, spectral := false) -> Dictionary:
	if not image.get("ok",false) or not colors.get("ok",false): return failure("Decoded image and palette required.")
	if alpha_index < -1 or alpha_index > 255: return failure("Alpha index must be -1 (opaque) or a palette index.")
	var indices: PackedByteArray = image.indices
	var rgb: PackedByteArray = colors.rgb
	if rgb.size() != 768: return failure("Invalid decoded palette.")
	var palette_pixels := _palette_pixels(rgb,alpha_index,spectral)
	var output := PackedInt32Array()
	output.resize(indices.size())
	for index in indices.size():
		output[index] = palette_pixels[indices[index]]
	return {"ok":true,"rgba":output.to_byte_array(),"width":image.width,"height":image.height,"alpha_index":alpha_index}

func _palette_pixels(rgb: PackedByteArray, alpha_index: int, spectral: bool) -> PackedInt32Array:
	# Pack each palette entry once, then copy one whole pixel per index.
	# Both conversions use the same byte order. Transparent RGB is retained.
	var table := PackedByteArray()
	table.resize(256 * 4)
	for entry in 256:
		table[entry*4] = rgb[entry*3]
		table[entry*4+1] = rgb[entry*3+1]
		table[entry*4+2] = rgb[entry*3+2]
		table[entry*4+3] = 0 if entry == alpha_index else 255
	# DFU TextureReader.SetSpectral and BaseImageFile.GetColor32. Only
	# requested classic frames use this lookup. Never edit the shared palette.
	if spectral:
		for entry in range(1,256):
			var mapped := 247 if entry == 14 else (96-entry)&255
			for channel in 3: table[entry*4+channel] = rgb[mapped*3+channel]
			table[entry*4+3] = 255 if mapped == 247 else 0 if mapped == 0 else 180
	return table.to_int32_array()

## Presentation-only frame. Expand transparent runs directly into RGBA
## when possible. Indexed DATA users always receive the original indices.
func civilian_texture(bytes: PackedByteArray, name: String, record: int, frame: int, colors: Dictionary) -> Dictionary:
	if record < 0 or frame < 0 or name in ["TEXTURE.000","TEXTURE.001"] or not colors.get("ok",false) or colors.rgb.size() != 768:
		return decode(bytes,name,record,frame)
	return _texture(bytes,record,frame,_palette_pixels(colors.rgb,0,false))

func _header(cursor: RefCounted) -> Dictionary:
	var at: int = cursor.position
	if not cursor.has(12): return {}
	return {"offset":at,"x":cursor.s16(),"y":cursor.s16(),"width":cursor.s16(),"height":cursor.s16(),
		"compression":cursor.u16(),"length":cursor.u16(),"data":cursor.position,"frames":1}

func _valid_size(width: int, height: int, bytes: int) -> bool:
	# Encoded dimensions are signed 16-bit. The input bounds allocation for supported data.
	return width > 0 and height > 0 and width <= 32767 and height <= 32767 and width * height <= bytes * 129

func _rle(cursor: RefCounted, length: int) -> PackedByteArray:
	var output := PackedByteArray()
	while output.size() < length and cursor.has(1):
		var code: int = cursor.u8()
		var count: int = code - 127 if code > 127 else code + 1
		if count > length - output.size():
			cursor.reason = "RLE run exceeds decoded extent."
			break
		if code > 127:
			if not cursor.has(1): break
			var pixel: int = cursor.u8()
			for unused in count: output.append(pixel)
		else:
			output.append_array(cursor.take(count))
	return output

func decode(bytes: PackedByteArray, name: String, record: int, frame: int) -> Dictionary:
	name = name.to_upper()
	if record < 0 or frame < 0: return failure("Negative record/frame.",0,"record_not_found")
	if name in ["TEXTURE.000","TEXTURE.001"]: return _solid_texture(bytes,name,record,frame)
	if name.begins_with("TEXTURE."): return _texture(bytes,record,frame)
	if RCI_SIZES.has(name):
		var size: Vector2i = RCI_SIZES[name]
		var stride := size.x * size.y
		if bytes.is_empty() or bytes.size() % stride != 0: return failure("RCI length is not an exact record multiple.")
		if frame != 0 or record >= bytes.size() / stride: return failure("RCI record/frame absent.",0,"record_not_found")
		return _image(size.x,size.y,0,0,record,frame,1,bytes.size() / stride,record * stride,bytes.slice(record * stride,(record + 1) * stride))
	if name.ends_with(".RCI"): return failure("Unsupported RCI filename/dimension mapping.")
	if name.begins_with("WEAPO") and name.ends_with(".CIF"): return _weapon(bytes,name,record,frame)
	if not name.ends_with(".IMG") and not name.ends_with(".CIF"): return failure("Unsupported image family.")
	var cursor := Cursor.new(bytes)
	var headers: Array[Dictionary] = []
	if name.ends_with(".IMG") and HEADERLESS.has(bytes.size()):
		var size: Vector2i = HEADERLESS[bytes.size()]
		headers.append({"offset":0,"data":0,"width":size.x,"height":size.y,"x":0,"y":0,"length":size.x * size.y,"compression":0,"frames":1})
	else:
		while cursor.position < cursor.limit and cursor.reason.is_empty():
			var header := _header(cursor)
			if header.is_empty(): break
			if header.length == 0 or not _valid_size(header.width,header.height,bytes.size()): return failure("Invalid image dimensions or encoded length.",header.offset)
			headers.append(header)
			cursor.seek(header.data + header.length)
			if name.ends_with(".IMG"): break
	if not cursor.reason.is_empty(): return failure(cursor.reason,cursor.position)
	if record >= headers.size() or frame != 0: return failure("Image record/frame absent.",0,"record_not_found")
	var selected: Dictionary = headers[record]
	cursor = Cursor.new(bytes,selected.data,selected.data + selected.length)
	var count: int = selected.width * selected.height
	var indices := PackedByteArray()
	if selected.compression == 0:
		if selected.length != count: return failure("Uncompressed image length differs from dimensions.",selected.offset)
		indices = cursor.take(count)
	elif selected.compression == 2 and name.ends_with(".CIF"):
		indices = _rle(cursor,count)
	else: return failure("Unsupported IMG/CIF compression %d." % selected.compression,selected.offset)
	if not cursor.reason.is_empty() or indices.size() != count: return failure(cursor.reason,cursor.position)
	if cursor.position != cursor.limit: return failure("Unexplained trailing encoded image bytes.",cursor.position)
	var result := _image(selected.width,selected.height,selected.x,selected.y,record,frame,1,headers.size(),selected.data,indices)
	if name in EMBEDDED:
		var end: int = selected.data + selected.length
		if end + 768 != bytes.size(): return failure("Embedded palette extent differs from file length.",end)
		var colors := palette(bytes.slice(end),true)
		if not colors.ok: return colors
		result.embedded_palette = colors
	elif name.ends_with(".IMG") and selected.data + selected.length != bytes.size():
		return failure("Unexplained trailing IMG data.",selected.data + selected.length)
	return result

func _image(width: int, height: int, x: int, y: int, record: int, frame: int, frames: int, records: int, position: int, indices: PackedByteArray) -> Dictionary:
	return {"ok":true,"domain":"image","width":width,"height":height,"offset_x":x,"offset_y":y,
		"record":record,"frame":frame,"frame_count":frames,"record_count":records,"position":position,
		"indices":indices,"orientation":"row-major-top-left","palette_policy":"explicit","converter":VERSION}

## DFU CifRciFile.ReadWeaponCif/ReadWeaponImage: one IMG ready pose (except
## bow), then 76-byte animation headers with record-relative RLE offsets.
## The last-frame dimensions are source metadata, not a different decode extent.
func _weapon(bytes: PackedByteArray, name: String, record: int, frame: int) -> Dictionary:
	var cursor := Cursor.new(bytes)
	var records: Array[Dictionary] = []
	if name != "WEAPON09.CIF":
		var ready := _header(cursor)
		if ready.is_empty() or ready.length <= 0 or not _valid_size(ready.width,ready.height,bytes.size()) or ready.data+ready.length > bytes.size(): return failure("Invalid weapon ready image.")
		ready["ready"] = true
		records.append(ready)
		cursor.seek(ready.data+ready.length)
	while cursor.position < cursor.limit:
		if records.size() >= 32 or not cursor.has(76): return failure("Truncated or excessive weapon records.",cursor.position)
		var start := cursor.position
		var width := cursor.u16()
		var height := cursor.u16()
		var last_width := cursor.u16()
		var x := cursor.s16()
		var last_y := cursor.s16()
		var data_length := cursor.s16()
		var offsets: Array[int] = []
		var ended := false
		for index in 31:
			var offset := cursor.u16()
			if offset == 0: ended = true
			elif ended: return failure("Noncontiguous weapon frame table.",start)
			else: offsets.append(offset)
		var total := cursor.u16()
		if total < 76 or total > bytes.size()-start or offsets.is_empty() or not _valid_size(width,height,total) or width > 2048 or height > 2048: return failure("Invalid weapon animation extent.",start)
		for offset in offsets:
			if offset < 76 or offset >= total: return failure("Weapon frame offset outside record.",start+offset)
		records.append({"ready":false,"offset":start,"width":width,"height":height,"x":x,"last_width":last_width,"last_y":last_y,"data_length":data_length,"offsets":offsets,"total":total})
		cursor.seek(start+total)
	if record >= records.size(): return failure("Weapon record absent.",0,"record_not_found")
	var selected: Dictionary = records[record]
	var count: int = selected.width*selected.height
	var indices := PackedByteArray()
	var position: int
	var frames := 1
	if selected.ready:
		if frame != 0: return failure("Weapon ready frame absent.",0,"record_not_found")
		position = selected.data
		cursor = Cursor.new(bytes,position,position+selected.length)
		if selected.compression == 0 and selected.length == count: indices = cursor.take(count)
		elif selected.compression == 2: indices = _rle(cursor,count)
		else: return failure("Unsupported weapon ready compression.",position)
	else:
		frames = selected.offsets.size()
		if frame >= frames: return failure("Weapon frame absent.",0,"record_not_found")
		position = selected.offset+selected.offsets[frame]
		var end: int = selected.offset+selected.total
		for offset in selected.offsets:
			if selected.offset+offset > position: end = mini(end,selected.offset+offset)
		cursor = Cursor.new(bytes,position,end)
		indices = _rle(cursor,count)
	if not cursor.reason.is_empty() or indices.size() != count: return failure("Invalid weapon RLE: "+cursor.reason,position)
	var result := _image(selected.width,selected.height,selected.x,0,record,frame,frames,records.size(),position,indices)
	result["converter"] = "classic-weapon-cif-v1"
	return result

func _texture_animation(bytes: PackedByteArray, start: int, data: int, length: int, frames: int, frame: int, width: int, height: int, records: int, palette_pixels: PackedInt32Array) -> Dictionary:
	# classic-texture-transparent-runs-v1. Unlike interleaved single-frame terrain,
	# these records carry a bounded frame-offset table and transparent/literal runs.
	var end := start+length
	for i in records:
		var other := bytes.decode_s32(28+i*20)
		if other > start and other < end: return failure("Animated texture record overlaps another record header.",start)
	var table := start+data
	if end > bytes.size() or data < 28 or frames*4 > end-table: return failure("Animated texture frame table exceeds record extent.",table)
	var offsets: Array[int] = []
	for i in frames:
		var offset := bytes.decode_s32(table+i*4)
		if offset < frames*4 or offset > end-table-4: return failure("Animated texture frame offset outside payload.",table+i*4)
		offsets.append(offset)
	var at := table+offsets[frame]
	var frame_end := end
	# Frame offsets need not be enumerated in physical order; repeated offsets
	# share source bytes without sharing a mutable playback cursor.
	for offset in offsets:
		if offset > offsets[frame]: frame_end = mini(frame_end,table+offset)
	var cursor := Cursor.new(bytes,at,frame_end)
	var cx := cursor.s16()
	var cy := cursor.s16()
	if not cursor.reason.is_empty() or cx != width or cy != height: return failure("Unsupported animated texture frame dimensions.",at)
	if width*height > (frame_end-at-4)*129: return failure("Animated texture dimensions exceed possible run output.",at)
	var output := PackedByteArray()
	var pixels := PackedInt32Array()
	var direct := not palette_pixels.is_empty()
	if direct:
		pixels.resize(width*height)
		pixels.fill(palette_pixels[0])
	else:
		output.resize(width*height)
	# The cursor is bounded by the next frame, even when records share
	# storage. Check each pair and literal span before reading directly into
	# the zero-filled image. No per-run slice or second header check.
	var dest := 0
	var pos := cursor.position
	for y in height:
		var row_end := (y+1)*width
		while dest < row_end:
			if frame_end-pos < 2:
				cursor.position = pos
				cursor.has(2)
				return failure(cursor.reason,pos)
			var transparent := bytes[pos]
			var literal := bytes[pos+1]
			if transparent+literal == 0 or transparent+literal > row_end-dest: return failure("Invalid animated texture zero-progress/overflow run.",pos)
			pos += 2
			dest += transparent
			if literal == 0: continue
			if literal > frame_end-pos:
				cursor.position = pos
				cursor.has(literal)
				return failure(cursor.reason,pos)
			if direct:
				for i in literal: pixels[dest+i] = palette_pixels[bytes[pos+i]]
			else:
				for i in literal: output[dest+i] = bytes[pos+i]
			pos += literal
			dest += literal
	if direct: return {"ok":true,"rgba":pixels.to_byte_array()}
	cursor.position = pos
	return {"ok":true,"indices":output,"animation_profile":"classic-texture-transparent-runs-v1","frame_source_extent":[at,pos],"frame_storage_extent":[at,frame_end],"unused_frame_tail":cursor.take(frame_end-pos).hex_encode()}

func _solid_texture(bytes: PackedByteArray, name: String, record: int, frame: int) -> Dictionary:
	# DFU TextureFile.ReadSolid (MIT): 32x32 palette-index swatches. The source
	# edition stores all 128 colour indices explicitly in its directory, no pixels.
	var base := 0 if name == "TEXTURE.000" else 128
	if bytes.size() != 2586 or bytes.decode_u16(0) != 128: return failure("Unsupported solid-colour directory extent.")
	for index in 128:
		var at := 26+index*20
		if bytes[at] != 0 or bytes[at+1] != base+index: return failure("Solid-colour directory mapping differs.",at)
		for offset in range(2,20):
			if bytes[at+offset] != 0: return failure("Unsupported solid-colour directory fields.",at+offset)
	if record >= 128 or frame != 0: return failure("Solid texture record/frame absent.",0,"record_not_found")
	var indices := PackedByteArray()
	indices.resize(32*32)
	indices.fill(base+record)
	var result := _image(32,32,0,0,record,0,1,128,26+record*20,indices)
	result.profile = "classic-solid-swatches-v1"
	return result

func _texture(bytes: PackedByteArray, record: int, frame: int, palette_pixels := PackedInt32Array()) -> Dictionary:
	var cursor := Cursor.new(bytes)
	var records := cursor.s16()
	if records < 0 or records > (bytes.size() - 26) / 20: return failure("Invalid texture directory count.")
	if record >= records: return failure("Texture record absent.",0,"record_not_found")
	cursor.seek(26 + record * 20 + 2)
	var start := cursor.s32()
	if start < 26 + records * 20 or start > bytes.size() - 28: return failure("Texture record header outside payload.",start)
	cursor.seek(start)
	var x := cursor.s16()
	var y := cursor.s16()
	var width := cursor.s16()
	var height := cursor.s16()
	var compression := cursor.u16()
	var length := cursor.u32()
	var data := cursor.u32()
	var normal := cursor.s16()
	var frames := cursor.u16()
	var unknown := cursor.s16()
	var scale_x := cursor.s16()
	var scale_y := cursor.s16()
	if not cursor.reason.is_empty() or length < 28 or data < 28 or data >= bytes.size() - start or not _valid_size(width,height,bytes.size()):
		return failure("Invalid texture record extent/dimensions.",start)
	if frame >= frames or frames == 0: return failure("Texture frame absent.",start,"record_not_found")
	var indices := PackedByteArray()
	var animation := {}
	# TEXTURE.254 uses flag 0x101 throughout. DFU TextureFile.ReadImage
	# selects the same single-frame, interleaved 256-byte rows for this flag.
	if compression == 0x101 and (frames != 1 or length != 28+width*height):
		return failure("Invalid single-frame interleaved texture extent.",start)
	if compression in [0,0x900,0x101] and frames == 1:
		if width > 256: return failure("Uncompressed texture width exceeds row stride.",start)
		# RecordSize is logical size, not a physical extent: terrain records share
		# an interleaved 256-byte row store following contiguous record headers.
		cursor = Cursor.new(bytes,start + data,bytes.size())
		for row in height:
			cursor.seek(start + data + row * 256)
			indices.append_array(cursor.take(width))
	elif compression in [0,0x900] and frames > 1:
		animation = _texture_animation(bytes,start,data,length,frames,frame,width,height,records,palette_pixels)
		if not animation.ok: return animation
		if animation.has("rgba"):
			return {"ok":true,"width":width,"height":height,"scale_x":scale_x,"scale_y":scale_y,"frame_count":frames,"rgba":animation.rgba}
		indices = animation.indices
	elif compression in [0x108,0x1108]:
		var table := start + data + height * frame * 4
		var headers := Cursor.new(bytes,table,bytes.size())
		for row in height:
			var offset := headers.s16()
			var encoding := headers.u16()
			if not headers.reason.is_empty() or offset < 28: return failure("Invalid texture row table.",headers.position)
			cursor = Cursor.new(bytes,start + offset,bytes.size())
			if encoding == 0:
				indices.append_array(cursor.take(width))
			elif encoding == 0x8000:
				if cursor.u16() != width: return failure("RLE row width differs from image.",cursor.position)
				var written := 0
				while written < width and cursor.has(2):
					var run := cursor.s16()
					if run == 0 or absi(run) > width - written: return failure("Invalid texture RLE run.",cursor.position)
					if run < 0:
						var pixel := cursor.u8()
						for unused in -run: indices.append(pixel)
					else: indices.append_array(cursor.take(run))
					written += absi(run)
			else: return failure("Unsupported row encoding.",cursor.position)
			if not cursor.reason.is_empty(): return failure(cursor.reason,cursor.position)
	else: return failure("Unsupported texture compression/animation profile.",start)
	if not cursor.reason.is_empty() or indices.size() != width * height: return failure("Truncated texture pixels: " + cursor.reason,cursor.position)
	var result := _image(width,height,x,y,record,frame,frames,records,start,indices)
	result.merge({"scale_x":scale_x,"scale_y":scale_y,"normal_flag":normal,"unknown":unknown,"compression":compression,"logical_record_size":length,"data_offset":data})
	if not animation.is_empty():
		for field in ["animation_profile","frame_source_extent","frame_storage_extent","unused_frame_tail"]: result[field] = animation[field]
	return result
