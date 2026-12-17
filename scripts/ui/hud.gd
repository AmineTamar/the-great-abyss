extends Control
## Temporary combat HUD: XP bar and level, health bar, survival timer, kills, active enemies, optional FPS,
## aim mode, ability row (dash charges, Q, E, R with radial cooldowns), ultimate energy and active time, weapon
## slots with procedural icons and ranks, boss name/health/phase, the boss intro title, announcements, and a
## build overview toggled with Tab / controller Back. Screen space (on a CanvasLayer), so it ignores camera zoom.

@export var show_fps := true
@export var health_color := Color(0.3, 0.85, 0.45)
@export var low_health_color := Color(0.95, 0.3, 0.25)
@export var xp_color := Color(0.45, 0.7, 1.0)
@export var auto_aim_color := Color(0.4, 1.0, 0.72)
@export var manual_aim_color := Color(1.0, 0.82, 0.25)
@export var dash_color := Color(0.6, 0.85, 1.0)
@export var q_color := Color(1.0, 0.8, 0.3)
@export var e_color := Color(1.0, 0.55, 0.2)
@export var ult_color := Color(1.0, 0.92, 0.55)
@export var boss_color := Color(0.85, 0.2, 0.25)

var _time := 0.0

var session: CombatSession
var show_build := false


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"show_build"):
		show_build = not show_build
		get_viewport().set_input_as_handled()


func _draw() -> void:
	if session == null:
		return
	var font := ThemeDB.fallback_font
	var prog := session.progression
	var health := session.health
	# XP bar across the top, level badge.
	var xp_bar := Rect2(0, 0, size.x, 12)
	draw_rect(xp_bar, Color(0, 0, 0, 0.65))
	draw_rect(Rect2(xp_bar.position, Vector2(size.x * clampf(prog.xp / prog.xp_required(), 0.0, 1.0), xp_bar.size.y)), xp_color)
	draw_rect(Rect2(0, 12, size.x, 1), Color(1, 1, 1, 0.35))
	# Health bar, top left, level next to it.
	var bar := Rect2(20, 22, 260, 22)
	var ratio := health.current / health.max_health if health.max_health > 0.0 else 0.0
	draw_rect(bar, Color(0, 0, 0, 0.6))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * ratio, bar.size.y)), low_health_color if ratio <= 0.3 else health_color)
	draw_rect(bar, Color(1, 1, 1, 0.8), false, 1.0)
	draw_string(font, bar.position + Vector2(0, 16), "HP %d / %d" % [ceili(health.current), roundi(health.max_health)],
		HORIZONTAL_ALIGNMENT_CENTER, bar.size.x, 15, Color.WHITE)
	_outlined(font, Vector2(294, 42), "LV %d" % prog.level, 22, Color(1.0, 0.85, 0.35))
	# Survival timer, top centre.
	var t := int(session.elapsed)
	_outlined(font, Vector2(0, 50), "%02d:%02d" % [floori(t / 60.0), t % 60], 30, Color.WHITE, size.x)
	# Counters, top right.
	var lines := ["Kills  %d" % session.kills, "Enemies  %d" % session.spawner.active.size()]
	if show_fps:
		lines.append("FPS  %d" % Engine.get_frames_per_second())
	for i in lines.size():
		draw_string(font, Vector2(size.x - 220, 36 + i * 22), lines[i], HORIZONTAL_ALIGNMENT_RIGHT, 200, 17, Color.WHITE)
	_draw_boss(font)
	if session.announcement_left > 0.0:
		var a := clampf(session.announcement_left / 0.5, 0.0, 1.0)
		_outlined(font, Vector2(0, size.y * 0.28), session.announcement, 34, Color(1.0, 0.9, 0.6, a), size.x)
	# Aim mode, bottom left above the dash indicator.
	var manual := int(session.player.get("aim_mode")) == 1
	var label := "MANUAL AIM  [C]" if manual else "AUTO AIM  [C]"
	var color := manual_aim_color if manual else auto_aim_color
	var badge := Rect2(20, size.y - 132, 160, 24)
	draw_rect(badge, Color(0, 0, 0, 0.6))
	draw_rect(badge, color, false, 2.0)
	draw_string(font, badge.position + Vector2(0, 17), label, HORIZONTAL_ALIGNMENT_CENTER, badge.size.x, 14, color)
	_draw_abilities(font, Vector2(20, size.y - 96))
	_draw_weapons(font)
	if show_build:
		_draw_build(font)
	else:
		draw_string(font, Vector2(size.x - 220, size.y - 20), "[Tab / Back] build", HORIZONTAL_ALIGNMENT_RIGHT, 200, 13, Color(1, 1, 1, 0.6))


func _outlined(font: Font, pos: Vector2, text: String, font_size: int, color: Color, width := -1.0) -> void:
	var align := HORIZONTAL_ALIGNMENT_CENTER if width > 0.0 else HORIZONTAL_ALIGNMENT_LEFT
	draw_string_outline(font, pos, text, align, width, font_size, 5, Color(0, 0, 0, color.a * 0.85))
	draw_string(font, pos, text, align, width, font_size, color)


func _draw_boss(font: Font) -> void:
	var boss := session.boss
	if session.boss_intro_left > 0.0:  # big name while it emerges
		var a := clampf(session.boss_intro_left / 0.6, 0.0, 1.0) * clampf((session.boss_intro_time - session.boss_intro_left) / 0.4, 0.0, 1.0)
		_outlined(font, Vector2(0, size.y * 0.3), "THE HOLLOW WARDEN", 58, Color(1.0, 0.75, 0.7, a), size.x)
		_outlined(font, Vector2(0, size.y * 0.3 + 34), "Guardian of the First Descent", 20, Color(0.85, 0.8, 0.9, a), size.x)
	if not is_instance_valid(boss) or boss.health.is_dead():
		return
	var phase := int(boss.get(&"phase"))
	var bar := Rect2(size.x / 2.0 - 360, 124, 720, 22)
	var ratio := clampf(boss.health.current / boss.health.max_health, 0.0, 1.0)
	if boss.is_spawning():
		ratio *= clampf(1.0 - boss.spawn_warning_left / 2.6, 0.0, 1.0)  # bar fills while it emerges
	var titles := ["THE HOLLOW WARDEN", "THE HOLLOW WARDEN  -  UNBOUND", "THE HOLLOW WARDEN  -  ENRAGED"]
	var title_color := Color(1.0, 0.8, 0.8) if phase == 1 else Color(1.0, 0.45, 0.4)
	_outlined(font, Vector2(0, 118), titles[clampi(phase - 1, 0, 2)], 20, title_color, size.x)
	draw_rect(bar.grow(3.0), Color(0, 0, 0, 0.85))
	var fill := boss_color.lerp(Color(1.0, 0.35, 0.2), 0.5 + 0.5 * sin(_time * 8.0)) if phase == 3 else boss_color
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * ratio, bar.size.y)), fill)
	for mark: float in [boss.get(&"phase_two_ratio"), boss.get(&"phase_three_ratio")]:
		draw_rect(Rect2(bar.position.x + bar.size.x * mark - 1.5, bar.position.y - 4, 3.0, bar.size.y + 8), Color(1, 1, 1, 0.75))
	draw_rect(bar, Color(1, 1, 1, 0.85), false, 1.5)
	draw_string(font, bar.position + Vector2(0, 17), "%d / %d" % [ceili(boss.health.current), roundi(boss.health.max_health)],
		HORIZONTAL_ALIGNMENT_CENTER, bar.size.x, 14, Color.WHITE)


## Ability row: Dash (charges), Q, E as square icons with a radial cooldown sweep; R shows the ultimate energy
## (filling ring, pulsing when ready) and, while active, the remaining time. An energy bar sits underneath.
func _draw_abilities(font: Font, origin: Vector2) -> void:
	var p := session.player
	var dash := p.get_node(^"Dash") as Dash
	var ult := session.ultimate
	var slot := 52.0
	var gap := 10.0
	var entries := [
		[&"dash", "SPACE", dash_color, dash.cooldown_left() / maxf(dash.effective_cooldown(), 0.01) if dash.charges < dash.max_charges else 0.0, dash.cooldown_left(), dash.charges, dash.max_charges],
		[&"q", "Q", q_color, session.detonation.cooldown_left() / session.detonation.effective_cooldown(), session.detonation.cooldown_left(), 0, 0],
		[&"e", "E", e_color, session.memory.cooldown_left() / session.memory.cooldown, session.memory.cooldown_left(), 0, 0],
	]
	for i in entries.size():
		var e: Array = entries[i]
		var r := Rect2(origin + Vector2(i * (slot + gap), 0), Vector2(slot, slot))
		var left: float = e[4]
		var ready: bool = left <= 0.0 or (int(e[6]) > 1 and int(e[5]) > 0)
		_slot(r, e[2], ready)
		UpgradeIcon.paint(self, e[0], r.grow(-6.0), e[2] if ready else Color(e[2], 0.45))
		if float(e[3]) > 0.0:
			_sweep(r, clampf(float(e[3]), 0.0, 1.0))
			if not ready:
				_outlined(font, r.position + Vector2(0, 32), "%.1f" % left, 17, Color.WHITE, slot)
		if int(e[6]) > 1:  # dash charges as pips
			for k in int(e[6]):
				draw_rect(Rect2(r.end.x - 9 - k * 9, r.position.y + 4, 6, 6), e[2] if k < int(e[5]) else Color(1, 1, 1, 0.25))
		draw_string(font, Vector2(r.position.x, r.end.y + 14), e[1], HORIZONTAL_ALIGNMENT_CENTER, slot, 12, Color(1, 1, 1, 0.75))
	# Ultimate (R): larger slot with an energy ring.
	var ur := Rect2(origin + Vector2(3 * (slot + gap), -8), Vector2(slot + 16, slot + 16))
	var ratio := ult.energy / ult.max_energy
	var c := ur.get_center()
	var rad := ur.size.x / 2.0
	draw_circle(c, rad, Color(0, 0, 0, 0.65))
	if ult.is_active():
		var a := ult.active_left / ult.total_duration()
		draw_circle(c, rad, Color(ult_color, 0.25 + 0.15 * sin(_time * 12.0)))
		draw_arc(c, rad - 3.0, -PI / 2.0, -PI / 2.0 + TAU * a, 40, Color.WHITE, 5.0)
		UpgradeIcon.paint(self, &"r", ur.grow(-12.0), Color.WHITE)
		_outlined(font, c + Vector2(-60, rad + 16), "DAWN %.1fs" % ult.active_left, 14, ult_color, 120)
	else:
		var ready := ult.is_ready()
		var pulse := 0.5 + 0.5 * sin(_time * 6.0)
		if ready:
			draw_circle(c, rad + 4.0 + 3.0 * pulse, Color(ult_color, 0.25 + 0.2 * pulse))
		draw_arc(c, rad - 3.0, -PI / 2.0, -PI / 2.0 + TAU * ratio, 40, ult_color if ready else Color(ult_color, 0.7), 5.0)
		UpgradeIcon.paint(self, &"r", ur.grow(-12.0), ult_color if ready else Color(ult_color, 0.4))
		_outlined(font, c + Vector2(-60, rad + 16), "R  READY" if ready else "R  %d%%" % floori(ratio * 100.0), 13,
			ult_color if ready else Color(1, 1, 1, 0.75), 120)


func _slot(r: Rect2, color: Color, ready: bool) -> void:
	draw_rect(r, Color(0, 0, 0, 0.62))
	draw_rect(r, color if ready else Color(color, 0.35), false, 2.0 if ready else 1.0)


## Darkens the unrecharged part of a slot as a clockwise pie (fraction = cooldown remaining).
func _sweep(r: Rect2, fraction: float) -> void:
	var c := r.get_center()
	var pts := PackedVector2Array([c])
	var steps := 24
	for i in steps + 1:
		var ang := -PI / 2.0 + TAU * (1.0 - fraction) + TAU * fraction * i / steps
		var d := Vector2.RIGHT.rotated(ang)
		var k := 1.0 / maxf(absf(d.x), absf(d.y))  # project onto the square
		pts.append(c + d * k * r.size.x / 2.0)
	draw_colored_polygon(pts, Color(0, 0, 0, 0.55))


## Five weapon slots, bottom centre: symbol, colour and rank pips.
func _draw_weapons(_font: Font) -> void:
	var prog := session.progression
	var slot := 50.0
	var gap := 8.0
	var x0 := size.x / 2.0 - (Upgrades.MAX_WEAPONS * slot + (Upgrades.MAX_WEAPONS - 1) * gap) / 2.0
	for i in Upgrades.MAX_WEAPONS:
		var r := Rect2(x0 + i * (slot + gap), size.y - slot - 22, slot, slot)
		draw_rect(r, Color(0, 0, 0, 0.6))
		if i >= prog.weapons.size():
			draw_rect(r, Color(1, 1, 1, 0.25), false, 1.0)
			continue
		var id := prog.weapons[i]
		var color := Upgrades.color(id)
		draw_rect(r, color, false, 2.0)
		UpgradeIcon.paint(self, id, r.grow(-5.0), color)
		for k in Upgrades.MAX_WEAPON_RANK:
			var pip := Rect2(r.position.x + 5 + k * 8.5, r.end.y + 5, 6, 6)
			draw_rect(pip, color if k < prog.rank(id) else Color(1, 1, 1, 0.2))


func _draw_build(font: Font) -> void:
	var prog := session.progression
	var stats := session.stats
	var lines := PackedStringArray(["BUILD   (rerolls %d)" % prog.rerolls, "", "Weapons"])
	for id in prog.weapons:
		lines.append("  %s  rank %d" % [Upgrades.display_name(id), prog.rank(id)])
	lines.append("")
	lines.append("Passives")
	var any := false
	for id: StringName in Upgrades.PASSIVES:
		if prog.rank(id) > 0:
			any = true
			lines.append("  %s  %d / %d" % [Upgrades.display_name(id), prog.rank(id), Upgrades.max_rank(id)])
	if not any:
		lines.append("  none yet")
	lines.append("")
	lines.append("Damage x%.2f   Attack speed x%.2f" % [stats.damage_mult, stats.attack_speed])
	lines.append("Projectiles +%d   Pierce +%d   Area x%.2f" % [stats.extra_projectiles, stats.extra_pierce, stats.area_mult])
	lines.append("Crit %d%%   Move x%.2f   Regen %.2f/s" % [roundi(stats.crit_chance * 100.0), stats.move_mult, stats.regen_per_second])
	lines.append("Pickup x%.2f   XP x%.2f   Dash CD x%.2f" % [stats.pickup_mult, stats.xp_mult, stats.dash_cooldown_mult])
	var panel := Rect2(size.x - 380, 110, 360, 24 + lines.size() * 19)
	draw_rect(panel, Color(0.03, 0.03, 0.07, 0.85))
	draw_rect(panel, Color(1, 1, 1, 0.4), false, 1.0)
	for i in lines.size():
		draw_string(font, panel.position + Vector2(14, 26 + i * 19), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE)
