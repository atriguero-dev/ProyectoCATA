extends Control

@onready var barra: ProgressBar = $"../ProgressBar"

var ruta: String
var progreso: Array = []
var visual: float = 0.0

func _ready() -> void:
	# 1. Definir ruta (Preload vs Diccionario)
	if (!Acciones.proximaEscenaCarga):
		ruta = Acciones.MenuPrincipal.resource_path
	else:
		ruta = Acciones.escenas.get(Acciones.proximaEscenaCarga)
	
	# 2. Iniciar carga y esperar 1 segundo
	ResourceLoader.load_threaded_request(ruta)
	set_process(false)
	await get_tree().create_timer(1.0).timeout
	set_process(true)

func _process(delta: float) -> void:
	var estado = ResourceLoader.load_threaded_get_status(ruta, progreso)
	
	# 3. Calcular objetivo (100 si terminó, sino el progreso real)
	var objetivo = (progreso[0] * 100.0 if progreso.size() > 0 else 0.0)
	if (estado == ResourceLoader.THREAD_LOAD_LOADED): objetivo = 100.0
	
	# 4. Suavizar barra
	visual = lerp(visual, objetivo, 5.0 * delta)
	barra.value = visual
	
	# 5. Finalizar cuando la carga y la animación coincidan al final
	if (estado == ResourceLoader.THREAD_LOAD_LOADED and visual >= 99.0):
		barra.value = 100
		set_process(false)
		finalizar()

func finalizar() -> void:
	await get_tree().process_frame
	if (!Acciones.proximaEscenaCarga):
		Acciones.volverMenuPrincipal()
	else:
		Acciones.cambiarEscena(ruta)
