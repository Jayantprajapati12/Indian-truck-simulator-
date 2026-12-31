extends RefCounted
class_name IndianTruckUITheme
const FONT_DISPLAY := 34
const FONT_SECTION := 24
const FONT_BUTTON := 18
const FONT_BODY := 16
const FONT_CAPTION := 14
const FONT_MICRO := 12
const FONT_WORLD_MARKER := 28
static func create_theme() -> Theme:
	var ui := Theme.new()
	ui.set_type_variation("DisplayLabel", "Label")
	ui.set_type_variation("SectionLabel", "Label")
	ui.set_type_variation("BodyLabel", "Label")
	ui.set_type_variation("CaptionLabel", "Label")
	ui.set_type_variation("MicroLabel", "Label")
	ui.set_font_size("font_size", "DisplayLabel", FONT_DISPLAY)
	ui.set_font_size("font_size", "SectionLabel", FONT_SECTION)
	ui.set_font_size("font_size", "BodyLabel", FONT_BODY)
	ui.set_font_size("font_size", "CaptionLabel", FONT_CAPTION)
	ui.set_font_size("font_size", "MicroLabel", FONT_MICRO)
	ui.set_color("font_color", "DisplayLabel", Color(0.96, 0.95, 0.88))
	ui.set_color("font_color", "SectionLabel", Color(1.0, 0.78, 0.36))
	ui.set_color("font_color", "BodyLabel", Color(0.88, 0.91, 0.94))
	ui.set_color("font_color", "CaptionLabel", Color(0.70, 0.77, 0.83))
	ui.set_color("font_color", "MicroLabel", Color(0.62, 0.69, 0.75))
	ui.default_font_size = FONT_BODY
	ui.set_font_size("font_size", "Label", FONT_BODY)
	ui.set_font_size("font_size", "Button", FONT_BUTTON)
	ui.set_font_size("font_size", "OptionButton", FONT_BODY)
	ui.set_font_size("font_size", "LineEdit", FONT_BODY)
	ui.set_font_size("font_size", "TextEdit", FONT_BODY)
	ui.set_font_size("font_size", "SpinBox", FONT_BODY)
	ui.set_font_size("font_size", "CheckBox", FONT_BODY)
	ui.set_font_size("font_size", "CheckButton", FONT_BODY)
	ui.set_color("font_color", "Label", Color(0.88, 0.91, 0.94))
	ui.set_color("font_color", "Button", Color(0.94, 0.95, 0.97))
	ui.set_color("font_hover_color", "Button", Color(1.0, 0.78, 0.36))
	ui.set_color("font_pressed_color", "Button", Color(1.0, 0.88, 0.62))
	ui.set_color("font_disabled_color", "Button", Color(0.48, 0.51, 0.54))
	ui.set_color("font_color", "LineEdit", Color(0.92, 0.94, 0.96))
	ui.set_color("font_color", "OptionButton", Color(0.92, 0.94, 0.96))
	return ui
