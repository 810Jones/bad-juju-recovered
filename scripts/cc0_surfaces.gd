class_name Cc0Surfaces
extends RefCounted





const IDS: = {
	"forest_ground": "forest_ground_04", 
	"mossy_bark": "bark_brown_02", 
	"moss": "mossy_rock", 
	"rusty_metal": "rusty_metal_02", 
	"concrete": "Concrete034", 
	"mossy_rock": "mossy_rock", 
	"dirt": "dirt", 
	"wooden_planks": "wood_planks", 
	"concrete_muddy": "dirty_concrete", 
	"rock_moss": "mossy_rock", 
	"wood_planks_007": "raw_plank_wall", 
}


const PATHS: = {
	"forest_ground": "res://assets/cc0/materials/forest_ground_04/diff.jpg", 
	"mossy_bark": "res://assets/cc0/materials/bark_brown_02/diff.jpg", 
	"moss": "res://assets/cc0/materials/mossy_rock/diff.jpg", 
	"rusty_metal": "res://assets/cc0/materials/rusty_metal_02/diff.jpg", 
	"concrete": "res://assets/cc0/materials/Concrete034/diff.jpg", 
	"mossy_rock": "res://assets/cc0/materials/mossy_rock/diff.jpg", 
	"dirt": "res://assets/cc0/materials/dirt/diff.jpg", 
	"wooden_planks": "res://assets/cc0/materials/wood_planks/diff.jpg", 
	"concrete_muddy": "res://assets/cc0/materials/dirty_concrete/diff.jpg", 
	"rock_moss": "res://assets/cc0/materials/mossy_rock/diff.jpg", 
	"wood_planks_007": "res://assets/cc0/materials/raw_plank_wall/diff.jpg", 
}

static var _cache: = {}


static func mat(name: String) -> StandardMaterial3D:
	if _cache.has(name):
		return _cache[name]
	if not IDS.has(name):
		push_error("Cc0Surfaces: unknown material '%s'" % name)
		return StandardMaterial3D.new()
	var base: StandardMaterial3D = ThemePBR.material(str(IDS[name]))
	if base == null:

		push_warning("Cc0Surfaces: no textures for %s (%s)" % [name, IDS[name]])
		return StandardMaterial3D.new()

	var m: StandardMaterial3D = base.duplicate()
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_triplanar_sharpness = 4.0
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_cache[name] = m
	return m


static func copy(name: String) -> StandardMaterial3D:
	return mat(name).duplicate() as StandardMaterial3D
