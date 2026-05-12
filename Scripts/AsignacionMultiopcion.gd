extends Control
class_name AsignacionMultiopcion

# --- Variables Exportadas ---
@export var scriptHistorial: AsignacionHistorial
@export var sonidoGeneral: String = "Master"
@export var sonidoMusica: String = "Musica"
@export var sonidoEfectos: String = "Efectos"

@export var text_arrow: String = "-"
@export var font_size: int = 30
@export var arrow_offset: float = 25.0
@export var vertical_offset: float = 3.0
@export var animation_distance: float = 15.0
@export var animation_speed: float = 0.5

# --- Variables Internas ---
var left_arrow: Label
var right_arrow: Label
var hover_tween: Tween

var aplicarConf: bool = true

var nombreJugador

var selectorNombres
var selectorPersonajes
var selectorResoluciones
var selectorFotogramas
var introducirNombre
var botonIniciarPartida
var rutaSonidoEfectos
var rutaSonidoMusica
var rutaSonidoGeneral
var botonPrimerPersonaje
var botonSegundoPersonaje
var botonTercerPersonaje
var botonVolver
var botonAplicarConfiguracion
var botonSalirConfiguracion

var botonPrevio


# --- Ciclo de Vida e Inicialización ---

"""
Esta función se ejecuta al instanciar el nodo.
Comprueba en qué escena se encuentra actualmente el jugador basándose en la ruta del archivo
y, dependiendo del menú (Historial, Configuración, PrepararPartida), busca y enlaza 
los nodos específicos de esa interfaz para evitar errores de referencias nulas.
"""
func _ready() -> void:
	if(owner != null):
		
		var escenaActual = owner.scene_file_path
		
		if escenaActual == Acciones.ESCENAS.get("Historial"):
			selectorNombres = owner.find_child("SelectorNombres", true, false)
			selectorPersonajes = owner.find_child("SelectorPersonajes", true, false)
			cargarNombresEnSelector()
			cargarPersonajesEnSelector()
			
		elif escenaActual == Acciones.ESCENAS.get("Configuracion"):
			rutaSonidoEfectos = owner.find_child("SonidoEfectos", true, false)
			rutaSonidoMusica = owner.find_child("SonidoMusica", true, false)
			rutaSonidoGeneral = owner.find_child("SonidoGeneral", true, false)
			selectorResoluciones = owner.find_child("SelectorResoluciones", true, false)
			selectorFotogramas = owner.find_child("SelectorFPS", true, false)
			botonAplicarConfiguracion = owner.find_child("BotonAplicarConfiguracion", true, false)
			botonSalirConfiguracion = owner.find_child("BotonVolver", true, false)
			aplicarValoresSonidos()
			obtenerValorInicialFotogramasSegundo()
			obtenerValorInicialResolucion()
			
		elif escenaActual == Acciones.ESCENAS.get("PrepararPartida"):
			selectorNombres = owner.find_child("SelectorNombres", true, false)
			introducirNombre = owner.find_child("IntroducirNombre", true, false)
			botonIniciarPartida = owner.find_child("BotonIniciarPartida", true, false)
			botonVolver = owner.find_child("BotonVolver", true, false)
			
			botonPrimerPersonaje = owner.find_child("BotonPrimerPersonaje", true, false)
			botonSegundoPersonaje = owner.find_child("BotonSegundoPersonaje", true, false)
			botonTercerPersonaje = owner.find_child("BotonTercerPersonaje", true, false)
			
			# Conecta los botones de los personajes pasándose a sí mismos como parámetro
			botonPrimerPersonaje.pressed.connect(_asignarPersonaje.bind(botonPrimerPersonaje))
			botonSegundoPersonaje.pressed.connect(_asignarPersonaje.bind(botonSegundoPersonaje))
			botonTercerPersonaje.pressed.connect(_asignarPersonaje.bind(botonTercerPersonaje))
			
			_comprobarDesbloqueables()
			
			if selectorNombres:
				cargarNombresEnSelector()
			if botonIniciarPartida:
				botonIniciarPartida.disabled = true
				
		_configurar_flechas()

"""
Inicializa los nodos visuales de las flechas indicadoras que aparecerán al lado
de los botones cuando se interactúe con ellos.
"""
func _configurar_flechas():
	# Crear el texto izquierdo
	left_arrow = Label.new()
	left_arrow.text = text_arrow
	left_arrow.add_theme_font_size_override("font_size", font_size) # Asignar el tamaño
	left_arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left_arrow.hide()
	left_arrow.top_level = true 
	left_arrow.z_index = 100 # Para que se dibuje por encima de todo
	add_child(left_arrow)

	# Crear el texto derecho
	right_arrow = Label.new()
	right_arrow.text = text_arrow
	right_arrow.add_theme_font_size_override("font_size", font_size) # Asignar el tamaño
	right_arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right_arrow.hide()
	right_arrow.top_level = true
	right_arrow.z_index = 100
	add_child(right_arrow)

"""
Comprueba el progreso general del jugador guardado en el Singleton.
Bloquea la interacción con los botones de personajes que aún no han sido desbloqueados.
"""
func _comprobarDesbloqueables() -> void:
	if Acciones.desbloqueables == 1:
		botonSegundoPersonaje.disabled = true
		botonTercerPersonaje.disabled = true
	elif Acciones.desbloqueables == 2:
		botonTercerPersonaje.disabled = true

"""
Sincroniza los deslizadores (sliders) visuales de la interfaz de configuración
con el volumen real actual de los buses de audio del motor.
"""
func aplicarValoresSonidos() -> void:
	rutaSonidoEfectos.value = db_to_linear(AudioServer.get_bus_volume_db(AudioServer.get_bus_index(sonidoEfectos)))
	rutaSonidoMusica.value = db_to_linear(AudioServer.get_bus_volume_db(AudioServer.get_bus_index(sonidoMusica)))
	rutaSonidoGeneral.value = db_to_linear(AudioServer.get_bus_volume_db(AudioServer.get_bus_index(sonidoGeneral)))

"""
Busca en el diccionario global la resolución actual y actualiza el menú desplegable
para que muestre la opción correcta al entrar a Configuración.
"""
func obtenerValorInicialResolucion() -> void:
	selectorResoluciones.selected = Acciones.RESOLUCIONES.find_key(Acciones.resolucion) if Acciones.RESOLUCIONES.find_key(Acciones.resolucion) != null else -1

"""
Busca en el diccionario global los FPS actuales y actualiza el menú desplegable.
"""
func obtenerValorInicialFotogramasSegundo() -> void:
	selectorFotogramas.selected = Acciones.FOTOGRAMASSEGUNDO.find_key(Acciones.fps) if Acciones.FOTOGRAMASSEGUNDO.find_key(Acciones.fps) != null else -1


# --- Interfaz Visual y Sonidos ---

"""
Posiciona dinámicamente las flechas a los lados del botón que recibe el foco
y activa un Tween en bucle para crear un efecto de animación flotante (EASE_IN_OUT).
"""
func _mostrarFlechas(btn: Button):
	if !btn.disabled:
		var font = left_arrow.get_theme_font("font")
		var text_size = font.get_string_size(left_arrow.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)

		# Calculamos la altura base (centrado) y le restamos el vertical_offset (en Godot, restar en Y mueve hacia arriba)
		var pos_y = (btn.size.y - text_size.y) / 2.0 - vertical_offset

		left_arrow.global_position = btn.global_position + Vector2(-text_size.x - arrow_offset, pos_y)
		right_arrow.global_position = btn.global_position + Vector2(btn.size.x + arrow_offset, pos_y)

		left_arrow.show()
		right_arrow.show()

		# Elimina la animación anterior para evitar conflictos
		if hover_tween:
			hover_tween.kill()

		hover_tween = create_tween().set_loops().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

		var left_start_x = left_arrow.global_position.x
		var right_start_x = right_arrow.global_position.x

		# Animación de alejamiento
		hover_tween.parallel().tween_property(left_arrow, "global_position:x", left_start_x + animation_distance, animation_speed)
		hover_tween.parallel().tween_property(right_arrow, "global_position:x", right_start_x - animation_distance, animation_speed)

		# Animación de acercamiento
		hover_tween.chain().tween_property(left_arrow, "global_position:x", left_start_x, animation_speed)
		hover_tween.parallel().tween_property(right_arrow, "global_position:x", right_start_x, animation_speed)

"""
Oculta las flechas indicadoras y detiene sus animaciones cuando el ratón
sale del área del botón.
"""
func _quitarFlechas():
	left_arrow.hide()
	right_arrow.hide()
	
	if hover_tween:
		hover_tween.kill()

"""
Reproduce el sonido de "hover" si el cursor entra en un botón interactuable.
"""
func sonidoSeleccionBoton() -> void:
	# Buscamos qué objeto de la interfaz tiene el ratón encima ahora mismo
	var objeto = get_viewport().gui_get_hovered_control()
	
	# Si es un botón y está habilitado, reproducimos el sonido
	if objeto is Button and not objeto.disabled:
		Acciones.aplicarEfecto(Acciones.EFECTOS.get("SeleccionBoton"))

"""
Reproduce el sonido de confirmación al hacer clic izquierdo en un botón.
"""
func sonidoPresionarBoton() -> void:
	Acciones.aplicarEfecto(Acciones.EFECTOS.get("ClicBoton"))


# --- Preparación de Partida (Personajes y Nombres) ---

"""
Recoge los nombres guardados en la base de datos a través del DAO y los 
añade como opciones seleccionables en el menú desplegable.
"""
func cargarNombresEnSelector() -> void:
	selectorNombres.clear()
	
	var datos = Dao.obtenerNombres()
	
	if datos and datos.size() > 0:
		selectorNombres.disabled = false
		selectorNombres.add_item("Ninguno")
		for fila in datos:
			selectorNombres.add_item(str(fila["nombre"]))
		selectorNombres.selected = 0
	else:
		selectorNombres.add_item("Sin nombres")
		selectorNombres.disabled = true
		
	# Limita la altura del popup para que no se salga de la pantalla
	var popup = selectorNombres.get_popup()
	popup.max_size.y = 200

"""
Recoge los personajes disponibles en la constante global y los 
añade como opciones seleccionables en el menú desplegable del historial.
"""
func cargarPersonajesEnSelector() -> void:
	selectorPersonajes.clear()
	
	if Acciones.LISTAPERSONAJES.size() > 0:
		selectorPersonajes.disabled = false
		selectorPersonajes.add_item("Ninguno")
		for personaje in Acciones.LISTAPERSONAJES:
			selectorPersonajes.add_item(str(personaje))
		selectorPersonajes.selected = 0
	else:
		selectorPersonajes.add_item("Sin Personajes")
		selectorPersonajes.disabled = true
	
	var popup = selectorPersonajes.get_popup()
	popup.max_size.y = 200

"""
Gestión de lógica visual entre el selector de nombres y el campo de texto.
Si se selecciona un nombre de la base de datos, bloquea el campo de texto.
Si se elige "Ninguno", permite escribir un nombre nuevo.
"""
func introducirNombrePersonaje(_index: int) -> void:
	var seleccion = selectorNombres.get_item_text(selectorNombres.selected)
	
	if seleccion == "Ninguno":
		introducirNombre.editable = true
		introducirNombre.text = ""
		_comprobarPersonajeUtilizado()
	else:
		introducirNombre.text = seleccion
		introducirNombre.editable = false
		_comprobarPersonajeUtilizado()

"""
Lógica para el botón de los personajes. Bloquea el personaje clickeado,
restaura el botón del personaje anterior (si lo había), notifica globalmente
la elección y comprueba si ya se puede iniciar la partida.
"""
func _asignarPersonaje(boton: Button):
	if botonPrevio != null:
		botonPrevio.disabled = false
		
	botonPrevio = boton
	boton.disabled = true
	
	Acciones.mostrarMensajeTemporal("Personaje seleccionado: " + boton.accessibility_description)
	Acciones.personajeUtilizado = boton.accessibility_name
	_comprobarPersonajeUtilizado()

"""
Comprueba que el jugador haya elegido a un héroe válido antes de 
desbloquear el botón de "Comenzar Partida".
"""
func _comprobarPersonajeUtilizado() -> void:
	if Acciones.personajeUtilizado != "" && Acciones.personajeUtilizado != null:
		_habilitarBotonInicioPartida()
	else:
		_deshabilitarBotonInicioPartida()

func _habilitarBotonInicioPartida() -> void:
	if(botonIniciarPartida.disabled):
		botonIniciarPartida.disabled = false

func _deshabilitarBotonInicioPartida() -> void:
	if(!botonIniciarPartida.disabled):
		botonIniciarPartida.disabled = true

func _limpiarPersonajeUtilizado() -> void:
	if(Acciones.personajeUtilizado != "" || Acciones.personajeUtilizado != null):
		Acciones.personajeUtilizado = ""


# --- Configuración y Ajustes ---

"""
Envía al Singleton la nueva selección de FPS del menú desplegable.
"""
func obtenerNuevoValorFotogramaSegundo(index: int) -> void:
	Acciones.fpsPersonalizados(index)

"""
Envía al Singleton la nueva selección de Resolución del menú desplegable.
"""
func obtenerNuevoValorResolucion(index: int) -> void:
	Acciones.resolucionPersonalizada(index)

"""
Funciones para aplicar el cambio de volumen en los diferentes Buses de sonido, el valor recibido en cada función es el valor del volumen del sonido para cada
deslizador. Con la modificación de cada deslizador de volumen se enviará el nombre del Bus de sonido junto al valor recibido.
"""
func valorGeneralCambiado(valor: float) -> void:
	Acciones.cambiarSonido(sonidoGeneral, valor)

func valorMusicaCambiado(valor: float) -> void:
	Acciones.cambiarSonido(sonidoMusica, valor)

func valorEfectosCambiado(valor: float) -> void:
	Acciones.cambiarSonido(sonidoEfectos, valor)

"""
Verifica si se han modificado ajustes. Si es así, guarda en disco y aplica
las resoluciones, de lo contrario notifica al usuario que no hubo cambios.
"""
func aplicarConfiguracion() -> void:
	if(Acciones.cambiosPendientes):
		Acciones.guardarConfiguracion()
		Acciones.centrarVentana()
		Acciones.mostrarMensajeTemporal("Configuración aplicada correctamente")
	else:
		Acciones.mostrarMensajeTemporal("No hay cambios que aplicar", true)

"""
Lógica para el popup de confirmación (Temporizador de 10 segundos).
Si el usuario confirma, los ajustes de pantalla se vuelven definitivos.
"""
func confirmarAplicarAjustes() -> void:
	if(!aplicarConf):
		aplicarConf = true
	
	botonAplicarConfiguracion.disabled = true
	botonSalirConfiguracion.disabled = true
	
	Acciones.guardarConfiguracion()
	Acciones.centrarVentana()
	cambioRealizado()

"""
Lógica para el popup de confirmación (Temporizador de 10 segundos).
Si el usuario rechaza (o el tiempo se agota), se revierten los cambios visuales.
"""
func rechazarAplicarAjustes() -> void:
	if(aplicarConf):
		aplicarConf = false
	
	botonAplicarConfiguracion.disabled = true
	botonSalirConfiguracion.disabled = true
	
	Acciones.cancelarAjustesPersonalizados()
	cambioRealizado()

"""
Se encarga de cerrar las ventanas de confirmación, reestablecer los menús
y notificar al usuario el resultado de su configuración.
"""
func cambioRealizado() -> void:
	var mensaje
	
	if(aplicarConf):
		mensaje = "Configuración aplicada correctamente"
	else:
		mensaje = "No se han aplicado los cambios"
	
	Acciones.ventanaConfirmacion = false
	
	var menuConfirmacion = get_tree().current_scene.get_node_or_null("ConfirmarAjustes")
	if menuConfirmacion:
		# Asumimos que la estructura es la misma: ConfirmarAjustes -> ColorRect -> Panel (AnimadorMenu)
		var animador = menuConfirmacion.get_node("ColorRect/Panel")
		await animador.cerrar()
		menuConfirmacion.hide()
	
	get_tree().current_scene.get_node("ConfirmarAjustes").hide()
	Acciones.mostrarMensajeTemporal(mensaje)
	
	# Espera al toast antes de devolver al menú anterior
	await Acciones._tween.finished
	Acciones.comprobarEscenaAnterior()


# --- Navegación y Flujo del Juego ---

"""
Funciones en las que se cambia de escena, cada función es un botón diferente
y cada botón realiza una acción diferente, obteniendo del Script 'AccionBotones'
las constantes y llamando al metodo 'cambiarEscena' enviando como parámetro dicha escena.
"""
func salirDelJuego() -> void:
	# Tiempo de espera para que el sonido del boton al salir comience a sonar
	await get_tree().create_timer(0.1).timeout
	_quitarFlechas()
	Acciones.salir()

func prepararPartida() -> void:
	# Si no existe archivo de guardado va a preparación, si no, al menú de Continuar
	if(!FileAccess.file_exists(Acciones.archivoPartida)):
		Acciones.cambiarEscena(Acciones.ESCENAS.get("PrepararPartida"))
	else:
		Acciones.cambiarEscena(Acciones.ESCENAS.get("ContinuarPartida"))

func comenzarPartida() -> void:
	botonIniciarPartida.disabled = true
	botonVolver.disabled = true
	Acciones.proximaEscenaCarga = "Partida"
	
	# Asigna nombre por defecto si el usuario lo dejó en blanco
	if introducirNombre.text.strip_edges().is_empty():
		introducirNombre.text = Acciones.NOMBRE_JUGADOR_PREDTERMINADO
		Acciones.mostrarMensajeTemporal("Aplicando el nombre predeterminado...")
		await get_tree().create_timer(2).timeout
		
	Acciones.nombreJugador = introducirNombre.text
	Dao.insertarJugador(Acciones.nombreJugador)
	Acciones.cambiarEscena(Acciones.ESCENAS.get("PantallaDeCarga"))

func modificarConfiguracion() -> void:
	Acciones.cambiarEscena(Acciones.ESCENAS.get("Configuracion"))

func mostrarHistorial() -> void:
	Acciones.cambiarEscena(Acciones.ESCENAS.get("Historial"))

func pausarPartida() -> void:
	Acciones.pausarPartida()

func continuarPartida()-> void:
	Acciones.cargarPartida = true
	Acciones.proximaEscenaCarga = "Partida"
	Acciones.cambiarEscena(Acciones.ESCENAS.get("PantallaDeCarga"))

func cancelarContinuarPartida() -> void:
	Acciones.borrarArchivoPartida()
	Acciones.cambiarEscena(Acciones.ESCENAS.get("PrepararPartida"))

"""
Función que comprueba la accion a realizar antes de volver a una escena anterior exceptuando salir guardando que 
llevará directamente al menú principal guardando el estado de la partida.
"""
func escenaAnterior() -> void:
	Acciones.comprobarEscenaAnterior()

"""
Activa la bandera de guardado global, recopila los datos, crea el archivo vacío
y devuelve al usuario al menú principal.
"""
func salirGuardando() -> void:
	if(!Acciones.guardarPartida):
		Acciones.guardarPartida = true
	
	Acciones._recogerDatosPartida()
	_crearArchivoPartida()
	_limpiarPersonajeUtilizado()
	escenaAnterior()

"""
Esta función únicamente será usada para salir sin guardar ya que llama directamente a la función dedicada para ello.
"""
func salirSinGuardar() -> void:
	if(Acciones.guardarPartida):
		Acciones.guardarPartida = false
		
	_limpiarPersonajeUtilizado()
	escenaAnterior()

"""
Muestra la ventana de advertencia pidiendo confirmación cuando el jugador
intenta salir de una partida activa sin guardar progreso.
"""
func mostrarConfirmacionSalirSinGuardar() -> void:
	Acciones.confirmacionSinGuardar = true
	var menuConfirmacion = get_tree().current_scene.get_node_or_null("ConfirmacionSalirSinGuardar")
	
	if menuConfirmacion:
		var animador = menuConfirmacion.get_node("ColorRect/Panel")
		menuConfirmacion.show()
		animador.abrir()

"""
Cierra la ventana de confirmación y devuelve al jugador a la partida o menú de pausa.
"""
func cancelarSalirSinGuardar() -> void:
	var menuConfirmacion = get_tree().current_scene.get_node_or_null("ConfirmacionSalirSinGuardar")
	
	if menuConfirmacion:
		var animador = menuConfirmacion.get_node("ColorRect/Panel")
		await animador.cerrar()
		menuConfirmacion.hide()
		
	Acciones.confirmacionSinGuardar = false


# --- Historial y Base de Datos ---

"""
Se llama cuando se altera el filtro por nombre del historial para refrescar la tabla.
"""
func busquedaPorNombre(_index: int) -> void:
	_notificar_cambio()

"""
Se llama cuando se altera el filtro por personaje del historial para refrescar la tabla.
"""
func busquedaPorPersonaje(_index: int) -> void:
	_notificar_cambio()

"""
Ejecuta el filtrado en el script asociado de Historial.
"""
func _notificar_cambio() -> void:
	scriptHistorial.filtrarHistorial()

"""
Delega el cambio entre la pestaña de Nombres y Partidas en el script de Historial.
"""
func cambiarTablaHistorial() -> void:
	scriptHistorial.cambiarTabla()

"""
Delega el avance de página de la tabla de la Base de Datos.
"""
func avanzarPagina() -> void:
	scriptHistorial.paginaSiguiente()

"""
Delega el retroceso de página de la tabla de la Base de Datos.
"""
func retrocederPagina() -> void:
	scriptHistorial.paginaAnterior()

"""
Aplica el nuevo nombre en la edición del historial.
"""
func aceptarCambioNombre() -> void:
	scriptHistorial.aplicarNombre()

"""
Cierra la edición de nombre en el historial sin guardar los cambios.
"""
func cancelarCambioNombre() -> void:
	scriptHistorial.cancelarCambioNombre()

"""
Confirma la eliminación en base de datos del jugador seleccionado.
"""
func aceptarBorrarJugador() -> void:
	scriptHistorial.aceptarBorrado()

"""
Cancela el proceso de eliminación del historial de un jugador.
"""
func cancelarBorrarJugador() -> void:
	scriptHistorial.cancelarBorrado()


# --- Otras funciones ---

"""
Genera y cierra un archivo vacío en disco para asegurar permisos 
antes de que el hilo de guardado lo reclame.
"""
func _crearArchivoPartida() -> void:
	FileAccess.open(Acciones.archivoPartida, FileAccess.WRITE).close()
