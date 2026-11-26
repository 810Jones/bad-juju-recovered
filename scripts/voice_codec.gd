class_name VoiceCodec
extends RefCounted







const SAMPLE_RATE: = 16000
const FRAME_SAMPLES: = 320
const MAGIC: = 86
const HEADER_BYTES: = 4
const CODEC_ADPCM: = 1
const ADPCM_PAYLOAD_BYTES: = 3 + FRAME_SAMPLES / 2

const STEPS: = [7, 8, 9, 10, 11, 12, 13, 14, 16, 17, 19, 21, 23, 25, 28, 31, 34, 37, 41, 45, 50, 55, 
	60, 66, 73, 80, 88, 97, 107, 118, 130, 143, 157, 173, 190, 209, 230, 253, 279, 307, 337, 371, 408, 
	449, 494, 544, 598, 658, 724, 796, 876, 963, 1060, 1166, 1282, 1411, 1552, 1707, 1878, 2066, 2272, 
	2499, 2749, 3024, 3327, 3660, 4026, 4428, 4871, 5358, 5894, 6484, 7132, 7845, 8630, 9493, 10442, 
	11487, 12635, 13899, 15289, 16818, 18500, 20350, 22385, 24623, 27086, 29794, 32767]
const INDEX_ADJUST: = [-1, -1, -1, -1, 2, 4, 6, 8, -1, -1, -1, -1, 2, 4, 6, 8]


static var decode_calls: = 0
static var encode_calls: = 0

var _pred: = 0
var _index: = 0


static func reset_counters() -> void :
	decode_calls = 0
	encode_calls = 0



func encode_frame(pcm: PackedFloat32Array) -> PackedByteArray:
	encode_calls += 1
	var out: = PackedByteArray()
	out.resize(ADPCM_PAYLOAD_BYTES)
	var pred: = _pred
	var index: = _index
	out.encode_s16(0, pred)
	out[2] = index
	for i in FRAME_SAMPLES:
		var x: = 0.0
		if i < pcm.size():
			x = clampf(pcm[i], -1.0, 1.0)
		var s: = int(x * 32767.0)
		var step: int = STEPS[index]
		var diff: = s - pred
		var code: = 0
		if diff < 0:
			code = 8
			diff = - diff
		var dq: = step >> 3
		if diff >= step:
			code |= 4
			diff -= step
			dq += step
		step >>= 1
		if diff >= step:
			code |= 2
			diff -= step
			dq += step
		step >>= 1
		if diff >= step:
			code |= 1
			dq += step
		pred = clampi(pred - dq if (code & 8) != 0 else pred + dq, -32768, 32767)
		index = clampi(index + int(INDEX_ADJUST[code]), 0, 88)
		var at: = 3 + (i >> 1)
		if (i & 1) == 1:
			out[at] = out[at] | (code << 4)
		else:
			out[at] = code
	_pred = pred
	_index = index
	return out



static func decode_frame(payload: PackedByteArray) -> PackedFloat32Array:
	decode_calls += 1
	var out: = PackedFloat32Array()
	out.resize(FRAME_SAMPLES)
	if payload.size() < ADPCM_PAYLOAD_BYTES:
		return out
	var pred: = payload.decode_s16(0)
	var index: = clampi(payload[2], 0, 88)
	for i in FRAME_SAMPLES:
		var b: int = payload[3 + (i >> 1)]
		var code: = (b >> 4) & 15 if (i & 1) == 1 else b & 15
		var step: int = STEPS[index]
		var dq: = step >> 3
		if (code & 4) != 0:
			dq += step
		if (code & 2) != 0:
			dq += step >> 1
		if (code & 1) != 0:
			dq += step >> 2
		pred = clampi(pred - dq if (code & 8) != 0 else pred + dq, -32768, 32767)
		index = clampi(index + int(INDEX_ADJUST[code]), 0, 88)
		out[i] = pred / 32768.0
	return out


static func pack(codec: int, seq: int, payload: PackedByteArray) -> PackedByteArray:
	var out: = PackedByteArray([MAGIC, codec & 255, seq & 255, (seq >> 8) & 255])
	out.append_array(payload)
	return out



static func parse_header(frame: PackedByteArray) -> Dictionary:
	if frame.size() <= HEADER_BYTES or frame[0] != MAGIC:
		return {"ok": false}
	return {
		"ok": true, 
		"codec": int(frame[1]), 
		"seq": int(frame[2]) | (int(frame[3]) << 8), 
		"payload": frame.slice(HEADER_BYTES), 
	}


static func next_seq(seq: int) -> int:
	return (seq + 1) & 65535



static func resample_to_16k(frames: PackedVector2Array, rate: float) -> PackedFloat32Array:
	var out: = PackedFloat32Array()
	if frames.is_empty() or rate <= 0.0:
		return out
	var ratio: = rate / SAMPLE_RATE
	var n: = int(round(frames.size() / ratio))
	out.resize(n)
	var last: = frames.size() - 1
	for i in n:
		var p: = i * ratio
		var j: = int(p)
		var fr: = p - j
		var a: = (frames[mini(j, last)].x + frames[mini(j, last)].y) * 0.5
		var b: = (frames[mini(j + 1, last)].x + frames[mini(j + 1, last)].y) * 0.5
		out[i] = a + (b - a) * fr
	return out


static func rms(pcm: PackedFloat32Array) -> float:
	if pcm.is_empty():
		return 0.0
	var s: = 0.0
	for v in pcm:
		s += v * v
	return sqrt(s / pcm.size())
