extends Control

@export var scriptHistorial: AsignacionHistorial

var selectorNombres
var selectorPersonajes
var selectorResoluciones
var selectorFotogramas
var introducirNombre
var botonIniciarPartida

func _ready() -> void:
	if(owner.scene_file_path == Acciones.ESCENAS.get("Historial")):
		selectorNombres = $"../SelectorNombres"
		selectorPersonajes = $"../SelectorPersonajes"
		cargarNombresEnSelector()
		cargarPersonajesEnSelector()
	elif(owner.scene_file_path == Acciones.ESCENAS.get("Configuracion")):
		selectorResoluciones = $"../SelectorResoluciones"
		selectorFotogramas = $"../SelectorFPS"
		obtenerValorInicialFotogramasSegundo()
		obtenerValorInicialResolucion()
	else:
		selectorNombres = $"../SelectorNombres"
		introducirNombre = $"../IntroducirNombre"
		botonIniciarPartida = $"../BotonIniciarPartida"
		botonIniciarPartida.disabled = true
		cargarNombresEnSelector()

func obtenerValorInicialResolucion() -> void:
	selectorResoluciones.selected = Acciones.RESOLUCIONES.find_key(Acciones.resolucion) if Acciones.RESOLUCIONES.find_key(Acciones.resolucion) != null else -1

func obtenerValorInicialFotogramasSegundo() -> void:
	selectorFotogramas.selected = Acciones.FOTOGRAMASSEGUNDO.find_key(Acciones.fps) if Acciones.FOTOGRAMASSEGUNDO.find_key(Acciones.fps) != null else -1

func obtenerNuevoValorFotogramaSegundo(index: int) -> void:
	Acciones.fpsPersonalizados(index)

func obtenerNuevoValorResolucion(index: int) -> void:
	Acciones.resolucionPersonalizada(index)

func busquedaPorNombre(_index: int) -> void:
	_notificar_cambio()

func busquedaPorPersonaje(_index: int) -> void:
	_notificar_cambio()

func _notificar_cambio() -> void:
	scriptHistorial.filtrarHistorial()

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
		
	var popup = selectorNombres.get_popup()
	popup.max_size.y = 200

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

func introducirNombrePersonaje(_index: int) -> void:
	var seleccion = selectorNombres.get_item_text(selectorNombres.selected)
	
	if seleccion == "Ninguno":
		introducirNombre.editable = true
		introducirNombre.text = ""
		_deshabilitarBotonInicio()
	else:
		introducirNombre.text = seleccion
		introducirNombre.editable = false
		_habilitarBotonInicio()

func _habilitarBotonInicio() -> void:
	if(botonIniciarPartida.disabled):
		botonIniciarPartida.disabled = false

func _deshabilitarBotonInicio() -> void:
	if(!botonIniciarPartida.disabled):
		botonIniciarPartida.disabled = true

func comprobarContenidoNombre(_texto: String) -> void:
	if introducirNombre.text.strip_edges().is_empty():
		_deshabilitarBotonInicio()
	else:
		_habilitarBotonInicio()
