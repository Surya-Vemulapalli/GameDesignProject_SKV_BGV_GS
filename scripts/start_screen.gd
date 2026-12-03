extends Control


func _ready() -> void:
	var shiny_font := FontFile.new()
	var error := shiny_font.load_bitmap_font("res://assets/fonts/ShinyPeaberry.fnt")
	if error != OK:
		push_error("Could not load the ShinyPeaberry bitmap font.")
		return

	$CenterContainer/VBoxContainer/Label.add_theme_font_override("font", shiny_font)
	$CenterContainer/VBoxContainer/Button.add_theme_font_override("font", shiny_font)
