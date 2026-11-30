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

# --- Gardes -------------------------------------------------------------------

## Vitesse de marche d'un garde en patrouille (m/s).
const GUARD_WALK_SPEED := 1.6
## Vitesse d'un garde qui enquête sur un bruit (m/s).
const GUARD_INVESTIGATE_SPEED := 2.6
## Vitesse d'un garde qui poursuit (m/s). Le joueur qui court (6.5) peut le semer.
const GUARD_RUN_SPEED := 5.0
## Distance de vue (m).
const GUARD_VISION_RANGE := 10.0
## Demi-angle du cône de vision (degrés). 40 = champ de vision de 80°.
const GUARD_VISION_HALF_ANGLE := 40.0
## Secondes de vue continue, au bout du champ de vision, avant de donner l'alerte.
## De près, c'est jusqu'à 3 fois plus rapide ; accroupi, 2 fois plus lent.
const GUARD_DETECT_TIME := 1.5
## Distance à laquelle un garde entend un bruit de force 1.0 (m). Un pas normal (0.25) s'entend à 3.5 m.
const GUARD_HEARING_RANGE := 14.0
## Secondes sans voir le joueur avant d'abandonner la poursuite.
const GUARD_LOSE_SIGHT_TIME := 3.0
## Secondes passées à regarder autour de soi sur le lieu d'un bruit.
const GUARD_INVESTIGATE_TIME := 4.0
## Distance à laquelle un garde attrape le joueur (m).
const GUARD_CATCH_DISTANCE := 1.1
## Quantité de mouvement (masse x vitesse, kg·m/s) d'un objet lancé qui assomme un garde.
## Une console de jeu (3 kg) lancée suffit, une montre non.
const GUARD_KO_MOMENTUM := 20.0
## Durée pendant laquelle un garde reste assommé (s).
const GUARD_KO_TIME := 12.0

# --- Vitres -----------------------------------------------------------------------

## Quantité de mouvement (kg·m/s) d'un objet lancé qui casse une vitre.
## Une console (3 kg) ou un portable (2 kg) lancés suffisent, une montre non.
const GLASS_BREAK_MOMENTUM := 12.0
