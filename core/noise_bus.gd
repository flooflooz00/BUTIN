extends Node
## Tout ce qui fait du bruit (pas, chocs, plus tard le chat vocal) le signale ici.
## Les gardes IA écouteront ce signal pour venir enquêter.

signal noise_made(position: Vector3, loudness: float)


## loudness : de 0.0 (murmure) à 1.0 (vacarme).
func emit_noise(position: Vector3, loudness: float) -> void:
	noise_made.emit(position, clampf(loudness, 0.0, 1.0))
