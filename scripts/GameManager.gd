# scripts/GameManager.gd
extends Node

# ─────────────────────────────────────────
#  MONEDAS
# ─────────────────────────────────────────
var fichas: float = 0.0
var tokens: int   = 0
var offline_fichas_pendientes: float = 0.0
var offline_segundos_pendientes: int = 0

# ─────────────────────────────────────────
#  PRODUCCIÓN IDLE
# ─────────────────────────────────────────
var fichas_por_segundo: float = 0.0

const PRODUCCION_BASE: float    = 0.2
const BONUS_GRADAS: float       = 0.5
const BONUS_TIENDA: float       = 0.8
const BONUS_CAFETERIA: float    = 1.3
const BONUS_SALA_PRENSA: float  = 2.0
const BONUS_PALCO_VIP: float    = 3.5
const BONUS_ACADEMIA: float     = 5.0

# ─────────────────────────────────────────
#  ESTADIO — niveles y costes base
# ─────────────────────────────────────────
var gradas_nivel: int      = 1
var tienda_nivel: int      = 1
var cafeteria_nivel: int   = 1
var sala_prensa_nivel: int = 1
var palco_vip_nivel: int   = 1
var academia_nivel: int    = 1

var palco_vip_desbloqueado: bool = false
var academia_desbloqueada: bool  = false

const COSTE_BASE_GRADAS: int      = 50
const COSTE_BASE_TIENDA: int      = 150
const COSTE_BASE_CAFETERIA: int   = 350
const COSTE_BASE_SALA_PRENSA: int = 800
const COSTE_BASE_PALCO_VIP: int   = 1800
const COSTE_BASE_ACADEMIA: int    = 3500

const COSTE_TOKEN_PALCO_VIP: int  = 5
const COSTE_TOKEN_ACADEMIA: int   = 10

const NIVEL_MAXIMO_EDIFICIO: int        = 50
const NIVEL_TRAMO_COSTE: int            = 20
const MULTIPLICADOR_COSTE_TRAMO1: float = 1.8
const MULTIPLICADOR_COSTE_TRAMO2: float = 1.3

const PALCO_VIP_TOKENS_BASE: int   = 2
const PALCO_VIP_TOKENS_MULT: float = 1.6
const ACADEMIA_TOKENS_BASE: int    = 3
const ACADEMIA_TOKENS_MULT: float  = 1.7
const INTERVALO_HITO_TOKENS: int   = 10

# ─────────────────────────────────────────
#  EQUIPO Y LIGA
# ─────────────────────────────────────────
var overall_equipo: int = 45
var nivel_division: int = 1
var temporada: int      = 1
var jornada_actual: int = 0
var puntos: int         = 0
var partidos_ganados: int   = 0
var partidos_empatados: int = 0
var partidos_perdidos: int  = 0
var goles_favor: int  = 0
var goles_contra: int = 0

var racha_actual: int             = 0
var racha_maxima: int             = 0
var ascensos_totales: int         = 0
var descensos_totales: int        = 0
var trofeos: int                  = 0
var mejor_division_alcanzada: int = 1
var partidos_totales: int         = 0

# ─────────────────────────────────────────
#  CONFIGURACIÓN DE DIVISIONES
# ─────────────────────────────────────────
const CONFIG_DIVISIONES: Array = [
	{"equipos":  6, "ovr_min": 48, "ovr_max": 52},
	{"equipos":  6, "ovr_min": 51, "ovr_max": 55},
	{"equipos":  6, "ovr_min": 54, "ovr_max": 58},
	{"equipos":  8, "ovr_min": 57, "ovr_max": 61},
	{"equipos":  8, "ovr_min": 60, "ovr_max": 64},
	{"equipos":  8, "ovr_min": 63, "ovr_max": 67},
	{"equipos": 10, "ovr_min": 66, "ovr_max": 70},
	{"equipos": 10, "ovr_min": 69, "ovr_max": 73},
	{"equipos": 10, "ovr_min": 72, "ovr_max": 76},
	{"equipos": 12, "ovr_min": 75, "ovr_max": 79},
	{"equipos": 12, "ovr_min": 78, "ovr_max": 82},
	{"equipos": 12, "ovr_min": 81, "ovr_max": 85},
	{"equipos": 14, "ovr_min": 84, "ovr_max": 88},
	{"equipos": 14, "ovr_min": 87, "ovr_max": 91},
	{"equipos": 14, "ovr_min": 90, "ovr_max": 95},
]

const POOL_NOMBRES_CLUBES: Array = [
	"FC Vecindario",    "Atlético Barrio",   "Deportivo Local",  "UD Periferia",
	"Racing Suburbio",  "Real Alameda",      "CF Montaña",       "Sporting Ribera",
	"CD Vallejo",       "FC Estrella",       "Atlético Norte",   "Deportivo Sur",
	"UD Poniente",      "Racing Levante",    "CF Tramontana",    "Real Fortuna",
	"Sporting Colinas", "CD Esperanza",      "FC Progreso",      "UD Victoria",
	"Atlético Cumbre",  "Deportivo Roca",    "Racing Praderas",  "CF Torrente",
	"Real Campiña",     "Sporting Nobleza",  "CD Horizonte",     "FC Vanguardia",
	"UD Cenit",         "Racing Altamira",   "CF Primavera",     "Real Veredas",
	"Deportivo Cisne",  "FC Hidalgo",        "UD Serrano"
]

# ─────────────────────────────────────────
#  RIVALES IA
# ─────────────────────────────────────────
var rivales: Array = []

# ─────────────────────────────────────────
#  MERCADO DE JUGADORES
# ─────────────────────────────────────────
var mercado_jugadores: Array      = []
var tiempo_ultima_rotacion: float = 0.0

const JUGADORES_EN_MERCADO: int      = 3
const ROTACION_MERCADO_SEGUNDOS: int = 8 * 3600

const NOMBRES_JUGADORES: Array = [
	"Ramos", "García", "López", "Martínez", "Fernández",
	"González", "Sánchez", "Pérez", "Díaz", "Torres",
	"Jiménez", "Moreno", "Muñoz", "Álvarez", "Romero",
	"Alonso", "Gutiérrez", "Navarro", "Serrano", "Molina",
	"Castro", "Ortega", "Delgado", "Vega", "Rubio",
	"Iglesias", "Herrera", "Medina", "Guerrero", "Cabrera",
	"Reyes", "Soto", "Campos", "Vidal", "Aguilar",
	"Cortés", "Peña", "Flores", "Rojas", "Cano",
	"Blanco", "Santos", "Marín", "Prieto", "Calvo",
	"Cruz", "Gil", "Núñez", "Ibáñez", "Vargas",
	"Montes", "Carmona", "Salas", "Lozano", "Fuentes",
	"Pascual", "Domínguez", "Bravo", "Mendoza", "Rivas",
	"Andrade", "Esteban", "Ferrer", "Duarte", "Bustos",
	"Contreras", "Silva", "Rosales", "Escobar", "Cordero",
	"Vicente", "Bernal", "Arroyo", "Paredes", "Villalba",
	"Zamora", "Aranda", "Espinosa", "Cabello", "Ojeda"
]

var mercado_premium: Array               = []
const JUGADORES_EN_MERCADO_PREMIUM: int  = 2

var tiempo_ultima_rotacion_premium: float          = 0.0
const ROTACION_MERCADO_PREMIUM_SEGUNDOS: int       = 12 * 3600

const COSTE_ROTACION_TRAMO_1: int = 4
const COSTE_ROTACION_TRAMO_2: int = 3
const COSTE_ROTACION_TRAMO_3: int = 2
const COSTE_ROTACION_TRAMO_4: int = 1

# ─────────────────────────────────────────
#  VÍDEOS RECOMPENSADOS (Bloque 3 — backend)
# ─────────────────────────────────────────
# Sistema A: cooldown + máximo diario (controla CUÁNDO se puede pulsar el botón)
var ultimo_video_timestamp: float  = 0.0
var videos_vistos_hoy: int         = 0
var fecha_ultimo_video_dia: String = ""

const VIDEO_COOLDOWN_SEGUNDOS: int = 5 * 60   # 5 minutos entre vídeo y vídeo
const VIDEOS_MAXIMOS_DIA: int      = 25       # tope diario de seguridad (AdMob + economía)
const VIDEO_RECOMPENSA_MINUTOS: float = 15.0  # cada vídeo da 15 min de producción actual

# Sistema B: contador de por vida + hitos (se dan una sola vez en toda la partida)
var videos_vistos_total: int = 0

# Cada hito: cuántos vídeos hacen falta, cuántas horas de producción da,
# y cuántos tokens da. Si "horas" es 0, no se dan fichas extra en ese hito.
const HITOS_VIDEOS: Array = [
	{"cantidad": 4,   "horas": 1.0,  "tokens": 0},
	{"cantidad": 10,  "horas": 0.0,  "tokens": 1},
	{"cantidad": 25,  "horas": 3.0,  "tokens": 0},
	{"cantidad": 50,  "horas": 6.0,  "tokens": 1},
	{"cantidad": 100, "horas": 12.0, "tokens": 2},
]

# Un true/false por cada hito de arriba, en el mismo orden. Empieza todo en
# false porque nadie ha reclamado nada todavía.
var hitos_video_reclamados: Array = [false, false, false, false, false]

# ─────────────────────────────────────────
#  SEÑALES
# ─────────────────────────────────────────
signal partido_jugado(resultado: Dictionary)
signal fichas_actualizadas(cantidad: float)
signal produccion_actualizada(fps: float)
signal estadio_mejorado(edificio: String, nivel: int)
signal offline_earnings_recibidas(fichas_ganadas: float, segundos: int)
signal mercado_actualizado
signal overall_actualizado(nuevo_overall: int)
signal tokens_actualizados(cantidad: int)
signal mercado_premium_actualizado
signal hito_edificio_alcanzado(edificio: String, nivel: int, tokens: int)
signal video_visto(fichas_ganadas: float)
signal hito_video_alcanzado(cantidad_videos: int, fichas_ganadas: float, tokens_ganados: int)

signal temporada_finalizada(posicion: int, total: int, fichas_bonus: float, tokens_ganados: int, resultado: String)

# ─────────────────────────────────────────
#  ARRANQUE
# ─────────────────────────────────────────
func _ready() -> void:
	cargar()
	if rivales.is_empty():
		_generar_rivales()
	recalcular_produccion()
	_iniciar_idle_timer()
	_verificar_rotacion_mercado()
	_verificar_rotacion_mercado_premium()
	_verificar_reset_diario_videos()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		guardar()


func recalcular_produccion() -> void:
	fichas_por_segundo = PRODUCCION_BASE
	fichas_por_segundo += gradas_nivel      * BONUS_GRADAS
	fichas_por_segundo += tienda_nivel      * BONUS_TIENDA
	fichas_por_segundo += cafeteria_nivel   * BONUS_CAFETERIA
	fichas_por_segundo += sala_prensa_nivel * BONUS_SALA_PRENSA
	if palco_vip_desbloqueado:
		fichas_por_segundo += palco_vip_nivel * BONUS_PALCO_VIP
	if academia_desbloqueada:
		fichas_por_segundo += academia_nivel  * BONUS_ACADEMIA
	emit_signal("produccion_actualizada", fichas_por_segundo)


# ─────────────────────────────────────────
#  IDLE TIMER
# ─────────────────────────────────────────
func _iniciar_idle_timer() -> void:
	var timer := Timer.new()
	timer.name      = "IdleTimer"
	timer.wait_time = 1.0
	timer.autostart = true
	timer.timeout.connect(_on_idle_tick)
	add_child(timer)

	var autosave_timer := Timer.new()
	autosave_timer.name      = "AutosaveTimer"
	autosave_timer.wait_time = 30.0
	autosave_timer.autostart = true
	autosave_timer.timeout.connect(guardar)
	add_child(autosave_timer)


func _on_idle_tick() -> void:
	añadir_fichas(fichas_por_segundo)


# ─────────────────────────────────────────
#  ECONOMÍA
# ─────────────────────────────────────────
func añadir_fichas(cantidad: float) -> void:
	fichas += cantidad
	emit_signal("fichas_actualizadas", fichas)


func gastar_fichas(cantidad: float) -> bool:
	if fichas >= cantidad:
		fichas -= cantidad
		emit_signal("fichas_actualizadas", fichas)
		return true
	return false


# ─────────────────────────────────────────
#  ESTADIO — costes y mejoras
# ─────────────────────────────────────────
func _coste_exponencial(base: int, nivel: int) -> int:
	if nivel <= NIVEL_TRAMO_COSTE:
		return int(base * pow(MULTIPLICADOR_COSTE_TRAMO1, nivel - 1))
	var coste_fin_tramo1: float = base * pow(MULTIPLICADOR_COSTE_TRAMO1, NIVEL_TRAMO_COSTE - 1)
	var niveles_en_tramo2: int  = nivel - NIVEL_TRAMO_COSTE
	return int(coste_fin_tramo1 * pow(MULTIPLICADOR_COSTE_TRAMO2, niveles_en_tramo2))

func esta_nivel_maximo(nivel: int) -> bool:
	return nivel >= NIVEL_MAXIMO_EDIFICIO

func formatear_numero(valor: float) -> String:
	var abs_valor: float = abs(valor)
	if abs_valor >= 1_000_000_000_000.0:
		return "%.2fT" % (valor / 1_000_000_000_000.0)
	elif abs_valor >= 1_000_000_000.0:
		return "%.2fB" % (valor / 1_000_000_000.0)
	elif abs_valor >= 1_000_000.0:
		return "%.2fM" % (valor / 1_000_000.0)
	elif abs_valor >= 1_000.0:
		return "%.2fK" % (valor / 1_000.0)
	else:
		return "%d" % int(valor)

func _calcular_tokens_hito(base: int, multiplicador: float, nivel: int) -> int:
	var tier: int = (nivel / INTERVALO_HITO_TOKENS) - 1
	return int(round(base * pow(multiplicador, tier)))

func _comprobar_hito_tokens(nivel: int, base: int, multiplicador: float, nombre_edificio: String) -> void:
	if nivel % INTERVALO_HITO_TOKENS != 0:
		return
	var tokens_ganados: int = _calcular_tokens_hito(base, multiplicador, nivel)
	tokens += tokens_ganados
	emit_signal("tokens_actualizados", tokens)
	emit_signal("hito_edificio_alcanzado", nombre_edificio, nivel, tokens_ganados)

func coste_gradas() -> int:      return _coste_exponencial(COSTE_BASE_GRADAS,      gradas_nivel)
func coste_tienda() -> int:      return _coste_exponencial(COSTE_BASE_TIENDA,      tienda_nivel)
func coste_cafeteria() -> int:   return _coste_exponencial(COSTE_BASE_CAFETERIA,   cafeteria_nivel)
func coste_sala_prensa() -> int: return _coste_exponencial(COSTE_BASE_SALA_PRENSA, sala_prensa_nivel)
func coste_palco_vip() -> int:   return _coste_exponencial(COSTE_BASE_PALCO_VIP,   palco_vip_nivel)
func coste_academia() -> int:    return _coste_exponencial(COSTE_BASE_ACADEMIA,    academia_nivel)

func mejorar_gradas() -> bool:
	if esta_nivel_maximo(gradas_nivel):
		return false
	if gastar_fichas(coste_gradas()):
		gradas_nivel += 1
		recalcular_produccion()
		emit_signal("estadio_mejorado", "Gradas", gradas_nivel)
		return true
	return false

func mejorar_tienda() -> bool:
	if esta_nivel_maximo(tienda_nivel):
		return false
	if gastar_fichas(coste_tienda()):
		tienda_nivel += 1
		recalcular_produccion()
		emit_signal("estadio_mejorado", "Tienda", tienda_nivel)
		return true
	return false

func mejorar_cafeteria() -> bool:
	if esta_nivel_maximo(cafeteria_nivel):
		return false
	if gastar_fichas(coste_cafeteria()):
		cafeteria_nivel += 1
		recalcular_produccion()
		emit_signal("estadio_mejorado", "Cafetería", cafeteria_nivel)
		return true
	return false

func mejorar_sala_prensa() -> bool:
	if esta_nivel_maximo(sala_prensa_nivel):
		return false
	if gastar_fichas(coste_sala_prensa()):
		sala_prensa_nivel += 1
		recalcular_produccion()
		emit_signal("estadio_mejorado", "Sala de Prensa", sala_prensa_nivel)
		return true
	return false

func desbloquear_palco_vip() -> bool:
	if palco_vip_desbloqueado or tokens < COSTE_TOKEN_PALCO_VIP:
		return false
	tokens -= COSTE_TOKEN_PALCO_VIP
	palco_vip_desbloqueado = true
	recalcular_produccion()
	emit_signal("tokens_actualizados", tokens)
	emit_signal("estadio_mejorado", "Palco VIP", palco_vip_nivel)
	return true

func mejorar_palco_vip() -> bool:
	if not palco_vip_desbloqueado:
		return false
	if esta_nivel_maximo(palco_vip_nivel):
		return false
	if gastar_fichas(coste_palco_vip()):
		palco_vip_nivel += 1
		recalcular_produccion()
		emit_signal("estadio_mejorado", "Palco VIP", palco_vip_nivel)
		_comprobar_hito_tokens(palco_vip_nivel, PALCO_VIP_TOKENS_BASE, PALCO_VIP_TOKENS_MULT, "Palco VIP")
		return true
	return false

func desbloquear_academia() -> bool:
	if academia_desbloqueada or tokens < COSTE_TOKEN_ACADEMIA:
		return false
	tokens -= COSTE_TOKEN_ACADEMIA
	academia_desbloqueada = true
	recalcular_produccion()
	emit_signal("tokens_actualizados", tokens)
	emit_signal("estadio_mejorado", "Academia", academia_nivel)
	return true

func mejorar_academia() -> bool:
	if not academia_desbloqueada:
		return false
	if esta_nivel_maximo(academia_nivel):
		return false
	if gastar_fichas(coste_academia()):
		academia_nivel += 1
		recalcular_produccion()
		emit_signal("estadio_mejorado", "Academia", academia_nivel)
		_comprobar_hito_tokens(academia_nivel, ACADEMIA_TOKENS_BASE, ACADEMIA_TOKENS_MULT, "Academia")
		return true
	return false


# ─────────────────────────────────────────
#  DIVISIONES
# ─────────────────────────────────────────
func get_nombre_division() -> String:
	var div_num: int = 5 - ((nivel_division - 1) / 3)
	var sub_idx: int = (nivel_division - 1) % 3
	var sub_nombres  = ["III", "II", "I"]
	return "División %d·%s" % [div_num, sub_nombres[sub_idx]]

func _generar_rivales() -> void:
	var config      = CONFIG_DIVISIONES[nivel_division - 1]
	var num_rivales = config["equipos"] - 1
	var ovr_min     = config["ovr_min"]
	var ovr_max     = config["ovr_max"]

	var nombres: Array = POOL_NOMBRES_CLUBES.duplicate()
	nombres.shuffle()

	rivales.clear()
	for i in num_rivales:
		rivales.append({
			"nombre":  nombres[i],
			"overall": randi_range(ovr_min, ovr_max),
			"puntos":  0, "pg": 0, "pe": 0, "pp": 0, "gf": 0, "gc": 0
		})

func _calcular_fin_temporada() -> void:
	var clasificacion = get_clasificacion()
	var posicion: int = 1
	for i in clasificacion.size():
		if "Tu Equipo" in clasificacion[i]["nombre"]:
			posicion = i + 1
			break

	var total: int           = clasificacion.size()
	var fichas_bonus: float  = 0.0
	var tokens_ganados: int  = 0
	var resultado_temporada: String = "permanencia"

	if posicion == 1 and nivel_division < 15:
		resultado_temporada        = "campeon"
		nivel_division             += 1
		fichas_bonus               = 150.0 * pow(1.6, nivel_division - 1)
		añadir_fichas(fichas_bonus)
		tokens_ganados             += 1
		tokens                     += tokens_ganados
		emit_signal("tokens_actualizados", tokens)
		ascensos_totales           += 1
		trofeos                    += 1
		mejor_division_alcanzada    = max(mejor_division_alcanzada, nivel_division)
	elif posicion == 1 and nivel_division == 15:
		resultado_temporada = "campeon_tope"
		trofeos             += 1
	elif posicion == total and nivel_division > 1:
		resultado_temporada  = "descenso"
		nivel_division       -= 1
		descensos_totales    += 1

	emit_signal("temporada_finalizada", posicion, total, fichas_bonus, tokens_ganados, resultado_temporada)

func nueva_temporada() -> void:
	jornada_actual     = 0
	puntos             = 0
	partidos_ganados   = 0
	partidos_empatados = 0
	partidos_perdidos  = 0
	goles_favor        = 0
	goles_contra       = 0
	temporada          += 1
	racha_actual       = 0
	_generar_rivales()
	guardar()


# ─────────────────────────────────────────
#  MERCADO NORMAL
# ─────────────────────────────────────────
func _verificar_rotacion_mercado() -> void:
	var ahora:        float = Time.get_unix_time_from_system()
	var transcurrido: float = ahora - tiempo_ultima_rotacion
	if tiempo_ultima_rotacion == 0.0 or transcurrido >= ROTACION_MERCADO_SEGUNDOS:
		generar_mercado()

func generar_mercado() -> void:
	mercado_jugadores.clear()
	for i in JUGADORES_EN_MERCADO:
		var overall_jugador: int = randi_range(
			max(30, overall_equipo - 2),
			overall_equipo + 3
		)
		var diferencia: int = max(0, overall_jugador - overall_equipo)
		var precio: int     = 50 + diferencia * 25
		mercado_jugadores.append({
			"nombre":  NOMBRES_JUGADORES[randi_range(0, NOMBRES_JUGADORES.size() - 1)],
			"overall": overall_jugador,
			"precio":  precio
		})
	tiempo_ultima_rotacion = Time.get_unix_time_from_system()
	emit_signal("mercado_actualizado")

func fichar_jugador(indice: int) -> bool:
	if indice >= mercado_jugadores.size():
		return false
	var jugador = mercado_jugadores[indice]
	if not gastar_fichas(jugador["precio"]):
		return false
	var mejora: int = max(1, int((jugador["overall"] - overall_equipo) / 5.0))
	overall_equipo  = min(99, overall_equipo + mejora)
	mercado_jugadores.remove_at(indice)
	emit_signal("mercado_actualizado")
	emit_signal("overall_actualizado", overall_equipo)
	return true

func segundos_para_rotacion() -> int:
	var ahora:        float = Time.get_unix_time_from_system()
	var transcurrido: float = ahora - tiempo_ultima_rotacion
	return max(0, int(ROTACION_MERCADO_SEGUNDOS - transcurrido))


func _calcular_coste_rotacion(segundos_restantes: int, duracion_total: int) -> int:
	if duracion_total <= 0:
		return COSTE_ROTACION_TRAMO_4
	var porcentaje: float = float(segundos_restantes) / float(duracion_total)
	if porcentaje > 0.75:
		return COSTE_ROTACION_TRAMO_1
	elif porcentaje > 0.5:
		return COSTE_ROTACION_TRAMO_2
	elif porcentaje > 0.25:
		return COSTE_ROTACION_TRAMO_3
	else:
		return COSTE_ROTACION_TRAMO_4

func coste_rotacion_mercado() -> int:
	return _calcular_coste_rotacion(segundos_para_rotacion(), ROTACION_MERCADO_SEGUNDOS)

func coste_rotacion_mercado_premium() -> int:
	return _calcular_coste_rotacion(segundos_para_rotacion_premium(), ROTACION_MERCADO_PREMIUM_SEGUNDOS)

func forzar_rotacion_mercado() -> bool:
	var coste: int = coste_rotacion_mercado()
	if tokens < coste:
		return false
	tokens -= coste
	emit_signal("tokens_actualizados", tokens)
	generar_mercado()
	return true

func forzar_rotacion_mercado_premium() -> bool:
	var coste: int = coste_rotacion_mercado_premium()
	if tokens < coste:
		return false
	tokens -= coste
	emit_signal("tokens_actualizados", tokens)
	generar_mercado_premium()
	return true


# ─────────────────────────────────────────
#  MERCADO PREMIUM
# ─────────────────────────────────────────
func _verificar_rotacion_mercado_premium() -> void:
	var ahora:        float = Time.get_unix_time_from_system()
	var transcurrido: float = ahora - tiempo_ultima_rotacion_premium
	if tiempo_ultima_rotacion_premium == 0.0 or transcurrido >= ROTACION_MERCADO_PREMIUM_SEGUNDOS:
		generar_mercado_premium()

func generar_mercado_premium() -> void:
	mercado_premium.clear()
	for i in JUGADORES_EN_MERCADO_PREMIUM:
		var diferencia_objetivo: int = randi_range(10, 20)
		var overall_jugador: int     = clamp(overall_equipo + diferencia_objetivo, 0, 99)
		var diferencia: int          = overall_jugador - overall_equipo

		if diferencia < 1:
			diferencia       = 1
			overall_jugador  = min(99, overall_equipo + diferencia)

		var mejora: int         = max(2, int(diferencia / 3.0))
		var precio_tokens: int  = max(1, int(round(mejora * 0.7)))

		mercado_premium.append({
			"nombre":        NOMBRES_JUGADORES[randi_range(0, NOMBRES_JUGADORES.size() - 1)],
			"overall":       overall_jugador,
			"mejora":        mejora,
			"precio_tokens": precio_tokens
		})
	tiempo_ultima_rotacion_premium = Time.get_unix_time_from_system()
	emit_signal("mercado_premium_actualizado")

func fichar_jugador_premium(indice: int) -> bool:
	if indice >= mercado_premium.size():
		return false
	var jugador = mercado_premium[indice]
	if tokens < jugador["precio_tokens"]:
		return false
	tokens -= jugador["precio_tokens"]
	emit_signal("tokens_actualizados", tokens)
	overall_equipo = min(99, overall_equipo + jugador["mejora"])
	mercado_premium.remove_at(indice)
	emit_signal("mercado_premium_actualizado")
	emit_signal("overall_actualizado", overall_equipo)
	return true

func segundos_para_rotacion_premium() -> int:
	var ahora:        float = Time.get_unix_time_from_system()
	var transcurrido: float = ahora - tiempo_ultima_rotacion_premium
	return max(0, int(ROTACION_MERCADO_PREMIUM_SEGUNDOS - transcurrido))


# ─────────────────────────────────────────
#  VÍDEOS RECOMPENSADOS — lógica (Bloque 3)
# ─────────────────────────────────────────

# Devuelve la fecha de hoy como texto "AAAA-MM-DD", para comparar días.
func _obtener_fecha_hoy() -> String:
	var dt = Time.get_datetime_dict_from_system()
	return "%04d-%02d-%02d" % [dt.year, dt.month, dt.day]

# Si ha cambiado el día desde el último vídeo, resetea el contador diario.
# Se llama SIEMPRE antes de comprobar si se puede ver un vídeo.
func _verificar_reset_diario_videos() -> void:
	var hoy: String = _obtener_fecha_hoy()
	if fecha_ultimo_video_dia != hoy:
		fecha_ultimo_video_dia = hoy
		videos_vistos_hoy      = 0

# Esto es lo que consulta la UI para saber si el botón "Ver vídeo" debe
# estar activo o desactivado (cooldown Y máximo diario).
func puede_ver_video() -> bool:
	_verificar_reset_diario_videos()
	if videos_vistos_hoy >= VIDEOS_MAXIMOS_DIA:
		return false
	var ahora: float = Time.get_unix_time_from_system()
	if ahora - ultimo_video_timestamp < VIDEO_COOLDOWN_SEGUNDOS:
		return false
	return true

# Para mostrar una cuenta atrás tipo "disponible en 03:24".
func segundos_para_siguiente_video() -> int:
	var ahora: float = Time.get_unix_time_from_system()
	return max(0, int(VIDEO_COOLDOWN_SEGUNDOS - (ahora - ultimo_video_timestamp)))

# Para mostrar "12/25 vídeos hoy".
func videos_restantes_hoy() -> int:
	_verificar_reset_diario_videos()
	return max(0, VIDEOS_MAXIMOS_DIA - videos_vistos_hoy)

# Comprueba todos los hitos pendientes y reparte el premio de los que se
# hayan alcanzado. Devuelve la lista de hitos alcanzados en esta llamada
# (normalmente estará vacía, o tendrá 1 elemento).
func _comprobar_hitos_video() -> Array:
	var alcanzados: Array = []
	for i in HITOS_VIDEOS.size():
		if hitos_video_reclamados[i]:
			continue
		var hito: Dictionary = HITOS_VIDEOS[i]
		if videos_vistos_total >= hito["cantidad"]:
			hitos_video_reclamados[i] = true
			var fichas_hito: float = 0.0
			if hito["horas"] > 0.0:
				fichas_hito = fichas_por_segundo * hito["horas"] * 3600.0
				añadir_fichas(fichas_hito)
			if hito["tokens"] > 0:
				tokens += hito["tokens"]
				emit_signal("tokens_actualizados", tokens)
			emit_signal("hito_video_alcanzado", hito["cantidad"], fichas_hito, hito["tokens"])
			alcanzados.append({
				"cantidad": hito["cantidad"],
				"fichas":   fichas_hito,
				"tokens":   hito["tokens"]
			})
	return alcanzados

# Esta es la función que llamarás cuando el vídeo termine de reproducirse.
# En Fase 5 la conectarás al callback "on_reward_earned" de AdMob.
# Por ahora, mientras el botón está desactivado en la UI, no se llama a nada.
func ver_video_recompensado() -> Dictionary:
	if not puede_ver_video():
		return {"exito": false}

	var fichas_ganadas: float = fichas_por_segundo * VIDEO_RECOMPENSA_MINUTOS * 60.0
	añadir_fichas(fichas_ganadas)

	ultimo_video_timestamp = Time.get_unix_time_from_system()
	videos_vistos_hoy      += 1
	videos_vistos_total    += 1

	emit_signal("video_visto", fichas_ganadas)

	var hitos_alcanzados: Array = _comprobar_hitos_video()

	return {
		"exito":          true,
		"fichas_ganadas": fichas_ganadas,
		"hitos":          hitos_alcanzados
	}


# ─────────────────────────────────────────
#  SIMULACIÓN DE PARTIDOS
# ─────────────────────────────────────────
func simular_partido() -> Dictionary:
	if jornada_actual >= rivales.size():
		return {"error": "temporada_terminada"}

	var rival         = rivales[jornada_actual]
	var diferencia    = overall_equipo - rival["overall"]
	var prob_victoria = clamp(0.45 + diferencia * 0.01, 0.1, 0.9)
	var tirada        = randf()
	var resultado_texto: String
	var goles_local: int
	var goles_visitante: int

	if tirada < prob_victoria:
		goles_local      = randi_range(1, 4)
		goles_visitante  = randi_range(0, goles_local - 1)
		puntos           += 3
		partidos_ganados += 1
		resultado_texto  = "victoria"
		rival["pp"]      += 1
		racha_actual     += 1
		racha_maxima      = max(racha_maxima, racha_actual)
	elif tirada < prob_victoria + 0.2:
		goles_local        = randi_range(0, 3)
		goles_visitante    = goles_local
		puntos             += 1
		partidos_empatados += 1
		resultado_texto    = "empate"
		rival["puntos"]    += 1
		rival["pe"]        += 1
		racha_actual        = 0
	else:
		goles_visitante   = randi_range(1, 4)
		goles_local       = randi_range(0, goles_visitante - 1)
		partidos_perdidos += 1
		resultado_texto   = "derrota"
		rival["puntos"]   += 3
		rival["pg"]       += 1
		racha_actual       = 0

	rival["gf"] += goles_visitante
	rival["gc"] += goles_local
	goles_favor  += goles_local
	goles_contra += goles_visitante
	partidos_totales += 1

	simular_jornada_rivales(jornada_actual)
	jornada_actual += 1

	if jornada_actual >= rivales.size():
		_calcular_fin_temporada()

	var recompensa = 10
	if resultado_texto == "victoria": recompensa = 30
	elif resultado_texto == "empate": recompensa = 15
	añadir_fichas(recompensa)

	var resultado = {
		"rival":           rival["nombre"],
		"goles_local":     goles_local,
		"goles_visitante": goles_visitante,
		"resultado":       resultado_texto,
		"recompensa":      recompensa,
		"jornada":         jornada_actual
	}
	emit_signal("partido_jugado", resultado)
	return resultado


func simular_jornada_rivales(indice_rival_jugador: int) -> void:
	var disponibles: Array = []
	for i in range(rivales.size()):
		if i != indice_rival_jugador:
			disponibles.append(i)
	disponibles.shuffle()
	for i in range(0, disponibles.size() - 1, 2):
		_simular_partido_rival(disponibles[i], disponibles[i + 1])


func _simular_partido_rival(idx_local: int, idx_visitante: int) -> void:
	var local     = rivales[idx_local]
	var visitante = rivales[idx_visitante]
	var dif           = local["overall"] - visitante["overall"]
	var prob_victoria = clamp(0.45 + dif * 0.01, 0.1, 0.9)
	var tirada        = randf()
	var goles_local: int
	var goles_visitante: int

	if tirada < prob_victoria:
		goles_local     = randi_range(1, 4)
		goles_visitante = randi_range(0, goles_local - 1)
		local["puntos"] += 3; local["pg"] += 1; visitante["pp"] += 1
	elif tirada < prob_victoria + 0.2:
		goles_local = randi_range(0, 3); goles_visitante = goles_local
		local["puntos"] += 1; visitante["puntos"] += 1
		local["pe"] += 1; visitante["pe"] += 1
	else:
		goles_visitante = randi_range(1, 4)
		goles_local     = randi_range(0, goles_visitante - 1)
		visitante["puntos"] += 3; visitante["pg"] += 1; local["pp"] += 1

	local["gf"] += goles_local;         local["gc"] += goles_visitante
	visitante["gf"] += goles_visitante; visitante["gc"] += goles_local


func get_clasificacion() -> Array:
	var tabla = []
	tabla.append({
		"nombre": "⭐ Tu Equipo", "puntos": puntos,
		"pg": partidos_ganados, "pe": partidos_empatados,
		"pp": partidos_perdidos, "gf": goles_favor, "gc": goles_contra
	})
	for r in rivales:
		tabla.append({
			"nombre": r["nombre"], "puntos": r["puntos"],
			"pg": r["pg"], "pe": r["pe"], "pp": r["pp"],
			"gf": r["gf"], "gc": r["gc"]
		})
	tabla.sort_custom(func(a, b): return a["puntos"] > b["puntos"])
	return tabla


# ─────────────────────────────────────────
#  GUARDADO Y CARGA
# ─────────────────────────────────────────
const RUTA_GUARDADO = "user://savegame.json"

func guardar() -> void:
	var datos = {
		"fichas": fichas, "tokens": tokens,
		"gradas_nivel": gradas_nivel, "tienda_nivel": tienda_nivel,
		"cafeteria_nivel": cafeteria_nivel, "sala_prensa_nivel": sala_prensa_nivel,
		"palco_vip_nivel": palco_vip_nivel, "academia_nivel": academia_nivel,
		"palco_vip_desbloqueado": palco_vip_desbloqueado,
		"academia_desbloqueada": academia_desbloqueada,
		"overall_equipo": overall_equipo, "nivel_division": nivel_division,
		"temporada": temporada, "jornada_actual": jornada_actual,
		"puntos": puntos, "partidos_ganados": partidos_ganados,
		"partidos_empatados": partidos_empatados, "partidos_perdidos": partidos_perdidos,
		"goles_favor": goles_favor, "goles_contra": goles_contra,
		"rivales": rivales, "mercado_jugadores": mercado_jugadores,
		"mercado_premium": mercado_premium,
		"tiempo_ultima_rotacion": tiempo_ultima_rotacion,
		"tiempo_ultima_rotacion_premium": tiempo_ultima_rotacion_premium,
		"tiempo_cierre": Time.get_unix_time_from_system(),
		"racha_actual":             racha_actual,
		"racha_maxima":             racha_maxima,
		"ascensos_totales":         ascensos_totales,
		"descensos_totales":        descensos_totales,
		"trofeos":                  trofeos,
		"mejor_division_alcanzada": mejor_division_alcanzada,
		"partidos_totales":         partidos_totales,
		"ultimo_video_timestamp":   ultimo_video_timestamp,
		"videos_vistos_hoy":        videos_vistos_hoy,
		"fecha_ultimo_video_dia":   fecha_ultimo_video_dia,
		"videos_vistos_total":      videos_vistos_total,
		"hitos_video_reclamados":   hitos_video_reclamados,
	}
	var archivo = FileAccess.open(RUTA_GUARDADO, FileAccess.WRITE)
	archivo.store_string(JSON.stringify(datos))
	archivo.close()


func cargar() -> void:
	if not FileAccess.file_exists(RUTA_GUARDADO):
		return
	var archivo = FileAccess.open(RUTA_GUARDADO, FileAccess.READ)
	var texto   = archivo.get_as_text()
	archivo.close()
	var datos = JSON.parse_string(texto)
	if datos == null:
		return

	fichas                          = datos.get("fichas", 0.0)
	tokens                          = datos.get("tokens", 0)
	gradas_nivel                    = datos.get("gradas_nivel", 1)
	tienda_nivel                    = datos.get("tienda_nivel", 1)
	cafeteria_nivel                 = datos.get("cafeteria_nivel", 1)
	sala_prensa_nivel               = datos.get("sala_prensa_nivel", 1)
	palco_vip_nivel                 = datos.get("palco_vip_nivel", 1)
	academia_nivel                  = datos.get("academia_nivel", 1)
	palco_vip_desbloqueado          = datos.get("palco_vip_desbloqueado", false)
	academia_desbloqueada           = datos.get("academia_desbloqueada", false)
	overall_equipo                  = datos.get("overall_equipo", 45)
	nivel_division                  = datos.get("nivel_division", 1)
	temporada                       = datos.get("temporada", 1)
	jornada_actual                  = datos.get("jornada_actual", 0)
	puntos                          = datos.get("puntos", 0)
	partidos_ganados                = datos.get("partidos_ganados", 0)
	partidos_empatados              = datos.get("partidos_empatados", 0)
	partidos_perdidos               = datos.get("partidos_perdidos", 0)
	goles_favor                     = datos.get("goles_favor", 0)
	goles_contra                    = datos.get("goles_contra", 0)
	rivales                         = datos.get("rivales", [])
	mercado_jugadores               = datos.get("mercado_jugadores", [])
	mercado_premium                 = datos.get("mercado_premium", [])
	tiempo_ultima_rotacion          = datos.get("tiempo_ultima_rotacion", 0.0)
	tiempo_ultima_rotacion_premium  = datos.get("tiempo_ultima_rotacion_premium", 0.0)
	racha_actual                    = datos.get("racha_actual", 0)
	racha_maxima                    = datos.get("racha_maxima", 0)
	ascensos_totales                = datos.get("ascensos_totales", 0)
	descensos_totales               = datos.get("descensos_totales", 0)
	trofeos                         = datos.get("trofeos", 0)
	mejor_division_alcanzada        = datos.get("mejor_division_alcanzada", nivel_division)
	partidos_totales                = datos.get("partidos_totales", 0)
	ultimo_video_timestamp          = datos.get("ultimo_video_timestamp", 0.0)
	videos_vistos_hoy               = datos.get("videos_vistos_hoy", 0)
	fecha_ultimo_video_dia          = datos.get("fecha_ultimo_video_dia", "")
	videos_vistos_total             = datos.get("videos_vistos_total", 0)
	hitos_video_reclamados          = datos.get("hitos_video_reclamados", [false, false, false, false, false])

	for r in rivales:
		if not r.has("pg"): r["pg"] = 0
		if not r.has("pe"): r["pe"] = 0
		if not r.has("pp"): r["pp"] = 0
		if not r.has("gf"): r["gf"] = 0
		if not r.has("gc"): r["gc"] = 0

	for j in mercado_premium:
		if not j.has("mejora") or j.get("precio_tokens", 1) < 1:
			var diferencia: int = max(1, j.get("overall", overall_equipo) - overall_equipo)
			j["mejora"]         = max(2, int(diferencia / 3.0))
			j["precio_tokens"]  = max(1, int(round(j["mejora"] * 0.7)))

	var tiempo_cierre: float = datos.get("tiempo_cierre", 0.0)
	if tiempo_cierre > 0:
		var ahora: float          = Time.get_unix_time_from_system()
		var segundos_offline: int = int(ahora - tiempo_cierre)
		const MAX_OFFLINE_SEGUNDOS: int = 8 * 3600
		segundos_offline = min(segundos_offline, MAX_OFFLINE_SEGUNDOS)
		if segundos_offline > 60:
			recalcular_produccion()
			var fichas_offline: float = fichas_por_segundo * segundos_offline
			añadir_fichas(fichas_offline)
			offline_fichas_pendientes   = fichas_offline
			offline_segundos_pendientes = segundos_offline
			emit_signal("offline_earnings_recibidas", fichas_offline, segundos_offline)
