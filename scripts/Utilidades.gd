class_name Utilidades
extends RefCounted

# Funciones de formato compartidas por todo el juego. Son puras (reciben un
# valor y devuelven un texto, sin estado) y estáticas, así que se llaman
# desde cualquier archivo sin instanciar nada ni tocar los autoloads:
#   Utilidades.formatear_compacto(1500.0)   ->  "1.5K"
#
# OJO: al ser estáticas no pueden usar tr() (es un método de instancia).
# Si algún día hace falta traducir aquí dentro, usar
# TranslationServer.translate("CLAVE").

# ─────────────────────────────────────────
#  NÚMEROS
# ─────────────────────────────────────────

# Formato con 2 decimales: 1.50K, 2.35M... hasta T. Se usa en botones y
# tarjetas, donde hay sitio para el detalle.
static func formatear_numero(valor: float) -> String:
	var abs_valor: float = absf(valor)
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


# Formato de la tienda: como formatear_numero pero SIN ceros sobrantes, para
# que las cifras de los lotes se lean limpias: 3500000 -> "3.5M",
# 1550 -> "1.55K", 150000 -> "150K". Pensado para cifras ya redondeadas a
# 3 cifras significativas (ver GameManager.redondear_3_cifras), así que lo
# que se enseña es exactamente lo que se ingresa.
static func formatear_lote(valor: float) -> String:
	var abs_valor: float = absf(valor)
	var divisor: float = 1.0
	var sufijo: String = ""
	if abs_valor >= 1_000_000_000_000.0:
		divisor = 1_000_000_000_000.0
		sufijo = "T"
	elif abs_valor >= 1_000_000_000.0:
		divisor = 1_000_000_000.0
		sufijo = "B"
	elif abs_valor >= 1_000_000.0:
		divisor = 1_000_000.0
		sufijo = "M"
	elif abs_valor >= 1_000.0:
		divisor = 1_000.0
		sufijo = "K"
	else:
		return "%d" % int(valor)
	var texto: String = "%.2f" % (valor / divisor)
	# Quitamos los ceros del final y, si se queda solo el punto, el punto.
	while texto.ends_with("0"):
		texto = texto.left(texto.length() - 1)
	if texto.ends_with("."):
		texto = texto.left(texto.length() - 1)
	return texto + sufijo


# Formato corto con 1 decimal: 1.5K, 2.4M, 3.1B, 1.2T. Se usa donde el
# espacio es poco (barra superior de fichas, ventana de ganancias offline,
# popup de la Liga).
static func formatear_compacto(valor: float) -> String:
	var abs_valor: float = absf(valor)
	if abs_valor >= 1_000_000_000_000.0:
		return "%.1fT" % (valor / 1_000_000_000_000.0)
	elif abs_valor >= 1_000_000_000.0:
		return "%.1fB" % (valor / 1_000_000_000.0)
	elif abs_valor >= 1_000_000.0:
		return "%.1fM" % (valor / 1_000_000.0)
	elif abs_valor >= 1_000.0:
		return "%.1fK" % (valor / 1_000.0)
	else:
		return str(int(valor))


# ─────────────────────────────────────────
#  TIEMPO (entran segundos)
# ─────────────────────────────────────────

# "3h 05m"
@warning_ignore("integer_division")
static func formatear_hm(segundos: int) -> String:
	return "%dh %02dm" % [segundos / 3600, (segundos % 3600) / 60]


# "05:30" (minutos:segundos, sin tope de minutos)
@warning_ignore("integer_division")
static func formatear_ms(segundos: int) -> String:
	return "%02d:%02d" % [segundos / 60, segundos % 60]


# "03h 05m 30s"
@warning_ignore("integer_division")
static func formatear_hms(segundos: int) -> String:
	return "%02dh %02dm %02ds" % [segundos / 3600, (segundos % 3600) / 60, segundos % 60]


# Cuánto DURA una espera (obras y entrenamientos), EXACTA: "9 s", "1 min 15 s",
# "2 min", "3 h 14 min 55 s". Muestra solo las unidades que no son cero, sin
# redondear hacia arriba (lo que se lee es lo que dura de verdad).
@warning_ignore("integer_division")
static func formatear_espera(segundos: float) -> String:
	var s: int = int(round(segundos))
	var h: int = s / 3600
	var m: int = (s % 3600) / 60
	var x: int = s % 60
	var partes: Array[String] = []
	if h > 0:
		partes.append("%d h" % h)
	if m > 0:
		partes.append("%d min" % m)
	if x > 0 or partes.is_empty():
		partes.append("%d s" % x)
	return " ".join(partes)


# Cuenta atrás de lo que QUEDA: "00:42", "12:05" o "1h 22m 05s".
@warning_ignore("integer_division")
static func formatear_cuenta_atras(segundos: int) -> String:
	if segundos >= 3600:
		return "%dh %02dm %02ds" % [segundos / 3600, (segundos % 3600) / 60, segundos % 60]
	return formatear_ms(segundos)
