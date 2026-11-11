extends PanelContainer
# ─────────────────────────────────────────────────────────────────────────────
#  TiendaTab — pestaña Tienda (Fase 5, tarea D)
# ─────────────────────────────────────────────────────────────────────────────
# Toda la interfaz se construye por código (no hay nodos hijos en la escena).
# De arriba abajo:
#   1. Oferta activa (solo si hay una)
#   2. Regalo de bienvenida (hasta que se reclama)
#   3. Pack de inicio (hasta que se compra o desaparece, con cuenta atrás)
#   4. Los cuatro patrocinadores GRATIS (diario, semanal, quincenal, mensual).
#      Solo uno activo a la vez: al cobrar uno (con confirmación), los otros
#      quedan bloqueados hasta que termine su plazo.
#   5. Los tres lotes normales, siempre disponibles
#
# Esta pestaña SOLO pinta y pide cosas. La lógica (qué da cada producto, qué
# ofertas hay, qué se puede comprar) vive en GameManager, y el cobro en
# Compras (autoload). La pestaña llama a Compras.comprar(id) y escucha el
# resultado.
#
# Las cifras de los lotes se recalculan cada vez que se REPINTA la pestaña
# (al entrar, o cuando cambia algo), no cada segundo. Lo único que se mueve
# cada segundo son las cuentas atrás.

const COLOR_VERDE_OSCURO := Ui.COLOR_VERDE_OSCURO
const COLOR_VERDE        := Ui.COLOR_VERDE
const COLOR_BLANCO       := Ui.COLOR_BLANCO
const COLOR_DORADO       := Ui.COLOR_DORADO

const TAMANO_ICONO_TOKEN: Vector2 = Vector2(Ui.ICONO_TOKEN, Ui.ICONO_TOKEN)

# id de producto -> clave de traducción de su título y de su descripción.
const TITULOS: Dictionary = {
	"lote_pequeno":        "TIENDA_LOTE_PEQUENO_TITULO",
	"lote_mediano":        "TIENDA_LOTE_MEDIANO_TITULO",
	"lote_grande":         "TIENDA_LOTE_GRANDE_TITULO",
	"pack_inicio":         "TIENDA_PACK_TITULO",
	"oferta_presentacion": "TIENDA_OFERTA_PRESENTACION_TITULO",
	"oferta_ascenso":      "TIENDA_OFERTA_ASCENSO_TITULO",
	"oferta_prestigio":    "TIENDA_OFERTA_PRESTIGIO_TITULO",
	"oferta_hito":         "TIENDA_OFERTA_HITO_TITULO",
}
const TEXTOS: Dictionary = {
	"pack_inicio":         "TIENDA_PACK_TEXTO",
	"oferta_presentacion": "TIENDA_OFERTA_PRESENTACION_TEXTO",
	"oferta_ascenso":      "TIENDA_OFERTA_ASCENSO_TEXTO",
	"oferta_prestigio":    "TIENDA_OFERTA_PRESTIGIO_TEXTO",
	"oferta_hito":         "TIENDA_OFERTA_HITO_TEXTO",
}
const LOTES_NORMALES: Array[String] = ["lote_pequeno", "lote_mediano", "lote_grande"]

var _contenedor: VBoxContainer
var _timer: Timer

# Cuentas atrás que se actualizan cada segundo (null si no están en pantalla).
var _label_cuenta_oferta: Label = null
var _label_cuenta_pack: Label = null
# Patrocinadores que no se pueden cobrar ahora (el activo y los bloqueados):
# id -> botón (desactivado) cuyo texto es la cuenta atrás. Se mueve cada
# segundo igual que las otras.
var _botones_espera_patrocinio: Dictionary = {}
var _dialogo_patrocinio: ConfirmationDialog = null

var _refrescando: bool = false   # evita repintar mientras ya se está repintando
var _comprando: bool   = false   # evita doble toque mientras se procesa una compra
var _firma: String     = ""      # "foto" del estado, para notar cambios por tiempo


func _ready() -> void:
	_construir_esqueleto()

	_timer = Timer.new()
	_timer.wait_time = 1.0
	_timer.one_shot = false
	_timer.timeout.connect(_on_tick)
	add_child(_timer)

	visibility_changed.connect(_on_visibilidad_cambiada)
	GameManager.tienda_actualizada.connect(_on_tienda_actualizada)
	GameManager.idioma_cambiado.connect(func(_i): _refrescar_si_visible())
	Compras.compra_completada.connect(_on_compra_completada)
	Compras.compra_fallida.connect(_on_compra_fallida)

	_on_visibilidad_cambiada()


# ScrollContainer (para que quepa en pantallas pequeñas) > margen > columna.
func _construir_esqueleto() -> void:
	_contenedor = Ui.crear_pantalla_scroll(self, Ui.SEPARACION)


# ─────────────────────────────────────────
#  Cuándo se repinta
# ─────────────────────────────────────────
func _on_visibilidad_cambiada() -> void:
	if is_visible_in_tree():
		_refrescar()
		_timer.start()
	else:
		_timer.stop()

func _on_tienda_actualizada() -> void:
	if not _refrescando:
		_refrescar_si_visible()

func _refrescar_si_visible() -> void:
	if is_visible_in_tree():
		_refrescar()

# Cada segundo: si el estado ha cambiado por el paso del tiempo (una oferta
# caducó, el pack ya se puede comprar...) repinta todo; si no, solo mueve
# las cuentas atrás.
func _on_tick() -> void:
	if _firma_estado() != _firma:
		_refrescar()
		return
	if _label_cuenta_oferta != null:
		var oferta: Dictionary = GameManager.oferta_activa()
		if not oferta.is_empty():
			_label_cuenta_oferta.text = _texto_termina_en(oferta["segundos_restantes"])
	if _label_cuenta_pack != null:
		_label_cuenta_pack.text = _texto_pack_termina_en(GameManager.segundos_restantes_pack())
	for id in _botones_espera_patrocinio:
		var boton: Button = _botones_espera_patrocinio[id]
		boton.text = _texto_boton_patrocinio(id)

# Resumen en texto de lo que decide qué tarjetas hay. Si cambia, se repinta.
func _firma_estado() -> String:
	var oferta: Dictionary = GameManager.oferta_activa()
	# El patrocinador activo entra en la firma: cuando termina su plazo (o se
	# cobra otro), la pestaña se repinta sola.
	return "%s|%s|%s|%s" % [
		oferta.get("id", ""),
		GameManager.lote_gratis_disponible(),
		GameManager.pack_inicio_disponible(),
		GameManager.patrocinio_activo(),
	]

func _refrescar() -> void:
	if _refrescando:
		return
	_refrescando = true

	# Se pide la oferta ANTES de vaciar nada: puede caducar o activarse aquí.
	var oferta: Dictionary = GameManager.oferta_activa()

	for hijo in _contenedor.get_children():
		_contenedor.remove_child(hijo)
		hijo.queue_free()
	_label_cuenta_oferta = null
	_label_cuenta_pack   = null
	_botones_espera_patrocinio.clear()

	if not oferta.is_empty():
		_anadir_oferta(oferta)
	if GameManager.lote_gratis_disponible():
		_anadir_regalo_bienvenida()
	if GameManager.pack_inicio_disponible():
		_anadir_pack_inicio()

	_contenedor.add_child(_crear_label(tr("TIENDA_SECCION_PATROCINIO"), Ui.FUENTE_SUBTITULO, COLOR_DORADO))
	_contenedor.add_child(_crear_label(tr("TIENDA_PATROCINIO_NOTA"), Ui.FUENTE_PEQUENA, COLOR_BLANCO))
	for p in GameManager.PATROCINADORES:
		_anadir_patrocinio(p["id"])

	_contenedor.add_child(_crear_label(tr("TIENDA_SECCION_LOTES"), Ui.FUENTE_SUBTITULO, COLOR_DORADO))
	for id in LOTES_NORMALES:
		_anadir_lote_normal(id)

	_firma = _firma_estado()
	_refrescando = false


# ─────────────────────────────────────────
#  Tarjetas
# ─────────────────────────────────────────
func _anadir_oferta(oferta: Dictionary) -> void:
	var id: String = oferta["id"]
	var caja: VBoxContainer = _crear_tarjeta(true)
	caja.add_child(_crear_label("⭐ " + tr(TITULOS[id]), Ui.FUENTE_SUBTITULO, COLOR_DORADO))
	caja.add_child(_crear_label(tr(TEXTOS[id]), Ui.FUENTE_PEQUENA, COLOR_BLANCO))
	var datos: Dictionary = GameManager.datos_producto(id)
	caja.add_child(_crear_fila_recompensa(datos["fichas"], datos["tokens"]))

	_label_cuenta_oferta = _crear_label(_texto_termina_en(oferta["segundos_restantes"]), Ui.FUENTE_PEQUENA, COLOR_DORADO)
	caja.add_child(_label_cuenta_oferta)
	# Solo se avisa de "compras disponibles" cuando puede haber más de una.
	if oferta["compras_restantes"] > 1:
		caja.add_child(_crear_label(tr("TIENDA_OFERTA_COMPRAS").format({"n": oferta["compras_restantes"]}), Ui.FUENTE_PEQUENA, COLOR_BLANCO))
	caja.add_child(_crear_boton_compra(id, true))


func _anadir_regalo_bienvenida() -> void:
	var caja: VBoxContainer = _crear_tarjeta(false)
	caja.add_child(_crear_label("🎁 " + tr("TIENDA_REGALO_TITULO"), Ui.FUENTE_SUBTITULO, COLOR_DORADO))
	caja.add_child(_crear_label(tr("TIENDA_REGALO_TEXTO"), Ui.FUENTE_PEQUENA, COLOR_BLANCO))
	caja.add_child(_crear_fila_recompensa(GameManager.LOTE_GRATIS_FICHAS, 0))
	var boton: Button = _crear_boton(tr("TIENDA_BOTON_RECLAMAR"), true)
	boton.pressed.connect(_on_reclamar_regalo)
	caja.add_child(boton)


func _anadir_pack_inicio() -> void:
	var caja: VBoxContainer = _crear_tarjeta(false)
	caja.add_child(_crear_label(tr(TITULOS["pack_inicio"]), Ui.FUENTE_SUBTITULO, COLOR_DORADO))
	caja.add_child(_crear_label(tr(TEXTOS["pack_inicio"]), Ui.FUENTE_PEQUENA, COLOR_BLANCO))
	var datos: Dictionary = GameManager.datos_producto("pack_inicio")
	caja.add_child(_crear_fila_recompensa(datos["fichas"], datos["tokens"]))

	_label_cuenta_pack = _crear_label(_texto_pack_termina_en(GameManager.segundos_restantes_pack()), Ui.FUENTE_PEQUENA, COLOR_DORADO)
	caja.add_child(_label_cuenta_pack)
	caja.add_child(_crear_boton_compra("pack_inicio", true))


# Un patrocinador: nombre, plazo, lo que paga y, abajo, "¡Cobrar!" si no hay
# ninguno activo; si lo hay, un botón desactivado con la cuenta atrás ("Activo
# · termina en ..." en el que se cobró, "Disponible en ..." en los demás).
# Borde dorado en el activo.
func _anadir_patrocinio(id: String) -> void:
	var activo: String = GameManager.patrocinio_activo()
	var caja: VBoxContainer = _crear_tarjeta(id == activo)
	var clave: String = id.to_upper()
	caja.add_child(_crear_label(tr("PATROCINIO_%s_NOMBRE" % clave), Ui.FUENTE_SUBTITULO, COLOR_BLANCO))
	caja.add_child(_crear_label(tr("PATROCINIO_%s_PLAZO" % clave), Ui.FUENTE_PEQUENA, COLOR_DORADO))
	var datos: Dictionary = GameManager.datos_patrocinio(id)
	caja.add_child(_crear_fila_recompensa(datos["fichas"], datos["tokens"]))
	if activo == "":
		var boton: Button = _crear_boton(tr("TIENDA_PATROCINIO_COBRAR"), true)
		boton.pressed.connect(_on_pulsar_patrocinio.bind(id))
		caja.add_child(boton)
	else:
		var boton: Button = _crear_boton(_texto_boton_patrocinio(id), false)
		_botones_espera_patrocinio[id] = boton
		caja.add_child(boton)


func _anadir_lote_normal(id: String) -> void:
	var caja: VBoxContainer = _crear_tarjeta(false)
	caja.add_child(_crear_label(tr(TITULOS[id]), Ui.FUENTE_SUBTITULO, COLOR_BLANCO))
	var datos: Dictionary = GameManager.datos_producto(id)
	caja.add_child(_crear_fila_recompensa(datos["fichas"], datos["tokens"]))
	caja.add_child(_crear_boton_compra(id, true))


# ─────────────────────────────────────────
#  Piezas reutilizables
# ─────────────────────────────────────────
# Tarjeta con fondo verde oscuro y borde. Las ofertas llevan borde dorado.
func _crear_tarjeta(destacada: bool) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var estilo := StyleBoxFlat.new()
	estilo.bg_color = COLOR_VERDE_OSCURO
	estilo.set_corner_radius_all(10)
	estilo.set_border_width_all(3 if destacada else 1)
	estilo.border_color = COLOR_DORADO if destacada else COLOR_VERDE
	estilo.set_content_margin_all(14)
	panel.add_theme_stylebox_override("panel", estilo)
	_contenedor.add_child(panel)

	var caja := VBoxContainer.new()
	caja.add_theme_constant_override("separation", 6)
	panel.add_child(caja)
	return caja


func _crear_label(texto: String, tamano: int, color: Color) -> Label:
	var label := Label.new()
	label.text = texto
	label.add_theme_font_size_override("font_size", tamano)
	label.add_theme_color_override("font_color", color)
	# Sin esto, un texto largo se estira en una línea y se sale de la pantalla.
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return label


# "💵 3.6K fichas" y, si da tokens, "[icono] + 2 tokens". Es un HFlowContainer:
# si no caben en una línea, el segundo pasa abajo en vez de salirse.
func _crear_fila_recompensa(fichas: float, tokens: int) -> HFlowContainer:
	var fila := HFlowContainer.new()
	fila.add_theme_constant_override("h_separation", 14)
	fila.add_child(_crear_label_corto(tr("TIENDA_FICHAS").format({"fichas": Utilidades.formatear_lote(fichas)}), COLOR_BLANCO))
	if tokens > 0:
		var grupo := HBoxContainer.new()
		grupo.add_theme_constant_override("separation", 4)
		grupo.add_child(_crear_icono_token())
		# "1 token" en singular (los lotes siempre dan 2 o más).
		var texto_tokens: String = tr("TIENDA_TOKEN_UNO") if tokens == 1 else tr("TIENDA_TOKENS").format({"n": tokens})
		grupo.add_child(_crear_label_corto(texto_tokens, COLOR_BLANCO))
		fila.add_child(grupo)
	return fila

# Label que NO se expande ni se parte (para las filas de recompensa).
func _crear_label_corto(texto: String, color: Color) -> Label:
	var label := Label.new()
	label.text = texto
	label.add_theme_font_size_override("font_size", Ui.FUENTE_CUERPO)
	label.add_theme_color_override("font_color", color)
	return label

# Mismo criterio que MercadoTab: expand_mode IGNORE_SIZE o el icono se
# dibuja al tamaño nativo de la imagen.
func _crear_icono_token() -> TextureRect:
	var icono := TextureRect.new()
	icono.texture             = load("res://assets/images/coin_gold.png")
	icono.custom_minimum_size = TAMANO_ICONO_TOKEN
	icono.stretch_mode        = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icono.expand_mode         = TextureRect.EXPAND_IGNORE_SIZE
	icono.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return icono


func _crear_boton(texto: String, habilitado: bool) -> Button:
	var boton := Button.new()
	boton.text = texto
	boton.disabled = not habilitado
	boton.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return boton

func _crear_boton_compra(id: String, habilitado: bool) -> Button:
	var boton: Button = _crear_boton(tr("TIENDA_BOTON_COMPRAR").format({"precio": Compras.precio_de(id)}), habilitado)
	boton.pressed.connect(_on_comprar.bind(id))
	return boton


# ─────────────────────────────────────────
#  Textos con tiempo
# ─────────────────────────────────────────
func _texto_termina_en(segundos: int) -> String:
	return tr("TIENDA_OFERTA_TERMINA_EN").format({"tiempo": Utilidades.formatear_hms(segundos)})

func _texto_pack_termina_en(segundos: int) -> String:
	return tr("TIENDA_PACK_TERMINA_EN").format({"tiempo": Utilidades.formatear_hms(segundos)})

# Texto del botón desactivado de un patrocinador que no se puede cobrar ahora.
func _texto_boton_patrocinio(id: String) -> String:
	var tiempo: String = _formatear_espera(GameManager.segundos_restantes_patrocinio())
	var clave: String = "TIENDA_PATROCINIO_ACTIVO" if id == GameManager.patrocinio_activo() else "TIENDA_PATROCINIO_ESPERA"
	return tr(clave).format({"tiempo": tiempo})

# Los plazos de los patrocinadores llegan a 30 días, así que se cuentan en
# "d / h / m / s" y solo se enseñan las dos unidades mayores.
@warning_ignore("integer_division")
func _formatear_espera(segundos: int) -> String:
	var dias: int = segundos / 86400
	var horas: int = (segundos % 86400) / 3600
	var minutos: int = (segundos % 3600) / 60
	var resto: int = segundos % 60
	var tiempo: String
	if dias > 0:
		tiempo = "%dd %dh" % [dias, horas]
	elif horas > 0:
		tiempo = "%dh %02dm" % [horas, minutos]
	else:
		tiempo = "%dm %02ds" % [minutos, resto]
	return tiempo


# ─────────────────────────────────────────
#  Acciones
# ─────────────────────────────────────────
func _on_reclamar_regalo() -> void:
	var resultado: Dictionary = GameManager.reclamar_lote_gratis()
	if resultado.get("exito", false):
		_mostrar_recibido(resultado)

# Cobrar un patrocinador bloquea a los demás durante todo su plazo, así que
# antes se pide confirmación (con lo que se recibe y lo que dura el bloqueo).
# El texto se compone aquí, al pulsar, con claves cortas unidas por saltos de
# línea (mismo criterio que el popup de prestigio).
func _on_pulsar_patrocinio(id: String) -> void:
	if is_instance_valid(_dialogo_patrocinio):
		return
	var clave: String = id.to_upper()
	var datos: Dictionary = GameManager.datos_patrocinio(id)
	var recompensa: String = tr("TIENDA_FICHAS").format({"fichas": Utilidades.formatear_lote(datos["fichas"])})
	var tokens: int = datos["tokens"]
	if tokens == 1:
		recompensa += " " + tr("TIENDA_TOKEN_UNO")
	elif tokens > 1:
		recompensa += " " + tr("TIENDA_TOKENS").format({"n": tokens})

	var dialogo := ConfirmationDialog.new()
	dialogo.dialog_text = "%s\n\n%s\n\n%s" % [
		tr("TIENDA_PATROCINIO_CONFIRMAR_1").format({
			"nombre": tr("PATROCINIO_%s_NOMBRE" % clave),
			"plazo": tr("PATROCINIO_%s_PLAZO" % clave),
			"recompensa": recompensa}),
		tr("TIENDA_PATROCINIO_CONFIRMAR_2").format({"duracion": tr("PATROCINIO_%s_DURACION" % clave)}),
		tr("TIENDA_PATROCINIO_CONFIRMAR_3"),
	]
	Ui.preparar_dialogo_texto(dialogo, get_viewport().get_visible_rect().size.x)
	dialogo.confirmed.connect(func():
		_dialogo_patrocinio = null
		dialogo.queue_free()
		_cobrar_patrocinio(id))
	dialogo.canceled.connect(func():
		_dialogo_patrocinio = null
		dialogo.queue_free())
	_dialogo_patrocinio = dialogo
	add_child(dialogo)
	dialogo.popup_centered()


func _cobrar_patrocinio(id: String) -> void:
	var resultado: Dictionary = GameManager.reclamar_patrocinio(id)
	if resultado.get("exito", false):
		_mostrar_recibido(resultado)

func _on_comprar(id: String) -> void:
	if _comprando:
		return
	_comprando = true
	Compras.comprar(id)

func _on_compra_completada(_id: String, resultado: Dictionary) -> void:
	_comprando = false
	_mostrar_recibido(resultado)

func _on_compra_fallida(_id: String, _motivo: String) -> void:
	_comprando = false
	_mostrar_popup(tr("TIENDA_COMPRA_ERROR_TITULO"), tr("TIENDA_COMPRA_ERROR_TEXTO"))
	_refrescar_si_visible()

func _mostrar_recibido(resultado: Dictionary) -> void:
	var fichas: String = Utilidades.formatear_lote(resultado.get("fichas", 0.0))
	var tokens: int = resultado.get("tokens", 0)
	var texto: String
	if tokens == 1:
		texto = tr("TIENDA_RECIBIDO_FICHAS_TOKEN").format({"fichas": fichas})
	elif tokens > 1:
		texto = tr("TIENDA_RECIBIDO_FICHAS_TOKENS").format({"fichas": fichas, "tokens": tokens})
	else:
		texto = tr("TIENDA_RECIBIDO_FICHAS").format({"fichas": fichas})
	_mostrar_popup(tr("TIENDA_RECIBIDO_TITULO"), texto)


# Mismo estilo que los popups del mister (Tutorial.gd): texto con salto de
# línea y ancho según la pantalla, y se borra solo al cerrarse.
func _mostrar_popup(titulo: String, texto: String) -> void:
	var dialogo := AcceptDialog.new()
	dialogo.title       = titulo
	dialogo.dialog_text = texto

	Ui.preparar_dialogo_texto(dialogo, get_viewport().get_visible_rect().size.x)

	add_child(dialogo)
	dialogo.popup_centered()
	dialogo.confirmed.connect(func(): dialogo.queue_free())
	dialogo.canceled.connect(func(): dialogo.queue_free())
	
