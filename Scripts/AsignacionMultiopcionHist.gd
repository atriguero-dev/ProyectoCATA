extends OptionButton

@export var scriptHistorial: AsignacionHistorial

@onready var selectorNombres = $"../SelectorNombres"
@onready var selectorPersonajes = $"../SelectorPersonajes"

func _ready() -> void:
	cargarNombresEnSelector()
	cargarPersonajesEnSelector()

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
