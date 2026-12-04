extends Node
# Screen flow: loading -> menu -> race -> pause / results. Saves progress automatically.

const Race = preload("res://race.gd")
const Hud = preload("res://hud.gd")
const Loading = preload("res://loading.gd")
const Audio = preload("res://audio.gd")
const SAVE := "user://save.json"
const REWARD := [200, 120, 80, 30]

var data := {"coins": 0, "best": 0.0, "unlocked": 1, "quality": 1, "sound": true}
var race
var hud
var audio
var ui: CanvasLayer
var panel: Control
var state := "loading"
var autotest := false

func _ready() -> void:
	autotest = OS.get_cmdline_user_args().has("--autotest")
	_load()
	ui = CanvasLayer.new()
	ui.layer = 2
	add_child(ui)
	var loading = Loading.new()
	ui.add_child(loading)
	loading.progress = 0.3
	await get_tree().create_timer(0.3).timeout
	audio = Audio.new()
	add_child(audio)
	audio.set_enabled(data.sound)
	loading.progress = 0.65
	await get_tree().create_timer(0.3).timeout
	_new_race()
	loading.progress = 1.0
	await get_tree().create_timer(2.0).timeout
	loading.queue_free()
	if autotest:
		start_race()
		race.autopilot = true
		race.countdown = 0.0
	else:
		show_menu()

func _load() -> void:
	if FileAccess.file_exists(SAVE):
		var saved = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
		if saved is Dictionary:
			data.merge(saved, true)
	data.quality = clampi(int(data.quality), 0, 2)

func save() -> void:
	var f = FileAccess.open(SAVE, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data))

func _new_race() -> void:
	if race:
		var old_hud = hud.get_parent()
		remove_child(race)
		race.queue_free()
		remove_child(old_hud)
		old_hud.queue_free()
	race = Race.new()
	add_child(race)
	var layer = CanvasLayer.new()
	add_child(layer)
	hud = Hud.new()
	hud.race = race
	hud.visible = false
	layer.add_child(hud)
	race.hud = hud
	race.done.connect(_on_done)
	hud.pause_pressed.connect(pause)
	_apply_quality()

func _apply_quality() -> void:
	var q = int(data.quality)
	var view = get_viewport()
	view.scaling_3d_scale = [0.55, 0.7, 0.9][q]
	view.msaa_3d = Viewport.MSAA_2X if q == 2 else Viewport.MSAA_DISABLED
	Engine.max_fps = [30, 30, 60][q]
	race.apply_quality(q)

func _process(_delta: float) -> void:
	if audio and race:
		audio.update(race.player.speed, state == "race")

func _clear_panel() -> void:
	if panel:
		panel.queue_free()
		panel = null

# A centred panel with a title, some text lines and buttons [label, action].
func _show_panel(title: String, lines: Array, buttons: Array) -> void:
	_clear_panel()
	panel = CenterContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.add_child(panel)
	var card = PanelContainer.new()
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.03, 0.09, 0.25, 0.9)
	style.set_corner_radius_all(24)
	style.set_content_margin_all(28)
	card.add_theme_stylebox_override("panel", style)
	panel.add_child(card)
	var box = VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	card.add_child(box)
	_label(box, title, 52, Color(1.0, 0.8, 0.1))
	for l in lines:
		_label(box, l, 28, Color.WHITE)
	for b in buttons:
		var button = Button.new()
		button.text = b[0]
		button.custom_minimum_size = Vector2(420, 72)
		button.add_theme_font_size_override("font_size", 30)
		button.pressed.connect(b[1])
		box.add_child(button)

func _label(box: Node, text: String, fs: int, col: Color) -> void:
	var l = Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", col)
	box.add_child(l)

func _settings_buttons(back: Callable) -> Array:
	return [
		["Graphics: " + ["Low", "Medium", "High"][int(data.quality)], _next_quality.bind(back)],
		["Sound: " + ("On" if data.sound else "Off"), _toggle_sound.bind(back)]]

func _next_quality(back: Callable) -> void:
	data.quality = (int(data.quality) + 1) % 3
	_apply_quality()
	save()
	back.call()

func _toggle_sound(back: Callable) -> void:
	data.sound = not data.sound
	audio.set_enabled(data.sound)
	save()
	back.call()

func show_menu() -> void:
	state = "menu"
	hud.visible = false
	var best = "Best time: " + ("--" if data.best <= 0.0 else "%.1f s" % data.best)
	_show_panel("RACING CHALLENGE", ["Coins: %d    %s" % [int(data.coins), best]],
		[["PLAY LEVEL 1", start_race]] + _settings_buttons(show_menu) + [["Exit", get_tree().quit]])

func start_race() -> void:
	_clear_panel()
	state = "race"
	hud.release_all()
	hud.visible = true
	race.running = true
	race.paused = false

func pause() -> void:
	if state != "race" and state != "pause":
		return
	state = "pause"
	race.paused = true
	hud.release_all()
	hud.visible = false
	_show_panel("PAUSED", [], [["Resume", start_race], ["Restart", restart]] + _settings_buttons(pause) + [["Main Menu", to_menu]])

func restart() -> void:
	_new_race()
	start_race()

func to_menu() -> void:
	_new_race()
	show_menu()

func _on_done(place: int, time: float) -> void:
	state = "results"
	hud.visible = false
	var coins = REWARD[clampi(place - 1, 0, 3)]
	data.coins = int(data.coins) + coins
	if place <= 3:
		data.unlocked = maxi(int(data.unlocked), 2)
		if data.best <= 0.0 or time < data.best:
			data.best = time
	save()
	if autotest:
		print("AUTOTEST finished: place %d, time %.1f" % [place, time])
		get_tree().quit()
		return
	_show_panel("YOU WIN!" if place == 1 else ("RACE COMPLETE" if place <= 3 else "TRY AGAIN"),
		["Position: %d of 4" % place, "Time: %.1f s" % time, "Coins earned: +%d" % coins],
		[["Race Again", restart], ["Main Menu", to_menu]])

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if state == "race" and not autotest:
			pause()
		save()
