extends OptionButton

@onready var selectorResoluciones = $"../SelectorResoluciones"
@onready var selectorFotogramas = $"../SelectorFPS"

func _ready() -> void:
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
