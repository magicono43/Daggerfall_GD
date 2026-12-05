extends RefCounted
## DFU ImageProcessing.GetDyeColorTable/GetMetalColorTable, MIT (DFU_LICENSE.txt).
## classic-dye-v1 adapter codes, NOT material IDs or either DFU material enum.
static func weapon_remap(code: int) -> Array:
	match code:
		15: return [119,120,87,121,88,89,122,90,123,91,124,92,125,93,94,95]
		16: return range(112,128)
		18: return [224,112,80,113,81,114,115,82,116,83,117,84,85,86,87,88]
		19: return [224,112,80,113,81,114,115,82,116,83,117,84,118,86,119,120]
		20: return range(144,160)
		21: return [103,104,105,106,107,108,109,110,111,216,217,218,219,220,221,222]
		22: return [90,91,124,92,125,93,126,94,127,216,217,218,219,220,221,222]
		23: return [119,120,121,122,123,124,125,126,127,216,217,218,219,220,221,222]
		24: return [198,199,200,201,202,203,204,205,206,207,216,217,218,219,220,221]
		25: return range(239,255)
	# Declared non-metal dyes use DFU's unchanged metal ramp on weapons/armor.
	return range(112,128) if code in range(10) else []
