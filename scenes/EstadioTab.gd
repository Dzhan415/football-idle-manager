# scripts/EstadioTab.gd
extends PanelContainer

@onready var edificios_container: VBoxContainer = $VBoxContainer

func _ready() -> void:
	GameManager.fichas_actualizadas.connect(func(_x): _actualizar_botones())
	GameManager.tokens_actualizados.connect(func(_t): _actualizar_botones())
	GameManager.estadio_mejorado.connect(func(_e, _n): _construir_edificios())
	_construir_edificios()

func _construir_edificios() -> void:
	for child in edificios_container.get_children():
		child.queue_free()

	_tarjeta_fichas("res://assets/images/icons_gradas.png", "Gradas", GameManager.gradas_nivel,
		GameManager.gradas_nivel * GameManager.BONUS_GRADAS,
		GameManager.coste_gradas(), "gradas")

	_tarjeta_fichas("res://assets/images/icons_tienda.png", "Tienda", GameManager.tienda_nivel,
		GameManager.tienda_nivel * GameManager.BONUS_TIENDA,
		GameManager.coste_tienda(), "tienda")

	_tarjeta_fichas("res://assets/images/icons_cafeteria.png", "Cafetería", GameManager.cafeteria_nivel,
		GameManager.cafeteria_nivel * GameManager.BONUS_CAFETERIA,
		GameManager.coste_cafeteria(), "cafeteria")

	_tarjeta_fichas("res://assets/images/icons_sala_prensa.png", "Sala de Prensa", GameManager.sala_prensa_nivel,
		GameManager.sala_prensa_nivel * GameManager.BONUS_SALA_PRENSA,
		GameManager.coste_sala_prensa(), "sala_prensa")

	_tarjeta_token("res://assets/images/icons_palco_vip.png", "Palco VIP",
		GameManager.palco_vip_desbloqueado,
		GameManager.palco_vip_nivel,
		GameManager.palco_vip_nivel * GameManager.BONUS_PALCO_VIP,
		GameManager.coste_palco_vip(),
		GameManager.COSTE_TOKEN_PALCO_VIP, "palco_vip")

	_tarjeta_token("res://assets/images/icons_academia.png", "Academia de Fútbol",
		GameManager.academia_desbloqueada,
		GameManager.academia_nivel,
		GameManager.academia_nivel * GameManager.BONUS_ACADEMIA,
		GameManager.coste_academia(),
		GameManager.COSTE_TOKEN_ACADEMIA, "academia")


func _crear_icono(ruta: String) -> TextureRect:
	var icon = TextureRect.new()
	icon.texture             = load(ruta)
	icon.custom_minimum_size = Vector2(40, 40)
	icon.stretch_mode        = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	# ── Sin esto, Godot ignora custom_minimum_size y muestra la imagen
	#    a su tamaño real (512x512), por eso se veía gigante ──────────────
	icon.expand_mode          = TextureRect.EXPAND_IGNORE_SIZE
	icon.size_flags_vertical  = Control.SIZE_SHRINK_CENTER
	return icon


func _tarjeta_fichas(icono_ruta: String, nombre: String, nivel: int, produccion: float, coste: int, id: String) -> void:
	var panel = PanelContainer.new()
	var hbox  = HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 10)

	# ── Icono propio en lugar de emoji ──────────────────────────────────────
	hbox.add_child(_crear_icono(icono_ruta))

	var vbox = VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var titulo = Label.new()
	titulo.text = "%s — Nv. %d" % [nombre, nivel]
	vbox.add_child(titulo)

	var info = Label.new()
	info.text = "+%.1f/s  |  💵 %s" % [produccion, _fmt(coste)]
	info.add_theme_color_override("font_color", Color(0.6, 0.9, 0.6))
	vbox.add_child(info)

	var btn = Button.new()
	btn.text                = "Mejorar"
	btn.custom_minimum_size = Vector2(110, 0)
	btn.disabled            = GameManager.fichas < coste
	btn.pressed.connect(_on_mejorar.bind(id))

	hbox.add_child(vbox)
	hbox.add_child(btn)
	panel.add_child(hbox)
	edificios_container.add_child(panel)


func _tarjeta_token(icono_ruta: String, nombre: String, desbloqueado: bool, nivel: int,
					produccion: float, coste_fichas: int,
					coste_tokens: int, id: String) -> void:
	var panel = PanelContainer.new()
	var hbox  = HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 10)

	# ── Icono propio en lugar de emoji ──────────────────────────────────────
	var icon = _crear_icono(icono_ruta)
	if not desbloqueado:
		icon.modulate = Color(0.6, 0.6, 0.6)  # atenuado mientras está bloqueado
	hbox.add_child(icon)

	var vbox = VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var titulo = Label.new()
	var btn    = Button.new()
	btn.custom_minimum_size = Vector2(130, 0)

	if desbloqueado:
		titulo.text = "%s — Nv. %d" % [nombre, nivel]
		var info = Label.new()
		info.text = "+%.1f/s  |  💵 %s" % [produccion, _fmt(coste_fichas)]
		info.add_theme_color_override("font_color", Color(0.6, 0.9, 0.6))
		vbox.add_child(titulo)
		vbox.add_child(info)
		btn.text     = "Mejorar"
		btn.disabled = GameManager.fichas < coste_fichas
		btn.pressed.connect(_on_mejorar.bind(id))
	else:
		titulo.text = "🔒 %s" % nombre
		titulo.add_theme_color_override("font_color", Color(0.7, 0.7, 0.7))
		vbox.add_child(titulo)

		var info_hbox = HBoxContainer.new()
		info_hbox.add_theme_constant_override("separation", 6)

		var info_lbl = Label.new()
		info_lbl.text = "Desbloquear: %d" % coste_tokens
		info_lbl.add_theme_color_override("font_color", Color(1.0, 0.85, 0.2))
		info_hbox.add_child(info_lbl)

		var coin_img = TextureRect.new()
		coin_img.texture             = load("res://assets/images/coin_gold.png")
		coin_img.custom_minimum_size = Vector2(22, 22)
		coin_img.stretch_mode        = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		info_hbox.add_child(coin_img)

		vbox.add_child(info_hbox)
		btn.text     = "Desbloquear"
		btn.disabled = GameManager.tokens < coste_tokens
		btn.pressed.connect(_on_desbloquear.bind(id))

	hbox.add_child(vbox)
	hbox.add_child(btn)
	panel.add_child(hbox)
	edificios_container.add_child(panel)


func _actualizar_botones() -> void:
	var costes_fichas = [
		GameManager.coste_gradas(), GameManager.coste_tienda(),
		GameManager.coste_cafeteria(), GameManager.coste_sala_prensa()
	]
	var extras = [
		{"desbloqueado": GameManager.palco_vip_desbloqueado, "coste": GameManager.coste_palco_vip()},
		{"desbloqueado": GameManager.academia_desbloqueada,  "coste": GameManager.coste_academia()},
	]
	var coste_tokens = [GameManager.COSTE_TOKEN_PALCO_VIP, GameManager.COSTE_TOKEN_ACADEMIA]

	var paneles = edificios_container.get_children()
	for i in min(paneles.size(), 6):
		# ── El botón ahora es el 3er hijo del hbox (icono, vbox, botón) ────────
		var btn = paneles[i].get_child(0).get_child(2)
		if not btn is Button:
			continue
		if i < 4:
			btn.disabled = GameManager.fichas < costes_fichas[i]
		else:
			var idx = i - 4
			if extras[idx]["desbloqueado"]:
				btn.disabled = GameManager.fichas < extras[idx]["coste"]
			else:
				btn.disabled = GameManager.tokens < coste_tokens[idx]


func _on_mejorar(id: String) -> void:
	match id:
		"gradas":      GameManager.mejorar_gradas()
		"tienda":      GameManager.mejorar_tienda()
		"cafeteria":   GameManager.mejorar_cafeteria()
		"sala_prensa": GameManager.mejorar_sala_prensa()
		"palco_vip":   GameManager.mejorar_palco_vip()
		"academia":    GameManager.mejorar_academia()

func _on_desbloquear(id: String) -> void:
	match id:
		"palco_vip": GameManager.desbloquear_palco_vip()
		"academia":  GameManager.desbloquear_academia()

func _fmt(n: float) -> String:
	if n >= 1_000_000.0:
		return "%.1fM" % (n / 1_000_000.0)
	elif n >= 1_000.0:
		return "%.1fK" % (n / 1_000.0)
	else:
		return str(int(n))
