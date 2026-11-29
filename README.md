# TouchKit Lite — Virtual Joysticks & Buttons for Godot 4

Free, MIT-licensed mobile controls for Godot 4.2+. GDScript only, no dependencies.

- Virtual joysticks with analog strength: `Input.get_vector()` just works
- Buttons that send **real input actions**: your game code doesn't change
- **Multi-touch**: move, aim and press buttons at the same time
- Auto-hides on desktop; "Always" mode lets you test with the mouse
- Several layouts (gameplay, menus...)

## Install

1. Copy `addons/touchkit_lite` into your project's `addons/` folder.
2. Project > Project Settings > Plugins > enable **TouchKit Lite** (adds the autoload `TouchControls`).

## Use

```gdscript
func _ready() -> void:
	TouchControls.add_layout("game", {
		"move": {"type": "stick", "action": "move", "pos": Vector2(0.14, 0.74), "radius": 100},
		"jump": {"type": "button", "action": "jump", "label": "A", "pos": Vector2(0.88, 0.78)},
	})
	TouchControls.show_layout("game")

func _physics_process(delta: float) -> void:
	var dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
```

A stick with `"action": "move"` presses `move_left/right/up/down` (create them in the
Input Map), or use `"actions": ["ui_left", "ui_right", "ui_up", "ui_down"]`.

| Field | Default | Notes |
|---|---|---|
| `type` | `"button"` | `"button"` or `"stick"` |
| `action` | `""` | Button: action name. Stick: prefix for `_left/_right/_up/_down` |
| `actions` | `[]` | Stick only: explicit `[left, right, up, down]` |
| `label` | `""` | Button text |
| `pos` | `(0.5, 0.5)` | Center, as a fraction of the screen |
| `radius` | 48 / 100 | Pixels at 720 px screen height |

API: `add_layout(name, controls)`, `show_layout(name)`, `hide_controls()`, `get_stick(id)`,
`is_pressed(id)`, `set_mode(TouchControls.Mode.AUTO / ALWAYS / NEVER)`, `is_active()`,
signals `button_changed(id, pressed)` and `stick_changed(id, vector)`.

## Need more?

**[TouchKit](https://callmenathh.itch.io/touchkit)** (full version) adds:

- **Floating joysticks** that appear wherever the thumb lands
- **In-game layout editor**: players drag and resize every control, saved automatically
- Icons on buttons and per-control `visible_if` conditions

Same API: upgrading is just replacing the addon folder.

## License

MIT, see LICENSE.md.
