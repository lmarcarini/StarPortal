class_name PlasmaGauge
extends Control
## The instability gauge (S19): a glass jar of purple plasma on the portal console, left of the
## Ring. A calm wormhole leaves a few slow threads curling round the electrode; the more unstable
## it is, the more of them there are, the faster and wilder they lash, and the hotter their colour,
## until a wormhole about to collapse fills the jar with a flickering pink-white storm
## (PlasmaPicture). It shows one of four bands (InstabilityRules.Band). With the Precise scale
## (S21) the jar's foot also reads the instability in percent; 100% is the collapse. This control
## is the jar's place on the view: under the pointer or with focus a label names it and says how
## the plasma looks. Hidden before the research. GateDeskLayer sets the band.
## Bible: docs/content/interface-rethink.md section 4 (Gate, The portal console)

## How wild the plasma is in each band (0 to 1).
const WILDNESS: Array[float] = [0.08, 0.38, 0.7, 1.0]
## How fast the plasma settles into a new band, per second.
const EASE: float = 0.7
## The plasma's colours: calm and wild.
const VIOLET: Color = Color(0.52, 0.24, 1.0)
const MAGENTA: Color = Color(1.0, 0.28, 0.86)

## The band shown.
var band: InstabilityRules.Band = InstabilityRules.Band.CALM
## The instability its foot reads, in percent; -1 before the Precise scale, when it has none.
var reading: int = -1

var _wild: float = WILDNESS[0]
var _hot: bool = false
var _show: float = 0.0


func _init() -> void:
	focus_mode = Control.FOCUS_ALL
	# The console stands still while its keys wait; the plasma stops only for the pause menu.
	process_mode = Node.PROCESS_MODE_PAUSABLE
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_HELP
	mouse_entered.connect(func() -> void: _hot = true)
	mouse_exited.connect(func() -> void: _hot = false)
	visibility_changed.connect(func() -> void: _hot = false)


## The label's second line for [param shown]: how the plasma looks (a translation key).
static func band_key(shown: InstabilityRules.Band) -> String:
	return "PORTAL_GAUGE_" + str(InstabilityRules.Band.find_key(shown))


## How wild the plasma is now (0 to 1): it eases toward the band's.
func get_wildness() -> float:
	return _wild


## The plasma's colour now.
func ink() -> Color:
	return VIOLET.lerp(MAGENTA, _wild * 0.75)


## The number in the jar's foot: "42%", or nothing before the Precise scale.
func reading_text() -> String:
	return "" if reading < 0 else "%d%%" % reading


## Shows the band's plasma at once, without easing.
func snap() -> void:
	_wild = WILDNESS[band]


func _process(delta: float) -> void:
	_wild = move_toward(_wild, WILDNESS[band], EASE * delta)
	var was: float = _show
	_show = move_toward(_show, 1.0 if _hot or has_focus() else 0.0, delta * 8.0)
	if _show > 0.0 or was > 0.0:
		queue_redraw()


func _draw() -> void:
	ConsoleCallout.draw(self, tr("PORTAL_GAUGE"), tr(band_key(band)), ink().lightened(0.35), _show)
