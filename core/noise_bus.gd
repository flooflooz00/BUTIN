extends Node
## Tout ce qui fait du bruit (pas, chocs, plus tard le chat vocal) le signale ici.
## Les gardes IA écouteront ce signal pour venir enquêter.
##
## En multijoueur, seuls les gardes de l'hôte réfléchissent : un bruit fait chez un invité
## (ses pas, par exemple) est donc envoyé à l'hôte.

signal noise_made(position: Vector3, loudness: float)


## loudness : de 0.0 (murmure) à 1.0 (vacarme).
func emit_noise(position: Vector3, loudness: float) -> void:
	if Net.is_host():
		noise_made.emit(position, clampf(loudness, 0.0, 1.0))
	else:
		_remote_noise.rpc_id(1, position, loudness)


@rpc("any_peer", "call_remote", "unreliable")
func _remote_noise(position: Vector3, loudness: float) -> void:
	if Net.is_host():
		noise_made.emit(position, clampf(loudness, 0.0, 1.0))
