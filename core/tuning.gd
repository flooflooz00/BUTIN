extends RefCounted
## Réglages d'équilibrage partagés. Modifie ces valeurs pour changer les sensations de jeu.

## Durée d'une partie, en secondes (5 minutes pour le prototype).
const RAID_TIME := 300.0

## Au-delà de cette masse (kg), un objet ne se soulève plus seul : on le traîne.
const LIFT_LIMIT := 40.0
## Force d'un joueur. Plus un objet est lourd, plus il se déplace lentement.
const STRENGTH := 60.0

## Vitesse d'impact (m/s) en dessous de laquelle un objet ne s'abîme pas.
const SAFE_IMPACT_SPEED := 3.0
## Part de la valeur perdue par m/s d'impact au-dessus du seuil (multipliée par la fragilité).
const DAMAGE_PER_SPEED := 0.08
## Sous ce pourcentage de sa valeur d'origine, l'objet est considéré comme cassé.
const BROKEN_RATIO := 0.15
