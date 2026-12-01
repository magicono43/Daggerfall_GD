extends RefCounted
## Regression at the native writer/reader boundary exposed by real corpse poses.
const Plain = preload("res://scripts/save/bounded_json.gd")
const Bundle = preload("res://scripts/save/generation_bundle.gd")

func run(h: RefCounted) -> void:
	var context = preload("res://scripts/save/native_context.gd")
	var foreign := {"session":"source","content":9,"nested":{"ticket":{"request":{"layout":"foreign"}}}}
	var envelopes := {"session":"source","content":9,"receipt":foreign,"policy":foreign,"provenance":foreign,"layout_ticket":{"request":{"layout":"room"}}}
	var portable: Dictionary = context.geometry_records(envelopes,"source",9)
	h.check("native geometry export preserves opaque foreign records",[foreign,foreign,foreign,"native-session",0,{"layout":"room"}],[portable.receipt,portable.policy,portable.provenance,portable.session,portable.content,portable.layout_ticket])
	var rebound: Dictionary = context.bind_geometry(portable,"replacement",10,{"room":{"actual":"replacement-ticket"}})
	h.check("native geometry import preserves opaque foreign records",[foreign,foreign,foreign,"replacement",10,{"actual":"replacement-ticket"}],[rebound.receipt,rebound.policy,rebound.provenance,rebound.session,rebound.content,rebound.layout_ticket])
	var seed_bytes := PackedByteArray()
	seed_bytes.resize(8)
	# Exact bit patterns retain the original values; decimal GDScript literals
	# use the same engine parser whose truncation this regression must detect.
	var values := []
	for raw in ["0.045019589364528656","0.005019589364528655","0.0005019589364528655"]:
		var inverse := Plain.canonical_number(raw)
		h.check("native JSON exact writer inverse "+raw,true,inverse.ok and JSON.stringify(inverse.get("value"),"",true,true) == raw)
	for exponent in [-1000,-500,-100,-20,-10,-1,0,1,20,40]:
		for mantissa in [0,1,0x123456789abcd,0xfffffffffffff]:
			for negative in [false,true]:
				var bits: int = ((exponent+1023)<<52)|mantissa
				if negative: bits |= -9223372036854775807-1
				seed_bytes.encode_s64(0,bits)
				values.append(seed_bytes.decode_double(0))
	var payload := {"first":values,"nested":[{"last":values.duplicate()}]}
	var bytes := Bundle.json_bytes(payload)
	var decoded := Plain.new().decode(bytes)
	h.check("native JSON nested binary float round trip",true,decoded.ok and decoded.value == Plain.normalize(payload) and Bundle.json_bytes(decoded.value) == bytes)
	var rejected := true
	for raw in ["9007199254740991.1","9007199254740992","1.0","1e0","-0","0.10000000000000000"]:
		rejected = rejected and not Plain.new().decode(raw.to_utf8_buffer()).ok
	h.check("native JSON canonical lexical numeric limits retained",true,rejected)
