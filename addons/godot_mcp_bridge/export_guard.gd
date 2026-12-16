@tool
extends EditorExportPlugin

## Release guard: keeps the MCP bridge's runtime out of exports.
##
## - the dev-only autoloads the plugin injected, and this plugin's entry in
##   editor_plugins/enabled, are removed from the EXPORTED project settings for the
##   duration of the export, then restored in the editor
## - raw files under res://addons/godot_mcp_bridge/ are skipped
## - an export preset WITHOUT the exclude filter raises a loud error
##
## LIMITATION (verified on 4.8): skip() cannot stop Godot's built-in GDScript exporter
## from adding the compiled .gdc copies of the addon scripts. The preset exclude filter
## `addons/godot_mcp_bridge/*` is therefore the PRIMARY file barrier: it removes the
## files before any export plugin runs. The game-side services additionally refuse to
## run outside an editor build.

const ADDON_DIR := "res://addons/godot_mcp_bridge/"
const PLUGIN_CFG := "res://addons/godot_mcp_bridge/plugin.cfg"
const REQUIRED_EXCLUDE := "addons/godot_mcp_bridge/*"
const EDITOR_PLUGINS_KEY := "editor_plugins/enabled"

## Set by plugin.gd: autoload names the plugin manages.
var autoload_names: Array = []

var _stripped: Dictionary = {}  # setting key -> original value


func _get_name() -> String:
	return "GodotMCPBridgeReleaseGuard"


func _export_begin(_features: PackedStringArray, _is_debug: bool, _path: String, _flags: int) -> void:
	_stripped.clear()
	_check_preset_filter()
	for autoload_name: Variant in autoload_names:
		var key: String = "autoload/%s" % str(autoload_name)
		if ProjectSettings.has_setting(key):
			_stripped[key] = ProjectSettings.get_setting(key)
			ProjectSettings.set_setting(key, null)
	if ProjectSettings.has_setting(EDITOR_PLUGINS_KEY):
		var enabled: PackedStringArray = ProjectSettings.get_setting(EDITOR_PLUGINS_KEY)
		if enabled.has(PLUGIN_CFG):
			_stripped[EDITOR_PLUGINS_KEY] = enabled
			var without := PackedStringArray()
			for entry: String in enabled:
				if entry != PLUGIN_CFG:
					without.append(entry)
			ProjectSettings.set_setting(EDITOR_PLUGINS_KEY, without)
	if not _stripped.is_empty():
		print("[MCP] export: stripped dev-only settings %s" % ", ".join(PackedStringArray(_stripped.keys())))


func _check_preset_filter() -> void:
	if not has_method("get_export_preset"):
		return
	var preset: Variant = call("get_export_preset")
	if preset == null or not (preset as Object).has_method("get_exclude_filter"):
		return
	var filters: PackedStringArray = str(preset.get_exclude_filter()).split(",", false)
	for f: String in filters:
		if f.strip_edges() == REQUIRED_EXCLUDE:
			return
	push_error(
		(
			"[MCP] RELEASE SAFETY: this export preset does not exclude '%s' — compiled MCP bridge "
			+ "scripts WILL be included in this build. Add it under Export > Resources > "
			+ "Filters to exclude files."
		)
		% REQUIRED_EXCLUDE
	)


func _export_file(path: String, _type: String, _features: PackedStringArray) -> void:
	if path.begins_with(ADDON_DIR):
		skip()


func _export_end() -> void:
	for key: String in _stripped.keys():
		ProjectSettings.set_setting(key, _stripped[key])
	_stripped.clear()
