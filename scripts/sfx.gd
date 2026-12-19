class_name SFX

const JUMP_PATH := "res://assets/sfx/661297__farzyno__cartoon-jump.wav"
const DEATH_PATH := "res://assets/sfx/glass-shatter.ogg"
const PORTAL_PATH := "res://assets/sfx/portal-chime.ogg"
const BUTTON_PATH := "res://assets/sfx/879509__willswats__button.wav"
const SUCCESS_PATH := "res://assets/sfx/668791__jolup123__success.mp3"
const UI_CLICK_PATH := "res://assets/sfx/883407__signaturesoundsorg__warm_ui_click_6.wav"

static var _cache: Dictionary = {}
static var _last_played_ms: Dictionary = {}


static func _get_stream(path: String) -> AudioStream:
	if not _cache.has(path):
		_cache[path] = load(path)
	return _cache[path] as AudioStream


static func play(
	tree: SceneTree,
	path: String,
	volume_db: float = -10.0,
	pitch: float = 1.0,
	pitch_jitter: float = 0.05,
	cooldown_ms: int = 60
) -> void:
	if not tree or not tree.root:
		return

	var now := Time.get_ticks_msec()
	var prev: int = _last_played_ms.get(path, -10000)
	if now - prev < cooldown_ms:
		return
	_last_played_ms[path] = now

	var stream := _get_stream(path)
	if not stream:
		return

	var player := AudioStreamPlayer.new()
	player.process_mode = Node.PROCESS_MODE_ALWAYS
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = maxf(0.1, pitch + randf_range(-pitch_jitter, pitch_jitter))
	player.finished.connect(player.queue_free)
	tree.root.add_child(player)
	player.play()


static func play_jump(tree: SceneTree) -> void:
	play(tree, JUMP_PATH, -6.0, 1.02, 0.07, 80)


static func play_land(tree: SceneTree) -> void:
	play(tree, JUMP_PATH, -14.0, 0.45, 0.04, 100)


static func play_death(tree: SceneTree, is_enemy: bool = false) -> void:
	var vol := -9.0 if is_enemy else -3.0
	var p := 1.15 if is_enemy else 1.0
	play(tree, DEATH_PATH, vol, p, 0.08, 120)


static func play_portal(tree: SceneTree, pitch: float = 1.0) -> void:
	play(tree, PORTAL_PATH, -5.0, pitch, 0.04, 100)


static func play_button(tree: SceneTree, pressed: bool = true) -> void:
	var p := 1.05 if pressed else 0.85
	var vol := -4.0 if pressed else -8.0
	play(tree, BUTTON_PATH, vol, p, 0.04, 70)


static func play_level_complete(tree: SceneTree) -> void:
	play(tree, SUCCESS_PATH, -2.0, 1.0, 0.0, 300)


static func play_shoot(tree: SceneTree) -> void:
	play(tree, JUMP_PATH, -11.0, 1.65, 0.1, 140)


static func play_ui_click(tree: SceneTree) -> void:
	play(tree, UI_CLICK_PATH, -4.0, 1.0, 0.04, 40)


static func hook_buttons(root_node: Node) -> void:
	if not root_node:
		return
	var tree := root_node.get_tree()
	for child in root_node.find_children("*", "BaseButton", true, false):
		var btn := child as BaseButton
		if btn:
			btn.pressed.connect(func() -> void: play_ui_click(tree))
