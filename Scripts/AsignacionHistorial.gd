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

func obtenerTotalRegistros(nombre_tabla: String) -> void:
	var query = "SELECT COUNT(*) as total FROM %s;" % nombre_tabla
	Acciones.db.query(query)
	var res = Acciones.db.query_result
	if(res):
		totalRegistros = res[0]["total"]

# --- GESTIÓN DE TABLAS ---

func actualizarTablaHistorial() -> void:
	obtenerTotalRegistros("Historial")
	textoNadaMostrar.hide()
	limpiarTablas()
	# Nos aseguramos de que el botón y título se actualicen antes de mirar los datos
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
	var orden_sql = "ASC" if ordenAscendente else "DESC"
	var columna_sql = columnaOrden if columnaOrden != "" else "fecha" # Fecha por defecto
	
	# Mapeo de nombres de cabecera a nombres de columna real en BD
	var mapeo = {"JUGADOR": "nombreJugador", "PERSONAJE": "personajeUtilizado", "PUNTUACIÓN": "puntuacion", "DURACIÓN": "duracion", "FECHA": "fecha"}
	var columna_real = mapeo.get(columna_sql, "fecha")

	var query = "SELECT nombreJugador, personajeUtilizado, puntuacion, duracion, fecha FROM Historial ORDER BY %s %s LIMIT %d OFFSET %d;" % [columna_real, orden_sql, filasPagina, salto]
	Acciones.db.query(query)
	var datos = Acciones.db.query_result
	
	# El botón y el título deben actualizarse SIEMPRE
	botonCambioTabla.text = "JUGADORES"
	tituloTabla.text = "Historial"
	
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
	var orden_sql = "ASC" if ordenAscendente else "DESC"
	var columna_sql = "nombre" # En Jugadores solo ordenamos por nombre
	
	var query = "SELECT nombre FROM Jugador ORDER BY %s %s LIMIT %d OFFSET %d;" % [columna_sql, orden_sql, filasPagina, salto]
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
			# Columna 2: ACCIONES (NUEVO)
			crearCeldaAcciones(str(fila["nombre"]), tablaJugador)
		panelJugador.show()

func cambiarTabla() -> void:
	paginaActual = 0 
	limpiarTablas()
	
	if (tablaActual == "HISTORIAL"): 
		# --- PASAR A VISTA JUGADORES ---
		tablaActual = "JUGADORES"
		columnaOrden = "JUGADOR"
		ordenAscendente = true
		
		panelHistorial.hide() # Ocultamos el panel actual por si acaso
		obtenerTotalRegistros("Jugador")
		
		botonCambioTabla.text = "HISTORIAL"
		tituloTabla.text = "Jugadores"
		
		agregarCabeceraJugador()
		agregarDatosJugador()
	else: 
		# --- PASAR A VISTA HISTORIAL ---
		tablaActual = "HISTORIAL"
		columnaOrden = "FECHA"
		ordenAscendente = false
		
		panelJugador.hide() # Ocultamos el panel actual por si acaso
		
		botonCambioTabla.text = "JUGADORES"
		tituloTabla.text = "Historial"
		
		actualizarTablaHistorial()
	
	comprobarBotones()

# --- FUNCIONES DE CREACIÓN ---

func crearCeldaCabecera(texto: String, destino: GridContainer):
	var btn = Button.new()
	var flecha = ""
	
	if(columnaOrden == texto):
		flecha = " ▲" if ordenAscendente else " ▼"
	
	btn.text = texto + flecha
	btn.custom_minimum_size.y = 75
	btn.add_theme_color_override("font_color", Color.GOLD)
	btn.add_theme_font_size_override("font_size", 18)
	btn.flat = true
	
	if(destino == tablaJugador):
		# Creamos un contenedor con ancho fijo para la columna JUGADOR
		var contenedor_fijo = Control.new()
		contenedor_fijo.custom_minimum_size = Vector2(250, 75) # <--- ANCHO FIJO AQUÍ
		
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.position.x = 75 # El margen que querías
		btn.custom_minimum_size.x = 175 # El resto del espacio para el botón
		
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
			ordenAscendente = !ordenAscendente # Alternar orden
		else:
			columnaOrden = nombre_columna
			ordenAscendente = true # Resetear a ascendente al cambiar de columna
	
		paginaActual = 0 # Volver a la primera página al filtrar
		refrescarVistaActual()

func crearCeldaDato(texto: String, destino: GridContainer):
	if(destino == tablaJugador):
		# Contenedor con el mismo ancho fijo que la cabecera
		var contenedor_fijo = Control.new()
		contenedor_fijo.custom_minimum_size = Vector2(250, 40) # <--- MISMO ANCHO AQUÍ
		
		var label = Label.new()
		label.text = texto
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.custom_minimum_size.y = 40
		label.add_theme_color_override("font_color", Color.WHITE)
		label.position.x = 75 # Mismo desplazamiento que el botón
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

# --- FUNCIÓN CORREGIDA PARA CENTRADO PERFECTO DE ICONOS ---

func crearCeldaAcciones(nombre_jugador: String, destino: GridContainer):
	# 1. Creamos un Control base con tamaño fijo para que la columna no baile
	var celda_acciones = Control.new()
	celda_acciones.custom_minimum_size = Vector2(200, 40) # Ancho fijo para la columna de botones
	
	# 2. El CenterContainer para que los botones estén siempre en medio de esos 200px
	var center_container = CenterContainer.new()
	# Hacemos que el CenterContainer ocupe todo el espacio de la celda
	center_container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	
	# 3. El HBoxContainer para los botones
	var hbox = HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 15) # Un poco más de espacio entre iconos
	
	# --- BOTÓN EDITAR ---
	var btn_editar = Button.new()
	btn_editar.text = "📝"
	btn_editar.custom_minimum_size = Vector2(35, 35)
	btn_editar.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn_editar.add_theme_font_size_override("font_size", 14)
	btn_editar.pressed.connect(func(): _on_editar_pulsado(nombre_jugador))
	
	# --- BOTÓN BORRAR ---
	var btn_borrar = Button.new()
	btn_borrar.text = "❌"
	btn_borrar.custom_minimum_size = Vector2(35, 35)
	btn_borrar.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn_borrar.add_theme_font_size_override("font_size", 14)
	btn_borrar.pressed.connect(func(): _on_borrar_pulsado(nombre_jugador))
	
	# --- Construcción de la jerarquía ---
	hbox.add_child(btn_editar)
	hbox.add_child(btn_borrar)
	center_container.add_child(hbox)
	celda_acciones.add_child(center_container)
	
	# Añadimos la celda al GridContainer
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
	
	# Una vez borrado, refrescamos la tabla para que el jugador desaparezca visualmente
	refrescarVistaActual()
	nombreBorrar = null
	panelConfirmarBorrado.hide()
	Acciones.mostrarMensajeTemporal("Jugador borrado correctamente")

func cancelarBorrado() -> void:
	nombreBorrar = null
	panelConfirmarBorrado.hide()
	Acciones.ventanaConfirmacion = false
	Acciones.mostrarMensajeTemporal("Borrado del jugador cancelado")
