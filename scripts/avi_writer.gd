extends RefCounted




var width: = 0
var height: = 0
var fps: = 15
var sample_rate: = 44100
var frames: = 0
var samples: = 0
var bytes_written: = 0
var path: = ""

var _f: FileAccess
var _movi_list: = 0
var _movi_fourcc: = 0
var _avih_frames: = 0
var _vid_len: = 0
var _aud_len: = 0
var _index: = []


func open(p_path: String, w: int, h: int, p_fps: int, rate: int) -> Error:
	path = p_path
	width = w
	height = h
	fps = p_fps
	sample_rate = rate
	_f = FileAccess.open(path + ".part", FileAccess.WRITE)
	if _f == null:
		return FileAccess.get_open_error()
	_f.store_buffer("RIFF".to_ascii_buffer())
	_f.store_32(0)
	_f.store_buffer("AVI ".to_ascii_buffer())
	_list_begin("hdrl", 4 + 64 + 124 + 102)
	_chunk_head("avih", 56)
	_f.store_32(int(1000000.0 / fps))
	_f.store_32(0)
	_f.store_32(0)
	_f.store_32(16)
	_avih_frames = _f.get_position()
	_f.store_32(0)
	_f.store_32(0)
	_f.store_32(2)
	_f.store_32(1024 * 1024)
	_f.store_32(w)
	_f.store_32(h)
	for i in 4:
		_f.store_32(0)

	_list_begin("strl", 4 + 64 + 48)
	_chunk_head("strh", 56)
	_f.store_buffer("vidsMJPG".to_ascii_buffer())
	_f.store_32(0)
	_f.store_16(0)
	_f.store_16(0)
	_f.store_32(0)
	_f.store_32(1)
	_f.store_32(fps)
	_f.store_32(0)
	_vid_len = _f.get_position()
	_f.store_32(0)
	_f.store_32(1024 * 1024)
	_f.store_32(4294967295)
	_f.store_32(0)
	_f.store_16(0)
	_f.store_16(0)
	_f.store_16(w)
	_f.store_16(h)
	_chunk_head("strf", 40)
	_f.store_32(40)
	_f.store_32(w)
	_f.store_32(h)
	_f.store_16(1)
	_f.store_16(24)
	_f.store_buffer("MJPG".to_ascii_buffer())
	_f.store_32(w * h * 3)
	for i in 4:
		_f.store_32(0)

	_list_begin("strl", 4 + 64 + 26)
	_chunk_head("strh", 56)
	_f.store_buffer("auds".to_ascii_buffer())
	_f.store_32(0)
	_f.store_32(0)
	_f.store_16(0)
	_f.store_16(0)
	_f.store_32(0)
	_f.store_32(1)
	_f.store_32(rate)
	_f.store_32(0)
	_aud_len = _f.get_position()
	_f.store_32(0)
	_f.store_32(rate * 4)
	_f.store_32(4294967295)
	_f.store_32(4)
	for i in 4:
		_f.store_16(0)
	_chunk_head("strf", 18)
	_f.store_16(1)
	_f.store_16(2)
	_f.store_32(rate)
	_f.store_32(rate * 4)
	_f.store_16(4)
	_f.store_16(16)
	_f.store_16(0)

	_f.store_buffer("LIST".to_ascii_buffer())
	_movi_list = _f.get_position()
	_f.store_32(0)
	_movi_fourcc = _f.get_position()
	_f.store_buffer("movi".to_ascii_buffer())
	bytes_written = _f.get_position()
	return OK


func _list_begin(kind: String, size: int) -> void :
	_f.store_buffer("LIST".to_ascii_buffer())
	_f.store_32(size)
	_f.store_buffer(kind.to_ascii_buffer())


func _chunk_head(id: String, size: int) -> void :
	_f.store_buffer(id.to_ascii_buffer())
	_f.store_32(size)


func _data_chunk(id: String, data: PackedByteArray) -> void :
	_index.append([id, _f.get_position() - _movi_fourcc, data.size()])
	_chunk_head(id, data.size())
	_f.store_buffer(data)
	if data.size() & 1:
		_f.store_8(0)
	bytes_written = _f.get_position()


func add_video(jpeg: PackedByteArray) -> void :
	if _f == null or jpeg.is_empty():
		return
	_data_chunk("00dc", jpeg)
	frames += 1



func add_audio(buf: PackedVector2Array) -> void :
	if _f == null or buf.is_empty():
		return
	var out: = PackedByteArray()
	out.resize(buf.size() * 4)
	for i in buf.size():
		var s: = buf[i]
		out.encode_s16(i * 4, int(clampf(s.x, -1.0, 1.0) * 32767.0))
		out.encode_s16(i * 4 + 2, int(clampf(s.y, -1.0, 1.0) * 32767.0))
	_data_chunk("01wb", out)
	samples += buf.size()


func is_open() -> bool:
	return _f != null



func close() -> String:
	if _f == null:
		return ""
	var movi_end: = _f.get_position()
	_chunk_head("idx1", _index.size() * 16)
	for e in _index:
		_f.store_buffer(str(e[0]).to_ascii_buffer())
		_f.store_32(16)
		_f.store_32(int(e[1]))
		_f.store_32(int(e[2]))
	var end: = _f.get_position()
	_f.seek(4)
	_f.store_32(end - 8)
	_f.seek(_movi_list)
	_f.store_32(movi_end - _movi_fourcc)
	_f.seek(_avih_frames)
	_f.store_32(frames)
	_f.seek(_vid_len)
	_f.store_32(frames)
	_f.seek(_aud_len)
	_f.store_32(samples)
	_f.close()
	_f = null
	var part: = ProjectSettings.globalize_path(path + ".part")
	var final: = ProjectSettings.globalize_path(path)
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(final)
	if DirAccess.rename_absolute(part, final) != OK:
		return ""
	return path
