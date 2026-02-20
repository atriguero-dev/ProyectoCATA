extends Control

# Usamos % para acceder por nombre único (Activa "Scene Unique Name" en el editor para estos nodos)
# O ajusta la ruta si no quieres usar nombres únicos
@onready var barra: ProgressBar = $"../ProgressBar"
@onready var videoCarga: VideoStreamPlayer = $"../VideoCarga"

var ruta: String
var progreso: Array = []
var visual: float = 0.0

var hiloGuardado: Thread
var guardadoFinalizado: bool = false

func _ready() -> void:
	# 1. Definir ruta destino
	if (!Acciones.proximaEscenaCarga or Acciones.proximaEscenaCarga == ""):
		ruta = Acciones.MenuPrincipal.resource_path
	else:
		ruta = Acciones.escenas.get(Acciones.proximaEscenaCarga)

	# 3. Lógica de Guardado (Solo si Acciones.guardarPartida es true)
	if (Acciones.guardarPartida):
		guardadoFinalizado = false
		hiloGuardado = Thread.new()
		hiloGuardado.start(procesoGuardado)
	else:
		guardadoFinalizado = true
	
	# 4. Iniciar carga asíncrona
	ResourceLoader.load_threaded_request(ruta)
	
	# IMPORTANTE: Esperar dos frames para que Godot dibuje el video y la barra 
	# antes de que el procesador se sature con la lectura de disco
	set_process(false)
	await get_tree().create_timer(1.0).timeout
	set_process(true)

func _process(delta: float) -> void:
	var estado = ResourceLoader.load_threaded_get_status(ruta, progreso)
	
	var objetivo = (progreso[0] * 100.0 if progreso.size() > 0 else 0.0)
	if (estado == ResourceLoader.THREAD_LOAD_LOADED): objetivo = 100.0
	
	visual = lerp(visual, objetivo, 1.0 * delta) # Un poco más rápido el suavizado
	barra.value = visual
	
	# Finalizar cuando: Carga lista + Barra visual llena + Guardado terminado
	if (estado == ResourceLoader.THREAD_LOAD_LOADED and visual >= 99.0 and guardadoFinalizado):
		barra.value = 100
		set_process(false)
		finalizar()

func procesoGuardado() -> void:
	# Aquí es donde ejecutas tu lógica de guardado
	# Ejemplo: Acciones.guardarPartidaActual()
	
	# Al terminar, avisamos al hilo principal
	call_deferred("_on_guardado_terminado")

func _on_guardado_terminado() -> void:
	guardadoFinalizado = true
	if hiloGuardado and hiloGuardado.is_alive():
		hiloGuardado.wait_to_finish()

func finalizar() -> void:
	await get_tree().process_frame
	
	# Limpiamos el flag de guardado antes de ir al menú
	Acciones.guardarPartida = false
	
	if (!Acciones.proximaEscenaCarga or Acciones.proximaEscenaCarga == ""):
		Acciones.volverMenuPrincipal()
	else:
		Acciones.proximaEscenaCarga = ""
		Acciones.cambiarEscena(ruta)
