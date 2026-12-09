class_name KitTint
extends RefCounted
## Tints the MegaKit's clean sci-fi materials toward the industrial palette (darker, warmer,
## worn). One function shared by the Gate hall and the base's BaseKit, so both look alike.
## Pass the same cache for every call of a scene so each material is copied once and pieces
## still batch. Bible: docs/content/interface-reference.md section 7

## Multiplier on the kit's albedo, and roughness added.
const TINT: Color = Color(0.52, 0.48, 0.4)
const ROUGHER: float = 0.25


## Returns the tinted copy of a material (made once per source in `cache`); a material that is
## not a BaseMaterial3D comes back as it is.
static func tint_material(source: Material, cache: Dictionary[Material, Material]) -> Material:
	var base: BaseMaterial3D = source as BaseMaterial3D
	if base == null:
		return source
	if not cache.has(base):
		var copy: BaseMaterial3D = base.duplicate() as BaseMaterial3D
		copy.albedo_color = base.albedo_color * TINT
		copy.roughness = minf(1.0, base.roughness + ROUGHER)
		copy.emission_energy_multiplier *= 0.3
		cache[base] = copy
	return cache[base]


## Puts the tinted material of every surface of the instance in its surface override slot.
static func tint_instance(mesh: MeshInstance3D, cache: Dictionary[Material, Material]) -> void:
	if mesh.mesh == null:
		return
	for i: int in mesh.mesh.get_surface_count():
		var source: Material = mesh.mesh.surface_get_material(i)
		if source is BaseMaterial3D:
			mesh.set_surface_override_material(i, tint_material(source, cache))
