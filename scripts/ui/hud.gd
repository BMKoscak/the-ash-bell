extends Control
## In-game HUD: vitality, revolver cylinder, objective, boss bar, crosshair, prompts, messages.

var _health := 100.0
var _health_max := 100.0
var _health_ghost := 100.0
var _stamina := 100.0
var _stamina_max := 100.0
var _stamina_alpha := 0.0
var _clip := 6
var _clip_size := 6
var _reserve := 24
var _reloading := false
var _reload_t := 0.0
var _cyl_spin := 0.0
var _cyl_spin_target := 0.0
var _waypoint := Vector2.ZERO
var _waypoint_label := ""
var _waypoint_active := false
var side_marks: Array = []       # [where, name] of every side job under way
var _player_yaw := 0.0
var _player_pos := Vector3.ZERO
var _frontier_hints := false
var _boss_visible := false
var _boss_name := ""
var _boss_value := 1.0
var _boss_max := 1.0
var _boss_ghost := 1.0
var _boss_alpha := 0.0
var _spread := 0.0
var _hit_t := 10.0
var _hit_kill := false
var _hit_head := false
var _cp_left := 0.0
var _tonics := 1
var _drank := false              # he has found the bottle once; no need to spell it out again
var _drinking := 0.0
var _hurt_flash := 0.0
var _t := 0.0

var _objective_box: VBoxContainer
var _objective_label: Label
var _objective_kicker: Label
var _location_label: Label
var _prompt_row: HBoxContainer
var _prompt_key: KeyCap
var _prompt_text: Label
var _message: Label
var _message_timer := 0.0
var _boss_label: Label
var _reserve_label: Label
var _health_label: Label
var _objective_flash := 0.0
var _title_card: VBoxContainer
var _card_t := -1.0
var _crosshair_alpha := 1.0


## The last scene keeps nothing on the screen but what she says.
var only_words := false:
	set(v):
		if v == only_words:
			return
		only_words = v
		for c in get_children():
			if c is CanvasItem and c != _message:
				c.visible = not v


func _ready() -> void:
	UIKit.full_rect(self)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = UIKit.theme()
	Pad.hud = self

	_objective_box = VBoxContainer.new()
	_objective_box.position = Vector2(64, 52)
	_objective_box.add_theme_constant_override("separation", 7)
	add_child(_objective_box)
	_location_label = UIKit.shadowed(UIKit.caps("", 15, UIKit.MUTED, 5))
	_objective_box.add_child(_location_label)
	var gap := Control.new()
	gap.custom_minimum_size.y = 12
	_objective_box.add_child(gap)
	_objective_kicker = UIKit.shadowed(UIKit.caps("Objective", 14, UIKit.BRASS, 5))
	_objective_box.add_child(_objective_kicker)
	_objective_label = UIKit.shadowed(UIKit.label("", 22, UIKit.BONE, UIKit.BODY_MEDIUM), 0.9)
	_objective_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_objective_label.custom_minimum_size.x = 520
	_objective_box.add_child(_objective_label)

	_boss_label = UIKit.shadowed(UIKit.title("", 24, UIKit.BONE, 8), 0.9)
	_boss_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_label.anchor_left = 0.5
	_boss_label.anchor_right = 0.5
	_boss_label.offset_left = -400
	_boss_label.offset_right = 400
	_boss_label.anchor_top = 1.0
	_boss_label.anchor_bottom = 1.0
	_boss_label.offset_top = -150
	_boss_label.offset_bottom = -118
	add_child(_boss_label)

	_health_label = UIKit.shadowed(UIKit.caps("Vitality", 14, UIKit.MUTED, 5))
	_health_label.anchor_top = 1.0
	_health_label.anchor_bottom = 1.0
	_health_label.offset_left = 64
	_health_label.offset_top = -92
	_health_label.offset_right = 400
	add_child(_health_label)

	_reserve_label = UIKit.shadowed(UIKit.label("24", 30, UIKit.BONE, UIKit.CONDENSED_BOLD), 0.95)
	_reserve_label.add_theme_constant_override("shadow_offset_x", 2)
	_reserve_label.add_theme_constant_override("shadow_offset_y", 2)
	_reserve_label.add_theme_constant_override("shadow_outline_size", 4)
	_reserve_label.anchor_left = 1.0
	_reserve_label.anchor_right = 1.0
	_reserve_label.anchor_top = 1.0
	_reserve_label.anchor_bottom = 1.0
	_reserve_label.offset_left = -146
	_reserve_label.offset_right = -52
	_reserve_label.offset_top = -82
	_reserve_label.offset_bottom = -42
	_reserve_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	add_child(_reserve_label)

	_prompt_row = HBoxContainer.new()
	_prompt_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_prompt_row.add_theme_constant_override("separation", 12)
	_prompt_row.anchor_left = 0.0
	_prompt_row.anchor_right = 1.0
	_prompt_row.anchor_top = 0.62
	_prompt_row.anchor_bottom = 0.62
	_prompt_row.offset_bottom = 34
	add_child(_prompt_row)
	_prompt_key = UIKit.key_cap("E", 17)
	_prompt_row.add_child(_prompt_key)
	_prompt_text = UIKit.shadowed(UIKit.caps("", 18, UIKit.BONE, 3), 0.95)
	_prompt_row.add_child(_prompt_text)
	_prompt_row.modulate.a = 0.0

	_message = UIKit.shadowed(UIKit.label("", 27, Color(0.97, 0.94, 0.88), UIKit.BODY_MEDIUM), 0.6)
	_message.add_theme_color_override("font_outline_color", Color(0.03, 0.025, 0.02, 0.92))
	_message.add_theme_constant_override("outline_size", 9)      # white salt, snow and fire all go behind this
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_message.anchor_left = 0.2
	_message.anchor_right = 0.8
	_message.anchor_top = 0.74
	_message.anchor_bottom = 0.74
	_message.offset_bottom = 80
	_message.modulate.a = 0.0
	add_child(_message)

	_title_card = VBoxContainer.new()
	_title_card.alignment = BoxContainer.ALIGNMENT_CENTER
	_title_card.add_theme_constant_override("separation", 6)
	_title_card.anchor_right = 1.0
	_title_card.anchor_top = 0.3
	_title_card.anchor_bottom = 0.3
	_title_card.offset_bottom = 200
	_title_card.modulate.a = 0.0
	add_child(_title_card)


# ------------------------------------------------------------ API

func set_location(text: String) -> void:
	_location_label.text = text.to_upper()


func set_objective(text: String, announce: bool = true) -> void:
	if text == _objective_label.text:
		return
	_objective_label.text = text
	if announce:
		_objective_flash = 1.0
		UISound.play("objective", -10.0)


func set_health(current: float, maximum: float) -> void:
	if current < _health:
		_hurt_flash = 1.0
	_health = current
	_health_max = maximum


func set_stamina(current: float, maximum: float) -> void:
	_stamina = current
	_stamina_max = maxf(maximum, 1.0)


func set_waypoint(active: bool, world_xz: Vector2 = Vector2.ZERO, label_text: String = "") -> void:
	_waypoint_active = active
	_waypoint = world_xz
	_waypoint_label = label_text


func set_compass_state(pos: Vector3, yaw: float, show_frontier_hints: bool) -> void:
	_player_pos = pos
	_player_yaw = yaw
	_frontier_hints = show_frontier_hints


func set_ammo(clip: int, reserve: int) -> void:
	_clip = clip
	_reserve = reserve
	_reserve_label.text = str(reserve)


## The six chambers in the order they will fire, for the drum in the corner.
var _drum: Array = []

func set_drum(d: Array) -> void:
	_drum = d


func set_reloading(value: bool) -> void:
	if value and not _reloading:
		_reload_t = 0.0
	_reloading = value


func set_boss(visible_value: bool, name_text: String = "", value: float = 0.0, maximum: float = 1.0) -> void:
	if visible_value and not _boss_visible:
		_phase = 1
		_phase_tint = Color(0.70, 0.16, 0.08)
		_boss_ghost = value
	_boss_visible = visible_value
	if name_text != "":
		_boss_name = name_text
		_boss_label.text = name_text
	_boss_value = value
	_boss_max = maxf(maximum, 1.0)


var _phase_tint := Color(0.70, 0.16, 0.08)
var _phase := 1
var _phase_title: Label

## A boss has changed: his bar takes the colour of what he has become and its name crosses the screen.
func boss_phase(phase: int, title: String, tint: Color) -> void:
	_phase = phase
	_phase_tint = tint
	_boss_ghost = _boss_value
	if _phase_title == null:
		_phase_title = UIKit.shadowed(UIKit.title("", 58, UIKit.BONE, 14), 0.95)
		_phase_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_phase_title.set_anchors_preset(Control.PRESET_FULL_RECT)
		_phase_title.anchor_bottom = 0.0
		_phase_title.anchor_top = 0.0
		_phase_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_phase_title)
	_phase_title.text = title
	_phase_title.offset_top = size.y * 0.235
	_phase_title.offset_bottom = size.y * 0.235 + 80.0
	_phase_title.pivot_offset = Vector2(size.x * 0.5, 40.0)
	_phase_title.modulate = Color(UIKit.BONE.lerp(tint, 0.35), 0.0)
	_phase_title.scale = Vector2.ONE * 1.35
	var tw := create_tween()
	tw.tween_property(_phase_title, "modulate:a", 1.0, 0.18)
	tw.parallel().tween_property(_phase_title, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_interval(1.7)
	tw.tween_property(_phase_title, "modulate:a", 0.0, 0.7)


## What the [E] prompt says right now, in lower case; empty when there is nothing to use.
func prompt_words() -> String:
	return _prompt_text.text.to_lower() if _prompt_text.text != "" and _prompt_key.visible else ""


## The key a prompt is asking for, or nothing.
func prompt_key() -> String:
	return _prompt_key.key if _prompt_text.text != "" and _prompt_key.visible else ""


func set_prompt(key: String, text: String) -> void:
	if text == "" or (not Settings.get_value("show_hints") and key == ""):
		_prompt_text.text = ""
		return
	_prompt_key.visible = key != ""
	if key != "":
		_prompt_key.key = key
	_prompt_text.text = text.to_upper()


func show_message(text: String, seconds: float = 3.5) -> void:
	if text == "":
		return
	# Somebody is talking, or the last notice has only just come up: it waits its turn.
	if _spoken_left > 0.0 or (_message_timer > 0.0 and _shown_for < 1.8 and text != _message.text):
		if _waiting.size() > 2:
			_waiting.pop_front()
		if not _waiting.any(func(w: Array) -> bool: return w[0] == text):
			_waiting.append([text, seconds])
		return
	_message.text = text
	_message_timer = seconds
	_shown_for = 0.0


var _spoken_left := 0.0
var _waiting: Array = []          # [words, seconds] still to be put up
var _shown_for := 99.0

## Words somebody is saying out loud. A notice that comes in meanwhile waits its turn.
func show_line(text: String, seconds: float) -> void:
	_message.text = text
	_message_timer = seconds
	_spoken_left = seconds


func speaking() -> bool:
	return _spoken_left > 0.0


func words() -> String:
	return _message.text


func fired() -> void:
	_spread = 1.0
	_cyl_spin_target += TAU / float(maxi(_clip_size, 1))


func show_checkpoint() -> void:
	_cp_left = 3.0


func set_tonics(count: int, drinking: float) -> void:
	if count < _tonics:
		_drank = true
	_tonics = count
	_drinking = drinking


func hit_marker(killed: bool, head := false) -> void:
	_hit_head = head
	_hit_t = 0.0
	_hit_kill = killed


func show_title_card(kicker: String, title_text: String) -> void:
	for c in _title_card.get_children():
		c.queue_free()
	var k := UIKit.shadowed(UIKit.caps(kicker, 20, UIKit.BRASS, 10))
	k.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_card.add_child(k)
	var t := UIKit.shadowed(UIKit.title(title_text, 64, UIKit.BONE, 12), 0.9)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_card.add_child(t)
	var r := UIKit.rule(220, Color(UIKit.BRASS, 0.7), 1)
	r.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_title_card.add_child(r)
	_card_t = 0.0


# ------------------------------------------------------------ frame

## Everything on the HUD is laid out for 1080p and enlarged as one piece, so it reads from a sofa.
const HUD_SCALES := [1.0, 1.25, 1.5]
func _fit() -> void:
	var k: float = HUD_SCALES[clampi(int(Settings.get_value("hud_size")), 0, 2)]
	var full := get_viewport_rect().size
	if not is_equal_approx(scale.x, k) or not size.is_equal_approx(full / k):
		set_anchors_preset(Control.PRESET_TOP_LEFT)
		scale = Vector2(k, k)
		position = Vector2.ZERO
		size = full / k


func _process(delta: float) -> void:
	_fit()
	_t += delta
	_spread = move_toward(_spread, 0.0, delta * 5.0)
	_hit_t += delta
	_cp_left = maxf(0.0, _cp_left - delta)
	_hurt_flash = move_toward(_hurt_flash, 0.0, delta * 2.0)
	_health_ghost = move_toward(_health_ghost, _health, delta * (_health_max * 0.5) * (0.0 if _hurt_flash > 0.6 else 1.0))
	if _health_ghost < _health:
		_health_ghost = _health
	_boss_ghost = move_toward(_boss_ghost, _boss_value, delta * _boss_max * 0.35)
	if _boss_ghost < _boss_value:
		_boss_ghost = _boss_value
	_boss_alpha = move_toward(_boss_alpha, 1.0 if _boss_visible else 0.0, delta * 2.0)
	_boss_label.modulate.a = _boss_alpha
	if _reloading:
		_reload_t += delta
	_objective_flash = move_toward(_objective_flash, 0.0, delta * 0.5)
	_objective_kicker.add_theme_color_override("font_color", UIKit.BRASS.lerp(Color.WHITE, _objective_flash))
	_objective_box.position.x = 64 - 12.0 * pow(_objective_flash, 3.0)
	_objective_box.modulate.a = 1.0 if _objective_label.text != "" else 0.0
	var want_prompt := 1.0 if _prompt_text.text != "" else 0.0
	_prompt_row.modulate.a = move_toward(_prompt_row.modulate.a, want_prompt, delta * 6.0)
	if get_tree().paused:
		return                  # the voice is held, so the words are too
	if _spoken_left > 0.0:
		_spoken_left -= delta
		if _spoken_left <= 0.0:
			_shown_for = 99.0
	_shown_for += delta
	if not _waiting.is_empty() and _spoken_left <= 0.0 and (_message_timer <= 0.0 or _shown_for >= 1.8):
		var w: Array = _waiting.pop_front()
		show_message(w[0], w[1])
	if _message_timer > 0.0:
		_message_timer -= delta
		_message.modulate.a = move_toward(_message.modulate.a, 1.0, delta * 3.0)
	else:
		_message.modulate.a = move_toward(_message.modulate.a, 0.0, delta * 1.5)
	if _card_t >= 0.0:
		_card_t += delta
		_title_card.modulate.a = smoothstep(0.0, 1.0, _card_t) * (1.0 - smoothstep(4.0, 5.5, _card_t))
		if _card_t > 5.5:
			_card_t = -1.0
	_cyl_spin = lerpf(_cyl_spin, _cyl_spin_target, minf(1.0, delta * 14.0))
	var stam_need := 1.0 if _stamina < _stamina_max - 0.5 else 0.0
	_stamina_alpha = move_toward(_stamina_alpha, stam_need, delta * (6.0 if stam_need > _stamina_alpha else 1.8))
	var want_ch := 1.0
	var cs := get_tree().current_scene
	if cs and cs.get("player") and cs.get("player").get("hero"):
		want_ch = clampf(1.0 - float(cs.get("player").get("hero").get("ads")), 0.0, 1.0)
	_crosshair_alpha = move_toward(_crosshair_alpha, want_ch, delta * 12.0)
	queue_redraw()


func _draw() -> void:
	if only_words:
		return
	var s := size
	var c := s * 0.5
	# Crosshair: fades out smoothly during ADS so iron sights stay crisp.
	if _crosshair_alpha > 0.02:
		var gap := 7.0 + _spread * 12.0
		var col := Color(1, 1, 1, 0.85 * _crosshair_alpha)
		var shadow := Color(0, 0, 0, 0.45 * _crosshair_alpha)
		for d in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
			draw_line(c + d * gap + Vector2(1, 1), c + d * (gap + 7.0) + Vector2(1, 1), shadow, 2.0, true)
			draw_line(c + d * gap, c + d * (gap + 7.0), col, 1.6, true)
		draw_circle(c, 1.6, col)
	# Hit marker.
	if _hit_t < 0.3:
		var a := 1.0 - _hit_t / 0.3
		var hc := (Color(1.0, 0.45, 0.25, a) if _hit_kill else Color(1, 1, 1, a))
		var r0 := 9.0 + _hit_t * 20.0
		for d in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			var n: Vector2 = d.normalized()
			draw_line(c + n * r0, c + n * (r0 + (15.0 if _hit_head else 9.0)), hc, 3.4 if _hit_head else 2.2, true)

	if _cp_left > 0.0:
		var ca := clampf(minf(_cp_left, (3.0 - _cp_left) * 3.0), 0.0, 1.0)
		draw_string(UIKit.CONDENSED_BOLD, Vector2(s.x - 264.0, 62.0), "CHECKPOINT", HORIZONTAL_ALIGNMENT_RIGHT, 200, 22, Color(UIKit.BRASS, ca))
	# Vitality bar, bottom-left.
	var hx := 64.0
	var hy := s.y - 64.0
	var hw := 320.0
	var frac := _health / maxf(_health_max, 1.0)
	var ghost := _health_ghost / maxf(_health_max, 1.0)
	draw_rect(Rect2(hx, hy, hw, 6), Color(0, 0, 0, 0.45))
	draw_rect(Rect2(hx, hy, hw * ghost, 6), Color(0.95, 0.85, 0.7, 0.55))
	var hcol := Color(0.86, 0.80, 0.70).lerp(UIKit.EMBER, clampf(1.0 - frac * 1.6, 0.0, 1.0))
	if frac < 0.3:
		hcol = hcol.lerp(Color(1, 0.25, 0.15), 0.5 + 0.5 * sin(_t * 8.0))
	draw_rect(Rect2(hx, hy, hw * frac, 6), hcol.lerp(Color.WHITE, _hurt_flash * 0.6))
	for i in range(1, 10):
		draw_line(Vector2(hx + hw * i / 10.0, hy), Vector2(hx + hw * i / 10.0, hy + 6), Color(0, 0, 0, 0.5), 1.0)
	draw_string(UIKit.CONDENSED_BOLD, Vector2(hx + hw + 15, hy + 10), str(int(ceil(_health))), HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(0, 0, 0, 0.85))
	draw_string(UIKit.CONDENSED_BOLD, Vector2(hx + hw + 14, hy + 8), str(int(ceil(_health))), HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(UIKit.BONE, 0.95))
	# Tonics: one small bottle each, and a ring while Eli drinks.
	var hurt := _tonics > 0 and frac < 0.7 and _drinking <= 0.0
	var tk := Vector2(hx + hw + 74.0, hy - 11.0)
	_keycap(tk, "T", 0.95 if hurt else (0.7 if _tonics > 0 else 0.3), 0.5 + 0.5 * sin(_t * 5.0) if hurt else 0.0)
	for i in 3:
		_bottle(Vector2(tk.x + 40.0 + i * 24.0, tk.y - 2.0), i < _tonics)
	draw_string(UIKit.CONDENSED_BOLD, Vector2(tk.x, tk.y - 12.0), "TONIC", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(UIKit.PARCHMENT, 0.75 if _tonics > 0 else 0.35))
	if _drinking > 0.0:
		draw_arc(c, 34.0, -PI * 0.5, -PI * 0.5 + TAU * (1.0 - _drinking), 40, UIKit.BRASS, 4.0, true)
		draw_string(UIKit.CONDENSED_BOLD, Vector2(c.x - 100.0, c.y + 62.0), "DRINKING", HORIZONTAL_ALIGNMENT_CENTER, 200, 16, Color(UIKit.BRASS, 0.9))
	elif hurt and (frac < 0.4 or not _drank):
		# Said out loud in the middle of the screen until he has done it once, and whenever it is urgent.
		var pa := 0.8 + 0.2 * sin(_t * 5.0)
		var ty := s.y + (52.0 if _prompt_text.text != "" else 0.0)      # below whatever E would do
		draw_rect(Rect2(c.x - 100.0, ty - 336.0, 204.0, 44.0), Color(0.03, 0.025, 0.02, 0.62 * pa))
		_keycap(Vector2(c.x - 92.0, ty - 328.0), "T", pa, 0.6)
		draw_string(UIKit.CONDENSED_BOLD, Vector2(c.x - 53.0, ty - 307.0), "DRINK A TONIC", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(0, 0, 0, 0.7 * pa))
		draw_string(UIKit.CONDENSED_BOLD, Vector2(c.x - 54.0, ty - 308.0), "DRINK A TONIC", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(UIKit.BONE, pa))
	# Stamina bar: fades in only while sprinting/quickstepping or recovering.
	if _stamina_alpha > 0.02:
		var sf := clampf(_stamina / _stamina_max, 0.0, 1.0)
		var sy := hy + 12.0
		draw_rect(Rect2(hx, sy, hw * 0.72, 3), Color(0, 0, 0, 0.4 * _stamina_alpha))
		draw_rect(Rect2(hx, sy, hw * 0.72 * sf, 3), Color(UIKit.BRASS, 0.88 * _stamina_alpha))
	# Frontier key hint (subtle, bottom-left above vitality).
	if _frontier_hints and Settings.get_value("show_hints"):
		var hint := Color(UIKit.PARCHMENT, 0.55)
		if Pad.on:
			Pad.draw_button(self, Vector2(hx, hy - 49.0), "DL", 18.0, 0.7)
			draw_string(UIKit.CONDENSED_BOLD, Vector2(hx + 25.0, hy - 44.0), "HORSE", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, hint)
			Pad.draw_button(self, Vector2(hx + 78.0, hy - 49.0), "DR", 18.0, 0.7)
			draw_string(UIKit.CONDENSED_BOLD, Vector2(hx + 103.0, hy - 44.0), "MAP & JOURNAL", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, hint)
		else:
			draw_string(UIKit.CONDENSED_BOLD, Vector2(hx, hy - 44.0), "H  ·  HORSE     J  ·  MAP & JOURNAL", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, hint)

	# Minimal top-centre compass & brass objective waypoint when exploring frontier.
	if _waypoint_active or _frontier_hints:
		var cw := 360.0
		var cy := 44.0
		draw_line(Vector2(c.x - cw * 0.5, cy), Vector2(c.x + cw * 0.5, cy), Color(UIKit.PARCHMENT, 0.22), 1.0)
		# Forward vector in XZ for Godot yaw: (-sin(yaw), -cos(yaw)). atan2(dz, dx): N=-PI/2, E=0, S=PI/2, W=PI.
		var fwd_ang := atan2(-cos(_player_yaw), -sin(_player_yaw))
		var cards := [["N", -PI * 0.5], ["E", 0.0], ["S", PI * 0.5], ["W", PI]]
		for cd in cards:
			var da := wrapf(float(cd[1]) - fwd_ang, -PI, PI)
			if absf(da) < 1.25:
				var tx := c.x + (da / 1.25) * (cw * 0.48)
				draw_line(Vector2(tx, cy - 4), Vector2(tx, cy + 4), Color(UIKit.PARCHMENT, 0.45), 1.2)
				draw_string(UIKit.CONDENSED_BOLD, Vector2(tx - 10, cy - 10), String(cd[0]), HORIZONTAL_ALIGNMENT_CENTER, 20, 12, Color(UIKit.PARCHMENT, 0.6))
		# Side jobs under way: hollow pips, named when he faces one.
		for mk in side_marks:
			var sv := Vector2(mk[0].x - _player_pos.x, mk[0].z - _player_pos.z)
			var sa := wrapf(atan2(sv.y, sv.x) - fwd_ang, -PI, PI)
			if absf(sa) < 1.25:
				var sx := c.x + (sa / 1.25) * (cw * 0.48)
				draw_polyline(PackedVector2Array([Vector2(sx, cy - 5), Vector2(sx + 4.5, cy), Vector2(sx, cy + 5), Vector2(sx - 4.5, cy), Vector2(sx, cy - 5)]), Color(UIKit.PARCHMENT, 0.9), 1.5, true)
				if absf(sa) < 0.13:
					draw_string(UIKit.CONDENSED_BOLD, Vector2(c.x - 160, cy + 42), "%s · %d m" % [String(mk[1]).to_upper(), int(round(sv.length()))], HORIZONTAL_ALIGNMENT_CENTER, 320, 13, Color(UIKit.PARCHMENT, 0.85))
		if _waypoint_active:
			var dv := _waypoint - Vector2(_player_pos.x, _player_pos.z)
			var dist := dv.length()
			var wang := atan2(dv.y, dv.x)
			var da := wrapf(wang - fwd_ang, -PI, PI)
			var wx := c.x + clampf(da / 1.25, -1.0, 1.0) * (cw * 0.48)
			var pts := PackedVector2Array([Vector2(wx, cy - 7), Vector2(wx + 6, cy), Vector2(wx, cy + 7), Vector2(wx - 6, cy)])
			draw_colored_polygon(pts, UIKit.BRASS)
			var txt := "%s · %d m" % [_waypoint_label.to_upper(), int(round(dist))] if _waypoint_label != "" else "%d m" % int(round(dist))
			draw_string(UIKit.CONDENSED_BOLD, Vector2(c.x - 160, cy + 24), txt, HORIZONTAL_ALIGNMENT_CENTER, 320, 14, Color(UIKit.BRASS, 0.95))

	# Revolver cylinder, bottom-right.
	var cc := Vector2(s.x - 250.0, s.y - 62.0)
	var cr := 30.0
	draw_circle(cc, cr + 7, Color(0, 0, 0, 0.35))
	draw_arc(cc, cr + 7, 0, TAU, 48, Color(UIKit.BRASS, 0.45), 1.5, true)
	if _reloading:
		var a0 := _reload_t * 4.0
		draw_arc(cc, cr + 12, a0, a0 + PI * 0.7, 32, UIKit.BRASS, 2.5, true)
	for i in _clip_size:
		var ang := -PI * 0.5 + TAU * i / _clip_size + _cyl_spin
		var p := cc + Vector2(cos(ang), sin(ang)) * (cr - 11.0)
		if i < _drum.size() and _drum[i][0] == 1 or _drum.is_empty() and i < _clip:
			draw_circle(p, 7.5, Color(0.82, 0.66, 0.38))
			var kind: String = _drum[i][1] if i < _drum.size() else "belt"
			if kind == "belt":
				draw_circle(p, 3.2, Color(0.45, 0.32, 0.16))
			else:
				draw_circle(p, 5.4, Color(0.12, 0.08, 0.05))
				draw_circle(p, 4.4, Cartridges.INFO[kind].tint)
		else:
			draw_arc(p, 7.0, 0, TAU, 20, Color(1, 1, 1, 0.3), 1.4, true)
	draw_circle(cc, 4.0, Color(UIKit.BRASS, 0.6))
	draw_string(UIKit.CONDENSED_BOLD, Vector2(s.x - 198.0, s.y - 48.0), "%d" % _clip, HORIZONTAL_ALIGNMENT_LEFT, -1, 44, Color(0, 0, 0, 0.88))
	draw_string(UIKit.CONDENSED_BOLD, Vector2(s.x - 200.0, s.y - 50.0), "%d" % _clip, HORIZONTAL_ALIGNMENT_LEFT, -1, 44, UIKit.BONE if _clip > 1 else UIKit.EMBER)
	draw_string(UIKit.CONDENSED, Vector2(s.x - 163.0, s.y - 50.0), "/", HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(0, 0, 0, 0.75))
	draw_string(UIKit.CONDENSED, Vector2(s.x - 165.0, s.y - 52.0), "/", HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(1, 1, 1, 0.5))
	if _reloading:
		draw_string(UIKit.CONDENSED_BOLD, Vector2(s.x - 330.0, s.y - 112.0), "RELOADING", HORIZONTAL_ALIGNMENT_CENTER, 160, 15, Color(UIKit.BRASS, 0.6 + 0.4 * sin(_t * 9.0)))
	elif _clip == 0 and _reserve > 0:
		var empty := Color(UIKit.EMBER, 0.6 + 0.4 * sin(_t * 6.0))
		if Pad.on:
			Pad.draw_button(self, Vector2(s.x - 290.0, s.y - 117.0), "X", 20.0, empty.a)
		draw_string(UIKit.CONDENSED_BOLD, Vector2(s.x - 330.0, s.y - 112.0), "      RELOAD" if Pad.on else "R  ·  RELOAD", HORIZONTAL_ALIGNMENT_CENTER, 160, 15, empty)

	# Boss bar, bottom-centre: long hairline with ornamental ends.
	if _boss_alpha > 0.01:
		var bw := minf(s.x * 0.5, 900.0)
		var bx := c.x - bw * 0.5
		var by := s.y - 108.0
		var a := _boss_alpha
		var bf := _boss_value / _boss_max
		var bg := _boss_ghost / _boss_max
		draw_rect(Rect2(bx, by, bw, 8), Color(0, 0, 0, 0.55 * a))
		draw_rect(Rect2(bx, by, bw * bg, 8), Color(0.95, 0.80, 0.55, 0.6 * a))
		if _phase > 1:      # the bar itself burns once he has changed
			var heat := (0.16 if _phase == 2 else 0.30) * (0.75 + 0.25 * sin(_t * 7.0))
			for g in 4:
				draw_rect(Rect2(bx, by, bw * bf, 8).grow(2.0 + g * 3.0), Color(_phase_tint, heat * (1.0 - g * 0.25) * a))
		draw_rect(Rect2(bx, by, bw * bf, 8), Color(_phase_tint * (0.8 if _phase > 1 else 1.0), a))
		draw_rect(Rect2(bx, by, bw * bf, 2), Color(_phase_tint.lerp(Color(1.0, 0.8, 0.6), 0.5), 0.7 * a))
		for third in [0.33, 0.66]:      # where he changes
			draw_rect(Rect2(bx + bw * third - 1.0, by - 3, 2, 14), Color(UIKit.BRASS, 0.9 * a))
		draw_rect(Rect2(bx - 1, by - 1, bw + 2, 10), Color(UIKit.BRASS, 0.5 * a), false, 1.0)
		for side in [-1.0, 1.0]:
			var ex: float = c.x + side * (bw * 0.5 + 12.0)
			var pts := PackedVector2Array([Vector2(ex, by - 2), Vector2(ex + side * 8, by + 4), Vector2(ex, by + 10), Vector2(ex - side * 8, by + 4)])
			draw_colored_polygon(pts, Color(UIKit.BRASS, 0.85 * a))


## A key as it looks on the keyboard, so nobody has to guess what the letter means.
func _keycap(at: Vector2, letter: String, alpha: float, glow: float) -> void:
	var r := Rect2(at, Vector2(28, 28))
	if glow > 0.0:
		draw_rect(r.grow(3.0 + glow * 2.0), Color(UIKit.BRASS, 0.35 * glow))
	if Pad.on:
		Pad.draw_button(self, at + Vector2(0, 14), Pad.button_for(letter), 28.0, alpha)
		return
	draw_rect(r, Color(0.06, 0.05, 0.045, 0.8 * alpha))
	draw_rect(r, Color(UIKit.BRASS, alpha), false, 1.6)
	draw_string(UIKit.CONDENSED_BOLD, at + Vector2(0, 21), letter, HORIZONTAL_ALIGNMENT_CENTER, 28, 20, Color(UIKit.BONE, alpha))


## Wren's bitters: shoulders, neck, cork and a paper label.
func _bottle(at: Vector2, full: bool) -> void:
	var pts := PackedVector2Array([Vector2(5, 0), Vector2(11, 0), Vector2(11, 8), Vector2(15, 13), Vector2(15, 31), Vector2(1, 31), Vector2(1, 13), Vector2(5, 8)])
	for i in pts.size():
		pts[i] += at
	if full:
		draw_colored_polygon(pts, Color(0.62, 0.30, 0.10, 0.95))
		draw_rect(Rect2(at + Vector2(1, 17), Vector2(14, 8)), Color(0.90, 0.82, 0.64, 0.95))
		draw_rect(Rect2(at + Vector2(5.5, -4), Vector2(5, 4)), Color(0.72, 0.55, 0.36, 0.95))
		draw_line(at + Vector2(3.5, 14), at + Vector2(3.5, 29), Color(1, 0.8, 0.5, 0.55), 1.2)
	pts.append(pts[0])
	draw_polyline(pts, Color(UIKit.BRASS, 0.85) if full else Color(1, 1, 1, 0.22), 1.3, true)
