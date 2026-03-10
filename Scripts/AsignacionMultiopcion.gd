extends OptionButton

@export var scriptHistorial: AsignacionHistorial

var selectorNombres
var selectorPersonajes
var selectorResoluciones
var selectorFotogramas

func _ready() -> void:
	if(owner.scene_file_path == Acciones.ESCENAS.get("Historial")):
		selectorNombres = $"../SelectorNombres"
		selectorPersonajes = $"../SelectorPersonajes"
		cargarNombresEnSelector()
		cargarPersonajesEnSelector()
	else:
		selectorResoluciones = $"../SelectorResoluciones"
		selectorFotogramas = $"../SelectorFPS"
		obtenerValorInicialFotogramasSegundo()
		obtenerValorInicialResolucion()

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
	
	var query = "SELECT nombre FROM Jugador ORDER BY nombre ASC;"
	Acciones.db.query(query)
	var datos = Acciones.db.query_result
	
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
