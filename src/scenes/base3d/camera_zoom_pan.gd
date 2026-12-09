class_name CameraZoomPan
extends ZoomPan
## The Base plan's zoom and pan seen through the 3D camera (M16-12): the plan's own input code
## (wheel, right drag) calls zoom_by and pan on its view, and here they move the BaseCamera
## instead. Arrow steps of the cell cursor are turned with the camera so they keep their
## on-screen direction. The plan's sticks are left to the 3D view (the left stick moves the
## cursor).
## Design: docs/content/base-3d.md section 2

var _camera: BaseCamera
var _pixels: Callable


## A view for [param camera]; [param pixels_high] returns the height of the 3D view in pixels.
func _init(camera: BaseCamera, pixels_high: Callable) -> void:
	_camera = camera
	_pixels = pixels_high


## True: this view moves the 3D camera.
func drives_camera() -> bool:
	return true


## Zooms the camera by [param factor] (more than 1 zooms in).
func zoom_by(factor: float, _at: Vector2) -> void:
	var steps: float = log(factor) / log(STEP)
	_camera.zoom_by(steps * BaseCamera.ZOOM_STEP)


## Zooms the camera by [param factor].
func zoom_centred(factor: float) -> void:
	zoom_by(factor, Vector2.ZERO)


## Drags the floor by [param delta] screen pixels: the camera moves the other way.
func pan(delta: Vector2) -> Vector2:
	var high: float = _pixels.call()
	high = maxf(1.0, high)
	var metres: float = _camera.size / high
	var ground_y: float = metres / sin(deg_to_rad(BaseCamera.PITCH_DEG))
	_camera.pan(Vector2(-delta.x * metres, delta.y * ground_y))
	return delta


## Turns the arrow [param step] to the camera's quarter: at quarter 0 up goes to the screen's
## upper left, right to its upper right; every turn of the camera turns the step with it.
func cursor_step(step: Vector2i) -> Vector2i:
	var turned: Vector2i = step
	for _i: int in posmod(_camera.quarter() + 3, 4):
		turned = Vector2i(-turned.y, turned.x)
	return turned
