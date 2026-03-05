extends PanelContainer
class_name AsignacionHistorial

@onready var tablaHistorial = $"../Historial/VBoxContainer/GridContainer"
@onready var tablaJugador = $"../Jugador/VBoxContainer/GridContainer"
@onready var panelHistorial = $"../Historial"
@onready var panelJugador = $"../Jugador"
@onready var textoNadaMostrar = $"../TextoNadaMostrar"
@onready var botonCambioTabla = $"../CambioTabla"
@onready var tituloTabla = $"../TituloTabla"
@onready var botonSiguiente = $"../PaginaSiguiente"
@onready var botonAnterior = $"../PaginaAnterior"

const CABECERAS_HISTORIAL = ["JUGADOR", "PERSONAJE", "PUNTUACIÓN", "DURACIÓN", "FECHA"]
const CABECERAS_JUGADOR = ["JUGADOR", "ACCIONES"]

# --- Variables de Paginación ---
var paginaActual: int = 0
var filasPagina: int = 9
var totalRegistros: int = 0

var tablaActual = "HISTORIAL"

func _ready() -> void:
	panelJugador.hide()
	actualizarTablaHistorial()

# --- LÓGICA DE NAVEGACIÓN ---

func comprobarBotones() -> void:
	if ((paginaActual + 1) * filasPagina >= totalRegistros):
		botonSiguiente.disabled = true
	else:
		botonSiguiente.disabled = false
	
	if (paginaActual <= 0):
		botonAnterior.disabled = true
	else:
		botonAnterior.disabled = false

func paginaSiguiente() -> void:
	# Verificamos si hay más datos en la siguiente página
	if ((paginaActual + 1) * filasPagina < totalRegistros):
		comprobarBotones()
		paginaActual += 1
		refrescarVistaActual()

func paginaAnterior() -> void:
	if (paginaActual > 0):
		comprobarBotones()
		paginaActual -= 1
		refrescarVistaActual()
	else:
		botonAnterior.disabled = true

func refrescarVistaActual() -> void:
	if (panelHistorial.visible):
		actualizarTablaHistorial()
	else:
		# Si estamos en jugadores, recargamos esa vista manualmente
		limpiarTablas()
		agregarCabeceraJugador()
		agregarDatosJugador()

func obtenerTotalRegistros(nombre_tabla: String) -> void:
	var query = "SELECT COUNT(*) as total FROM %s;" % nombre_tabla
	Acciones.db.query(query)
	var res = Acciones.db.query_result
	if (res):
		totalRegistros = res[0]["total"]

# --- GESTIÓN DE TABLAS ---

func actualizarTablaHistorial() -> void:
	obtenerTotalRegistros("Historial")
	textoNadaMostrar.hide()
	limpiarTablas()
	botonCambioTabla.text = "JUGADORES"
	tituloTabla.text = "Historial"
	agregarCabeceraHistorial()
	agregarDatosHistorial()
	comprobarBotones()

func limpiarTablas() -> void:
	for n in tablaJugador.get_children():
		n.queue_free()
	for n in tablaHistorial.get_children():
		n.queue_free()

func agregarCabeceraHistorial() -> void:
	for nombreColumna in CABECERAS_HISTORIAL:
		crearCeldaCabecera(nombreColumna, tablaHistorial)

func agregarDatosHistorial() -> void:
	var salto = paginaActual * filasPagina
	var query = "SELECT nombreJugador, personajeUtilizado, puntuacion, duracion, fecha FROM Historial LIMIT %d OFFSET %d;" % [filasPagina, salto]
	Acciones.db.query(query)
	var datos = Acciones.db.query_result
	
	if(!datos or datos.size() == 0):
		textoNadaMostrar.show()
		panelHistorial.hide()
	else:
		textoNadaMostrar.hide()
		for fila in datos:
			crearCeldaDato(str(fila["nombreJugador"]), tablaHistorial)
			crearCeldaDato(str(fila["personajeUtilizado"]), tablaHistorial)
			crearCeldaDato(str(fila["puntuacion"]), tablaHistorial)
			crearCeldaDato(str(fila["duracion"]), tablaHistorial)
			crearCeldaDato(str(fila["fecha"]), tablaHistorial)
		panelHistorial.show()

func agregarCabeceraJugador() -> void:
	for nombreColumna in CABECERAS_JUGADOR:
		crearCeldaCabecera(nombreColumna, tablaJugador)

func agregarDatosJugador() -> void:
	var salto = paginaActual * filasPagina
	var query = "SELECT nombre FROM Jugador LIMIT %d OFFSET %d;" % [filasPagina, salto]
	Acciones.db.query(query)
	var datos = Acciones.db.query_result
	
	if(!datos or datos.size() == 0):
		textoNadaMostrar.show()
		panelJugador.hide()
	else:
		textoNadaMostrar.hide()
		for fila in datos:
			# Columna 1: Nombre del jugador
			crearCeldaDato(str(fila["nombre"]), tablaJugador)
		panelJugador.show()

func cambiarTabla() -> void:
	paginaActual = 0 # Reiniciamos página al cambiar de vista
	if (panelHistorial.visible):
		tablaActual = "JUGADORES"
		panelHistorial.hide()
		obtenerTotalRegistros("Jugador")
		limpiarTablas()
		botonCambioTabla.text = "HISTORIAL"
		tituloTabla.text = "Jugadores"
		agregarCabeceraJugador()
		agregarDatosJugador()
		comprobarBotones()
	else:
		tablaActual = "HISTORIAL"
		panelJugador.hide()
		actualizarTablaHistorial()
		comprobarBotones()

# --- FUNCIONES DE CREACIÓN (CONTROL DE MÁRGENES) ---

func crearCeldaCabecera(texto: String, destino: GridContainer):
	if (destino == tablaJugador):
		var margin_container = MarginContainer.new()
		margin_container.add_theme_constant_override("margin_left", 75)
		
		var label = Label.new()
		label.text = texto
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.add_theme_color_override("font_color", Color.GOLD)
		label.add_theme_font_size_override("font_size", 18)
		label.custom_minimum_size.y = 75
		
		margin_container.add_child(label)
		destino.add_child(margin_container)
	else:
		var label = Label.new()
		label.text = texto
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.custom_minimum_size.y = 75
		label.add_theme_color_override("font_color", Color.GOLD)
		label.add_theme_font_size_override("font_size", 18)
		destino.add_child(label)

func crearCeldaDato(texto: String, destino: GridContainer):
	if (destino == tablaJugador):
		var margin_container = MarginContainer.new()
		# Ajustamos el margen igual que en la cabecera
		margin_container.add_theme_constant_override("margin_left", 75)
		
		var label = Label.new()
		label.text = texto
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		label.add_theme_color_override("font_color", Color.WHITE)
		label.custom_minimum_size.y = 30
		
		margin_container.add_child(label)
		destino.add_child(margin_container)
	else:
		var label = Label.new()
		label.text = texto
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.custom_minimum_size.y = 30
		label.add_theme_color_override("font_color", Color.WHITE)
		destino.add_child(label)
