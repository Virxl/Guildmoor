@tool
extends EditorPlugin
## Puts the reminders into the Android build. The Java part is in android/, android/build.sh makes the .aar from it.

var part: Part

func _enter_tree() -> void: part = Part.new(); add_export_plugin(part)
func _exit_tree() -> void: remove_export_plugin(part); part = null


class Part extends EditorExportPlugin:
	func _get_name() -> String: return "EternaReminders"
	func _supports_platform(platform: EditorExportPlatform) -> bool: return platform is EditorExportPlatformAndroid
	func _get_android_libraries(_platform: EditorExportPlatform, _debug: bool) -> PackedStringArray: return PackedStringArray(["EternaReminders/bin/EternaReminders.aar"])
