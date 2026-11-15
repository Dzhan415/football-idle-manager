# scripts/MercadoTab.gd
extends PanelContainer

@onready var vbox               : VBoxContainer = $VBoxContainer
@onready var overall_label      : Label        = $VBoxContainer/OverallLabel
@onready var rotacion_label     : Label        = $VBoxContainer/RotacionLabel
@onready var jugadores_container: VBoxContainer = $VBoxContainer/JugadoresContainer
# LOCALIZACIÓN — el título "MERCADO PREMIUM" ya no vive fijo en el .tscn:
# lo pone _aplicar_textos_estaticos() con tr().
@onready var premium_titulo     : Label        = $VBoxContainer/PremiumTitulo
@onready var premium_container  : VBoxContainer = $VBoxContainer/PremiumContainer

# Aviso informativo de tope (Mercado al máximo / overall al tope). Texto y
# condiciones en GameManager.aviso_tope_overall(); oculto si no hay aviso.
var aviso_label: Label

# Las tarjetas se reconstruyen enteras. Antes, un solo "Fichar" disparaba 2-3
# reconstrucciones (mercado_actualizado + overall_actualizado + ...) aunque la
# pestaña estuviera oculta. Ahora: se anota que hay cambios, se reconstruye UNA
# vez por frame y solo si la pestaña se ve (si no, al volver a mostrarla).
var _ui_sucia: bool = false
var _ui_diferida: bool = false

var jugadores_botones: Array = []  # [{ "boton": Button, "precio": int }]
var premium_botones: Array   = []  # [{ "boton": Button, "precio_tokens": int, "precio_fichas": int }]

# Tamaño estándar de los iconos de token en esta pestaña (mismo criterio
# que el icono de "Desbloquear" en EstadioTab, para que no varíe según
# el sitio en el que se use).
const TAMANO_ICONO_TOKEN: Vector2 = Vector2(Ui.ICONO_TOKEN, Ui.ICONO_TOKEN)

# ── Rotación forzada ─────────────────────────────────────────────────────────
var rotacion_premium_label: Label
var boton_rotar_normal: Button
var costo_rotar_normal_lbl: Label
var boton_rotar_premium: Button
var costo_rotar_premium_lbl: Label
var fila_hueco_premium: Control
var boton_hueco_premium: Button
var dialogo_confirmar: ConfirmationDialog
var mercado_a_rotar: String = ""  # "normal" | "premium" | "hueco"

func _ready() -> void:
	# Esta pestaña no tenía scroll: con botones de tamaño táctil el Mercado
	# Premium quedaba cortado. Se reubica el VBox de la escena en margen + scroll.
	Ui.mover_a_scroll(vbox, self)
	vbox.add_theme_constant_override("separation", Ui.SEPARACION)
	visibility_changed.connect(_on_visibilidad_cambiada)

	# El texto de overall_label es ahora más largo que antes (apunta a
	# Plantilla en vez de repetir el desglose) — autowrap evita que se
	# corte o se salga del ancho fijo que ya tenía el Label en la escena.
	overall_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	rotacion_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	premium_titulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	aviso_label = Label.new()
	aviso_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	aviso_label.add_theme_font_size_override("font_size", Ui.FUENTE_PEQUENA)
	aviso_label.add_theme_color_override("font_color", Color(1.0, 0.84, 0.0))
	aviso_label.visible = false
	vbox.add_child(aviso_label)
	vbox.move_child(aviso_label, overall_label.get_index() + 1)

	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.0, 0.0, 0.0, 0.6)
	style.set_corner_radius_all(8)
	style.content_margin_left   = 0
	style.content_margin_right  = 0
	style.content_margin_top    = 0
	style.content_margin_bottom = 0
	add_theme_stylebox_override("panel", style)

	GameManager.mercado_actualizado.connect(_actualizar_ui)
	GameManager.mercado_premium_actualizado.connect(_actualizar_ui)
	GameManager.overall_actualizado.connect(_on_overall_actualizado)
	GameManager.fichas_actualizadas.connect(_on_fichas_actualizadas)
	GameManager.tokens_actualizados.connect(_on_tokens_actualizados)
	# Al acabar la temporada puede cambiar la condición de prestigio del aviso.
	GameManager.temporada_finalizada.connect(func(_p, _t, _f, _k, _r): _actualizar_aviso_tope())
	# LOCALIZACIÓN — cambio de idioma en caliente.
	GameManager.idioma_cambiado.connect(func(_i): _aplicar_textos_estaticos())

	_construir_ui_rotacion_forzada()

	# Va DESPUÉS de _construir_ui_rotacion_forzada(): necesita que ya existan
	# los botones de rotación y rotacion_premium_label. Esta llamada sustituye
	# a la antigua "_actualizar_ui()" de aquí, que ahora se hace al final de
	# _aplicar_textos_estaticos().
	_aplicar_textos_estaticos()

	var timer := Timer.new()
	timer.wait_time = 1.0
	timer.autostart = true
	timer.timeout.connect(_actualizar_cuenta_atras)
	add_child(timer)


# LOCALIZACIÓN — Repinta solo lo estático (título premium y botones de
# rotar) y llama a _actualizar_ui() al final, que repinta lo dinámico:
# overall, aviso, cuenta atrás de los dos mercados y las dos listas de
# tarjetas (que se reconstruyen enteras).
func _aplicar_textos_estaticos() -> void:
	premium_titulo.text        = tr("MERCADO_PREMIUM_TITULO")
	boton_rotar_normal.text    = tr("MERCADO_BOTON_ROTAR")
	boton_rotar_premium.text   = tr("MERCADO_BOTON_ROTAR")
	boton_hueco_premium.text   = tr("MERCADO_HUECO_BOTON")
	_actualizar_ui()

func _on_overall_actualizado(_nuevo: int) -> void:
	_actualizar_ui()

# Las fichas también se gastan en el Mercado Premium ahora (coste dual),
# así que este callback tiene que refrescar los botones de los DOS
# mercados, no solo el normal como antes.
func _on_fichas_actualizadas(_cantidad: float) -> void:
	_actualizar_estado_botones_normal()
	_actualizar_estado_botones_premium()

func _on_tokens_actualizados(_cantidad: int) -> void:
	_actualizar_estado_botones_premium()
	_actualizar_botones_rotacion_forzada()

func _actualizar_estado_botones_normal() -> void:
	for item in jugadores_botones:
		item["boton"].disabled = GameManager.fichas < item["precio"]

func _actualizar_estado_botones_premium() -> void:
	for item in premium_botones:
		item["boton"].disabled = (
			GameManager.tokens < item["precio_tokens"]
			or GameManager.fichas < item["precio_fichas"]
		)

func _actualizar_aviso_tope() -> void:
	var aviso: String  = GameManager.aviso_tope_overall()
	aviso_label.text    = aviso
	aviso_label.visible = aviso != ""

func _actualizar_ui() -> void:
	_ui_sucia = true
	if not is_visible_in_tree() or _ui_diferida:
		return
	_ui_diferida = true
	_reconstruir_ui.call_deferred()


func _on_visibilidad_cambiada() -> void:
	if is_visible_in_tree() and _ui_sucia and not _ui_diferida:
		_ui_diferida = true
		_reconstruir_ui.call_deferred()


func _reconstruir_ui() -> void:
	_ui_diferida = false
	if not _ui_sucia or not is_visible_in_tree():
		return
	_ui_sucia = false
	# Bloque post-v0.7.0 — este texto llevaba un desglose manual
	# "(X + Entrenador)" que se quedó desactualizado al añadir el bono de
	# Entrenamiento de Plantilla (el número ya lo incluía, pero el texto
	# no). En vez de mantener DOS sitios con el mismo desglose (aquí y en
	# Plantilla) y arriesgarnos a que se desincronicen otra vez, Mercado
	# muestra solo lo que de verdad usa su propia lógica de precios
	# (overall_equipo) y apunta a Plantilla para el desglose completo.
	overall_label.text = tr("MERCADO_OVERALL_RESUMEN").format({
		"equipo":     GameManager.overall_equipo,
		"equipo_max": GameManager._tope_overall_equipo_actual(),
		"total":      GameManager.overall_total()
	})
	_actualizar_aviso_tope()
	_actualizar_cuenta_atras()
	_construir_tarjetas()
	_construir_tarjetas_premium()

# Icono de token reutilizable en toda la pestaña. SIEMPRE con
# expand_mode = EXPAND_IGNORE_SIZE — sin esto, el nodo ignora
# custom_minimum_size y se dibuja al tamaño nativo de coin_gold.png
# (mucho más grande de lo que se ve bien aquí).
func _crear_icono_token(tamano: Vector2 = TAMANO_ICONO_TOKEN) -> TextureRect:
	var icon = TextureRect.new()
	icon.texture             = load("res://assets/images/coin_gold.png")
	icon.custom_minimum_size = tamano
	icon.stretch_mode        = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.expand_mode         = TextureRect.EXPAND_IGNORE_SIZE
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return icon

# ─────────────────────────────────────────────────────────────────────────
#  Construcción de la UI de rotación forzada (botones + popup)
# ─────────────────────────────────────────────────────────────────────────
func _construir_ui_rotacion_forzada() -> void:
	# ── Fila para el Mercado normal (se inserta justo debajo de RotacionLabel) ──
	var fila_normal := _crear_fila_rotacion()
	boton_rotar_normal    = fila_normal["boton"]
	costo_rotar_normal_lbl = fila_normal["costo_lbl"]
	boton_rotar_normal.pressed.connect(_on_boton_rotar_normal_pressed)
	vbox.add_child(fila_normal["fila"])
	vbox.move_child(fila_normal["fila"], rotacion_label.get_index() + 1)

	# ── Label de cuenta atrás del Premium (no existía antes) ────────────────
	rotacion_premium_label = Label.new()
	rotacion_premium_label.add_theme_color_override("font_color", Color(1, 1, 1, 0.85))
	vbox.add_child(rotacion_premium_label)
	vbox.move_child(rotacion_premium_label, premium_container.get_index())

	# ── Fila para el Mercado Premium (justo debajo de su label de cuenta atrás) ──
	var fila_premium := _crear_fila_rotacion()
	boton_rotar_premium    = fila_premium["boton"]
	costo_rotar_premium_lbl = fila_premium["costo_lbl"]
	boton_rotar_premium.pressed.connect(_on_boton_rotar_premium_pressed)
	vbox.add_child(fila_premium["fila"])
	vbox.move_child(fila_premium["fila"], rotacion_premium_label.get_index() + 1)

	# ── Fila "Hueco extra" del Premium (justo debajo de la fila de rotar) ──
	# Compra única: se oculta sola cuando ya está comprado (ver
	# _actualizar_botones_rotacion_forzada). El texto lo pone
	# _aplicar_textos_estaticos().
	var fila_hueco := _crear_fila_rotacion()
	fila_hueco_premium  = fila_hueco["fila"]
	boton_hueco_premium = fila_hueco["boton"]
	boton_hueco_premium.custom_minimum_size = Vector2(Ui.ANCHO_BOTON_MEDIO, 0)
	fila_hueco["costo_lbl"].text = str(GameManager.COSTE_TOKEN_HUECO_PREMIUM)
	boton_hueco_premium.pressed.connect(_on_boton_hueco_premium_pressed)
	vbox.add_child(fila_hueco_premium)
	vbox.move_child(fila_hueco_premium, fila_premium["fila"].get_index() + 1)

	# ── Popup de confirmación compartido por los dos botones ────────────────
	dialogo_confirmar = ConfirmationDialog.new()
	dialogo_confirmar.confirmed.connect(_on_confirmar_rotacion)
	add_child(dialogo_confirmar)

# Crea una fila reutilizable: [icono token] [coste] [botón "Rotar ahora"]
# Mismo patrón visual que los botones de Palco VIP / Academia.
# El texto del botón lo pone _aplicar_textos_estaticos().
func _crear_fila_rotacion() -> Dictionary:
	var fila = HBoxContainer.new()
	fila.add_theme_constant_override("separation", 6)
	fila.alignment = BoxContainer.ALIGNMENT_END

	fila.add_child(_crear_icono_token())

	var costo_lbl = Label.new()
	costo_lbl.add_theme_color_override("font_color", Color(1, 1, 1, 0.85))
	costo_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	fila.add_child(costo_lbl)

	var boton = Button.new()
	boton.theme_type_variation = &"BotonCompacto"
	boton.custom_minimum_size = Vector2(Ui.ANCHO_BOTON_MEDIO, 0)
	fila.add_child(boton)

	return {"fila": fila, "boton": boton, "costo_lbl": costo_lbl}

# El diálogo es modal, así que el idioma no puede cambiar con él abierto: su
# texto se compone aquí, al pulsar, con 2 claves unidas por "\n" (en vez de una
# sola clave con salto de línea dentro de la celda del CSV).
# El ancho del texto se calcula AL ABRIR, no al crear el diálogo: el _ready de
# esta pestaña corre antes que el de Main, cuando la escala aún no está aplicada
# y el viewport mide 720 en vez de ~523. reset_size() hace que se centre bien
# también la primera vez.
func _abrir_dialogo() -> void:
	Ui.preparar_dialogo_texto(dialogo_confirmar, get_viewport().get_visible_rect().size.x)
	dialogo_confirmar.reset_size()
	dialogo_confirmar.popup_centered()

func _on_boton_rotar_normal_pressed() -> void:
	mercado_a_rotar = "normal"
	var coste: int = GameManager.coste_rotacion_mercado()
	dialogo_confirmar.dialog_text = "%s\n%s" % [
		tr("MERCADO_ROTAR_PREGUNTA"),
		tr("MERCADO_ROTAR_COSTE").format({"n": coste})
	]
	_abrir_dialogo()

func _on_boton_rotar_premium_pressed() -> void:
	mercado_a_rotar = "premium"
	var coste: int = GameManager.coste_rotacion_mercado_premium()
	dialogo_confirmar.dialog_text = "%s\n%s" % [
		tr("MERCADO_ROTAR_PREGUNTA_PREMIUM"),
		tr("MERCADO_ROTAR_COSTE").format({"n": coste})
	]
	_abrir_dialogo()

func _on_boton_hueco_premium_pressed() -> void:
	mercado_a_rotar = "hueco"
	dialogo_confirmar.dialog_text = "%s\n%s" % [
		tr("MERCADO_HUECO_PREGUNTA"),
		tr("MERCADO_ROTAR_COSTE").format({"n": GameManager.COSTE_TOKEN_HUECO_PREMIUM})
	]
	_abrir_dialogo()

func _on_confirmar_rotacion() -> void:
	if mercado_a_rotar == "normal":
		GameManager.forzar_rotacion_mercado()
	elif mercado_a_rotar == "premium":
		GameManager.forzar_rotacion_mercado_premium()
	elif mercado_a_rotar == "hueco":
		GameManager.comprar_hueco_extra_premium()
	mercado_a_rotar = ""

# El coste baja con el tiempo aunque no cambien los tokens, así que
# recalculamos coste + estado "disabled" cada segundo, junto a la cuenta atrás.
func _actualizar_botones_rotacion_forzada() -> void:
	var coste_normal: int  = GameManager.coste_rotacion_mercado()
	var coste_premium: int = GameManager.coste_rotacion_mercado_premium()

	costo_rotar_normal_lbl.text  = str(coste_normal)
	costo_rotar_premium_lbl.text = str(coste_premium)

	boton_rotar_normal.disabled  = GameManager.tokens < coste_normal
	boton_rotar_premium.disabled = GameManager.tokens < coste_premium

	# Hueco extra: compra única, así que desaparece cuando ya está comprado.
	if is_instance_valid(fila_hueco_premium):
		fila_hueco_premium.visible    = not GameManager.hueco_extra_premium_comprado
		boton_hueco_premium.disabled  = GameManager.tokens < GameManager.COSTE_TOKEN_HUECO_PREMIUM

# "05h 32m 10s": h, m y s valen igual en los tres idiomas, así que el
# formato del tiempo no se traduce. Lo que sí se traduce es la frase que
# lo rodea ("Nueva oferta en: {tiempo}").
func _actualizar_cuenta_atras() -> void:
	var segundos = GameManager.segundos_para_rotacion()
	if segundos <= 0:
		rotacion_label.text = tr("MERCADO_ROTACION_DISPONIBLE")
		GameManager._verificar_rotacion_mercado()
	else:
		rotacion_label.text = tr("MERCADO_ROTACION_EN").format({"tiempo": Utilidades.formatear_hms(segundos)})

	var segundos_premium = GameManager.segundos_para_rotacion_premium()
	if segundos_premium <= 0:
		rotacion_premium_label.text = tr("MERCADO_PREMIUM_ROTACION_DISPONIBLE")
		GameManager._verificar_rotacion_mercado_premium()
	else:
		rotacion_premium_label.text = tr("MERCADO_PREMIUM_ROTACION_EN").format({"tiempo": Utilidades.formatear_hms(segundos_premium)})

	_actualizar_botones_rotacion_forzada()

# Envuelve una tarjeta (HBoxContainer) en un PanelContainer + MarginContainer,
# igual que hace EstadioTab con cada edificio. Sin esto, las tarjetas de
# Mercado quedaban sueltas dentro del VBoxContainer, sin recuadro ni
# separación visual — de ahí la sensación de "todo apretado".
func _envolver_tarjeta(tarjeta: HBoxContainer) -> PanelContainer:
	return Ui.envolver_tarjeta(tarjeta)

func _construir_tarjetas() -> void:
	for child in jugadores_container.get_children():
		child.queue_free()
	jugadores_botones.clear()

	if GameManager.mercado_jugadores.is_empty():
		var empty_container = VBoxContainer.new()
		empty_container.alignment             = BoxContainer.ALIGNMENT_CENTER
		empty_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		empty_container.add_theme_constant_override("separation", 16)

		var icon = TextureRect.new()
		icon.texture              = load("res://assets/images/ball.png")
		icon.custom_minimum_size  = Vector2(72, 72)
		icon.stretch_mode         = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.expand_mode          = TextureRect.EXPAND_IGNORE_SIZE
		icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		empty_container.add_child(icon)

		var lbl = Label.new()
		lbl.text = tr("MERCADO_VACIO_TITULO")
		lbl.add_theme_font_size_override("font_size", Ui.FUENTE_SUBTITULO)
		lbl.add_theme_color_override("font_color", Color(1, 1, 1, 0.9))
		lbl.horizontal_alignment  = HORIZONTAL_ALIGNMENT_CENTER
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		empty_container.add_child(lbl)

		var sub_lbl = Label.new()
		sub_lbl.text = tr("MERCADO_VACIO_SUBTITULO")
		sub_lbl.add_theme_font_size_override("font_size", Ui.FUENTE_PEQUENA)
		sub_lbl.add_theme_color_override("font_color", Ui.COLOR_TEXTO_SUAVE)
		sub_lbl.horizontal_alignment  = HORIZONTAL_ALIGNMENT_CENTER
		sub_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		empty_container.add_child(sub_lbl)

		jugadores_container.add_child(empty_container)
		return

	for i in GameManager.mercado_jugadores.size():
		var jugador = GameManager.mercado_jugadores[i]
		jugadores_container.add_child(_envolver_tarjeta(_crear_tarjeta(jugador, i)))

func _construir_tarjetas_premium() -> void:
	for child in premium_container.get_children():
		child.queue_free()
	premium_botones.clear()

	if GameManager.mercado_premium.is_empty():
		var lbl = Label.new()
		lbl.text                  = tr("MERCADO_PREMIUM_VACIO")
		lbl.add_theme_color_override("font_color", Ui.COLOR_TEXTO_SUAVE)
		lbl.horizontal_alignment  = HORIZONTAL_ALIGNMENT_CENTER
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		premium_container.add_child(lbl)
		return

	for i in GameManager.mercado_premium.size():
		var jugador = GameManager.mercado_premium[i]
		premium_container.add_child(_envolver_tarjeta(_crear_tarjeta_premium(jugador, i)))

func _crear_tarjeta_premium(jugador: Dictionary, indice: int) -> HBoxContainer:
	var tarjeta = HBoxContainer.new()
	tarjeta.add_theme_constant_override("separation", Ui.SEPARACION_FILA)
	tarjeta.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	# Nombre y rareza apilados (antes eran dos columnas y el nombre se cortaba).
	var columna_nombre := VBoxContainer.new()
	columna_nombre.add_theme_constant_override("separation", 0)
	columna_nombre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columna_nombre.size_flags_vertical   = Control.SIZE_SHRINK_CENTER
	tarjeta.add_child(columna_nombre)

	var nombre_lbl = Label.new()
	nombre_lbl.text                  = jugador["nombre"]
	nombre_lbl.clip_text             = true
	nombre_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	nombre_lbl.custom_minimum_size.x = 60
	columna_nombre.add_child(nombre_lbl)

	# Rareza (Bloque 4.75): color distinto según Normal/Destacado/Estrella,
	# para que se distinga de un vistazo sin tener que leer el texto.
	# El identificador ("Normal"/"Destacado"/"Estrella") se usa solo para
	# elegir el color; el texto que se MUESTRA lo traduce nombre_rareza().
	var rareza: String = jugador.get("rareza", "Normal")
	var rareza_lbl = Label.new()
	rareza_lbl.text = GameManager.nombre_rareza(rareza)
	rareza_lbl.add_theme_font_size_override("font_size", Ui.FUENTE_MINI)
	rareza_lbl.clip_text = true
	rareza_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	match rareza:
		"Estrella":
			rareza_lbl.add_theme_color_override("font_color", Color(1.0, 0.84, 0.0))
		"Destacado":
			rareza_lbl.add_theme_color_override("font_color", Color(0.4, 0.8, 1.0))
		_:
			rareza_lbl.add_theme_color_override("font_color", Ui.COLOR_TEXTO_SUAVE)
	columna_nombre.add_child(rareza_lbl)

	var overall_lbl = Label.new()
	overall_lbl.text = "OVR %d" % int(jugador["overall"])
	overall_lbl.add_theme_color_override("font_color", Color(1.0, 0.84, 0.0))
	overall_lbl.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	overall_lbl.size_flags_vertical   = Control.SIZE_SHRINK_CENTER
	tarjeta.add_child(overall_lbl)

	# Precio dual: tokens arriba, fichas debajo. Centrado verticalmente
	# respecto al resto de la fila (antes se quedaba pegado arriba).
	var precio_container = VBoxContainer.new()
	precio_container.add_theme_constant_override("separation", 2)
	precio_container.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	precio_container.size_flags_vertical   = Control.SIZE_SHRINK_CENTER

	var fila_tokens = HBoxContainer.new()
	fila_tokens.add_theme_constant_override("separation", 4)
	fila_tokens.alignment = BoxContainer.ALIGNMENT_CENTER
	fila_tokens.add_child(_crear_icono_token(Vector2(Ui.ICONO_TOKEN_PEQUENO, Ui.ICONO_TOKEN_PEQUENO)))

	var precio_tokens_lbl = Label.new()
	precio_tokens_lbl.text = str(int(jugador["precio_tokens"]))
	precio_tokens_lbl.add_theme_font_size_override("font_size", Ui.FUENTE_PEQUENA)
	fila_tokens.add_child(precio_tokens_lbl)
	precio_container.add_child(fila_tokens)

	var precio_fichas_lbl = Label.new()
	precio_fichas_lbl.text = "💵 %s" % Utilidades.formatear_numero(jugador["precio_fichas"])
	precio_fichas_lbl.add_theme_font_size_override("font_size", Ui.FUENTE_PEQUENA)
	precio_fichas_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	precio_container.add_child(precio_fichas_lbl)

	tarjeta.add_child(precio_container)

	var boton = Button.new()
	boton.text     = tr("MERCADO_BOTON_FICHAR")
	boton.disabled = (
		GameManager.tokens < jugador["precio_tokens"]
		or GameManager.fichas < jugador["precio_fichas"]
	)
	boton.custom_minimum_size     = Vector2(Ui.ANCHO_BOTON_CORTO, 0)
	boton.size_flags_horizontal   = Control.SIZE_SHRINK_END
	boton.size_flags_vertical     = Control.SIZE_SHRINK_CENTER
	boton.pressed.connect(_on_fichar_premium_pressed.bind(indice))
	tarjeta.add_child(boton)

	premium_botones.append({
		"boton": boton,
		"precio_tokens": int(jugador["precio_tokens"]),
		"precio_fichas": int(jugador["precio_fichas"])
	})

	return tarjeta

func _on_fichar_premium_pressed(indice: int) -> void:
	GameManager.fichar_jugador_premium(indice)

func _crear_tarjeta(jugador: Dictionary, indice: int) -> HBoxContainer:
	var tarjeta = HBoxContainer.new()
	tarjeta.add_theme_constant_override("separation", Ui.SEPARACION_FILA)
	tarjeta.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var nombre_lbl = Label.new()
	nombre_lbl.text                  = jugador["nombre"]
	nombre_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nombre_lbl.size_flags_vertical   = Control.SIZE_SHRINK_CENTER
	nombre_lbl.clip_text             = true
	nombre_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	nombre_lbl.custom_minimum_size.x = 60
	tarjeta.add_child(nombre_lbl)

	var overall_lbl = Label.new()
	overall_lbl.text = "OVR %d" % int(jugador["overall"])
	if jugador["overall"] > GameManager.overall_equipo:
		overall_lbl.add_theme_color_override("font_color", Color(0.3, 1.0, 0.3))
	elif jugador["overall"] == GameManager.overall_equipo:
		overall_lbl.add_theme_color_override("font_color", Color(1.0, 1.0, 0.4))
	else:
		overall_lbl.add_theme_color_override("font_color", Color(1.0, 0.45, 0.45))
	overall_lbl.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	overall_lbl.size_flags_vertical   = Control.SIZE_SHRINK_CENTER
	tarjeta.add_child(overall_lbl)

	var precio_lbl = Label.new()
	precio_lbl.text = "💵 %d" % int(jugador["precio"])
	precio_lbl.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	precio_lbl.size_flags_vertical   = Control.SIZE_SHRINK_CENTER
	tarjeta.add_child(precio_lbl)

	var boton = Button.new()
	boton.text     = tr("MERCADO_BOTON_FICHAR")
	boton.disabled = GameManager.fichas < jugador["precio"]
	boton.custom_minimum_size     = Vector2(Ui.ANCHO_BOTON_CORTO, 0)
	boton.size_flags_horizontal   = Control.SIZE_SHRINK_END
	boton.size_flags_vertical     = Control.SIZE_SHRINK_CENTER
	boton.pressed.connect(_on_fichar_pressed.bind(indice))
	tarjeta.add_child(boton)

	jugadores_botones.append({"boton": boton, "precio": int(jugador["precio"])})

	return tarjeta

func _on_fichar_pressed(indice: int) -> void:
	GameManager.fichar_jugador(indice)
