extends TextureRect
## Gives a token a tooltip with a bold title and smaller text below it.
## Write it in the token's Tooltip Text: the first line becomes the title.
## The font and sizes are in game_theme.tres, under TooltipTitle and TooltipText.


func _make_custom_tooltip(for_text: String) -> Object:
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 2)
	box.add_child(_make_label(for_text.get_slice("\n", 0), &"TooltipTitle"))
	if for_text.contains("\n"):
		box.add_child(_make_label(for_text.substr(for_text.find("\n") + 1), &"TooltipText"))
	return box


func _make_label(content: String, style: StringName) -> Label:
	var label := Label.new()
	label.text = content
	label.add_theme_font_override(&"font", get_theme_font(&"font", style))
	label.add_theme_font_size_override(&"font_size", get_theme_font_size(&"font_size", style))
	return label
