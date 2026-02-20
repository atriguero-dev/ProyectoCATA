extends OptionButton

func _ready() -> void:
	obtenerValorInicialFotogramasSegundo()
	obtenerValorInicialResolucion()

func obtenerValorInicialResolucion() -> void:
	$"../SelectorResoluciones".selected = Acciones.resoluciones.find_key(Acciones.resolucion) if Acciones.resoluciones.find_key(Acciones.resolucion) != null else -1

func obtenerValorInicialFotogramasSegundo() -> void:
	$"../SelectorFPS".selected = Acciones.fotogramasSegundo.find_key(Acciones.fps) if Acciones.fotogramasSegundo.find_key(Acciones.fps) != null else -1

func obtenerNuevoValorFotogramaSegundo(index: int) -> void:
	Acciones.fpsPersonalizados(index)

func obtenerNuevoValorResolucion(index: int) -> void:
	Acciones.resolucionPersonalizada(index)
