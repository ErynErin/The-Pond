extends Node

const TADPOLE_FONT_PATH := "res://assets/Fonts/Tedtadpole-Regular.ttf"

func _enter_tree() -> void:
	var tadpole_font := load(TADPOLE_FONT_PATH) as FontFile
	var default_font := ThemeDB.fallback_font
	if tadpole_font != null and default_font != null:
		tadpole_font.fallbacks = [default_font]
