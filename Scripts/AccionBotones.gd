"""
Este Script es una clase autoload para las diferentes escenas.
Si se quiere tocar algo, unicamente agregar constantes tal cual se definen pero cambiando la ruta por la escena en cuestión.
"""
# Imports
extends Node

# Constantes
"""
Estas variables sirven para precargar las escenas como prevención de multiples lecturas del disco buscando
alguna de estas para aquellas veces en las que se realicen múltiples llamadas a la misma escena.
"""
const escenas = {
	"menuPrincipal" : "res://Escenas/MenuPrincipal.tscn",
	"iniciarPartida" : "res://Escenas/Partida.tscn"
}

# Método que cambia de escena recibiendo la escena a la que se va a cambiar
func cambiarEscena(escena) -> void:
	get_tree().change_scene_to_file(escena)
