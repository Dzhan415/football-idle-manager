extends Node

# ─────────────────────────────────────────
#  TUTORIAL — autoload central del "mister" (Bloque Tutorial, parte 1)
# ─────────────────────────────────────────
# Este script se añade como AUTOLOAD (como GameManager) para que cualquier
# pestaña pueda llamarlo con "Tutorial.algo()" sin tener que instanciar
# nada. Debe quedar en la lista de autoloads por DEBAJO de GameManager,
# ya que llama a GameManager.tutorial_ya_visto() y marcar_tutorial_visto().
#
# LOCALIZACIÓN: los textos ya NO viven aquí. Están en traducciones.csv con
# la clave "TUTORIAL_" + la clave del mensaje en mayúsculas (p. ej. "intro"
# -> TUTORIAL_INTRO, "hito_entrenador" -> TUTORIAL_HITO_ENTRENADOR).
# Las claves en minúsculas ("intro", "club"...) siguen siendo los
# identificadores que se guardan en el save como flags: NO se traducen.
# El texto se traduce en el momento de mostrar el popup, nunca antes.

# Emitida cuando el jugador pulsa "Manual completo" en un popup de ayuda.
# Main.gd la escucha para abrir el panel del Manual. "clave" es la pantalla
# desde la que se pidió, por si el Manual quiere abrir la sección más
# relacionada.
signal manual_solicitado(clave: String)

# Main.gd la pone a "true" en cuanto construye el panel del Manual.
# Mientras sea "false", el botón "Manual completo" aparece desactivado.
var manual_disponible: bool = false

# Claves de mensaje que existen (cada una tiene su TUTORIAL_<CLAVE> en el
# CSV). Sirve para no pedirle al CSV una clave que no existe.
# Placeholders disponibles en los textos:
#   {club}     nombre del club (GameManager.nombre_club_mostrado())
#   {division} división de la cima, la que hay que ganar para prestigiar
const CLAVES_TEXTO: Array[String] = [
	"intro", "club", "mercado", "plantilla", "estadio", "liga", "copa",
	"historial", "tienda", "hito_puede_prestigiar", "hito_primer_prestigio",
	"hito_entrenador",
]

# Traduce el texto de una clave y rellena los placeholders. Se llama justo
# al mostrar el popup, así que siempre sale en el idioma actual.
func _texto_formateado(clave: String) -> String:
	if not CLAVES_TEXTO.has(clave):
		return ""
	return tr("TUTORIAL_" + clave.to_upper()).format({
		"club": GameManager.nombre_club_mostrado(),
		"division": GameManager.nombre_division_por_nivel(GameManager.NIVEL_DIVISION_MAXIMO),
		# Obras y entrenamientos con tiempo (tutoriales de Estadio y Plantilla).
		"obras_huecos": GameManager.OBRA_HUECOS,
		"entrenos_huecos": GameManager.ENTRENAMIENTO_HUECOS,
	})

# ── Contextual por pantalla ───────────────────────────────────────────────
# Main.gd llama a esto al cambiar de pestaña (y al arrancar), pasándole
# "self" como "parent" (el nodo donde colgar el popup). Si la clave ya se
# vio, no hace nada y devuelve null. Si se muestra, DEVUELVE el diálogo,
# para que quien llame pueda esperar a que se cierre (ver Main.gd).
func mostrar_si_no_visto(clave: String, parent: Node) -> AcceptDialog:
	if GameManager.tutorial_ya_visto(clave):
		return null
	var dialogo: AcceptDialog = _mostrar_popup(_texto_formateado(clave), parent)
	GameManager.marcar_tutorial_visto(clave)
	return dialogo

# ── Ayuda bajo demanda (botón "?") ─────────────────────────────────────────
# Igual que mostrar_si_no_visto(), pero SIN mirar ni marcar los flags: el
# jugador puede pedir la ayuda de la pantalla todas las veces que quiera.
# Incluye el botón "Manual completo": activado solo si Main.gd ya ha
# construido el panel del Manual (manual_disponible == true).
func mostrar_ayuda(clave: String, parent: Node) -> AcceptDialog:
	var dialogo: AcceptDialog = _mostrar_popup(_texto_formateado(clave), parent)
	if dialogo == null:
		return null

	var boton_manual: Button = dialogo.add_button(tr("TUTORIAL_BOTON_MANUAL"), false, "manual")
	boton_manual.disabled = not manual_disponible
	if manual_disponible:
		# No usamos la señal "custom_action" del diálogo por simplicidad:
		# conectamos directamente el botón, emitimos la señal para que
		# Main.gd abra el panel, y cerramos este popup.
		boton_manual.pressed.connect(func():
			manual_solicitado.emit(clave)
			dialogo.queue_free()
		)

	return dialogo

# ── Hitos reactivos ────────────────────────────────────────────────────────
# GameManager llama a esto directamente desde el punto exacto del código
# donde ocurre el hito (ver desbloquear_entrenador(), prestigiar() y
# _calcular_fin_temporada() en GameManager.gd). GameManager no tiene
# acceso directo a un nodo de pantalla, así que el popup se cuelga del
# árbol raíz de la escena actual.
func mostrar_hito(clave: String) -> void:
	if GameManager.tutorial_ya_visto(clave):
		return
	var raiz: Node = Engine.get_main_loop().current_scene
	_mostrar_popup(_texto_formateado(clave), raiz)
	GameManager.marcar_tutorial_visto(clave)

# ── Construcción del popup ─────────────────────────────────────────────────
# Mismo patrón visual que los ConfirmationDialog/AcceptDialog que ya usa
# el resto del juego: un AcceptDialog con el texto del mister y un único
# botón de cerrar. Devuelve el diálogo creado (o null si no se pudo crear).
#
# Un popup ya abierto NO se repinta si cambia el idioma: el AcceptDialog es
# exclusivo (bloquea el resto de la UI), así que el jugador no puede llegar
# a Ajustes mientras está abierto. Al abrir el siguiente ya sale traducido.
func _mostrar_popup(texto: String, parent: Node) -> AcceptDialog:
	if texto == "" or parent == null:
		return null

	var dialogo := AcceptDialog.new()
	dialogo.title       = tr("TUTORIAL_POPUP_TITULO")
	dialogo.dialog_text = texto

	# El texto de un AcceptDialog NO se parte en líneas por defecto: con un
	# texto largo se estira en una sola línea y se sale de la pantalla.
	# Por eso se activa el salto de línea en su Label y se le da un ancho
	# fijo, calculado según el tamaño de pantalla (así también sirve en móvil).
	var ancho_pantalla: float = parent.get_viewport().get_visible_rect().size.x
	var ancho_texto: float = clampf(ancho_pantalla - 120.0, 240.0, 560.0)

	var etiqueta: Label = dialogo.get_label()
	etiqueta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	etiqueta.custom_minimum_size = Vector2(ancho_texto, 0)

	# Con esto la ventana se ajusta sola al alto que ocupe el texto.
	dialogo.wrap_controls = true

	parent.add_child(dialogo)
	dialogo.popup_centered()

	# Autodestrucción al cerrar — evita ir acumulando nodos huérfanos.
	dialogo.confirmed.connect(func(): dialogo.queue_free())
	dialogo.canceled.connect(func(): dialogo.queue_free())

	return dialogo
