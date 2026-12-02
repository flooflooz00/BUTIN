extends RefCounted
## Réglages d'équilibrage partagés. Modifie ces valeurs pour changer les sensations de jeu.

# --- Alarme et police -------------------------------------------------------------

## Temps calme avant l'aube (s) : à l'aube, un voisin appelle la police, alarme coupée ou non.
const QUIET_TIME := 480.0
## Une fois l'alarme déclenchée, temps avant l'arrivée de la police (s). Le GDD dit 3 minutes.
const POLICE_DELAY := 180.0
## Temps à rester devant le boîtier (touche E) pour couper l'alarme (s).
const SABOTAGE_TIME := 4.0
## Distance au boîtier pour pouvoir le saboter (m).
const SABOTAGE_RANGE := 1.8
## Bruit du sabotage, toutes les secondes (de 0 à 1 : 0.35 s'entend à 5 m).
const SABOTAGE_NOISE := 0.35
## Distance au boîtier à laquelle un garde déclenche l'alarme (m).
const GUARD_ALARM_REACH := 1.0

## Jusqu'à cette masse (kg), un objet est « petit » : il se range dans le sac.
const SMALL_ITEM_MASS := 1.0
## Nombre de petits objets que le sac peut contenir.
const BAG_CAPACITY := 6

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

# --- Gardes : anti-blocage ---------------------------------------------------------

## Secondes sans presque bouger avant qu'un garde en ronde se dise « je suis coincé ».
const GUARD_STUCK_TIME := 2.0

# --- Équipement : ventouses et brouilleur ------------------------------------------

## Avec les ventouses, une vitrine se découpe ce nombre de fois plus vite (et sans bruit).
const SUCTION_SPEED := 2.0
## Avec le brouilleur, une caméra met ce nombre de fois plus de temps à repérer le joueur.
const JAMMER_FACTOR := 2.0

# --- Objets spéciaux ---------------------------------------------------------------

## Bruit d'un cri du perroquet qu'on transporte (posé tranquille : moitié moins).
const PARROT_NOISE := 0.7
## Vitesse de choc (m/s) au-delà de laquelle la bouteille de nitro explose.
const NITRO_IMPACT := 2.8
## Rayon de l'explosion (m) : gardes assommés, objets projetés.
const NITRO_RADIUS := 5.0

# --- Le yacht -----------------------------------------------------------------------

## Roulis et tangage du yacht (degrés) : assez pour que le butin glisse sur le pont.
const YACHT_ROLL := 5.0
const YACHT_PITCH := 1.5
## Adhérence du pont ciré et du butin à bord (bas : ça glisse).
const YACHT_DECK_FRICTION := 0.06
## Freinage de la rotation du butin à bord (sinon le roulis le fait tournoyer).
const YACHT_ANGULAR_DAMP := 8.0

# --- Le port : chariot élévateur, grue, conteneur ---------------------------------

## Vitesse du chariot élévateur en marche avant (m/s) ; en arrière, 60 % de ça.
const FORKLIFT_SPEED := 4.0
## Vitesse de rotation du chariot (radians par seconde).
const FORKLIFT_TURN := 1.6
## Vitesse de montée et de descente des fourches (m/s).
const FORKLIFT_LIFT_SPEED := 0.9
## Vitesse du crochet de la grue, à l'horizontale et en hauteur (m/s).
const CRANE_SPEED := 3.5
const CRANE_LIFT_SPEED := 2.0
## Bruit d'un engin qui roule ou d'une grue qui bouge, pour les gardes (de 0 à 1).
const VEHICLE_NOISE := 0.35
## Secondes pour couper le cadenas du conteneur à mains nues (deux fois moins avec la pince).
const PADLOCK_TIME := 8.0

# --- Sécurité du musée -----------------------------------------------------------

## Distance de vue d'une caméra (m) et demi-angle de son cône (degrés).
const CAMERA_RANGE := 10.0
const CAMERA_HALF_ANGLE := 22.0
## Secondes pour qu'une caméra repère un joueur (deux fois plus s'il est accroupi).
const CAMERA_DETECT_TIME := 1.0
## Vitesse du balayage des caméras (plus c'est grand, plus elles pivotent vite).
const CAMERA_SWEEP_SPEED := 0.6
## Secondes à rester devant la console de sécurité pour couper caméras et lasers.
const CONSOLE_TIME := 3.0

# --- Vitrines (bijouterie) ------------------------------------------------------

## Secondes à rester devant une vitrine (touche E) pour briser sa vitre.
const CASE_BREAK_TIME := 1.5
## Bruit d'une vitrine qui se brise (de 0 à 1).
const CASE_NOISE := 0.6

# --- Libérer un coéquipier ------------------------------------------------------

## Secondes à rester derrière le fourgon de sécurité (touche E) pour libérer un coéquipier.
const RESCUE_TIME := 3.0
## Bruit du cadenas qu'on force, toutes les secondes.
const RESCUE_NOISE := 0.4

# --- Chien de garde ------------------------------------------------------------

## Vitesse du chien qui se promène (m/s).
const DOG_WALK_SPEED := 1.8
## Vitesse du chien qui court après un joueur (m/s) : plus rapide qu'un joueur qui sprinte (6,5).
const DOG_RUN_SPEED := 7.0
## Distance de vue du chien (m) : moins loin qu'un garde…
const DOG_VISION_RANGE := 9.0
## …mais un champ de vision plus large (demi-angle, en degrés).
const DOG_VISION_HALF_ANGLE := 70.0
## À cette distance (m), il flaire un joueur même caché derrière un meuble.
const DOG_SMELL_RANGE := 3.0
## Secondes pour repérer un joueur visible.
const DOG_DETECT_TIME := 0.8
## Force de ses aboiements pour les gardes (0.8 : ils l'entendent à 11 m).
const DOG_BARK_NOISE := 0.8
## Secondes sans voir ni sentir le joueur avant d'abandonner.
const DOG_LOSE_TIME := 4.0
## Distance (m) à laquelle il mord le mollet du joueur.
const DOG_BITE_DISTANCE := 1.0
## Un joueur mordu avance à cette fraction de sa vitesse…
const DOG_BITE_SLOW := 0.35
## …pendant ce nombre de secondes.
const DOG_BITE_TIME := 2.0
## Après une morsure, il reste sur place à aboyer ce nombre de secondes (le joueur, une fois
## remis, a le temps de prendre de l'avance).
const DOG_BITE_PAUSE := 3.5
## Un objet lancé près de lui l'occupe (il va le renifler) pendant ce nombre de secondes.
const DOG_DISTRACT_TIME := 6.0
## Distance (m) jusqu'à laquelle un objet lancé attire son attention.
const DOG_DISTRACT_RANGE := 14.0

# --- Équipement de la planque -------------------------------------------------------

## Chaussures silencieuses : le bruit des pas est multiplié par…
const SHOES_NOISE := 0.4
## Diable : la force pour traîner un objet lourd est multipliée par…
const DOLLY_STRENGTH := 1.6
## Sangles : les dégâts d'un objet porté sont multipliés par…
const STRAPS_DAMAGE := 0.5
## Pince coupante : couper l'alarme et libérer un coéquipier va… fois plus vite.
const CUTTERS_SPEED := 2.0
## Camionnette plus grande : taille de la zone de chargement (m), au lieu de 4 × 3.
const BIG_VAN_ZONE := Vector3(6.0, 2.0, 4.0)

# --- Objectif, camionnette, balance et vote (GDD) --------------------------------

## L'objectif d'argent de la partie est tiré au hasard entre ces deux montants ($).
const OBJECTIVE_MIN := 4000
const OBJECTIVE_MAX := 9000
## Secondes pour que la camionnette démarre, une fois que tout le monde est à bord.
const VAN_START_TIME := 3.0
## Secondes de plus si la balance a saboté la camionnette.
const VAN_SABOTAGE_DELAY := 10.0
## Nombre de joueurs à partir duquel l'un d'eux est secrètement la balance.
const BALANCE_MIN_PLAYERS := 4
## Après le SMS de la balance, la police est prévenue au bout de ce nombre de secondes.
const BALANCE_SMS_DELAY := 30.0
## Temps de recharge des pouvoirs de la balance (s), pour ne pas être trop évidente.
const BALANCE_COOLDOWN := 45.0
## Distance (m) à la camionnette pour pouvoir la saboter.
const BALANCE_SABOTAGE_RANGE := 4.0
## Un objet piégé fait ce bruit (de 0 à 1) toutes les secondes quand on le déplace.
const TRAP_NOISE := 0.5
## Durée du vote dans la camionnette (s).
const VOTE_TIME := 25.0
## Prime de la police à la balance, en part de l'objectif : si elle fait accuser un innocent…
const BALANCE_BONUS_INNOCENT := 0.25
## …ou si personne n'est accusé.
const BALANCE_BONUS_NOBODY := 0.1
