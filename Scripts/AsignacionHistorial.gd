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
@onready var nombreNuevo = $"../ConfirmarNombre/ColorRect/Panel/NuevoNombre"
@onready var panelNuevoNombre = $"../ConfirmarNombre"
@onready var mensajeTemporal = $"../ToastLabel"
@onready var panelConfirmarBorrado = $"../ConfirmarBorrado"

# Referencias a los selectores (Ajusta las rutas según tu escena)
@onready var selectorNombres = $"../SelectorNombres"
@onready var selectorPersonajes = $"../SelectorPersonajes"

const CABECERAS_HISTORIAL = ["JUGADOR", "PERSONAJE", "PUNTUACIÓN", "DURACIÓN", "FECHA"]
const CABECERAS_JUGADOR = ["JUGADOR", "ACCIONES"]

# --- Variables de Paginación ---
var paginaActual: int = 0
var filasPagina: int = 9
var totalRegistros: int = 0

var tablaActual = "HISTORIAL"

var nombreEditar
var nombreBorrar

var columnaOrden: String = "FECHA" # Columna por la que se ordena
var ordenAscendente: bool = false # true = ASC, false = DESC

func _ready() -> void:
	panelJugador.hide()
	actualizarTablaHistorial()

# --- LÓGICA DE NAVEGACIÓN ---

func comprobarBotones() -> void:
	if((paginaActual + 1) * filasPagina >= totalRegistros):
		botonSiguiente.disabled = true
	else:
		botonSiguiente.disabled = false
	
	if(paginaActual <= 0):
		botonAnterior.disabled = true
	else:
		botonAnterior.disabled = false

func paginaSiguiente() -> void:
	if((paginaActual + 1) * filasPagina < totalRegistros):
		paginaActual += 1
		refrescarVistaActual()
		comprobarBotones()

func paginaAnterior() -> void:
	if(paginaActual > 0):
		paginaActual -= 1
		refrescarVistaActual()
		comprobarBotones()
	else:
		botonAnterior.disabled = true

func refrescarVistaActual() -> void:
	if(tablaActual == "HISTORIAL"):
		actualizarTablaHistorial()
	else:
		limpiarTablas()
		agregarCabeceraJugador()
		agregarDatosJugador()

# --- GESTIÓN DE FILTROS ---

func obtenerFiltro() -> String:
	var condiciones = []
	var filtro = ""
	
	# 1. Validamos que el selector de nombres exista y tenga elementos cargados
	if(selectorNombres and selectorNombres.item_count > 0):
		var nombre_sel = selectorNombres.get_item_text(selectorNombres.selected)
		if(nombre_sel != "Ninguno" and nombre_sel != "Sin nombres"):
			condiciones.append("nombreJugador = '%s'" % nombre_sel)
	
	# 2. Validamos que el selector de personajes exista y tenga elementos cargados
	if(selectorPersonajes and selectorPersonajes.item_count > 0):
		var personaje_sel = selectorPersonajes.get_item_text(selectorPersonajes.selected)
		if(personaje_sel != "Ninguno" and personaje_sel != "Sin Personajes"):
			condiciones.append("personajeUtilizado = '%s'" % personaje_sel)
	
	# 3. Construimos la cláusula WHERE si hay filtros activos
	if(condiciones.size() > 0):
		filtro = " WHERE " + " AND ".join(condiciones)
	
	return filtro

func filtrarHistorial() -> void:
	paginaActual = 0
	actualizarTablaHistorial()

# --- GESTIÓN DE TABLAS ---

func obtenerTotalRegistros(nombre_tabla: String) -> void:
	var filtro
	
	if(nombre_tabla == "Historial"):
		filtro = obtenerFiltro()
	else:
		filtro = ""
	
	var query = "SELECT COUNT(*) as total FROM %s %s;" % [nombre_tabla, filtro]
	Acciones.db.query(query)
	var res = Acciones.db.query_result
	if(res):
		totalRegistros = res[0]["total"]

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
	var ordenSql
	var columnaSql
	
	if(ordenAscendente):
		ordenSql = "ASC"
	else:
		ordenSql = "DESC"
	
	if(columnaOrden != ""):
		columnaSql = columnaOrden
	else:
		columnaSql = "FECHA"
	
	# Mapeo de nombres de cabecera a nombres de columna en BD
	var mapeo = {
		"JUGADOR": "nombreJugador", 
		"PERSONAJE": "personajeUtilizado", 
		"PUNTUACIÓN": "puntuacion", 
		"DURACIÓN": "duracion", 
		"FECHA": "fecha"
	}
	
	var columnaReal = mapeo.get(columnaSql, "fecha")
	var filtro = obtenerFiltro()
	
	# Estabilidad del orden: si no ordenamos por fecha, la usamos como segundo criterio
	var ordenSecundario = ""
	if(columnaReal != "fecha"):
		ordenSecundario = ", fecha DESC"

	# --- LA SOLUCIÓN: COLLATE NOCASE ---
	# Esto hace que "alberto" y "Zaira" se ordenen alfabéticamente correctamente 
	# sin importar que uno sea minúscula y el otro mayúscula.
	var query = "SELECT nombreJugador, personajeUtilizado, puntuacion, duracion, fecha 
	             FROM Historial %s 
	             ORDER BY %s COLLATE NOCASE %s%s 
				 LIMIT %d OFFSET %d;" % [
		filtro, 
		columnaReal, 
		ordenSql, 
		ordenSecundario,
		filasPagina, 
		salto
	]
				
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
	var ordenSql 
	if(ordenAscendente):
		ordenSql = "ASC"
	else:
		ordenSql = "DESC"
	
	# Usamos TRIM para limpiar espacios y COLLATE NOCASE para ignorar mayúsculas
	# 'nombre' es el nombre de la columna en tu tabla Jugador
	var query = "SELECT nombre FROM Jugador ORDER BY TRIM(nombre) COLLATE NOCASE %s LIMIT %d OFFSET %d;" % [
		ordenSql, 
		filasPagina, 
		salto
	]
	
	# Opcional: Descomenta para ver la query en consola si sigue fallando
	# print("Query Jugadores: ", query)
	
	Acciones.db.query(query)
	var datos = Acciones.db.query_result
	
	if(!datos or datos.size() == 0):
		textoNadaMostrar.show()
		panelJugador.hide()
	else:
		textoNadaMostrar.hide()
		# Importante: limpiar antes de añadir para que no se dupliquen al ordenar
		# (Aunque limpiarTablas ya se llama en cambiarTabla y refrescarVistaActual)
		for fila in datos:
			crearCeldaDato(str(fila["nombre"]), tablaJugador)
			crearCeldaAcciones(str(fila["nombre"]), tablaJugador)
		panelJugador.show()

func cambiarTabla() -> void:
	paginaActual = 0 
	limpiarTablas()
	
	if(tablaActual == "HISTORIAL"):
		filasPagina = 7
		selectorNombres.visible = false
		selectorPersonajes.visible = false
		tablaActual = "JUGADORES"
		columnaOrden = "JUGADOR"
		ordenAscendente = true
		panelHistorial.hide()
		obtenerTotalRegistros("Jugador")
		botonCambioTabla.text = "HISTORIAL"
		tituloTabla.text = "Jugadores"
		agregarCabeceraJugador()
		agregarDatosJugador()
	else:
		filasPagina = 9
		selectorNombres.cargarNombresEnSelector()
		selectorPersonajes.cargarPersonajesEnSelector()
		selectorNombres.visible = true
		selectorPersonajes.visible = true
		tablaActual = "HISTORIAL"
		columnaOrden = "FECHA"
		ordenAscendente = false
		panelJugador.hide()
		botonCambioTabla.text = "JUGADORES"
		tituloTabla.text = "Historial"
		actualizarTablaHistorial()
	
	comprobarBotones()

# --- FUNCIONES DE CREACIÓN ---

func crearCeldaCabecera(texto: String, destino: GridContainer):
	var btn = Button.new()
	var flecha = ""
	
	if(columnaOrden == texto):
		if(ordenAscendente):
			flecha = " ▲"
		else:
			flecha = " ▼"
	
	btn.text = texto + flecha
	btn.custom_minimum_size.y = 75
	btn.add_theme_color_override("font_color", Color.GOLD)
	btn.add_theme_font_size_override("font_size", 18)
	btn.flat = true
	
	if(destino == tablaJugador):
		var contenedor_fijo = Control.new()
		contenedor_fijo.custom_minimum_size = Vector2(250, 75)
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.position.x = 75
		btn.custom_minimum_size.x = 175
		contenedor_fijo.add_child(btn)
		destino.add_child(contenedor_fijo)
	else:
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.alignment = HORIZONTAL_ALIGNMENT_CENTER
		destino.add_child(btn)
	
	btn.pressed.connect(func(): _on_columna_pulsada(texto))

func _on_columna_pulsada(nombre_columna: String):
	if(nombre_columna != "ACCIONES"):
		if(columnaOrden == nombre_columna):
			ordenAscendente = !ordenAscendente
		else:
			columnaOrden = nombre_columna
			ordenAscendente = true
		paginaActual = 0
		refrescarVistaActual()

func crearCeldaDato(texto: String, destino: GridContainer):
	if(destino == tablaJugador):
		var contenedor_fijo = Control.new()
		contenedor_fijo.custom_minimum_size = Vector2(250, 40)
		var label = Label.new()
		label.text = texto
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.custom_minimum_size.y = 40
		label.add_theme_color_override("font_color", Color.WHITE)
		label.position.x = 75
		label.size_flags_vertical = Control.SIZE_EXPAND_FILL
		contenedor_fijo.add_child(label)
		destino.add_child(contenedor_fijo)
	else:
		var label = Label.new()
		label.text = texto
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.custom_minimum_size.y = 30
		label.add_theme_color_override("font_color", Color.WHITE)
		destino.add_child(label)

func crearCeldaAcciones(nombre_jugador: String, destino: GridContainer):
	var celda_acciones = Control.new()
	celda_acciones.custom_minimum_size = Vector2(200, 40)
	var center_container = CenterContainer.new()
	center_container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var hbox = HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 15)
	
	var btn_editar = Button.new()
	btn_editar.text = "📝"
	btn_editar.custom_minimum_size = Vector2(35, 35)
	btn_editar.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn_editar.add_theme_font_size_override("font_size", 14)
	btn_editar.pressed.connect(func(): _on_editar_pulsado(nombre_jugador))
	
	var btn_borrar = Button.new()
	btn_borrar.text = "❌"
	btn_borrar.custom_minimum_size = Vector2(35, 35)
	btn_borrar.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn_borrar.add_theme_font_size_override("font_size", 14)
	btn_borrar.pressed.connect(func(): _on_borrar_pulsado(nombre_jugador))
	
	hbox.add_child(btn_editar)
	hbox.add_child(btn_borrar)
	center_container.add_child(hbox)
	celda_acciones.add_child(center_container)
	destino.add_child(celda_acciones)

# --- FUNCIONES DE LOS BOTONES ---

func _on_editar_pulsado(nombre: String):
	if(nombre.to_lower() != "invitado"):
		Acciones.ventanaConfirmacion = true
		nombreEditar = nombre
		panelNuevoNombre.show()
	else:
		Acciones.mostrarMensajeTemporal("No es posible editar este jugador")

func _on_borrar_pulsado(nombre: String):
	if(nombre.to_lower() != "invitado"):
		nombreBorrar = nombre
		panelConfirmarBorrado.show()
		Acciones.ventanaConfirmacion = true
	else:
		Acciones.mostrarMensajeTemporal("No es posible eliminar este jugador")

func aplicarNombre() -> void:
	if(nombreNuevo.text.to_lower() != "invitado"):
		var actualizarJugador = "UPDATE Jugador SET nombre = '%s' WHERE nombre = '%s';" %[nombreNuevo.text, nombreEditar]
		Acciones.db.query("BEGIN TRANSACTION;")
		Acciones.db.query(actualizarJugador)
		Acciones.db.query("COMMIT;")
		nombreEditar = null
		nombreNuevo.text = ""
		refrescarVistaActual()
		panelNuevoNombre.hide()
		Acciones.mostrarMensajeTemporal("Nombre del jugador actualizado correctamente")
	else:
		Acciones.mostrarMensajeTemporal("El nombre que desea utilizar no está permitido")

func cancelarCambioNombre() -> void:
	nombreEditar = null
	nombreNuevo.text = ""
	panelNuevoNombre.hide()
	Acciones.ventanaConfirmacion = false
	Acciones.mostrarMensajeTemporal("Cambio de nombre cancelado")

func aceptarBorrado() -> void:
	var borrarJugador = "DELETE FROM Jugador WHERE nombre = '%s';" % nombreBorrar
	Acciones.db.query("BEGIN TRANSACTION;")
	Acciones.db.query(borrarJugador)
	Acciones.db.query("COMMIT;")
	refrescarVistaActual()
	nombreBorrar = null
	panelConfirmarBorrado.hide()
	Acciones.mostrarMensajeTemporal("Jugador borrado correctamente")

func cancelarBorrado() -> void:
	nombreBorrar = null
	panelConfirmarBorrado.hide()
	Acciones.ventanaConfirmacion = false
	Acciones.mostrarMensajeTemporal("Borrado del jugador cancelado")
