
extends CanvasLayer

const GOLD: Color = Color("#d9bd85")

var overlay: ColorRect
var menu: VBoxContainer
var resume_button: Button
var confirmation: ConfirmationDialog
var controls_dialog: AcceptDialog

var pending_action: String = ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 100

	create_pause_menu()
	create_dialogs()

	overlay.hide()


func _input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel"):
		return

	if event.is_echo():
		return

	# Let open dialogs handle Escape themselves.
	if confirmation.visible or controls_dialog.visible:
		return

	# Do not pause the title screen.
	if not is_gameplay_scene():
		return

	get_viewport().set_input_as_handled()

	if overlay.visible:
		resume_game()
	else:
		pause_game()


func is_gameplay_scene() -> bool:
	var current_scene: Node = get_tree().current_scene

	if current_scene == null:
		return false

	var path: String = current_scene.scene_file_path

	return (
		path == GameManager.DUNGEON_SCENE
		or path == GameManager.ARENA_SCENE
	)


func create_pause_menu() -> void:
	# Dark overlay covering the game.
	overlay = ColorRect.new()
	overlay.color = Color(0.0, 0.0, 0.0, 0.72)
	overlay.set_anchors_and_offsets_preset(
		Control.PRESET_FULL_RECT
	)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(overlay)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(
		Control.PRESET_FULL_RECT
	)
	overlay.add_child(center)

	# Main pause panel.
	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(500, 600)

	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color("#201c17")
	style.border_color = GOLD
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)

	style.content_margin_left = 40
	style.content_margin_right = 40
	style.content_margin_top = 30
	style.content_margin_bottom = 30

	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)

	menu = VBoxContainer.new()
	menu.alignment = BoxContainer.ALIGNMENT_CENTER
	menu.add_theme_constant_override("separation", 16)
	panel.add_child(menu)

	var title: Label = Label.new()
	title.text = "PAUSED"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 56)
	title.add_theme_color_override("font_color", GOLD)
	menu.add_child(title)

	menu.add_child(HSeparator.new())

	resume_button = create_button("Resume")
	resume_button.pressed.connect(resume_game)

	var controls_button: Button = create_button("Controls")
	controls_button.pressed.connect(show_controls)

	var restart_button: Button = create_button("Restart Run")
	restart_button.pressed.connect(request_restart)

	var title_button: Button = create_button("Main Menu")
	title_button.pressed.connect(request_title)

	var quit_button: Button = create_button("Quit Game")
	quit_button.pressed.connect(request_quit)


func create_button(button_text: String) -> Button:
	var button: Button = Button.new()

	button.text = button_text
	button.custom_minimum_size = Vector2(380, 65)

	button.add_theme_font_size_override("font_size", 28)
	button.add_theme_color_override("font_color", GOLD)

	var normal: StyleBoxFlat = StyleBoxFlat.new()
	normal.bg_color = Color("#302820")
	normal.border_color = Color("#8c754d")
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(5)

	var hover: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color("#51412c")

	var pressed: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color("#6b5234")

	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)

	menu.add_child(button)

	return button


func create_dialogs() -> void:
	confirmation = ConfirmationDialog.new()
	confirmation.title = "Confirm"
	confirmation.confirmed.connect(confirm_action)
	add_child(confirmation)

	controls_dialog = AcceptDialog.new()
	controls_dialog.title = "Game Controls"
	controls_dialog.dialog_text = (
		"DUNGEON\n\n"
		+ "WASD - Movement\n"
		+ "Left Mouse Button - Attack\n"
		+ "Shift - Dodge\n"
		+ "E - Interact\n"
		+ "Q - Firebolt\n"
		+ "R - Magic Shield\n\n"
		+ "ARENA\n\n"
		+ "A / D - Movement\n"
		+ "W - Jump\n"
		+ "S - Crouch\n"
		+ "J - Dash\n"
		+ "K / L / ; - Attacks\n"
		+ "I / O / P - Special Attacks\n\n"
		+ "Escape - Pause / Resume"
	)

	add_child(controls_dialog)


func pause_game() -> void:
	get_tree().paused = true
	overlay.show()
	resume_button.grab_focus()


func resume_game() -> void:
	overlay.hide()
	get_tree().paused = false


func show_controls() -> void:
	controls_dialog.popup_centered(Vector2i(600, 650))


func request_restart() -> void:
	pending_action = "restart"

	confirmation.dialog_text = (
		"Restart the entire run?\n"
		+ "Your current progress will be lost."
	)

	confirmation.popup_centered(Vector2i(500, 200))


func request_title() -> void:
	pending_action = "title"

	confirmation.dialog_text = (
		"Return to the main menu?\n"
		+ "Your current progress will be lost."
	)

	confirmation.popup_centered(Vector2i(500, 200))


func request_quit() -> void:
	pending_action = "quit"

	confirmation.dialog_text = (
		"Quit the game?\n"
		+ "Your current progress will be lost."
	)

	confirmation.popup_centered(Vector2i(500, 200))


func confirm_action() -> void:
	var action: String = pending_action
	pending_action = ""

	resume_game()

	match action:
		"restart":
			GameManager.begin_new_game()

		"title":
			GameManager.return_to_title()

		"quit":
			get_tree().quit()
