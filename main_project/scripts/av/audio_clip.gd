extends RefCounted
## Immutable decoded resource resolution, separate from every playback cursor.
static func valid_reference(sound: Variant) -> bool:
	if sound is Dictionary and sound.size() == 1 and sound.has("classic_id"):
		return preload("res://scripts/data/actor_input_formats.gd").integer(sound.classic_id,1,4294967295)
	if sound is Dictionary and sound.size() == 1 and sound.get("target") is String:
		return preload("res://scripts/mod/package_library.gd").valid_id(sound.target)
	return preload("res://scripts/data/combat_feedback.gd").clips([sound])
static func resolve(sound: Variant, classic: RefCounted, media: RefCounted = null) -> Dictionary:
	var read: Dictionary
	if not valid_reference(sound): return {"ok":false,"kind":"invalid-audio-reference"}
	if sound is Dictionary and sound.has("classic_id"):
		read = classic.decode_sound(int(sound.classic_id)) if classic != null else {"ok":false,"kind":"classic-unavailable"}
	elif sound is Dictionary and sound.has("target"):
		read = media.resolve(sound.target,"audio") if media != null else {"ok":false,"kind":"media-unavailable"}
	elif sound is Dictionary:
		read = media.export_resource(sound.provider,sound.key,"audio") if media != null else {"ok":false,"kind":"media-unavailable"}
	else:
		read = classic.decode_sound({"ordinal":int(sound)}) if classic != null else {"ok":false,"kind":"classic-unavailable"}
	if not read.get("ok",false): return read
	if read.get("resource",{}).get("stream") is AudioStream:
		return {"ok":true,"stream":read.resource.stream,"provenance":read.get("provenance",{})}
	if not read.get("value") is RefCounted: return {"ok":false,"kind":"invalid-audio-resource"}
	var value: Dictionary = read.value.projection()
	if value.get("encoding") != "pcm-u8" or value.get("channels") not in [1,2] or not value.get("sample_rate_hz") is int or value.sample_rate_hz <= 0 or not value.get("samples") is PackedInt32Array or value.samples.size() != value.frame_count*value.channels: return {"ok":false,"kind":"unsupported-pcm"}
	# Resolve the packed array once. Looking up a Variant per sample dominates
	# first playback of longer classic clips.
	var samples: PackedInt32Array = value.samples
	var pcm := PackedByteArray()
	pcm.resize(samples.size()*2)
	for index in samples.size(): pcm.encode_s16(index*2,samples[index]*256)
	var stream := AudioStreamWAV.new(); stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = value.sample_rate_hz; stream.stereo = value.channels == 2; stream.data = pcm
	return {"ok":true,"stream":stream,"provenance":value.provenance}

## Optional source-matched repair on a private duplicate, before any loop
## cursors exist. A different decode or a different mod export stays intact.
static func repaired_loop(stream: AudioStream, repair: Dictionary) -> AudioStream:
	if not stream is AudioStreamWAV or stream.stereo or stream.format != AudioStreamWAV.FORMAT_16_BITS: return stream
	var bytes: PackedByteArray = stream.data
	var count := bytes.size() >> 1
	var fade := int(repair.seam_frames)
	if count < 2*fade: return stream
	for span: Array in repair.spans:
		if int(span[1])+1 >= count: return stream
	var digest := HashingContext.new()
	digest.start(HashingContext.HASH_SHA256)
	digest.update(bytes)
	if digest.finish().hex_encode() != repair.pcm_sha256.to_lower(): return stream
	bytes = bytes.duplicate()
	for span: Array in repair.spans:
		var first := int(span[0])-1
		var last := int(span[1])+1
		var left := bytes.decode_s16(first*2)
		var right := bytes.decode_s16(last*2)
		for i in range(first+1,last):
			bytes.encode_s16(i*2,roundi(lerpf(left,right,float(i-first)/(last-first))))
	for i in fade:
		var gain := smoothstep(0.0,float(fade),float(i))
		for offset: int in [i*2,(count-i-1)*2]:
			bytes.encode_s16(offset,roundi(bytes.decode_s16(offset)*gain))
	var copy := stream.duplicate() as AudioStreamWAV
	copy.data = bytes
	return copy
