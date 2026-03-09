"""
Script dedicado al comportamiento del enemigo.
Incluye: detección del jugador, persecución, ataque cuerpo a cuerpo y a distancia,
sistema de vida/daño y animación de muerte.
"""
extends CharacterBody2D

# ---------------------------------------------------------------------------
# Parámetros configurables desde el Inspector de Godot
# ---------------------------------------------------------------------------

## Estadísticas base
@export var vida_maxima: float = 100.0
@export var velocidad: float = 80.0
@export var danio_cuerpo_a_cuerpo: float = 10.0
@export var danio_distancia: float = 15.0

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
	vida_actual = vida_maxima
	# Busca al jugador por su nombre de grupo; asegúrate de añadir al jugador
	# al grupo "jugador" en su propio script con: add_to_group("jugador")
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
# Máquina de estados
# ---------------------------------------------------------------------------

"""
Evalúa cada frame en qué estado debe estar el enemigo según
la distancia al jugador y los rangos configurados.
"""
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

"""
Ejecuta la lógica correspondiente al estado activo.
"""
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
	$AnimatedSprite2D.play("Quieto")

"""
Mueve al enemigo hacia el jugador usando NavigationAgent2D si está disponible,
o directamente en línea recta si no.
"""
func _perseguir(delta: float) -> void:
	var direccion = (jugador.global_position - global_position).normalized()
	velocity = direccion * velocidad

	# Voltear el sprite según la dirección horizontal
	if direccion.x < 0:
		$AnimatedSprite2D.flip_h = true
	elif direccion.x > 0:
		$AnimatedSprite2D.flip_h = false

	$AnimatedSprite2D.play("Movimiento")
	move_and_collide(velocity * delta)

"""
Ataque cuerpo a cuerpo: aplica daño directo al jugador.
Respeta el cooldown para no atacar cada frame.
"""
func _atacar_cuerpo_a_cuerpo() -> void:
	velocity = Vector2.ZERO
	$AnimatedSprite2D.play("AtaqueCAC")

	if puede_atacar_cac:
		puede_atacar_cac = false
		if jugador.has_method("recibir_danio"):
			jugador.recibir_danio(danio_cuerpo_a_cuerpo)
		$TimerCooldownCAC.start(cooldown_cuerpo_a_cuerpo)

"""
Ataque a distancia: instancia un proyectil y lo lanza hacia el jugador.
Respeta el cooldown para no disparar cada frame.
"""
func _atacar_distancia() -> void:
	velocity = Vector2.ZERO
	$AnimatedSprite2D.play("AtaqueDist")

	if puede_atacar_dist and escena_proyectil != null:
		puede_atacar_dist = false
		var proyectil = escena_proyectil.instantiate()
		get_parent().add_child(proyectil)
		proyectil.global_position = global_position
		# El proyectil debe tener un método inicializar(direccion, danio)
		var direccion = (jugador.global_position - global_position).normalized()
		if proyectil.has_method("inicializar"):
			proyectil.inicializar(direccion, danio_distancia)
		$TimerCooldownDist.start(cooldown_distancia)

# ---------------------------------------------------------------------------
# Sistema de vida y muerte
# ---------------------------------------------------------------------------

"""
Recibe daño externo. Puede ser llamado por proyectiles u otros nodos.
Ejemplo de uso desde otro script: enemigo.recibir_danio(25.0)
"""
func recibir_danio(cantidad: float) -> void:
	if esta_muerto:
		return
	else:
		vida_actual -= cantidad
		print("Enemigo recibió %.1f de daño. Vida restante: %.1f" % [cantidad, vida_actual])

		if vida_actual <= 0:
			_morir()

"""
Gestiona la muerte del enemigo: desactiva la física, reproduce la animación
y espera a que termine para eliminar el nodo.
"""
func _morir() -> void:
	esta_muerto = true
	estado_actual = Estado.MUERTO
	velocity = Vector2.ZERO

	# Desactiva colisiones para que no interactúe más con el mundo
	set_physics_process(false)
	$CollisionShape2D.set_deferred("disabled", true)

	$AnimatedSprite2D.play("Muerte")
	# Conecta la señal animation_finished para eliminar el nodo al acabar la animación
	$AnimatedSprite2D.animation_finished.connect(_on_animacion_muerte_terminada)

func _on_animacion_muerte_terminada() -> void:
	queue_free()

# ---------------------------------------------------------------------------
# Callbacks de los timers de cooldown
# ---------------------------------------------------------------------------

func _on_timer_cooldown_cac_timeout() -> void:
	puede_atacar_cac = true

func _on_timer_cooldown_dist_timeout() -> void:
	puede_atacar_dist = true
