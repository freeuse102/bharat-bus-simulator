extends CanvasLayer
## Celebratory end-of-trip summary overlay at Jaipur Pink City ISBT.

signal restart_requested()
signal free_roam_requested()
signal menu_requested()

func show_summary(s: Dictionary) -> void:
	layer = 10
	var bg := ColorRect.new()
	bg.color = Color(0.03, 0.05, 0.09, 0.78)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var panel := PanelContainer.new()
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -280
	panel.offset_right = 280
	panel.offset_top = -225
	panel.offset_bottom = 225
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.13, 0.22, 0.96)
	sb.border_color = Color(0.96, 0.72, 0.20)
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(18)
	panel.add_theme_stylebox_override("panel", sb)
	add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(vb)

	var title := Label.new()
	title.text = "JAIPUR PINK CITY REACHED!"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", Color(1.0, 0.84, 0.30))
	vb.add_child(title)

	var sub := Label.new()
	sub.text = str(s["bus_name"])
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 16)
	sub.add_theme_color_override("font_color", Color(0.75, 0.88, 1.0))
	vb.add_child(sub)

	var mins := int(float(s["time_sec"]) / 60.0)
	var secs := int(float(s["time_sec"])) % 60
	var lines := [
		"Trip Time: %02d:%02d" % [mins, secs],
		"Sawari Carried: %d  (Roadside Pickups: %d)" % [int(s["passengers_carried"]), int(s["roadside_pickups"])],
		"Dhaba Break: %s (+₹%d)" % ["YES" if bool(s["dhaba_done"]) else "Skipped", int(s["dhaba_bonus"])],
		"On-Time Bonus: +₹%d  |  Smooth Bonus: +₹%d" % [int(s["on_time_bonus"]), int(s["smooth_bonus"])],
		"Fuel Spent: -₹%d  |  Collisions: %d" % [int(s["fuel_spent"]), int(s["collisions"])],
		"TOTAL EARNED: ₹%d   •   WALLET: ₹%d" % [int(s["total_earned"]), int(s["wallet"])],
	]
	for idx in range(lines.size()):
		var l := Label.new()
		l.text = lines[idx]
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_font_size_override("font_size", 18 if idx == lines.size() - 1 else 15)
		l.add_theme_color_override("font_color", Color(0.45, 1.0, 0.62) if idx == lines.size() - 1 else Color(0.95, 0.94, 0.90))
		vb.add_child(l)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	vb.add_child(row)

	for def in [["NEW TRIP", "restart"], ["FREE ROAM", "roam"], ["BUS MENU", "menu"]]:
		var b := Button.new()
		b.text = def[0]
		b.custom_minimum_size = Vector2(142, 48)
		var bs := StyleBoxFlat.new()
		bs.bg_color = Color(0.14, 0.44, 0.24) if def[1] == "restart" else Color(0.16, 0.24, 0.36)
		bs.border_color = Color(0.96, 0.72, 0.20)
		bs.set_border_width_all(2)
		bs.set_corner_radius_all(10)
		b.add_theme_stylebox_override("normal", bs)
		b.add_theme_font_size_override("font_size", 15)
		var act: String = def[1]
		b.pressed.connect(func():
			queue_free()
			if act == "restart":
				restart_requested.emit()
			elif act == "roam":
				free_roam_requested.emit()
			else:
				menu_requested.emit()
		)
		row.add_child(b)
