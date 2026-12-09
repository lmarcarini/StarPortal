class_name ShellMeshes
extends RefCounted
## The two shell pieces that are not in the kit: the rock block and the site's hazard strip,
## made once from simple shapes with grey / hazard-striped materials.
## Design: docs/content/base-3d.md section 2

static var _rock: Mesh
static var _outline: Mesh


## A dark cell-sized block as tall as a full wall (centred on its origin).
static func rock() -> Mesh:
	if _rock == null:
		var box := BoxMesh.new()
		box.size = Vector3(BaseKit.CELL_M, ShellRules.WALL_HEIGHT_M, BaseKit.CELL_M)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.12, 0.11, 0.1)
		mat.roughness = 1.0
		box.material = mat
		_rock = box
	return _rock


## A unit flat strip, yellow and black stripes in world space; scale it to length and width.
static func outline() -> Mesh:
	if _outline == null:
		var box := BoxMesh.new()
		box.size = Vector3(1.0, 0.02, 1.0)
		var mat := StandardMaterial3D.new()
		mat.albedo_texture = _stripes()
		mat.uv1_triplanar = true
		mat.uv1_world_triplanar = true
		mat.uv1_scale = Vector3(0.7, 0.7, 0.7)
		mat.roughness = 0.8
		box.material = mat
		_outline = box
	return _outline


static func _stripes() -> Texture2D:
	var img := Image.create(32, 32, false, Image.FORMAT_RGB8)
	for y: int in 32:
		for x: int in 32:
			var yellow: bool = ((x + y) % 32) < 16
			img.set_pixel(x, y, Color(0.9, 0.7, 0.05) if yellow else Color(0.08, 0.08, 0.08))
	return ImageTexture.create_from_image(img)
