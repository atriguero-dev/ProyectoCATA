class_name Enemigo
extends CharacterBody2D

# --- Constantes y Variables ---
const VELOCIDAD: float = 100.0

const ENEMIGOS: Dictionary = {
	"Abominacion": [8, 40],
	"Duende":      [4,  20],
	"Demonio":     [10, 30],
	"Ojo":         [5, 50],
	"Estafador":   [25, 25],
	"Cornudo":     [12, 15],
	"Enchepao":    [7, 40],
	"TheRock":     [15, 80]
}

var _vida: int
var _danho: int
var _jugador: Node2D = null
var _sprite: AnimatedSprite2D
var _cooldown_danho: float = 1.0
var _tiempo_danho: float = 0.0

var _velocidad: float = VELOCIDAD

var multiplicadorVida: float = 1.0
var multiplicadorDanho: float = 1.0
var multiplicadorVelocidad: float = 1.0

var tipo: String = ""


# --- Ciclo de Vida ---

"""
Esta función se ejecuta la primera vez que el nodo entra en el árbol de escenas.
Se encarga de configurar el enemigo, generar su tipo aleatorio si es de nueva creación
(en contraposición a un enemigo cargado de una partida guardada) y buscar al objetivo (jugador).
"""
func _ready() -> void:
	_preajusteEnemigos()
	
	# Si no se le ha asignado un tipo previamente (es un spawn nuevo), lo genera aleatorio
	if tipo == "":
		tipo = ENEMIGOS.keys()[randi() % ENEMIGOS.size()]
	
	_construirEnemigo(tipo)
	_encontrarJugador()

"""
Esta función se ejecuta cada frame.
De forma predeterminada se llama _process, al ponerle _physics delante se encarga a su vez de gestionar todo el sistema de físicas.
Se utiliza para calcular la trayectoria hacia el jugador, voltear el sprite según el movimiento y
gestionar los impactos directos (cuerpo a cuerpo) utilizando un temporizador de daño (cooldown).

El parámetro (delta) asegura que el movimiento sea constante a diferentes frames por segundo.
"""
func _physics_process(delta: float) -> void:
	if _jugador == null:
		return
		
	_tiempo_danho += delta
	
	# Calcula la dirección apuntando desde la posición del enemigo hacia el jugador (normalizado para longitud 1)
	var direccion := (_jugador.global_position - global_position).normalized()
	velocity = direccion * _velocidad
	
	if _sprite:
		_sprite.flip_h = direccion.x < 0
		
	# Mueve al enemigo y guarda la información de la colisión si choca con algo
	var colision := move_and_collide(velocity * delta)
	
	# Si choca directamente contra el jugador y el enfriamiento terminó, ataca
	if colision and colision.get_collider() == _jugador:
		if _tiempo_danho >= _cooldown_danho:
			_tiempo_danho = 0.0
			_jugador.recibirDanho(_danho)


# --- Inicialización y Configuración ---

"""
Establece la configuración base del motor de físicas y el comportamiento del nodo.
Lo asigna a su grupo global, ajusta el renderizado (z_index) y define las capas
de colisión para que detecte exclusivamente aquello que le interese.
"""
func _preajusteEnemigos() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	z_index = 1
	collision_layer = 2
	collision_mask = 1
	add_to_group("Enemigo")

"""
Construye físicamente y visualmente el enemigo basándose en el tipo elegido.
Calcula sus estadísticas finales multiplicadas por la dificultad actual de la partida,
instancia su sprite y ajusta dinámicamente la caja de colisión para que coincida con el dibujo.
"""
func _construirEnemigo(nombre: String) -> void:
	var enemigoElegido: Array = ENEMIGOS[nombre]
	
	# Solo establecemos estas estadísticas base si es un enemigo nuevo.
	# Si estamos cargando partida, estas variables se sobrescribirán después del add_child.
	_danho = int(enemigoElegido[0] * multiplicadorDanho)
	_vida = int(enemigoElegido[1] * multiplicadorVida)
	_velocidad = min(VELOCIDAD * multiplicadorVelocidad, 250.0)
	
	var colision := CollisionShape2D.new()
	var forma := CapsuleShape2D.new()
	colision.shape = forma
	
	# Se desactiva temporalmente para evitar problemas de físicas mientras se genera
	colision.disabled = true
	add_child(colision)
	
	_sprite = AnimatedSprite2D.new()
	_sprite.sprite_frames = load("res://Imagenes/Sprites/Enemigos/AnimacionEnemigo.tres")
	_sprite.play("Movimiento_" + nombre)
	scale = Vector2(3.0, 3.0)
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_sprite)
	
	# Espera al siguiente frame de físicas para que Godot haya cargado la textura de memoria
	await get_tree().physics_frame
	
	var textura := _sprite.sprite_frames.get_frame_texture(_sprite.animation, 0)
	
	# Adapta el radio y la altura de la cápsula basándose en el tamaño real de la textura
	forma.radius = textura.get_size().x / 1.0
	forma.height = textura.get_size().y
	colision.disabled = false

"""
Busca en el árbol de escenas (mediante grupos) para localizar el nodo del jugador.
Guarda la referencia en una variable para optimizar el seguimiento sin buscarlo cada frame.
"""
func _encontrarJugador() -> void:
	var jugadores := get_tree().get_nodes_in_group("Jugador")
	if jugadores.size() > 0:
		_jugador = jugadores[0]


# --- Combate, Daño y Muerte ---

"""
Se ejecuta cuando el enemigo recibe el impacto de un proyectil o ataque.
Resta la vida asegurando que no baje de cero, aplica efectos de sonido/partículas
y, si la vida se agota, invoca la generación de recompensas antes de destruirse.
"""
func recibirDanho(cantidad: int) -> void:
	_vida = max(_vida - cantidad, 0)
	Acciones.aplicarEfecto(Acciones.EFECTOS.get("DanhoEnemigo"))
	
	_generarParticulas(Color.DARK_RED) # Genera particulas del color indicado para simular sangre
	
	if _vida <= 0:
		generarRecompensa()
		queue_free()

"""
Instancia una recompensa genérica justo en el lugar de la muerte.
Usa llamadas diferidas (call_deferred) para que el motor asigne las físicas
al final del frame, evitando errores de colisión por crear objetos durante otra colisión.
"""
func generarRecompensa() -> void:
	var recompensa = Recompensa.new()
	
	# call_deferred y set_deferred evitan crasheos al modificar el árbol de escenas en medio de las físicas
	get_parent().call_deferred("add_child", recompensa)
	recompensa.set_deferred("global_position", global_position)

"""
Genera dinámicamente un nodo de partículas (CPUParticles2D).
Configura sus físicas y crea una curva matemática para que las partículas 
se encojan progresivamente hasta desaparecer, logrando un efecto más pulido.
"""
func _generarParticulas(colorParticula: Color) -> void:
	var particulas := CPUParticles2D.new()
	
	# --- Configuración visual y física ---
	particulas.emitting = false 
	particulas.amount = 15
	particulas.one_shot = true
	particulas.explosiveness = 1.0
	particulas.spread = 180.0
	particulas.gravity = Vector2.ZERO 
	particulas.initial_velocity_min = 50.0
	particulas.initial_velocity_max = 150.0
	particulas.scale_amount_min = 2.0
	particulas.scale_amount_max = 4.0
	particulas.color = colorParticula
	
	# --- Efecto de encogimiento (Curva de tamaño) ---
	var curva_encogimiento := Curve.new()
	# Añadimos un punto al inicio (Tiempo 0.0, Tamaño 1.0 = 100%)
	curva_encogimiento.add_point(Vector2(0.0, 1.0))
	# Añadimos un punto al final (Tiempo 1.0, Tamaño 0.0 = 0%)
	curva_encogimiento.add_point(Vector2(1.0, 0.0))
	
	# Le asignamos la curva a las partículas
	particulas.scale_amount_curve = curva_encogimiento
	
	# --- Limpieza y Renderizado ---
	particulas.finished.connect(particulas.queue_free)
	
	get_tree().current_scene.add_child(particulas)
	particulas.global_position = global_position
	
	# Detona la explosión
	particulas.emitting = true
