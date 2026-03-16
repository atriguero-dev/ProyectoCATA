"""
Script dedicado al comportamiento del enemigo con generación aleatoria de estadísticas.
Incluye: detección del jugador, persecución, ataque cuerpo a cuerpo y a distancia,
sistema de vida/daño, animación de muerte y aleatorización de atributos.
"""
extends CharacterBody2D

# ---------------------------------------------------------------------------
# Parámetros configurables desde el Inspector de Godot
# ---------------------------------------------------------------------------

@export_group("Estadísticas Base")
## Estadísticas base (se usarán como base si no hay aleatorización)
@export var vida_maxima: float = 100.0
@export var velocidad: float = 80.0
@export var danio_cuerpo_a_cuerpo: float = 10.0
@export var danio_distancia: float = 15.0

@export_group("Configuración de Aleatoriedad")
## Si está activo, el enemigo variará sus estadísticas al aparecer
@export var es_aleatorio: bool = true
## Rango de variación para la vida (ej. 0.2 = +/- 20%)
@export var variacion_vida: float = 0.2
## Rango de variación para la velocidad
@export var variacion_velocidad: float = 0.3
## Rango de variación para el tamaño/escala
@export var variacion_escala: float = 0.25
## Si es verdadero, el enemigo tendrá un color aleatorio ligero
@export var color_aleatorio: bool = true

@export_group("Rangos y Cooldowns")
## Rangos
@export var rango_deteccion: float = 200.0     # Radio para detectar al jugador
@export var rango_cuerpo_a_cuerpo: float = 40.0  # Radio para atacar cuerpo a cuerpo
@export var rango_distancia: float = 150.0     # Radio para atacar a distancia

## Tiempos de espera entre ataques (en segundos)
@export var cooldown_cuerpo_a_cuerpo: float = 1.2
@export var cooldown_distancia: float = 2.0

## Escena del proyectil (asignar desde el Inspector)
@export var escena_proyectil: PackedScene

# ---------------------------------------------------------------------------
# Variables internas
# ---------------------------------------------------------------------------

var vida_actual: float
var jugador: Node2D = null
var esta_muerto: bool = false

var puede_atacar_cac: bool = true # cac = cuerpo a cuerpo
var puede_atacar_dist: bool = true

enum Estado { IDLE, PERSEGUIR, ATACAR_CAC, ATACAR_DIST, MUERTO }
var estado_actual: Estado = Estado.IDLE

# ---------------------------------------------------------------------------
# Ciclo de vida
# ---------------------------------------------------------------------------

func _ready() -> void:
	# Aplicar aleatoriedad antes de inicializar la vida actual
	if es_aleatorio:
		_aplicar_aleatoriedad()
	
	vida_actual = vida_maxima
	
	# Busca al jugador por su nombre de grupo
	var jugadores = get_tree().get_nodes_in_group("jugador")
	if jugadores.size() > 0:
		jugador = jugadores[0]

func _physics_process(delta: float) -> void:
	if esta_muerto:
		return
	else:
		_actualizar_estado()
		_ejecutar_estado(delta)

# ---------------------------------------------------------------------------
# Lógica de Aleatorización
# ---------------------------------------------------------------------------

"""
Ajusta las estadísticas y apariencia del enemigo de forma aleatoria.
"""
func _aplicar_aleatoriedad() -> void:
	# Randomizar vida y velocidad basándose en un porcentaje de variación
	vida_maxima *= randf_range(1.0 - variacion_vida, 1.0 + variacion_vida)
	velocidad *= randf_range(1.0 - variacion_velocidad, 1.0 + variacion_velocidad)
	
	# Randomizar escala (hace que unos sean más grandes que otros)
	var escala_random = randf_range(1.0 - variacion_escala, 1.0 + variacion_escala)
	scale = Vector2(escala_random, escala_random)
	
	# Si los enemigos más grandes deben ser más lentos y tener más vida:
	# velocidad /= escala_random
	# vida_maxima *= escala_random
	
	# Variación de color visual
	if color_aleatorio:
		# Aplica un tinte aleatorio suave
		modulate = Color(
			randf_range(0.7, 1.0), 
			randf_range(0.7, 1.0), 
			randf_range(0.7, 1.0)
		)

# ---------------------------------------------------------------------------
# Máquina de estados
# ---------------------------------------------------------------------------

func _actualizar_estado() -> void:
	if jugador == null:
		estado_actual = Estado.IDLE
	else:	
		var distancia = global_position.distance_to(jugador.global_position)

		if distancia <= rango_cuerpo_a_cuerpo:
			estado_actual = Estado.ATACAR_CAC
		elif distancia <= rango_distancia:
			estado_actual = Estado.ATACAR_DIST
		elif distancia <= rango_deteccion:
			estado_actual = Estado.PERSEGUIR
		else:
			estado_actual = Estado.IDLE

func _ejecutar_estado(delta: float) -> void:
	match estado_actual:
		Estado.IDLE:
			_comportamiento_idle()
		Estado.PERSEGUIR:
			_perseguir(delta)
		Estado.ATACAR_CAC:
			_atacar_cuerpo_a_cuerpo()
		Estado.ATACAR_DIST:
			_atacar_distancia()

# ---------------------------------------------------------------------------
# Comportamientos
# ---------------------------------------------------------------------------

func _comportamiento_idle() -> void:
	velocity = Vector2.ZERO
	if has_node("AnimatedSprite2D"):
		$AnimatedSprite2D.play("Quieto")

func _perseguir(delta: float) -> void:
	var direccion = (jugador.global_position - global_position).normalized()
	velocity = direccion * velocidad

	if has_node("AnimatedSprite2D"):
		if direccion.x < 0:
			$AnimatedSprite2D.flip_h = true
		elif direccion.x > 0:
			$AnimatedSprite2D.flip_h = false
		$AnimatedSprite2D.play("Movimiento")
	
	move_and_collide(velocity * delta)

func _atacar_cuerpo_a_cuerpo() -> void:
	velocity = Vector2.ZERO
	if has_node("AnimatedSprite2D"):
		$AnimatedSprite2D.play("AtaqueCAC")

	if puede_atacar_cac:
		puede_atacar_cac = false
		if jugador.has_method("recibir_danio"):
			jugador.recibir_danio(danio_cuerpo_a_cuerpo)
		
		# Asegúrate de tener un Timer llamado TimerCooldownCAC o crearlo por código
		if has_node("TimerCooldownCAC"):
			$TimerCooldownCAC.start(cooldown_cuerpo_a_cuerpo)
		else:
			# Fallback: usar un timer de un solo uso
			get_tree().create_timer(cooldown_cuerpo_a_cuerpo).timeout.connect(func(): puede_atacar_cac = true)

func _atacar_distancia() -> void:
	velocity = Vector2.ZERO
	if has_node("AnimatedSprite2D"):
		$AnimatedSprite2D.play("AtaqueDist")

	if puede_atacar_dist and escena_proyectil != null:
		puede_atacar_dist = false
		var proyectil = escena_proyectil.instantiate()
		get_parent().add_child(proyectil)
		proyectil.global_position = global_position
		
		var direccion = (jugador.global_position - global_position).normalized()
		if proyectil.has_method("inicializar"):
			proyectil.inicializar(direccion, danio_distancia)
		
		if has_node("TimerCooldownDist"):
			$TimerCooldownDist.start(cooldown_distancia)
		else:
			get_tree().create_timer(cooldown_distancia).timeout.connect(func(): puede_atacar_dist = true)

# ---------------------------------------------------------------------------
# Sistema de vida y muerte
# ---------------------------------------------------------------------------

func recibir_danio(cantidad: float) -> void:
	if esta_muerto:
		return
	else:
		vida_actual -= cantidad
		print("Enemigo recibió %.1f de daño. Vida restante: %.1f" % [cantidad, vida_actual])

		if vida_actual <= 0:
			_morir()

func _morir() -> void:
	esta_muerto = true
	estado_actual = Estado.MUERTO
	velocity = Vector2.ZERO

	set_physics_process(false)
	if has_node("CollisionShape2D"):
		$CollisionShape2D.set_deferred("disabled", true)

	if has_node("AnimatedSprite2D"):
		$AnimatedSprite2D.play("Muerte")
		if not $AnimatedSprite2D.animation_finished.is_connected(_on_animacion_muerte_terminada):
			$AnimatedSprite2D.animation_finished.connect(_on_animacion_muerte_terminada)
	else:
		queue_free()

func _on_animacion_muerte_terminada() -> void:
	queue_free()

# ---------------------------------------------------------------------------
# Callbacks de los timers de cooldown
# ---------------------------------------------------------------------------

func _on_timer_cooldown_cac_timeout() -> void:
	puede_atacar_cac = true

func _on_timer_cooldown_dist_timeout() -> void:
	puede_atacar_dist = true
