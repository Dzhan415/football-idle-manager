class_name CampusEstadio
extends Control

# ─────────────────────────────────────────────────────────────────────────────
#  CampusEstadio — vista 2D (desde arriba) del estadio y sus edificios.
# ─────────────────────────────────────────────────────────────────────────────
# Es SOLO una vista: no conoce GameManager. EstadioTab le pasa los datos con
# refrescar() y escucha edificio_elegido. Todo se dibuja por código (_draw),
# sin imágenes.
#
#  - Las 4 gradas rodean el campo y CRECEN con su nivel (de una valla fina a
#    una grada gruesa). Cambian de color cada 10 niveles y se vuelven doradas
#    al llegar al máximo.
#  - Los 6 edificios (Tienda, Cafetería, Sala de prensa, Palco VIP, Academia y
#    Entrenador) ganan "pisos" con el nivel. Nivel 0 = solar vacío. Los que
#    siguen bloqueados salen como silueta gris con un candado.
#  - Al subir un nivel, el edificio da un salto con destello dorado y la
#    grada crece despacio en vez de cambiar de golpe.
#  - Un edificio o una grada EN OBRAS (ver GameManager: obras con tiempo) se
#    dibuja con su nivel de siempre, un andamio (o contorno discontinuo) y una
#    pastilla ámbar con la cuenta atrás. EstadioTab lo avisa con set_obras().
#  - Ambiente (solo visual, sin balance): público en las gradas (más denso con el
#    nivel, y una "ola" cuando el estadio va avanzado), focos en las esquinas
#    (aparecen al llegar a nivel 10 las dos gradas contiguas), banderas que
#    ondean y paseantes por los caminos de los edificios construidos. Repinta
#    AMBIENTE_FPS veces por segundo y SOLO con la pestaña a la vista;
#    AMBIENTE_ACTIVO lo apaga del todo.
#  - El círculo central del campo lleva el ESCUDO del club (ver Escudos.gd). Si
#    todavía no existe el PNG, se dibuja un placeholder con la inicial del club.
#  - Las zonas táctiles son Buttons transparentes encima del dibujo (no se
#    usa _gui_input): así vale la regla de scroll táctil de Ui.gd.
#
# Todo se dibuja en un "espacio de diseño" fijo de 494 x 300 que se escala al
# ancho real del control (el ancho útil de la pestaña es ≈ 494 px lógicos).

signal edificio_elegido(id: String)

const ANCHO_DISENO: float = 494.0
const ALTO_DISENO: float  = 300.0

# Ids = los mismos que usa GameManager (_coste_edificio, mejorar_edificio...).
const IDS_GRADAS: Array[String]     = ["gradas_norte", "gradas_sur", "gradas_este", "gradas_oeste"]
const IDS_EDIFICIOS: Array[String]  = ["tienda", "cafeteria", "sala_prensa", "palco_vip", "academia", "entrenador"]

# Campo (vertical: Norte y Sur quedan detrás de las porterías).
const CAMPO: Rect2 = Rect2(199, 66, 96, 150)
const GROSOR_MIN: float         = 5.0
const GROSOR_FONDO_MAX: float   = 34.0   # Norte y Sur
const GROSOR_LATERAL_MAX: float = 44.0   # Este y Oeste
# Hasta dónde se adentra la zona táctil de cada grada en el campo.
const TACTIL_NS_HACIA_CAMPO: float = 32.0
const TACTIL_EO_HACIA_CAMPO: float = 24.0

# Cada edificio ocupa un "solar" de 112 x 90, en dos columnas a los lados.
const ANCHO_SLOT: float = 112.0
const ALTO_SLOT: float  = 90.0
const SLOTS: Dictionary = {
	"tienda":      Rect2(8, 8, ANCHO_SLOT, ALTO_SLOT),
	"cafeteria":   Rect2(8, 102, ANCHO_SLOT, ALTO_SLOT),
	"sala_prensa": Rect2(8, 196, ANCHO_SLOT, ALTO_SLOT),
	"palco_vip":   Rect2(374, 8, ANCHO_SLOT, ALTO_SLOT),
	"academia":    Rect2(374, 102, ANCHO_SLOT, ALTO_SLOT),
	"entrenador":  Rect2(374, 196, ANCHO_SLOT, ALTO_SLOT),
}
# Dentro del solar (coordenadas locales 0..112 x 0..90): huella y alturas.
const HUELLA_X0: float = 16.0
const HUELLA_X1: float = 96.0
const HUELLA_BASE_Y: float = 58.0
const ALTO_TEJADO: float = 22.0

const COLOR_CESPED: Color    = Color("#14502A")
const COLOR_PLAZA: Color     = Color(0.72, 0.70, 0.60, 0.30)
const COLOR_CAMINO: Color    = Color(0.80, 0.74, 0.55, 0.55)
const COLOR_CAMPO_A: Color   = Color("#2E9A4E")
const COLOR_CAMPO_B: Color   = Color("#278A44")
const COLOR_LINEA: Color     = Color(1, 1, 1, 0.85)
const COLOR_MAXIMO: Color    = Ui.COLOR_DORADO
const COLOR_OBRA: Color      = Color("#F4A100")
const COLOR_ANDAMIO: Color   = Color("#FFD866")
const COLORES_TIER: Array[Color] = [
	Color("#8A8F98"),   # 0-9   hormigón
	Color("#2F6FDB"),   # 10-19 azul
	Color("#D64545"),   # 20-29 rojo
	Color("#E8833A"),   # 30-39 naranja
	Color("#8E5BD6"),   # 40-49 morado
]
const COLORES_EDIFICIO: Dictionary = {
	"tienda":      Color("#E8833A"),
	"cafeteria":   Color("#D9A441"),
	"sala_prensa": Color("#3E7BD8"),
	"palco_vip":   Color("#7E3FBF"),
	"academia":    Color("#1FA38A"),
	"entrenador":  Color("#D9534F"),
}

# Ambiente. Apagar AMBIENTE_ACTIVO deja el campus estático (como en la fase 1).
const AMBIENTE_ACTIVO: bool = true
const AMBIENTE_FPS: float = 10.0
const NIVEL_FOCOS: int = 10           # nivel de las 2 gradas contiguas para encender un foco
const PUBLICO_ESPACIO: float = 5.0    # px entre espectadores
const OLA_PERIODO: float = 14.0       # segundos por vuelta completa
const OLA_FRACCION_MIN: float = 0.4   # nivel medio de las gradas (0..1) a partir del cual hay ola
const COLORES_PUBLICO: Array[Color] = [Color(1, 1, 1, 0.92), Color(0.04, 0.09, 0.2, 0.9), Color(0.9, 0.28, 0.3, 0.92), Color(0.96, 0.77, 0.19, 0.92)]
const DURACION_CRECER: float = 0.55
const DURACION_SALTO: float  = 0.45

# Datos recibidos: id -> {nivel, tope, desbloqueado, nombre}.
var _datos: Dictionary = {}
# Nivel que se DIBUJA (puede ir por detrás del real mientras dura la animación).
var _nivel_vis: Dictionary = {}
# Progreso (0..1) del salto/destello de cada id mientras se anima.
var _salto: Dictionary = {}
var _tweens: Dictionary = {}
var _seleccion: String = ""
var _botones: Dictionary = {}
var _esc: float = 1.0
var _estilo_seleccion: StyleBoxFlat
var _caja_normal: StyleBoxFlat
var _caja_dorada: StyleBoxFlat
var _caja_obra: StyleBoxFlat
# Escudo del club en el centro del campo: la textura real (o null = placeholder).
var _escudo: Texture2D = null
var _inicial_club: String = "?"
# Obras en marcha: id -> {"progreso": 0..1, "texto": "01:22"}.
var _obras: Dictionary = {}
# Reloj de la animación ambiente (segundos) y su temporizador.
var _t: float = 0.0
var _reloj: Timer


func _ready() -> void:
	custom_minimum_size.y = ALTO_DISENO
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true

	_estilo_seleccion = StyleBoxFlat.new()
	_estilo_seleccion.bg_color = Color(0, 0, 0, 0)
	_estilo_seleccion.border_color = Ui.COLOR_DORADO
	_estilo_seleccion.set_border_width_all(3)
	_estilo_seleccion.set_corner_radius_all(10)

	_caja_normal = _caja_pastilla(Color(0.04, 0.11, 0.07, 0.92))
	_caja_dorada = _caja_pastilla(COLOR_MAXIMO)
	_caja_obra = _caja_pastilla(COLOR_OBRA)
	_escudo = Escudos.cargar_escudo_club()

	for id in IDS_GRADAS + IDS_EDIFICIOS:
		_crear_boton(id)
	_reposicionar()

	if AMBIENTE_ACTIVO:
		_reloj = Timer.new()
		_reloj.wait_time = 1.0 / AMBIENTE_FPS
		_reloj.autostart = true
		_reloj.timeout.connect(_on_reloj_ambiente)
		add_child(_reloj)


# EstadioTab pasa el nombre del club: de ahí sale la inicial del placeholder.
func set_club(nombre: String) -> void:
	_inicial_club = Escudos.inicial_de(nombre)
	queue_redraw()


# EstadioTab llama a esto con los datos actuales cada vez que cambian.
func refrescar(datos: Dictionary) -> void:
	_datos = datos
	for id in IDS_GRADAS + IDS_EDIFICIOS:
		var objetivo: float = float((datos.get(id, {}) as Dictionary).get("nivel", 0))
		if not _nivel_vis.has(id):
			_nivel_vis[id] = objetivo
		elif not is_equal_approx(float(_nivel_vis[id]), objetivo):
			if objetivo > float(_nivel_vis[id]) and is_visible_in_tree():
				_animar_subida(id, objetivo)
			else:
				# Bajada (prestigio) o pestaña oculta: sin animación.
				_nivel_vis[id] = objetivo
	queue_redraw()


func set_seleccion(id: String) -> void:
	_seleccion = id
	queue_redraw()


# EstadioTab lo llama al cambiar las obras y cada segundo (cuenta atrás).
func set_obras(obras: Dictionary) -> void:
	_obras = obras
	queue_redraw()


func _crear_boton(id: String) -> void:
	var boton := Button.new()
	boton.flat = true
	boton.focus_mode = Control.FOCUS_NONE
	boton.text = ""
	for estado in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		boton.add_theme_stylebox_override(estado, StyleBoxEmpty.new())
	boton.pressed.connect(func(): edificio_elegido.emit(id))
	add_child(boton)
	_botones[id] = boton


# Solo avanza (y repinta) con la pestaña a la vista: oculta no gasta batería.
func _on_reloj_ambiente() -> void:
	if not is_visible_in_tree():
		return
	_t += _reloj.wait_time
	queue_redraw()


func _notification(que: int) -> void:
	if que == NOTIFICATION_RESIZED:
		_reposicionar()


# Escala el espacio de diseño al ancho real, ajusta el alto mínimo y recoloca
# las zonas táctiles.
func _reposicionar() -> void:
	if size.x <= 0.0:
		return
	_esc = size.x / ANCHO_DISENO
	var alto: float = ALTO_DISENO * _esc
	if absf(custom_minimum_size.y - alto) > 0.5:
		custom_minimum_size.y = alto
	for id in _botones:
		var r: Rect2 = _rect_tactil(id)
		var boton: Button = _botones[id]
		boton.position = r.position * _esc
		boton.size = r.size * _esc
	queue_redraw()


func _rect_tactil(id: String) -> Rect2:
	if SLOTS.has(id):
		return SLOTS[id]
	var izq: float = CAMPO.position.x
	var der: float = CAMPO.end.x
	var arriba: float = CAMPO.position.y
	var abajo: float = CAMPO.end.y
	var x0: float = izq - GROSOR_LATERAL_MAX
	var ancho_total: float = (der - izq) + 2.0 * GROSOR_LATERAL_MAX
	match id:
		"gradas_norte":
			return Rect2(x0, arriba - GROSOR_FONDO_MAX, ancho_total, GROSOR_FONDO_MAX + TACTIL_NS_HACIA_CAMPO)
		"gradas_sur":
			return Rect2(x0, abajo - TACTIL_NS_HACIA_CAMPO, ancho_total, GROSOR_FONDO_MAX + TACTIL_NS_HACIA_CAMPO)
		"gradas_oeste":
			return Rect2(x0, arriba + TACTIL_NS_HACIA_CAMPO, GROSOR_LATERAL_MAX + TACTIL_EO_HACIA_CAMPO,
				(abajo - arriba) - 2.0 * TACTIL_NS_HACIA_CAMPO)
		"gradas_este":
			return Rect2(der - TACTIL_EO_HACIA_CAMPO, arriba + TACTIL_NS_HACIA_CAMPO,
				GROSOR_LATERAL_MAX + TACTIL_EO_HACIA_CAMPO, (abajo - arriba) - 2.0 * TACTIL_NS_HACIA_CAMPO)
	return Rect2()


# ─────────────────────────────────────────────────────────────────────────
#  Animación
# ─────────────────────────────────────────────────────────────────────────
func _animar_subida(id: String, objetivo: float) -> void:
	if _tweens.has(id) and is_instance_valid(_tweens[id]):
		(_tweens[id] as Tween).kill()
	var tween := create_tween()
	_tweens[id] = tween
	tween.set_parallel(true)
	tween.tween_method(_poner_nivel.bind(id), float(_nivel_vis[id]), objetivo, DURACION_CRECER)\
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_method(_poner_salto.bind(id), 0.0, 1.0, DURACION_SALTO)
	tween.finished.connect(func():
		_salto.erase(id)
		queue_redraw()
	)


func _poner_nivel(valor: float, id: String) -> void:
	_nivel_vis[id] = valor
	queue_redraw()


func _poner_salto(valor: float, id: String) -> void:
	_salto[id] = valor
	queue_redraw()


# ─────────────────────────────────────────────────────────────────────────
#  Dibujo
# ─────────────────────────────────────────────────────────────────────────
func _draw() -> void:
	if _esc <= 0.0:
		return
	var fuente: Font = get_theme_default_font()
	_transformar(Vector2.ZERO, 1.0)

	_dibujar_fondo()
	_dibujar_paseantes()
	_dibujar_gradas(fuente)
	_dibujar_publico()
	_dibujar_campo()
	_dibujar_focos()
	_dibujar_banderas()
	_dibujar_obras_gradas()
	for id in IDS_GRADAS:
		_dibujar_pastilla_grada(id, fuente)
	_dibujar_seleccion_grada()

	for id in IDS_EDIFICIOS:
		_dibujar_edificio(id, fuente)

	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# Escala de diseño -> píxeles, con origen "origen" (en espacio de diseño) y un
# factor extra "k" aplicado desde el origen (para el salto de un edificio).
func _transformar(origen: Vector2, k: float) -> void:
	draw_set_transform(origen * _esc, 0.0, Vector2(_esc * k, _esc * k))


func _dibujar_fondo() -> void:
	draw_rect(Rect2(0, 0, ANCHO_DISENO, ALTO_DISENO), COLOR_CESPED)
	# Bandas de césped cortado.
	var y: float = 0.0
	var clara: bool = false
	while y < ALTO_DISENO:
		if clara:
			draw_rect(Rect2(0, y, ANCHO_DISENO, 20.0), Color(1, 1, 1, 0.035))
		clara = not clara
		y += 20.0
	# Plaza bajo el estadio y caminos hacia los edificios.
	draw_rect(Rect2(138, 22, 218, 256), COLOR_PLAZA)
	for fila in [53.0, 147.0, 241.0]:
		draw_rect(Rect2(112, fila - 5.0, 40.0, 10.0), COLOR_CAMINO)
		draw_rect(Rect2(342, fila - 5.0, 40.0, 10.0), COLOR_CAMINO)
	draw_rect(Rect2(236, 262, 22, 38), COLOR_CAMINO)
	# Unos árboles para dar vida a los huecos.
	for p in [Vector2(30, 290), Vector2(66, 292), Vector2(102, 288), Vector2(392, 288),
			Vector2(428, 292), Vector2(464, 290), Vector2(135, 296), Vector2(359, 296)]:
		draw_circle(p, 8.0, Color("#0E3E20"))
		draw_circle(p + Vector2(-2, -2), 5.5, Color("#1E6B38"))


func _grosor(id: String) -> float:
	var d: Dictionary = _datos.get(id, {})
	var tope: float = maxf(1.0, float(d.get("tope", 30)))
	var maximo: float = GROSOR_FONDO_MAX if (id == "gradas_norte" or id == "gradas_sur") else GROSOR_LATERAL_MAX
	var f: float = clampf(float(_nivel_vis.get(id, 0.0)) / tope, 0.0, 1.0)
	return GROSOR_MIN + (maximo - GROSOR_MIN) * f


func _color_grada(id: String) -> Color:
	var d: Dictionary = _datos.get(id, {})
	var nivel: float = float(_nivel_vis.get(id, 0.0))
	if nivel >= float(d.get("tope", 30)) - 0.01:
		return COLOR_MAXIMO
	return COLORES_TIER[mini(int(nivel / 10.0), COLORES_TIER.size() - 1)]


# Los 4 puntos de cada grada (trapecios que se juntan en diagonal en las esquinas).
func _poligono_grada(id: String) -> PackedVector2Array:
	var L: float = CAMPO.position.x
	var R: float = CAMPO.end.x
	var T: float = CAMPO.position.y
	var B: float = CAMPO.end.y
	var tN: float = _grosor("gradas_norte")
	var tS: float = _grosor("gradas_sur")
	var tE: float = _grosor("gradas_este")
	var tO: float = _grosor("gradas_oeste")
	match id:
		"gradas_norte":
			return PackedVector2Array([Vector2(L - tO, T - tN), Vector2(R + tE, T - tN), Vector2(R, T), Vector2(L, T)])
		"gradas_sur":
			return PackedVector2Array([Vector2(L, B), Vector2(R, B), Vector2(R + tE, B + tS), Vector2(L - tO, B + tS)])
		"gradas_oeste":
			return PackedVector2Array([Vector2(L - tO, T - tN), Vector2(L, T), Vector2(L, B), Vector2(L - tO, B + tS)])
	return PackedVector2Array([Vector2(R, T), Vector2(R + tE, T - tN), Vector2(R + tE, B + tS), Vector2(R, B)])


func _dibujar_gradas(_fuente: Font) -> void:
	var L: float = CAMPO.position.x
	var R: float = CAMPO.end.x
	var T: float = CAMPO.position.y
	var B: float = CAMPO.end.y
	var tN: float = _grosor("gradas_norte")
	var tS: float = _grosor("gradas_sur")
	var tE: float = _grosor("gradas_este")
	var tO: float = _grosor("gradas_oeste")

	for id in IDS_GRADAS:
		var color: Color = _color_grada(id)
		draw_colored_polygon(_poligono_grada(id), color)

	# Filas de asientos: una línea oscura cada ~5 px, que une bien en las esquinas.
	var filas_color: Color = Color(0, 0, 0, 0.28)
	var n_fondo: int = int(maxf(tN, tS) / 5.0)
	var n_lat: int = int(maxf(tE, tO) / 5.0)
	for k in range(1, maxi(n_fondo, n_lat)):
		var f_n: float = clampf(float(k) / maxf(1.0, float(int(tN / 5.0))), 0.0, 1.0)
		var f_s: float = clampf(float(k) / maxf(1.0, float(int(tS / 5.0))), 0.0, 1.0)
		var f_e: float = clampf(float(k) / maxf(1.0, float(int(tE / 5.0))), 0.0, 1.0)
		var f_o: float = clampf(float(k) / maxf(1.0, float(int(tO / 5.0))), 0.0, 1.0)
		if k < int(tN / 5.0):
			draw_line(Vector2(L - tO * f_o, T - tN * f_n), Vector2(R + tE * f_e, T - tN * f_n), filas_color, 1.0)
		if k < int(tS / 5.0):
			draw_line(Vector2(L - tO * f_o, B + tS * f_s), Vector2(R + tE * f_e, B + tS * f_s), filas_color, 1.0)
		if k < int(tO / 5.0):
			draw_line(Vector2(L - tO * f_o, T - tN * f_n), Vector2(L - tO * f_o, B + tS * f_s), filas_color, 1.0)
		if k < int(tE / 5.0):
			draw_line(Vector2(R + tE * f_e, T - tN * f_n), Vector2(R + tE * f_e, B + tS * f_s), filas_color, 1.0)

	# Techo: borde exterior más grueso en las gradas que ya van por la mitad.
	for id in IDS_GRADAS:
		var d: Dictionary = _datos.get(id, {})
		var nivel: float = float(_nivel_vis.get(id, 0.0))
		if nivel >= float(d.get("tope", 30)) * 0.5:
			var p: PackedVector2Array = _poligono_grada(id)
			var borde: Color = _color_grada(id).darkened(0.45)
			match id:
				"gradas_norte": draw_line(p[0], p[1], borde, 3.0)
				"gradas_sur":   draw_line(p[3], p[2], borde, 3.0)
				"gradas_oeste": draw_line(p[0], p[3], borde, 3.0)
				"gradas_este":  draw_line(p[1], p[2], borde, 3.0)

	# Destello dorado de la grada que acaba de subir.
	for id in IDS_GRADAS:
		if _salto.has(id):
			var a: float = sin(PI * float(_salto[id]))
			var contorno: PackedVector2Array = _poligono_grada(id)
			contorno.append(contorno[0])
			draw_polyline(contorno, Color(1.0, 0.95, 0.5, a), 4.0)


func _dibujar_campo() -> void:
	draw_rect(CAMPO, COLOR_CAMPO_A)
	var franja: float = CAMPO.size.y / 6.0
	for i in range(0, 6, 2):
		draw_rect(Rect2(CAMPO.position.x, CAMPO.position.y + franja * float(i), CAMPO.size.x, franja), COLOR_CAMPO_B)
	draw_rect(CAMPO, COLOR_LINEA, false, 1.5)
	var cx: float = CAMPO.position.x + CAMPO.size.x * 0.5
	var cy: float = CAMPO.position.y + CAMPO.size.y * 0.5
	draw_line(Vector2(CAMPO.position.x, cy), Vector2(CAMPO.end.x, cy), COLOR_LINEA, 1.5)
	draw_arc(Vector2(cx, cy), 16.0, 0.0, TAU, 28, COLOR_LINEA, 1.5)
	# Escudo del club en el centro. Con el PNG real se dibuja la textura; sin él,
	# un placeholder (escudo genérico con la inicial).
	if _escudo != null:
		draw_texture_rect(_escudo, Rect2(cx - 13.0, cy - 13.0, 26.0, 26.0), false)
	else:
		Escudos.dibujar_placeholder(self, Vector2(cx, cy - 1.0), 11.0, _inicial_club, get_theme_default_font())
	# Áreas.
	draw_rect(Rect2(cx - 28.0, CAMPO.position.y, 56.0, 22.0), COLOR_LINEA, false, 1.5)
	draw_rect(Rect2(cx - 28.0, CAMPO.end.y - 22.0, 56.0, 22.0), COLOR_LINEA, false, 1.5)
	draw_rect(Rect2(cx - 13.0, CAMPO.position.y, 26.0, 8.0), COLOR_LINEA, false, 1.5)
	draw_rect(Rect2(cx - 13.0, CAMPO.end.y - 8.0, 26.0, 8.0), COLOR_LINEA, false, 1.5)


# Etiqueta de nivel de una grada, en el centro de su borde exterior.
func _dibujar_pastilla_grada(id: String, fuente: Font) -> void:
	var p: PackedVector2Array = _poligono_grada(id)
	var centro: Vector2
	match id:
		"gradas_norte": centro = (p[0] + p[1]) * 0.5
		"gradas_sur":   centro = (p[3] + p[2]) * 0.5
		"gradas_oeste": centro = (p[0] + p[3]) * 0.5
		_:              centro = (p[1] + p[2]) * 0.5
	var d: Dictionary = _datos.get(id, {})
	var nivel: int = int(round(float(_nivel_vis.get(id, 0.0))))
	var maximo: bool = nivel >= int(d.get("tope", 30))
	if _obras.has(id):
		_pastilla(centro, String((_obras[id] as Dictionary).get("texto", "")), false, fuente, true)
		return
	_pastilla(centro, str(nivel), maximo, fuente)


# ── Ambiente ──────────────────────────────────────────────────────────────
# Número "aleatorio" estable (0..1) para un par de enteros: el público no
# parpadea entre repintados porque cada asiento siempre sale igual.
func _ruido(a: int, b: int) -> float:
	var h: int = (a * 73856093) ^ (b * 19349663)
	h = (h ^ (h >> 13)) * 1274126177
	return float(h & 0xFFFF) / 65535.0


# Espectadores en las filas de cada grada. Más densos cuanto más nivel; con las
# gradas ya avanzadas, una ola da la vuelta al estadio.
func _dibujar_publico() -> void:
	var L: float = CAMPO.position.x
	var R: float = CAMPO.end.x
	var T: float = CAMPO.position.y
	var B: float = CAMPO.end.y
	var tN: float = _grosor("gradas_norte")
	var tS: float = _grosor("gradas_sur")
	var tE: float = _grosor("gradas_este")
	var tO: float = _grosor("gradas_oeste")

	# Nivel medio de las 4 gradas (0..1) para decidir si hay ola.
	var suma: float = 0.0
	for g in IDS_GRADAS:
		var dg: Dictionary = _datos.get(g, {})
		suma += clampf(float(_nivel_vis.get(g, 0.0)) / maxf(1.0, float(dg.get("tope", 30))), 0.0, 1.0)
	var con_ola: bool = (suma / 4.0) >= OLA_FRACCION_MIN
	var frente: float = fposmod(_t / OLA_PERIODO, 1.0)

	for i in range(IDS_GRADAS.size()):
		var id: String = IDS_GRADAS[i]
		var d: Dictionary = _datos.get(id, {})
		var nivel: float = float(_nivel_vis.get(id, 0.0))
		if nivel < 3.0:
			continue
		var densidad: float = clampf(nivel / maxf(1.0, float(d.get("tope", 30))), 0.15, 1.0) * 0.8
		var grosor: float = _grosor(id)
		var filas: int = int(grosor / 5.0)
		for k in range(filas):
			var f: float = (float(k) + 0.5) / float(filas)
			# Extremo inicial y final de la fila, según la grada (siguen la diagonal de las esquinas).
			var a: Vector2
			var b: Vector2
			var base_s: float
			var invertida: bool = false
			match id:
				"gradas_norte":
					a = Vector2(L - tO * f, T - tN * f); b = Vector2(R + tE * f, T - tN * f); base_s = 0.0
				"gradas_este":
					a = Vector2(R + tE * f, T - tN * f); b = Vector2(R + tE * f, B + tS * f); base_s = 0.25
				"gradas_sur":
					a = Vector2(L - tO * f, B + tS * f); b = Vector2(R + tE * f, B + tS * f); base_s = 0.5; invertida = true
				_:
					a = Vector2(L - tO * f, T - tN * f); b = Vector2(L - tO * f, B + tS * f); base_s = 0.75; invertida = true
			var columnas: int = int(a.distance_to(b) / PUBLICO_ESPACIO)
			for j in range(columnas):
				if _ruido(i * 1000 + k, j) > densidad:
					continue
				var u: float = (float(j) + 0.5) / float(columnas)
				var p: Vector2 = a.lerp(b, u)
				var color: Color = COLORES_PUBLICO[int(_ruido(j, i * 77 + k) * 4.0) % 4]
				if con_ola:
					var s: float = base_s + (1.0 - u if invertida else u) * 0.25
					var dist: float = absf(fposmod(s - frente + 0.5, 1.0) - 0.5)
					if dist < 0.035:
						var alzado: float = 2.2 * (1.0 - dist / 0.035)
						p.y -= alzado
						color = color.lightened(0.35)
				draw_rect(Rect2(p.x - 1.0, p.y - 1.0, 2.2, 2.2), color)


# Focos en las 4 esquinas: aparecen cuando las dos gradas contiguas llegan a
# NIVEL_FOCOS. Cada uno proyecta un haz suave sobre el campo.
func _dibujar_focos() -> void:
	var L: float = CAMPO.position.x
	var R: float = CAMPO.end.x
	var T: float = CAMPO.position.y
	var B: float = CAMPO.end.y
	var tN: float = _grosor("gradas_norte")
	var tS: float = _grosor("gradas_sur")
	var tE: float = _grosor("gradas_este")
	var tO: float = _grosor("gradas_oeste")
	var centro: Vector2 = CAMPO.get_center()
	# [esquina exterior, desplazamiento hacia fuera, gradas contiguas]
	var esquinas: Array = [
		[Vector2(L - tO, T - tN), Vector2(-7, -5), "gradas_norte", "gradas_oeste"],
		[Vector2(R + tE, T - tN), Vector2(7, -5), "gradas_norte", "gradas_este"],
		[Vector2(R + tE, B + tS), Vector2(7, 5), "gradas_sur", "gradas_este"],
		[Vector2(L - tO, B + tS), Vector2(-7, 5), "gradas_sur", "gradas_oeste"],
	]
	for n in range(esquinas.size()):
		var e: Array = esquinas[n]
		var nivel_min: float = minf(float(_nivel_vis.get(e[2], 0.0)), float(_nivel_vis.get(e[3], 0.0)))
		if nivel_min < float(NIVEL_FOCOS):
			continue
		var base: Vector2 = (e[0] as Vector2) + (e[1] as Vector2)
		var lampara: Vector2 = base + Vector2(0, -15)
		var maximo: bool = true
		for g in [e[2], e[3]]:
			maximo = maximo and float(_nivel_vis.get(g, 0.0)) >= float((_datos.get(g, {}) as Dictionary).get("tope", 30)) - 0.01
		# Haz de luz hacia el centro del campo (pulsa muy poco).
		var pulso: float = 0.03 * sin(_t * 2.0 + float(n))
		var alfa: float = (0.20 if maximo else 0.12) + pulso
		var dir: Vector2 = (centro - lampara).normalized()
		var perp: Vector2 = Vector2(-dir.y, dir.x)
		draw_colored_polygon(PackedVector2Array([lampara + perp * 2.0, lampara - perp * 2.0,
			lampara + dir * 120.0 - perp * 34.0, lampara + dir * 120.0 + perp * 34.0]), Color(1.0, 0.96, 0.7, alfa))
		# Poste y cabeza de la lámpara.
		draw_line(base, lampara, Color("#8A8F98"), 2.0)
		draw_rect(Rect2(lampara.x - 5.0, lampara.y - 3.0, 10.0, 5.0), Color("#3A3F47"))
		for dx in [-3.0, 0.0, 3.0]:
			draw_rect(Rect2(lampara.x + dx - 1.0, lampara.y - 2.0, 2.0, 3.0), Color("#FFF3B0"))


# Dos banderas en el borde exterior de la grada Norte.
func _dibujar_banderas() -> void:
	var L: float = CAMPO.position.x
	var R: float = CAMPO.end.x
	var T: float = CAMPO.position.y
	var tN: float = _grosor("gradas_norte")
	var puntos: Array = [[Vector2(L + 14.0, T - tN - 1.0), Color("#E5484D")], [Vector2(R - 14.0, T - tN - 1.0), Color("#F4C430")]]
	for n in range(puntos.size()):
		var mastil: Vector2 = puntos[n][0]
		var ondeo: float = 2.2 * sin(_t * 3.5 + float(n) * 1.9)
		draw_line(mastil, mastil + Vector2(0, -16), Color("#EDEDED"), 2.0)
		draw_colored_polygon(PackedVector2Array([mastil + Vector2(0, -16), mastil + Vector2(12 + ondeo, -13 + ondeo * 0.4), mastil + Vector2(0, -9)]), puntos[n][1])


# Personitas que van y vienen por el camino de cada edificio ya construido.
func _dibujar_paseantes() -> void:
	var filas: Array = [53.0, 147.0, 241.0]
	var por_lado: Array = [["tienda", "cafeteria", "sala_prensa"], ["palco_vip", "academia", "entrenador"]]
	for lado in range(2):
		var x0: float = 116.0 if lado == 0 else 346.0
		var x1: float = 148.0 if lado == 0 else 378.0
		for fila in range(3):
			var id: String = por_lado[lado][fila]
			var d: Dictionary = _datos.get(id, {})
			if not bool(d.get("desbloqueado", true)) or float(_nivel_vis.get(id, 0.0)) < 1.0:
				continue
			# Dos paseantes por camino, en fases distintas.
			for q in range(2):
				var fase: float = float(lado * 7 + fila * 3 + q) * 1.7
				var u: float = 0.5 + 0.5 * sin(_t * 0.55 + fase)
				var pos := Vector2(lerpf(x0, x1, u), float(filas[fila]) + (3.0 if q == 1 else -3.0))
				draw_circle(pos + Vector2(0, 1.5), 2.1, COLORES_PUBLICO[(lado * 3 + fila + q) % 4].darkened(0.1))
				draw_circle(pos + Vector2(0, -1.6), 1.4, Color("#F2C9A0"))


# Contorno discontinuo ámbar alrededor de las gradas que están en obras.
func _dibujar_obras_gradas() -> void:
	for id in IDS_GRADAS:
		if not _obras.has(id):
			continue
		var p: PackedVector2Array = _poligono_grada(id)
		for i in range(p.size()):
			_linea_discontinua(p[i], p[(i + 1) % p.size()], COLOR_ANDAMIO, 3.0)


func _linea_discontinua(a: Vector2, b: Vector2, color: Color, grosor: float) -> void:
	var largo: float = a.distance_to(b)
	if largo < 0.5:
		return
	var dir: Vector2 = (b - a) / largo
	var d: float = 0.0
	while d < largo:
		draw_line(a + dir * d, a + dir * minf(d + 6.0, largo), color, grosor)
		d += 11.0


func _dibujar_seleccion_grada() -> void:
	if not IDS_GRADAS.has(_seleccion):
		return
	var contorno: PackedVector2Array = _poligono_grada(_seleccion)
	contorno.append(contorno[0])
	draw_polyline(contorno, Ui.COLOR_DORADO, 3.0)


# Pastilla redonda con un texto corto (nivel). Centrada en "centro".
func _pastilla(centro: Vector2, texto: String, dorada: bool, fuente: Font, obra: bool = false) -> void:
	var tam: int = 11
	var ancho: float = maxf(20.0, fuente.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x + 10.0)
	var rect := Rect2(centro - Vector2(ancho * 0.5, 7.5), Vector2(ancho, 15.0))
	var texto_color: Color = Color("#1A1A1A") if (dorada or obra) else Color.WHITE
	var caja: StyleBoxFlat = _caja_obra if obra else (_caja_dorada if dorada else _caja_normal)
	draw_style_box(caja, rect)
	draw_string(fuente, Vector2(rect.position.x, rect.position.y + 11.5), texto,
		HORIZONTAL_ALIGNMENT_CENTER, ancho, tam, texto_color)


func _caja_pastilla(color: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(8)
	s.border_color = Color(1, 1, 1, 0.35)
	s.set_border_width_all(1)
	return s


# ─────────────────────────────────────────────────────────────────────────
#  Edificios
# ─────────────────────────────────────────────────────────────────────────
func _dibujar_edificio(id: String, fuente: Font) -> void:
	var slot: Rect2 = SLOTS[id]
	var d: Dictionary = _datos.get(id, {})
	var desbloqueado: bool = bool(d.get("desbloqueado", true))
	var nivel: float = float(_nivel_vis.get(id, 0.0))
	var tope: int = int(d.get("tope", 50))
	var nombre: String = String(d.get("nombre", ""))

	# Salto: se escala desde el centro del solar. El resto se dibuja en
	# coordenadas locales del solar (0..112 x 0..94).
	var k: float = 1.0
	if _salto.has(id):
		k = 1.0 + 0.10 * sin(PI * float(_salto[id]))
	var centro: Vector2 = slot.position + slot.size * 0.5
	_transformar(centro - slot.size * 0.5 * k, k)

	var color_base: Color = COLORES_EDIFICIO[id]
	if not desbloqueado:
		color_base = Color("#6E7378")

	if desbloqueado and nivel < 0.5:
		_dibujar_solar_vacio(color_base)
	else:
		_dibujar_cuerpo(id, color_base, nivel, desbloqueado)

	# Nombre y nivel.
	var color_nombre: Color = Color.WHITE if desbloqueado else Ui.COLOR_TEXTO_SUAVE
	_dibujar_nombre(fuente, nombre, 72.0, color_nombre)
	if desbloqueado:
		var n: int = int(round(nivel))
		if _obras.has(id):
			_pastilla(Vector2(ANCHO_SLOT * 0.5, 82.0), String((_obras[id] as Dictionary).get("texto", "")), false, fuente, true)
		else:
			_pastilla(Vector2(ANCHO_SLOT * 0.5, 82.0), tr("ESTADIO_CAMPUS_NIVEL").format({"n": n}), n >= tope, fuente)

	# Marca de selección y destello de subida.
	if _seleccion == id:
		draw_style_box(_estilo_seleccion, Rect2(-1, -1, ANCHO_SLOT + 2.0, ALTO_SLOT + 2.0))
	if _salto.has(id):
		var a: float = sin(PI * float(_salto[id]))
		var brillo := StyleBoxFlat.new()
		brillo.bg_color = Color(1.0, 0.95, 0.5, 0.0)
		brillo.border_color = Color(1.0, 0.95, 0.5, a)
		brillo.set_border_width_all(4)
		brillo.set_corner_radius_all(12)
		draw_style_box(brillo, Rect2(-3, -3, ANCHO_SLOT + 6.0, ALTO_SLOT + 6.0))

	_transformar(Vector2.ZERO, 1.0)


# Nombre del edificio: si no cabe en el solar baja la letra (13 -> 10) y, como
# último recurso, lo recorta con "…" (p. ej. "Academia de Fútbol" en otro idioma).
func _dibujar_nombre(fuente: Font, texto: String, y: float, color: Color) -> void:
	var disponible: float = ANCHO_SLOT - 2.0
	var tam: int = 13
	while tam > 10 and fuente.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x > disponible:
		tam -= 1
	while texto.length() > 3 and fuente.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x > disponible:
		texto = texto.substr(0, texto.length() - 2).strip_edges() + "…" if not texto.ends_with("…") else texto.substr(0, texto.length() - 2) + "…"
	draw_string(fuente, Vector2(0, y), texto, HORIZONTAL_ALIGNMENT_CENTER, ANCHO_SLOT, tam, color)


func _dibujar_solar_vacio(color: Color) -> void:
	var rect := Rect2(HUELLA_X0, HUELLA_BASE_Y - 26.0, HUELLA_X1 - HUELLA_X0, 26.0)
	draw_rect(rect, Color(0, 0, 0, 0.18))
	# Contorno discontinuo + valla de obra.
	var x: float = rect.position.x
	while x < rect.end.x:
		var x2: float = minf(x + 8.0, rect.end.x)
		draw_line(Vector2(x, rect.position.y), Vector2(x2, rect.position.y), Color(1, 1, 1, 0.55), 2.0)
		draw_line(Vector2(x, rect.end.y), Vector2(x2, rect.end.y), Color(1, 1, 1, 0.55), 2.0)
		x += 14.0
	draw_line(Vector2(rect.position.x, rect.position.y), Vector2(rect.position.x, rect.end.y), Color(1, 1, 1, 0.55), 2.0)
	draw_line(Vector2(rect.end.x, rect.position.y), Vector2(rect.end.x, rect.end.y), Color(1, 1, 1, 0.55), 2.0)
	# Un "+" del color del edificio.
	var c: Vector2 = rect.get_center()
	draw_line(c + Vector2(-7, 0), c + Vector2(7, 0), color.lightened(0.2), 3.0)
	draw_line(c + Vector2(0, -7), c + Vector2(0, 7), color.lightened(0.2), 3.0)


func _dibujar_cuerpo(id: String, color: Color, nivel: float, desbloqueado: bool) -> void:
	# Pisos: 1 (niveles 1-9) hasta 6 (nivel 50). Bloqueado = un piso, en gris.
	var pisos: float = 1.0 if not desbloqueado else clampf(1.0 + floorf(nivel / 10.0), 1.0, 6.0)
	var altura: float = 2.0 + pisos * 4.5
	var alfa: float = 1.0 if desbloqueado else 0.62
	var x0: float = HUELLA_X0
	var ancho: float = HUELLA_X1 - HUELLA_X0
	var y_frente: float = HUELLA_BASE_Y - altura
	var y_tejado: float = y_frente - ALTO_TEJADO

	# Sombra, fachada y tejado.
	draw_rect(Rect2(x0 + 4.0, HUELLA_BASE_Y - 2.0, ancho, 6.0), Color(0, 0, 0, 0.25 * alfa))
	var fachada: Color = color.darkened(0.38)
	fachada.a = alfa
	draw_rect(Rect2(x0, y_frente, ancho, altura), fachada)
	# Ventanas: una fila por piso.
	var ventana: Color = Color(1, 1, 1, 0.30 * alfa)
	for piso in range(int(pisos)):
		var vy: float = y_frente + 1.5 + float(piso) * 4.5
		for vx in range(int(x0) + 6, int(x0 + ancho) - 6, 12):
			draw_rect(Rect2(float(vx), vy, 6.0, 3.0), ventana)
	var tejado: Color = color
	tejado.a = alfa
	draw_rect(Rect2(x0, y_tejado, ancho, ALTO_TEJADO), tejado)
	draw_rect(Rect2(x0, y_tejado, ancho, ALTO_TEJADO), Color(0, 0, 0, 0.35 * alfa), false, 1.5)

	if not desbloqueado:
		_dibujar_candado(Vector2(x0 + ancho * 0.5, y_tejado + ALTO_TEJADO * 0.5))
		return

	# Detalle propio de cada edificio sobre el tejado.
	var c: Vector2 = Vector2(x0 + ancho * 0.5, y_tejado + ALTO_TEJADO * 0.5)
	match id:
		"tienda":
			# Toldo a rayas.
			for i in range(8):
				var rayas: Color = Color.WHITE if i % 2 == 0 else color.darkened(0.25)
				draw_rect(Rect2(x0 + float(i) * (ancho / 8.0), y_tejado + ALTO_TEJADO - 9.0, ancho / 8.0, 9.0), rayas)
		"cafeteria":
			draw_circle(c + Vector2(-20, 0), 7.0, Color("#FFF3D6"))
			draw_circle(c + Vector2(20, 0), 7.0, Color("#FFF3D6"))
			draw_circle(c + Vector2(-20, 0), 2.5, color.darkened(0.3))
			draw_circle(c + Vector2(20, 0), 2.5, color.darkened(0.3))
		"sala_prensa":
			draw_line(c + Vector2(0, 4), c + Vector2(0, -8), Color("#DDE6F5"), 2.0)
			draw_circle(c + Vector2(0, -9), 2.5, Color("#FF5A5A"))
			draw_arc(c + Vector2(0, -3), 7.0, PI * 1.15, PI * 1.85, 8, Color("#DDE6F5"), 1.5)
		"palco_vip":
			draw_rect(Rect2(x0 + 3.0, y_tejado + 3.0, ancho - 6.0, ALTO_TEJADO - 6.0), Ui.COLOR_DORADO, false, 2.0)
			draw_circle(c, 3.0, Ui.COLOR_DORADO)
		"academia":
			var mastil: Vector2 = Vector2(x0 + ancho - 14.0, y_tejado + 5.0)
			draw_line(mastil, mastil + Vector2(0, -13), Color("#EDEDED"), 2.0)
			var ondeo: float = 1.8 * sin(_t * 4.0)
			draw_colored_polygon(PackedVector2Array([mastil + Vector2(0, -13), mastil + Vector2(11 + ondeo, -10 + ondeo * 0.4), mastil + Vector2(0, -7)]), Color("#FF5A5A"))
		"entrenador":
			draw_circle(c, 6.0, Color("#FFF3D6"))
			draw_circle(c, 3.0, color.darkened(0.3))
			draw_rect(Rect2(c.x + 4.0, c.y - 3.0, 10.0, 5.0), Color("#FFF3D6"))
	if _obras.has(id):
		_dibujar_andamio(x0, ancho, y_tejado)


# Andamio de obra: postes, travesaños y diagonales amarillos sobre el edificio.
func _dibujar_andamio(x0: float, ancho: float, y_tejado: float) -> void:
	var arriba: float = y_tejado - 4.0
	var abajo: float = HUELLA_BASE_Y + 3.0
	var medio: float = (arriba + abajo) * 0.5
	var izq: float = x0 - 4.0
	var der: float = x0 + ancho + 4.0
	var centro: float = x0 + ancho * 0.5
	for px in [izq, centro, der]:
		draw_line(Vector2(px, arriba), Vector2(px, abajo), COLOR_ANDAMIO, 2.0)
	for py in [arriba, medio, abajo]:
		draw_line(Vector2(izq, py), Vector2(der, py), COLOR_ANDAMIO, 2.0)
	var diag: Color = Color(COLOR_ANDAMIO.r, COLOR_ANDAMIO.g, COLOR_ANDAMIO.b, 0.75)
	draw_line(Vector2(izq, abajo), Vector2(centro, medio), diag, 1.5)
	draw_line(Vector2(centro, abajo), Vector2(der, medio), diag, 1.5)
	draw_line(Vector2(izq, medio), Vector2(centro, arriba), diag, 1.5)
	draw_line(Vector2(centro, medio), Vector2(der, arriba), diag, 1.5)


func _dibujar_candado(c: Vector2) -> void:
	draw_arc(c + Vector2(0, -3), 5.0, PI, TAU, 10, Color("#F1F1F1"), 2.5)
	draw_rect(Rect2(c.x - 7.0, c.y - 3.0, 14.0, 11.0), Color("#F1F1F1"))
	draw_circle(c + Vector2(0, 2.5), 1.8, Color("#555A60"))
