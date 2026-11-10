class_name Confeti
extends Control

# ─────────────────────────────────────────
#  CONFETI DE CELEBRACIÓN
# ─────────────────────────────────────────
# Se usa al ganar la liga (LigaTab). Va dibujado a mano en vez de con
# CPUParticles2D para que cada trozo aletee de verdad: gira, se "da la
# vuelta" (se aplana y se oscurece al verse de canto) y se mece al caer,
# que es lo que hace que parezca papel y no cuadraditos cayendo.
#
# Secuencia (unos 6-7 s en total; lo fuerte pasa en los primeros 3):
#   - Dos cañones, uno en cada esquina de abajo, disparan hacia el centro en
#     tres ráfagas (0,0 s / 0,4 s / 0,8 s), cada vez más pequeñas.
#   - Mientras tanto cae una lluvia fina desde arriba.
#   - Los trozos frenan rápido (el papel tiene mucho rozamiento) y acaban
#     cayendo despacio, mecidos de lado a lado.
# Cuando no queda ningún trozo, el nodo se borra solo.
#
# Es un Control con mouse_filter = IGNORE: nunca se queda con un toque, así
# que los botones que haya debajo (p. ej. "Nueva temporada") siguen
# funcionando. Colócalo como ÚLTIMO hijo del contenedor para que se dibuje
# por encima.
#
# Uso: Confeti.celebrar_campeon(popup, trofeo, titulo) hace todo (espera a
# que el popup se vea, anima trofeo y título y lanza el confeti).

const COLORES: Array[Color] = [
	Color("#F4C430"), Color("#2FA85A"), Color("#FFFFFF"),
	Color("#5BC0EB"), Color("#E85D75"), Color("#FF9F1C"),
]
const GRAVEDAD: float = 700.0
# El rozamiento sube con la edad: al principio casi nada (el disparo sube
# alto) y después mucho (el trozo flota en vez de caer como una piedra).
const ROZAMIENTO_INICIAL: float = 0.7
const ROZAMIENTO_FINAL: float = 4.6
const TIEMPO_ROZAMIENTO: float = 1.4
const DURACION_LLUVIA: float = 2.2
const RITMO_LLUVIA: float = 36.0      # trozos por segundo
const SALTO_MAX_DT: float = 0.05      # evita saltos si el móvil se atasca un frame
# Ráfagas de cada cañón: tiempo (s) y número de trozos.
const RAFAGAS: Array = [[0.0, 38], [0.4, 26], [0.8, 18]]

var _piezas: Array[Dictionary] = []
var _tiempo: float = 0.0
var _acumulado_lluvia: float = 0.0
var _rafagas_pendientes: Array = []
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rng.randomize()
	_rafagas_pendientes = RAFAGAS.duplicate()


func _process(delta: float) -> void:
	avanzar(minf(delta, SALTO_MAX_DT))
	queue_redraw()


# Un paso de simulación. Público para poder probarlo con pasos fijos.
func avanzar(dt: float) -> void:
	_tiempo += dt
	var ancho: float = _ancho()
	var alto: float = _alto()

	while not _rafagas_pendientes.is_empty() and _tiempo >= float(_rafagas_pendientes[0][0]):
		var n: int = int(_rafagas_pendientes[0][1])
		_rafagas_pendientes.pop_front()
		_disparar_canon(n, true, ancho, alto)
		_disparar_canon(n, false, ancho, alto)

	if _tiempo < DURACION_LLUVIA:
		_acumulado_lluvia += RITMO_LLUVIA * dt
		while _acumulado_lluvia >= 1.0:
			_acumulado_lluvia -= 1.0
			_crear_lluvia(ancho)

	var vivas: Array[Dictionary] = []
	for p in _piezas:
		var edad: float = float(p["edad"]) + dt
		p["edad"] = edad
		var roce: float = lerpf(ROZAMIENTO_INICIAL, ROZAMIENTO_FINAL,
			smoothstep(0.0, TIEMPO_ROZAMIENTO, edad))
		var vel: Vector2 = p["vel"]
		vel.y += GRAVEDAD * dt
		vel *= exp(-roce * dt)
		p["vel"] = vel
		var pos: Vector2 = p["pos"]
		pos += vel * dt
		# Balanceo lateral: aparece cuando el trozo ya va despacio.
		pos.x += sin(edad * float(p["balanceo_f"]) + float(p["balanceo_fase"])) \
			* float(p["balanceo"]) * dt * smoothstep(0.3, 1.3, edad)
		p["pos"] = pos
		p["rot"] = float(p["rot"]) + float(p["vrot"]) * dt
		p["fase"] = float(p["fase"]) + float(p["vfase"]) * dt
		if edad < float(p["vida"]) and pos.y < alto + 30.0:
			vivas.append(p)
	_piezas = vivas

	if _tiempo > DURACION_LLUVIA and _rafagas_pendientes.is_empty() and _piezas.is_empty():
		queue_free()


func _draw() -> void:
	for p in _piezas:
		var aleteo: float = cos(float(p["fase"]))
		# Un trozo visto de canto no puede medir 0 (la escala 0 rompe el dibujo).
		var escala_y: float = aleteo if absf(aleteo) > 0.12 else (0.12 if aleteo >= 0.0 else -0.12)
		var brillo: float = 0.62 + 0.38 * absf(aleteo)
		var alfa: float = clampf((float(p["vida"]) - float(p["edad"])) / 0.8, 0.0, 1.0)
		var base: Color = p["color"]
		var color := Color(base.r * brillo, base.g * brillo, base.b * brillo, alfa)
		var ancho: float = p["ancho"]
		var alto: float = p["alto"]
		if int(p["forma"]) == 2:
			draw_set_transform(p["pos"], 0.0, Vector2.ONE)
			draw_circle(Vector2.ZERO, ancho * 0.5 * (0.6 + 0.4 * absf(aleteo)), color)
		else:
			draw_set_transform(p["pos"], float(p["rot"]), Vector2(1.0, escala_y))
			draw_rect(Rect2(-ancho * 0.5, -alto * 0.5, ancho, alto), color)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# ─────────────────────────────────────────
#  EMISIÓN
# ─────────────────────────────────────────
func _disparar_canon(cantidad: int, izquierda: bool, ancho: float, alto: float) -> void:
	for i in cantidad:
		var angulo: float = deg_to_rad(_rng.randf_range(18.0, 52.0))
		var direccion := Vector2(sin(angulo), -cos(angulo))
		if not izquierda:
			direccion.x = -direccion.x
		var velocidad: float = _rng.randf_range(850.0, 1350.0)
		var origen := Vector2(8.0 if izquierda else ancho - 8.0, alto - 6.0)
		origen += Vector2(_rng.randf_range(-6.0, 6.0), _rng.randf_range(-6.0, 6.0))
		_piezas.append(_nueva_pieza(origen, direccion * velocidad))


func _crear_lluvia(ancho: float) -> void:
	var origen := Vector2(_rng.randf_range(0.0, ancho), -12.0)
	var vel := Vector2(_rng.randf_range(-40.0, 40.0), _rng.randf_range(60.0, 140.0))
	_piezas.append(_nueva_pieza(origen, vel))


func _nueva_pieza(pos: Vector2, vel: Vector2) -> Dictionary:
	var sorteo: float = _rng.randf()
	var forma: int = 0 if sorteo < 0.55 else (1 if sorteo < 0.8 else 2)
	var w: float
	var h: float
	match forma:
		0:
			w = _rng.randf_range(8.0, 12.0)
			h = _rng.randf_range(5.0, 8.0)
		1:
			w = _rng.randf_range(3.5, 5.0)
			h = _rng.randf_range(13.0, 19.0)
		_:
			w = _rng.randf_range(5.0, 8.0)
			h = w
	return {
		"pos": pos, "vel": vel,
		"rot": _rng.randf() * TAU, "vrot": _rng.randf_range(-4.0, 4.0),
		"fase": _rng.randf() * TAU, "vfase": _rng.randf_range(7.0, 13.0),
		"ancho": w, "alto": h, "forma": forma,
		"color": COLORES[_rng.randi() % COLORES.size()],
		"edad": 0.0, "vida": _rng.randf_range(3.6, 5.2),
		"balanceo": _rng.randf_range(18.0, 46.0),
		"balanceo_fase": _rng.randf() * TAU,
		"balanceo_f": _rng.randf_range(2.0, 3.6),
	}


func _ancho() -> float:
	return size.x if size.x > 10.0 else get_viewport_rect().size.x


func _alto() -> float:
	return size.y if size.y > 10.0 else get_viewport_rect().size.y


# ─────────────────────────────────────────
#  CELEBRACIÓN COMPLETA (la llama LigaTab)
# ─────────────────────────────────────────
# "popup": el panel de fin de temporada (el confeti se cuelga de él y se
# borra con él). "trofeo" y "titulo" son los controles que se animan.
# Si el popup se crea con la pestaña oculta (la liga puede acabar con otra
# pestaña abierta), se espera a que se vea para que el jugador no se pierda
# la celebración.
static func celebrar_campeon(popup: Control, trofeo: Control, titulo: Control) -> void:
	if popup == null or trofeo == null:
		return
	# Estado inicial ya aplicado, para que no haya un fotograma "en grande".
	trofeo.pivot_offset = trofeo.custom_minimum_size * 0.5
	trofeo.scale = Vector2(0.01, 0.01)
	if titulo != null:
		titulo.modulate.a = 0.0

	while not popup.is_visible_in_tree():
		await popup.visibility_changed
		if not is_instance_valid(popup) or not is_instance_valid(trofeo):
			return

	var confeti := Confeti.new()
	popup.add_child(confeti)

	# Trofeo: aparece con un "pop" que se pasa de tamaño y vuelve, y luego se
	# balancea un poco mientras el popup está abierto.
	var pop: Tween = trofeo.create_tween()
	pop.tween_interval(0.15)
	pop.tween_property(trofeo, "scale", Vector2(1.3, 1.3), 0.45) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	pop.tween_property(trofeo, "scale", Vector2.ONE, 0.25) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var balanceo: Tween = trofeo.create_tween().set_loops()
	balanceo.tween_interval(0.9)
	balanceo.tween_property(trofeo, "rotation_degrees", 4.0, 0.55) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	balanceo.tween_property(trofeo, "rotation_degrees", -4.0, 1.1) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	balanceo.tween_property(trofeo, "rotation_degrees", 0.0, 0.55) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	if titulo != null:
		var aparecer: Tween = titulo.create_tween()
		aparecer.tween_interval(0.3)
		aparecer.tween_property(titulo, "modulate:a", 1.0, 0.5)
