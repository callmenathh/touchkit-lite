extends CanvasLayer
## TouchKit Lite - virtual joysticks and buttons for Godot 4 (MIT license).
##
## Enabling the plugin adds this script as the autoload "TouchControls".
##
##     TouchControls.add_layout("game", {
##         "move": {"type": "stick", "action": "move", "pos": Vector2(0.15, 0.75), "radius": 100},
##         "jump": {"type": "button", "action": "jump", "label": "A", "pos": Vector2(0.88, 0.78)},
##     })
##     TouchControls.show_layout("game")
##
## Sticks press <action>_left/_right/_up/_down with analog strength (Input.get_vector() works).
## Buttons send real InputEventActions. Multi-touch supported.
##
## Control fields: type ("stick"/"button"), action, actions ([left, right, up, down]),
## label, pos (fraction of the screen), radius (px at 720 px screen height).
##
## Want floating joysticks, an in-game layout editor players can use to move and resize
## controls (saved automatically), icons and per-control visibility? Get TouchKit:
## https://callmenathh.itch.io/touchkit  - same API, just replace the addon folder.

signal button_changed(id: String, pressed: bool)
signal stick_changed(id: String, vector: Vector2)

enum Mode { AUTO, ALWAYS, NEVER }

## AUTO: only on devices with a touchscreen. ALWAYS: also on desktop, where the mouse
## acts as a finger (great for testing). NEVER: hidden.
var mode: Mode = Mode.AUTO
var base_height := 720.0
var deadzone := 0.18
var stick_reach := 1.5        ## a stick grabs touches up to radius * this
var button_reach := 1.15
var opacity := 0.55
var color_fill := Color(0.05, 0.03, 0.08)
var color_line := Color(1, 1, 1)
var color_text := Color(1, 1, 1)
var font: Font = null         ## null = default theme font

var _layouts := {}            # layout name -> {id -> control}
var _current := ""
var _controls := {}
var _touches := {}            # finger index -> control id
var _stick_vec := {}          # id -> raw Vector2 (-1..1)
var _held := {}
var _warned := {}
var _root: Control


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.draw.connect(_draw_controls)
	add_child(_root)


# --- Public API ------------------------------------------------------------------------

## Registers (or replaces) a layout. See the header for the control fields.
func add_layout(layout_name: String, controls: Dictionary) -> void:
	var out := {}
	for id in controls:
		out[id] = _normalize(controls[id])
	_layouts[layout_name] = out
	if layout_name == _current:
		show_layout(layout_name)


## Shows a registered layout ("" hides everything).
func show_layout(layout_name: String) -> void:
	_release_all()
	if layout_name != "" and not _layouts.has(layout_name):
		push_warning("TouchKit: unknown layout '%s'" % layout_name)
		layout_name = ""
	_current = layout_name
	_controls = _layouts.get(layout_name, {})


func hide_controls() -> void:
	show_layout("")


func current_layout() -> String:
	return _current


## True when touch controls should be on screen on this device.
func is_active() -> bool:
	match mode:
		Mode.ALWAYS:
			return true
		Mode.NEVER:
			return false
	return DisplayServer.is_touchscreen_available() or OS.has_feature("mobile")


func set_mode(new_mode: Mode) -> void:
	mode = new_mode
	_release_all()


## Stick vector after the deadzone, (0, 0) when released.
func get_stick(id: String) -> Vector2:
	var v: Vector2 = _stick_vec.get(id, Vector2.ZERO)
	return v if v.length() > deadzone else Vector2.ZERO


func is_pressed(id: String) -> bool:
	return _held.get(id, false)


# --- Geometry ------------------------------------------------------------------------------

func _normalize(c: Dictionary) -> Dictionary:
	var d := {
		"type": "button", "action": "", "actions": [], "label": "",
		"pos": Vector2(0.5, 0.5), "radius": 48.0,
	}
	for k in c:
		if d.has(k) or k == "actions":
			d[k] = c[k]
		elif not _warned.has(k):
			_warned[k] = true
			print("TouchKit Lite: '%s' is a TouchKit (full) feature, ignored. https://callmenathh.itch.io/touchkit" % k)
	if d.type == "stick" and not c.has("radius"):
		d.radius = 100.0
	return d


func _center(id: String) -> Vector2:
	return _controls[id].pos * _root.get_viewport_rect().size


func _radius(id: String) -> float:
	return float(_controls[id].radius) * _root.get_viewport_rect().size.y / base_height


# --- Drawing ---------------------------------------------------------------------------

func _process(_delta: float) -> void:
	var show := is_active()
	if not show and not _touches.is_empty():
		_release_all()
	_root.visible = show
	if show:
		_root.queue_redraw()


func _draw_controls() -> void:
	if _controls.is_empty():
		return
	var f: Font = font if font else _root.get_theme_default_font()
	for id in _controls:
		var c: Dictionary = _controls[id]
		var center := _center(id)
		var r := _radius(id)
		var a: float = opacity
		var edge := Color(color_line, minf(a + 0.15, 1.0))
		if c.type == "stick":
			_root.draw_circle(center, r, Color(color_fill, a * 0.6))
			_root.draw_arc(center, r, 0, TAU, 48, edge, 3.0, true)
			var knob: Vector2 = center + _stick_vec.get(id, Vector2.ZERO) * r
			_root.draw_circle(knob, r * 0.42, Color(color_line, a))
		else:
			var pressed: bool = _held.get(id, false)
			_root.draw_circle(center, r, Color(color_line, a * (0.75 if pressed else 0.35)))
			_root.draw_arc(center, r, 0, TAU, 40, edge, 3.0, true)
			var ink: Color = Color(color_fill, 0.9) if pressed else Color(color_text, 0.95)
			if c.label != "":
				var text: String = tr(c.label)
				var fs := int(clampf(r * (0.55 if text.length() <= 2 else 0.36), 10, 48))
				var w := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
				if w > r * 1.8:
					fs = maxi(8, int(fs * r * 1.8 / w))
					w = f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
				_root.draw_string(f, center + Vector2(-w / 2.0, fs * 0.35), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ink)


# --- Touch input -----------------------------------------------------------------------

func _input(event: InputEvent) -> void:
	if _controls.is_empty() or not _root.visible:
		return
	var index := -1
	var pos := Vector2.ZERO
	var down := false
	var moved := false
	if event is InputEventScreenTouch:
		index = event.index
		pos = event.position
		down = event.pressed
	elif event is InputEventScreenDrag:
		index = event.index
		pos = event.position
		moved = true
	elif _mouse_as_finger() and event.device != InputEvent.DEVICE_ID_EMULATION:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			index = 0
			pos = event.position
			down = event.pressed
		elif event is InputEventMouseMotion and _touches.has(0):
			index = 0
			pos = event.position
			moved = true
	if index < 0:
		return
	if moved:
		if _touches.has(index):
			_update_stick(_touches[index], pos)
			get_viewport().set_input_as_handled()
		return
	if down:
		var id := _hit(pos)
		if id != "":
			_touches[index] = id
			_press(id, pos)
			get_viewport().set_input_as_handled()
	elif _touches.has(index):
		_lift(_touches[index])
		_touches.erase(index)
		get_viewport().set_input_as_handled()


func _mouse_as_finger() -> bool:
	return mode == Mode.ALWAYS and not DisplayServer.is_touchscreen_available() \
		and not ProjectSettings.get_setting("input_devices/pointing/emulate_touch_from_mouse", false)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_release_all()


func _hit(pos: Vector2) -> String:
	var best := ""
	var best_d := INF
	for id in _controls:
		if _touches.values().has(id):
			continue
		var reach := _radius(id) * (stick_reach if _controls[id].type == "stick" else button_reach)
		var d := pos.distance_to(_center(id))
		if d <= reach and d < best_d:
			best_d = d
			best = id
	return best


func _press(id: String, pos: Vector2) -> void:
	var c: Dictionary = _controls[id]
	if c.type == "stick":
		_update_stick(id, pos)
	else:
		_held[id] = true
		_send.call_deferred(id, true)   # outside the touch's _input, or the event gets lost


func _lift(id: String) -> void:
	if not _controls.has(id):
		return
	if _controls[id].type == "stick":
		_stick_vec[id] = Vector2.ZERO
		_apply_stick(id, Vector2.ZERO)
	elif _held.get(id, false):
		_held[id] = false
		_send.call_deferred(id, false)


func _update_stick(id: String, pos: Vector2) -> void:
	if _controls[id].type != "stick":
		return
	var v := (pos - _center(id)) / _radius(id)
	if v.length() > 1.0:
		v = v.normalized()
	_stick_vec[id] = v
	_apply_stick(id, get_stick(id))


func _stick_actions(id: String) -> Array:
	var c: Dictionary = _controls[id]
	if c.actions.size() == 4:
		return c.actions
	if c.action == "":
		return []
	return [c.action + "_left", c.action + "_right", c.action + "_up", c.action + "_down"]


func _apply_stick(id: String, v: Vector2) -> void:
	var actions := _stick_actions(id)
	var amounts := [-v.x, v.x, -v.y, v.y]
	for i in actions.size():
		var action: String = actions[i]
		if not _action_ok(action):
			continue
		var s: float = maxf(amounts[i], 0.0)
		if s > 0.0:
			Input.action_press(action, s)
		else:
			Input.action_release(action)
	stick_changed.emit(id, v)


func _send(id: String, pressed: bool) -> void:
	var action: String = _controls[id].action if _controls.has(id) else ""
	if action != "" and _action_ok(action):
		var ev := InputEventAction.new()
		ev.action = action
		ev.pressed = pressed
		ev.strength = 1.0 if pressed else 0.0
		Input.parse_input_event(ev)
	button_changed.emit(id, pressed)


func _action_ok(action: String) -> bool:
	if InputMap.has_action(action):
		return true
	if not _warned.has(action):
		_warned[action] = true
		push_warning("TouchKit: input action '%s' doesn't exist (Project Settings > Input Map)" % action)
	return false


func _release_all() -> void:
	for index in _touches:
		_lift(_touches[index])
	_touches.clear()
