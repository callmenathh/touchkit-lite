@tool
extends EditorPlugin
## Registers the "TouchControls" autoload when the plugin is enabled.

const AUTOLOAD := "TouchControls"


func _enable_plugin() -> void:
	add_autoload_singleton(AUTOLOAD, get_script().resource_path.get_base_dir().path_join("touch_controls.gd"))


func _disable_plugin() -> void:
	remove_autoload_singleton(AUTOLOAD)
