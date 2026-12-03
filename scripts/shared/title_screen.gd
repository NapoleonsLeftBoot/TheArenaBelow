extends Control

const GOLD: Color = Color("#d9bd85")
const BACKGROUND: Color = Color("#151311")
const BUTTON_COLOR: Color = Color("#302820")

var menu: VBoxContainer
var information_panel: PanelContainer
var information_text: Label


func _ready() -> void:
	get_tree().paused = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	create_title_screen()


func create_title_screen() -> void:
	# Background.
	var background: ColorRect = ColorRect.new()
	background.color = BACKGROUND
	background.set_anchors_and_offsets_preset(
		Control.PRESET_FULL_RECT
	)
	add_child(background)

	# Center the menu.
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(
		Control.PRESET_FULL_RECT
	)
	add_child(center)

	menu = VBoxContainer.new()
	menu.alignment = BoxContainer.ALIGNMENT_CENTER
	menu.add_theme_constant_override("separation", 20)
	center.add_child(menu)

	# Game title.
	var title: Label = Label.new()
	title.text = "THE ARENA BELOW"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 72)
	title.add_theme_color_override("font_color", GOLD)
	menu.add_child(title)

	# Game slogan.
	var subtitle: Label = Label.new()
	subtitle.text = (
		"No rest for the dead. No freedom for the fallen."
	)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 26)
	subtitle.add_theme_color_override(
		"font_color", Color("#b5a48a")
	)
	menu.add_child(subtitle)

	var separator: HSeparator = HSeparator.new()
	menu.add_child(separator)

	# Main menu buttons.
	var start_button: Button = create_button("New Run")
	start_button.pressed.connect(start_game)

	var controls_button: Button = create_button("Controls")
	controls_button.pressed.connect(show_controls)

	var credits_button: Button = create_button("Credits")
	credits_button.pressed.connect(show_credits)

	var quit_button: Button = create_button("Quit Game")
	quit_button.pressed.connect(quit_game)

	create_information_panel()

	start_button.grab_focus()


func create_button(button_text: String) -> Button:
	var button: Button = Button.new()

	button.text = button_text
	button.custom_minimum_size = Vector2(420, 72)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER

	button.add_theme_font_size_override("font_size", 30)
	button.add_theme_color_override("font_color", GOLD)

	var normal: StyleBoxFlat = StyleBoxFlat.new()
	normal.bg_color = BUTTON_COLOR
	normal.border_color = Color("#8c754d")
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(6)

	var hover: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color("#51412c")

	var pressed: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color("#6b5234")

	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)

	menu.add_child(button)

	return button


func create_information_panel() -> void:
	information_panel = PanelContainer.new()
	information_panel.custom_minimum_size = Vector2(800, 500)
	information_panel.set_anchors_and_offsets_preset(
		Control.PRESET_CENTER
	)

	information_panel.offset_left = -400
	information_panel.offset_right = 400
	information_panel.offset_top = -250
	information_panel.offset_bottom = 250

	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color("#201c17")
	style.border_color = GOLD
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	style.content_margin_left = 30
	style.content_margin_right = 30
	style.content_margin_top = 30
	style.content_margin_bottom = 30

	information_panel.add_theme_stylebox_override(
		"panel", style
	)

	add_child(information_panel)

	var content: VBoxContainer = VBoxContainer.new()
	content.add_theme_constant_override("separation", 20)
	information_panel.add_child(content)

	information_text = Label.new()
	information_text.add_theme_font_size_override(
		"font_size", 26
	)
	information_text.add_theme_color_override(
		"font_color", GOLD
	)
	information_text.horizontal_alignment = (
		HORIZONTAL_ALIGNMENT_CENTER
	)
	information_text.vertical_alignment = (
		VERTICAL_ALIGNMENT_CENTER
	)
	information_text.size_flags_vertical = (
		Control.SIZE_EXPAND_FILL
	)
	content.add_child(information_text)

	var back_button: Button = Button.new()
	back_button.text = "Back"
	back_button.custom_minimum_size.y = 60
	back_button.add_theme_font_size_override("font_size", 26)
	back_button.pressed.connect(close_information)
	content.add_child(back_button)

	information_panel.hide()

func _fade_out_music() -> void:
	var tween: Tween = create_tween()
	tween.tween_property($Music, "volume_db", -40.0, 1.2)
	await tween.finished
	
func start_game() -> void:
	_fade_out_music()
	GameManager.begin_new_game()


func show_controls() -> void:
	menu.hide()

	information_text.text = (
		"DUNGEON CONTROLS\n\n"
		+ "WASD - Movement\n"
		+ "Left Mouse Button - Attack\n"
		+ "Shift - Dodge\n"
		+ "E - Interact\n"
		+ "Q - Firebolt\n"
		+ "R - Magic Shield\n\n"
		+ "ARENA CONTROLS\n\n"
		+ "A / D - Movement\n"
		+ "W - Jump     S - Crouch\n"
		+ "J - Dash\n"
		+ "K / L / ; - Attacks\n"
		+ "I / O / P - Special Attacks\n\n"
		+ "Escape - Pause"
	)

	information_panel.show()


func show_credits() -> void:
	menu.hide()

	information_text.text = (
		"THE ARENA BELOW\n\n"
		+ "Game Design and Development\n\n"
		+ "Dungeon Runner Development\n"
		+ "Arena Combat Development\n\n"
		+ "Art and Animation Credits\n"
		+ "0x72 Dungeon Tileset II\n\n"
		+ "Created using Godot Engine"
	)

	information_panel.show()


func close_information() -> void:
	information_panel.hide()
	menu.show()


func quit_game() -> void:
	get_tree().quit()
