# scripts/LigaTab.gd
extends PanelContainer

@onready var jornada_label: Label                   = $VBoxContainer/JornadaLabel
@onready var puntos_label: Label                    = $VBoxContainer/PuntosLabel
# Atajo cuando toca Copa: Partidos.gd cambia a esa página.
signal pedir_vista(clave: String)

@onready var jugar_button: Button                   = $VBoxContainer/JugarButton
@onready var resultado_label: Label                 = $VBoxContainer/ResultadoLabel
@onready var vbox_container: VBoxContainer          = $VBoxContainer
@onready var clasificacion_scroll: ScrollContainer  = $VBoxContainer/ClasificacionScroll
# La escena trae un GridContainer de 8 columnas iguales (por eso "Tu Cl",
# "Sporting ..."). Se sustituye por código por filas con reparto de ancho propio:
# la columna del equipo recibe bastante más que las de números.
@onready var _grid_original: GridContainer = $VBoxContainer/ClasificacionScroll/ClasificacionContainer
var clasificacion_container: VBoxContainer

var _popup_fin: PanelContainer = null

# Header "CLASIFICACIÓN": se crea por código en _ready(), así que guardamos
# la referencia para poder repintarle el texto al cambiar de idioma.
var _header_clasificacion: Label = null

# LOCALIZACIÓN — Estado en bruto, nunca texto ya traducido.
# Antes, ResultadoLabel se escribía una vez ("Temporada terminada...", "Toca
# Copa...") y se quedaba congelado en el idioma de ese momento. Ahora el
# label se calcula SIEMPRE desde este estado en _actualizar_ui(), así que
# sale bien en cualquier idioma y se corrige solo cuando el turno cambia.
var _ultimo_partido: Dictionary = {}

# LOCALIZACIÓN — Datos en bruto del popup de fin de temporada, para poder
# reconstruirlo si el jugador cambia de idioma con el popup abierto (las
# pestañas siguen siendo clicables por encima del popup).
var _datos_popup_fin: Dictionary = {}

# PUNTO 8 — Colores de fondo para las zonas de ascenso / descenso.
const COLOR_ZONA_ASCENSO: Color  = Color(0.10, 0.48, 0.24, 0.55)  # verde
const COLOR_ZONA_DESCENSO: Color = Color(0.70, 0.15, 0.15, 0.50)  # rojo
const COLOR_FONDO_TRANSPARENTE: Color = Color(0, 0, 0, 0)

# Icono que marca tu fila en la clasificación. Si el archivo todavía no
# existe (por ejemplo, si se ha movido de carpeta), caemos en el emoji
# "⭐" como respaldo, para que la tabla nunca se quede sin ese marcador.
const RUTA_ESTRELLA: String = "res://assets/images/star.png"

# Claves de las cabeceras de la tabla (la columna "#" no se traduce).
# Peso de cada columna: #, EQUIPO, PTS, PG, PE, PP, GF, GC.
const PESOS_COLUMNAS: Array[float] = [0.7, 3.6, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0]

const CLAVES_COLUMNAS: Array = [
	"LIGA_COL_EQUIPO", "LIGA_COL_PTS", "LIGA_COL_PG", "LIGA_COL_PE",
	"LIGA_COL_PP", "LIGA_COL_GF", "LIGA_COL_GC"
]

func _ready() -> void:
	# ── Panel semitransparente ─────────────────────────────────────────────
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.0, 0.0, 0.0, 0.6)
	style.set_corner_radius_all(8)
	add_theme_stylebox_override("panel", style)

	# Margen de pantalla (antes el contenido tocaba los bordes).
	Ui.mover_a_margen(vbox_container, self)
	vbox_container.add_theme_constant_override("separation", Ui.SEPARACION)

	# ── Header "CLASIFICACIÓN" encima del ScrollContainer ──────────────────
	# Fix bug tabs: antes se colgaba del padre directo de clasificacion_container
	# (que era la misma VBoxContainer). Ahora que la tabla vive dentro de un
	# ScrollContainer, el header se ancla explícitamente a vbox_container para
	# que quede FIJO (no haga scroll junto con las filas de equipos).
	# El texto NO se pone aquí: lo pone _aplicar_textos_estaticos().
	_header_clasificacion = vbox_container.get_node_or_null("ClasificacionHeader") as Label
	if _header_clasificacion == null:
		_header_clasificacion = Label.new()
		_header_clasificacion.name = "ClasificacionHeader"
		vbox_container.add_child(_header_clasificacion)
		vbox_container.move_child(_header_clasificacion, clasificacion_scroll.get_index())
	_header_clasificacion.add_theme_font_size_override("font_size", Ui.FUENTE_SUBTITULO)
	_header_clasificacion.add_theme_color_override("font_color", Ui.COLOR_DORADO)
	# ──────────────────────────────────────────────────────────────────────

	# La tabla ocupa todo el ancho y se sustituye el Grid por un VBox de filas.
	var padre_tabla: Node = _grid_original.get_parent()
	padre_tabla.remove_child(_grid_original)
	_grid_original.queue_free()
	clasificacion_container = VBoxContainer.new()
	clasificacion_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	clasificacion_container.add_theme_constant_override("separation", 4)
	padre_tabla.add_child(clasificacion_container)
	clasificacion_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED

	resultado_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	jugar_button.pressed.connect(_on_jugar_pressed)
	GameManager.partido_jugado.connect(_on_partido_jugado)
	GameManager.temporada_finalizada.connect(_on_temporada_finalizada)
	# Si cambias el nombre del club estando en esta pestaña, la tabla se
	# refresca en el momento sin tener que jugar un partido para verlo.
	GameManager.club_nombre_actualizado.connect(_on_club_nombre_actualizado)
	# Copa/Champions (Bloque post-v0.7.1): cuando se juega un partido de
	# Copa desde la otra pestaña, aquí hay que refrescar el botón/label
	# por si el turno ha vuelto a ser de Liga.
	GameManager.copa_partido_jugado.connect(func(_r): _actualizar_ui())
	# Fix: sin esto, tras prestigiar (que resetea jornada/puntos/rivales sin
	# jugar ningún partido) esta pestaña se quedaba con la tabla vieja hasta
	# que se jugaba otro partido de Liga.
	GameManager.prestigio_realizado.connect(func(_n):
		_ultimo_partido = {}
		_actualizar_ui()
	)
	# LOCALIZACIÓN — cambio de idioma en caliente + arranque de temporada.
	GameManager.idioma_cambiado.connect(_on_idioma_cambiado)
	GameManager.temporada_iniciada.connect(_on_temporada_iniciada)

	_aplicar_textos_estaticos()


# LOCALIZACIÓN — Repinta solo lo estático (botón y header) y llama a
# _actualizar_ui() al final, que repinta lo dinámico (jornada, puntos,
# resultado y tabla entera, cabeceras de columna incluidas).
func _aplicar_textos_estaticos() -> void:
	jugar_button.text          = tr("LIGA_BOTON_JUGAR")
	_header_clasificacion.text = tr("LIGA_CLASIFICACION_TITULO")
	_actualizar_ui()

func _on_idioma_cambiado(_nuevo_idioma: String) -> void:
	_aplicar_textos_estaticos()
	# Si el popup de fin de temporada está abierto, se reconstruye con los
	# mismos datos en bruto, para que no se quede en el idioma anterior.
	if _popup_fin != null and not _datos_popup_fin.is_empty():
		_mostrar_popup_fin_temporada(
			_datos_popup_fin["posicion"], _datos_popup_fin["total"],
			_datos_popup_fin["fichas_bonus"], _datos_popup_fin["tokens_ganados"],
			_datos_popup_fin["resultado"]
		)

# nueva_temporada() emite esta señal al final: aquí se limpia el último
# resultado de la temporada anterior y se repinta todo.
func _on_temporada_iniciada() -> void:
	_ultimo_partido = {}
	_actualizar_ui()

func _on_jugar_pressed() -> void:
	# Temporada terminada: el botón hace de "Nueva temporada". Es la salida
	# para cuando se cerró el juego con el popup de fin de temporada abierto
	# (el popup no se guarda, y sin esto la Liga se quedaba bloqueada).
	# nueva_temporada() emite temporada_iniciada, que repinta la pestaña.
	if GameManager.jornada_actual >= GameManager.jornadas_totales():
		GameManager.nueva_temporada()
		return
	# Toca Copa: el botón es un atajo a la página de Copa.
	if GameManager.turno_actual() == "copa":
		pedir_vista.emit("copa")
		return
	var resultado = GameManager.simular_partido()
	if resultado.has("error"):
		# "temporada_terminada" y "no_toca_liga" no deberían poder llegar
		# aquí: _actualizar_ui() ya desactiva el botón en ambos casos. Por
		# seguridad, si de algún modo se llega, solo se repinta el estado real.
		_actualizar_ui()

func _on_partido_jugado(resultado: Dictionary) -> void:
	# Se guarda el diccionario en bruto; el texto se construye al pintar.
	_ultimo_partido = resultado
	_actualizar_ui()

func _on_club_nombre_actualizado(_nuevo_nombre: String) -> void:
	_construir_tabla(GameManager.get_clasificacion())

# Texto del último partido de Liga. Solo lleva emojis, números y el nombre
# del rival (un nombre propio), así que no necesita traducción.
func _texto_ultimo_partido() -> String:
	var emoji = "🏆" if _ultimo_partido["resultado"] == "victoria" else \
				"🤝" if _ultimo_partido["resultado"] == "empate" else "😞"
	return "%s ⭐ %d - %d %s | 💵 +%d" % [
		emoji,
		_ultimo_partido["goles_local"],
		_ultimo_partido["goles_visitante"],
		_ultimo_partido["rival"],
		_ultimo_partido["recompensa"]
	]

func _actualizar_ui() -> void:
	var jornadas_totales = GameManager.jornadas_totales()
	var division_texto   = GameManager.get_nombre_division()
	if GameManager.jornada_actual >= jornadas_totales:
		jornada_label.text = tr("LIGA_TEMPORADA_FINALIZADA").format({"division": division_texto})
	else:
		jornada_label.text = tr("LIGA_JORNADA_FORMATO").format({
			"division": division_texto,
			"n":        GameManager.jornada_actual + 1,
			"total":    jornadas_totales
		})
	puntos_label.text = tr("LIGA_PUNTOS").format({"n": GameManager.puntos})

	# Bloque post-v0.7.1 — Copa/Champions: si ahora mismo toca turno de
	# Copa, se desactiva el botón de Liga y se avisa de a dónde ir.
	var toca_copa: bool = GameManager.turno_actual() == "copa"
	var temporada_terminada: bool = GameManager.jornada_actual >= jornadas_totales
	# Con la temporada terminada el botón sirve para empezar la siguiente.
	# Si toca Copa, el botón deja de ser un botón muerto: lleva a la Copa.
	if temporada_terminada:
		jugar_button.text = tr("LIGA_POPUP_NUEVA_TEMPORADA")
	elif toca_copa:
		jugar_button.text = tr("COMUN_IR_A_COPA")
	else:
		jugar_button.text = tr("LIGA_BOTON_JUGAR")
	jugar_button.disabled = false

	# El ResultadoLabel se decide siempre desde el estado actual: el último
	# partido de Liga; si no hay, vacío. (El aviso de a quién le toca ya lo dan
	# el calendario, el punto del selector y el botón.)
	if not _ultimo_partido.is_empty():
		resultado_label.text = _texto_ultimo_partido()
	else:
		resultado_label.text = ""

	_construir_tabla(GameManager.get_clasificacion())


# Aplica el reparto de ancho de la columna. size_flags_stretch_ratio solo
# actúa con SIZE_EXPAND_FILL, y el ancho mínimo a 0 evita que un texto largo
# ensanche su columna a costa de las demás (se recorta con "…").
func _ajustar_columna(celda: Control, columna: int) -> void:
	celda.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	celda.size_flags_stretch_ratio = PESOS_COLUMNAS[columna]
	celda.custom_minimum_size.x = 0


# PUNTO 9 — Celda de cabecera: fondo verde sólido + texto blanco, para que
# destaque claramente frente a las filas de equipos.
func _crear_celda_header(texto: String, columna: int) -> PanelContainer:
	var celda = PanelContainer.new()
	_ajustar_columna(celda, columna)
	celda.add_theme_stylebox_override("panel", Ui.crear_estilo(Ui.COLOR_VERDE, 6, Color(0, 0, 0, 0), 0, 2, 8))

	var lbl = Label.new()
	lbl.text = texto
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.clip_text = true
	lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	lbl.add_theme_color_override("font_color", Color.WHITE)
	lbl.add_theme_font_size_override("font_size", Ui.FUENTE_PEQUENA)
	celda.add_child(lbl)

	return celda


# PUNTO 8 y 9 — Celda de datos: PanelContainer (permite fondo de color según
# zona de ascenso/descenso) + Label dentro, en vez de un Label suelto.
func _crear_celda(texto: String, alineacion: int, color_texto: Color, color_fondo: Color, columna: int) -> PanelContainer:
	var celda = PanelContainer.new()
	_ajustar_columna(celda, columna)
	celda.add_theme_stylebox_override("panel", Ui.crear_estilo(color_fondo, 6, Color(0, 0, 0, 0), 0, 2, 8))

	var lbl = Label.new()
	lbl.text                      = texto
	lbl.horizontal_alignment      = alineacion
	lbl.add_theme_color_override("font_color", color_texto)
	lbl.clip_text                 = true
	lbl.text_overrun_behavior     = TextServer.OVERRUN_TRIM_ELLIPSIS
	celda.add_child(lbl)

	return celda


# Celda específica para la columna EQUIPO: igual que _crear_celda, pero
# con hueco para el icono de estrella delante del nombre cuando es tu fila.
# La separamos de _crear_celda en vez de meter un "if" ahí dentro porque
# esta sí necesita un HBoxContainer interno (icono + texto) y las demás
# columnas (puntos, goles...) no lo necesitan.
func _crear_celda_equipo(nombre: String, es_jugador: bool, color_texto: Color, color_fondo: Color) -> PanelContainer:
	var celda = PanelContainer.new()
	_ajustar_columna(celda, 1)
	celda.add_theme_stylebox_override("panel", Ui.crear_estilo(color_fondo, 6, Color(0, 0, 0, 0), 0, 6, 8))

	var hbox = HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 4)

	if es_jugador:
		if ResourceLoader.exists(RUTA_ESTRELLA):
			hbox.add_child(Ui.crear_icono_ruta(RUTA_ESTRELLA, 22))
		else:
			var estrella_txt = Label.new()
			estrella_txt.text = "⭐"
			hbox.add_child(estrella_txt)

	var lbl = Label.new()
	lbl.text                  = nombre
	lbl.add_theme_color_override("font_color", color_texto)
	lbl.clip_text              = true
	lbl.text_overrun_behavior  = TextServer.OVERRUN_TRIM_ELLIPSIS
	lbl.size_flags_horizontal  = Control.SIZE_EXPAND_FILL
	hbox.add_child(lbl)

	celda.add_child(hbox)
	return celda


func _crear_fila_tabla(celdas: Array) -> HBoxContainer:
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 4)
	fila.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for celda in celdas:
		fila.add_child(celda)
	return fila


func _construir_tabla(tabla: Array) -> void:
	for child in clasificacion_container.get_children():
		clasificacion_container.remove_child(child)
		child.queue_free()

	# Cabeceras de columna: "#" fijo + el resto traducidas al pintar.
	var cabeceras: Array = [_crear_celda_header("#", 0)]
	for c in CLAVES_COLUMNAS.size():
		cabeceras.append(_crear_celda_header(tr(CLAVES_COLUMNAS[c]), c + 1))
	clasificacion_container.add_child(_crear_fila_tabla(cabeceras))

	# PUNTO 8 — Solo consideramos "zona de ascenso/descenso" si esa división
	# realmente permite subir/bajar (igual que ya hace _calcular_fin_temporada
	# en GameManager.gd).
	var zona_ascenso_activa: bool  = GameManager.nivel_division < GameManager.NIVEL_DIVISION_MAXIMO
	var zona_descenso_activa: bool = GameManager.nivel_division > 1

	# Filas de equipos
	for i in tabla.size():
		var e = tabla[i]
		# Antes se comparaba texto ("Tu Equipo" in nombre); ahora el club
		# puede llamarse de cualquier forma, así que usamos el campo
		# explícito "es_jugador" que ya viene de GameManager.get_clasificacion().
		var es_jugador   = e.get("es_jugador", false)
		var es_primero   = (i == 0) and zona_ascenso_activa
		var es_ultimo    = (i == tabla.size() - 1) and zona_descenso_activa

		var color_fondo: Color = COLOR_FONDO_TRANSPARENTE
		if es_primero:
			color_fondo = COLOR_ZONA_ASCENSO
		elif es_ultimo:
			color_fondo = COLOR_ZONA_DESCENSO

		var color_texto: Color = Color.WHITE
		if es_jugador:
			color_texto = Color(1.0, 0.85, 0.2)

		var celdas: Array = [
			_crear_celda(str(i + 1), HORIZONTAL_ALIGNMENT_CENTER, color_texto, color_fondo, 0),
			_crear_celda_equipo(e["nombre"], es_jugador, color_texto, color_fondo),
		]
		var celdas_numericas = [
			str(int(e["puntos"])), str(int(e["pg"])),
			str(int(e["pe"])),    str(int(e["pp"])),
			str(int(e["gf"])),    str(int(e["gc"]))
		]
		for c in celdas_numericas.size():
			celdas.append(_crear_celda(celdas_numericas[c], HORIZONTAL_ALIGNMENT_CENTER, color_texto, color_fondo, c + 2))
		clasificacion_container.add_child(_crear_fila_tabla(celdas))


# ── Recibe "resultado" para saber exactamente qué pasó ───────────────────────
func _on_temporada_finalizada(posicion: int, total: int, fichas_bonus: float, tokens_ganados: int, resultado: String) -> void:
	# Se guardan los datos en bruto para poder reconstruir el popup si el
	# jugador cambia de idioma mientras está abierto.
	_datos_popup_fin = {
		"posicion": posicion, "total": total, "fichas_bonus": fichas_bonus,
		"tokens_ganados": tokens_ganados, "resultado": resultado
	}
	# Solo aquí se celebra (confeti + trofeo). Si el popup se reconstruye por un
	# cambio de idioma, no: la celebración es de una sola vez.
	_mostrar_popup_fin_temporada(posicion, total, fichas_bonus, tokens_ganados, resultado, true)

func _mostrar_popup_fin_temporada(posicion: int, total: int, fichas_bonus: float, tokens_ganados: int, resultado: String, celebrar: bool = false) -> void:
	if _popup_fin:
		_popup_fin.queue_free()

	_popup_fin = PanelContainer.new()
	_popup_fin.set_anchors_preset(Control.PRESET_FULL_RECT)
	# Fondo opaco (mismo criterio que el panel del Manual): sin esto se
	# transparentaba la tabla de clasificación detrás y mezclaba los números
	# con el texto del popup.
	var estilo_fondo := StyleBoxFlat.new()
	estilo_fondo.bg_color = Color(0, 0, 0, 1.0)
	_popup_fin.add_theme_stylebox_override("panel", estilo_fondo)

	var margen_popup := Ui.crear_margen()
	margen_popup.add_theme_constant_override("margin_left", 24)
	margen_popup.add_theme_constant_override("margin_right", 24)

	var vbox = VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 20)
	vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL

	# ── Trofeo solo si es campeón ──────────────────────────────────────────
	var trophy: TextureRect = null
	if resultado == "campeon" or resultado == "campeon_tope":
		trophy = TextureRect.new()
		trophy.texture               = load("res://assets/images/trophy.png")
		trophy.custom_minimum_size   = Vector2(110, 110)
		trophy.expand_mode           = TextureRect.EXPAND_IGNORE_SIZE
		trophy.stretch_mode          = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		trophy.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		vbox.add_child(trophy)

	# ── Título según resultado ─────────────────────────────────────────────
	var titulo = Label.new()
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", Ui.FUENTE_TITULO_GRANDE)
	titulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	match resultado:
		"campeon", "campeon_tope":
			titulo.text = tr("LIGA_POPUP_CAMPEON")
			titulo.add_theme_color_override("font_color", Color("#F4C430"))
		"descenso":
			titulo.text = tr("LIGA_POPUP_DESCENSO")
			titulo.add_theme_color_override("font_color", Color("#FF4444"))
		_:
			titulo.text = tr("LIGA_POPUP_FIN_TEMPORADA")
	vbox.add_child(titulo)

	# ── Subtítulo según resultado ──────────────────────────────────────────
	# GameManager ya ha actualizado la división ANTES de emitir la señal, por
	# eso get_nombre_division() devuelve la división NUEVA en ascenso/descenso.
	var subtitulo = Label.new()
	subtitulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitulo.add_theme_font_size_override("font_size", Ui.FUENTE_SUBTITULO)
	subtitulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var nombre_div = GameManager.get_nombre_division()
	match resultado:
		"campeon":
			subtitulo.text = tr("LIGA_POPUP_ASCIENDE").format({"division": nombre_div})
		"campeon_tope":
			subtitulo.text = tr("LIGA_POPUP_CAMPEON_TOPE")
		"descenso":
			subtitulo.text = tr("LIGA_POPUP_DESCIENDE").format({"division": nombre_div})
		_:
			subtitulo.text = tr("LIGA_POPUP_POSICION").format({"pos": posicion, "division": nombre_div})
	vbox.add_child(subtitulo)

	# ── Bonus de recompensa (solo si hay fichas o tokens) ─────────────────
	# Cada parte se pinta por separado: hay temporadas con fichas y sin
	# tokens (casi todas) y alguna con tokens y sin fichas (campeón absoluto).
	var hay_fichas: bool = fichas_bonus > 0
	var hay_tokens: bool = tokens_ganados > 0
	if hay_fichas or hay_tokens:
		var bonus_hbox = HBoxContainer.new()
		bonus_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
		bonus_hbox.add_theme_constant_override("separation", 10)

		if hay_fichas:
			var fichas_lbl = Label.new()
			fichas_lbl.text = tr("LIGA_POPUP_BONUS_FICHAS").format({"n": Utilidades.formatear_compacto(fichas_bonus)})
			fichas_lbl.add_theme_color_override("font_color", Color(0.3, 1.0, 0.3))
			fichas_lbl.add_theme_font_size_override("font_size", Ui.FUENTE_CUERPO)
			bonus_hbox.add_child(fichas_lbl)

		# El separador solo tiene sentido si hay algo a cada lado.
		if hay_fichas and hay_tokens:
			var separador = Label.new()
			separador.text = "  ·  "
			bonus_hbox.add_child(separador)

		if hay_tokens:
			var token_lbl = Label.new()
			token_lbl.text = "+%d" % tokens_ganados
			token_lbl.add_theme_color_override("font_color", Color(1.0, 0.85, 0.2))
			token_lbl.add_theme_font_size_override("font_size", Ui.FUENTE_CUERPO)
			bonus_hbox.add_child(token_lbl)

			var coin_img = TextureRect.new()
			coin_img.texture             = load("res://assets/images/coin_gold.png")
			coin_img.custom_minimum_size = Vector2(Ui.ICONO_TOKEN_PEQUENO, Ui.ICONO_TOKEN_PEQUENO)
			coin_img.expand_mode         = TextureRect.EXPAND_IGNORE_SIZE
			coin_img.stretch_mode        = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			bonus_hbox.add_child(coin_img)

		vbox.add_child(bonus_hbox)

	var btn = Button.new()
	btn.text                  = tr("LIGA_POPUP_NUEVA_TEMPORADA")
	btn.custom_minimum_size   = Vector2(260, 0)
	btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn.pressed.connect(_on_nueva_temporada_pressed)
	vbox.add_child(btn)

	margen_popup.add_child(vbox)
	_popup_fin.add_child(margen_popup)
	add_child(_popup_fin)

	# Celebración al ganar la liga (ver Confeti.gd). Va después de montar todo
	# para que el confeti sea el último hijo y se dibuje por encima.
	if celebrar and trophy != null:
		Confeti.celebrar_campeon(_popup_fin, trophy, titulo)

func _on_nueva_temporada_pressed() -> void:
	# nueva_temporada() emite temporada_iniciada al final, y
	# _on_temporada_iniciada() limpia el último resultado y repinta todo.
	GameManager.nueva_temporada()
	if _popup_fin:
		_popup_fin.queue_free()
		_popup_fin = null
	_datos_popup_fin = {}
