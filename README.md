# BUTIN

Jeu de braquage en coopération (2 à 6 joueurs) : vous pillez ensemble, vous partez avec ce que vous portez… et l'un de vous travaille pour la police.

## État actuel : version 1.0 (solo et multijoueur en réseau local)

- Le menu principal : la bande devant sa planque, la nuit ; jouer seul, héberger ou rejoindre une partie, options (volume, musique, souris, contours, plein écran) et crédits. Tous les menus ont le style BUTIN, jaune et noir
- La planque : le garage de la bande, en 3D. On s'y retrouve entre deux casses (à plusieurs, les amis y rejoignent l'hôte). Le tableau des contrats (E) pour choisir le prochain casse, l'établi (E) pour acheter de l'équipement (exposé sur l'étagère), le mur des trophées, et la camionnette (E) pour partir quand toute la bande est à bord
- Les contrats, du plus facile au plus dur : la bijouterie du centre-ville (★, gratuite), la villa du notaire (★★, gratuite), le musée municipal (★★★, entrée 3 000 $), l'entrepôt du port (★★★★, entrée 5 000 $), le yacht (★★★★★, entrée 8 000 $). L'entrée d'un contrat payant est payée par l'hôte, à chaque casse
- La bijouterie : petite boutique, un gardien de nuit, des vitrines à bijoux à briser (touche E maintenue, bruyant), une ruelle discrète vers la porte de derrière
- Le musée : trois galeries (la statue de 300 kg, des tableaux, une vitrine avec la couronne et le masque doré), quatre gardes, des caméras qui balaient les salles (rester dans leur cône = alarme), des lasers dans les passages (bas : sauter ; mi-hauteur : s'accroupir ; clignotants : attendre). Entrée discrète par le quai de chargement ; dans la salle de sécurité, la console (E maintenue 3 s) coupe toutes les caméras et tous les lasers
- L'entrepôt du port : quatre gardes et un chien, des caméras, un entrepôt plein de rayonnages (palettes de téléphones de 300 kg, moteur de bateau, grands crus, consoles) et un bureau avec le coffre. Le chariot élévateur (E pour monter, ZQSD, Maj/Ctrl pour les fourches, Espace pour prendre ou poser) emporte les charges les plus lourdes. Le conteneur de montres est tout en haut d'une pile : on le descend avec la grue portique (depuis son pupitre), puis on coupe son cadenas
- Le yacht : amarré dans la marina, il tangue (le butin glisse sur le pont ciré). On monte à bord par la passerelle ; le grand salon et son aquarium au poisson rare (180 kg, en verre), le pont-piscine, la timonerie (coffre du capitaine, alarme, console des caméras) en haut de l'escalier
- Des objets spéciaux : le perroquet bavard (il crie quand on le transporte, les gardes l'entendent) et la bouteille de nitro (un gros choc et BOUM : gardes assommés, objets projetés, alarme)
- La penderie de la planque : la couleur de sa salopette et de sa cagoule, certaines débloquées par les casses réussis (les autres joueurs voient ta tenue)
- Les murs et les sols ont leurs matières (briques, parquet, carrelage, papier peint, pavés, tôle…), calculées par le jeu
- Ta part de chaque casse réussi va dans ton magot (sauvegardé), à dépenser en équipement : chaussures silencieuses, pince coupante, sangles, diable, camionnette plus grande, ventouses de vitrier (vitrines découpées sans bruit ni alarme), brouilleur de caméras

- Objectif d'argent tiré au hasard à chaque partie ; la camionnette met 3 s à démarrer (tout le monde doit rester à bord)
- La balance (à partir de 4 joueurs) : un joueur tiré au hasard travaille secrètement pour la police. Ses pouvoirs (touches 1, 2, 3) : SMS à la police (l'alarme sonne 30 s plus tard), piéger l'objet visé (il bipe quand on le déplace), saboter la camionnette (10 s de plus pour démarrer). À la fin, vote dans la camionnette pour la démasquer, et partage du butin selon le résultat

- Alarme : au début tout est calme (le jour se lève au bout de 8 minutes). Un garde qui te repère court déclencher le boîtier d'alarme (assomme-le avant !), la baie vitrée brisée aussi. On peut couper l'alarme en restant devant le boîtier (touche E). Quand elle sonne : sirène, lumières rouges, et la police arrive en 3 minutes

- Multijoueur de 2 à 6 joueurs en réseau local (ou sur le même PC) : un joueur héberge, les autres rejoignent avec son adresse IP
  - on voit les autres joueurs : le braqueur BUTIN (cagoule, salopette jaune, bras trop longs qui s'étirent jusqu'à l'objet porté), avec sa couleur et son pseudo
  - on porte les gros objets à plusieurs (les forces s'additionnent)
  - un joueur attrapé par un garde est enfermé dans le fourgon de sécurité garé dans la rue : il regarde à travers les yeux de ses coéquipiers, qui peuvent le libérer en restant derrière le fourgon (touche E, 3 s, bruyant). Son sac est confisqué
  - pour partir, tous les joueurs encore libres doivent être dans la zone de la camionnette
- Carte « La villa du notaire » : maison meublée sur deux étages (en bas : bureau, cuisine, salle à manger, salon ; en haut, par l'escalier : chambre du notaire, salle de musique, salle de jeux avec billard), jardin clôturé, rue et camionnette
- Butin de l'étage : collier de diamants, lingots d'or (bien cachés), statue en bronze, guitare de collection
- Trois entrées : la porte d'entrée, la porte de derrière (salle à manger), et une baie vitrée qu'on casse en lançant un objet dedans (bruyant !)
- Écran titre, menu pause (Échap) avec volume et sensibilité de la souris, sauvegardés
- La valeur de l'objet visé s'affiche au-dessus de lui ; l'argent perdu s'envole en rouge quand un objet s'abîme ; résumé du butin en fin de partie
- Graphismes 100 % originaux au style BUTIN : personnages, meubles, végétation, camionnette et butin faits dans Blender par script, contours de bande dessinée (désactivables dans le menu), nuit bleutée dehors et lumière chaude dedans
- En portant un objet, on voit ses propres bras trop longs s'étirer jusqu'à lui
- Musique de braquage funk composée et jouée par le jeu lui-même (aucun fichier audio) : feutrée au calme, elle s'emballe quand l'alarme sonne ; volume réglable dans le menu
- Sons : pas selon le sol (parquet, herbe, béton), chocs selon la matière (verre, métal, bois, plastique), casse, gardes qu'on entend arriver, « ? » et alerte, tic-tac des 10 dernières secondes
- Déplacement à la première personne
- Porter, traîner et lancer le butin (les objets lourds se traînent)
- Le sac : les petits objets (bijoux, montre, liasses de billets cachées dans la villa) se rangent dans le sac d'un clic (6 places) ; ils comptent quand on part, mais un joueur attrapé se fait confisquer son sac
- Les objets perdent de la valeur quand ils se cognent, et peuvent casser
- Zone d'extraction derrière la camionnette
- Trois gardes IA : un au rez-de-chaussée, un à l'étage, un qui fait le tour du jardin
- Un chien de garde sur les côtés et à l'arrière de la maison : il voit large, flaire de près (même caché), aboie (ça attire les gardes), court plus vite que toi et mord les mollets (tu es ralenti). Lance-lui un objet : il ira le renifler un moment
  - ils patrouillent, viennent voir quand ils entendent un bruit, et te poursuivent s'ils te voient
  - leur cône de vision est dessiné au sol (jaune : calme, orange : méfiant, rouge : poursuite)
  - un « ? » au-dessus de la tête = il a un doute ; « ! » = il t'a vu
  - les murs et les meubles cachent ; baissé (Ctrl), tu passes derrière un canapé ou le piano, et tu es plus dur à repérer
  - un objet lourd lancé dessus (la console, le vase…) l'assomme quelques secondes

## Lancer le jeu

1. Ouvre **Godot 4.7** (ou plus récent dans la branche 4.x).
2. Clique sur **Importer**, choisis le fichier `project.godot` de ce dossier.
3. Appuie sur **F5** (ou le bouton ▶ en haut à droite).

## Jouer à plusieurs

1. Un joueur clique sur **Héberger une partie**.
2. Les autres tapent l'adresse IP de l'hôte et cliquent sur **Rejoindre**
   (`127.0.0.1` pour une deuxième fenêtre sur le même ordinateur ; sinon l'adresse locale de l'hôte, par exemple `192.168.1.20`).
3. Quand tout le monde est dans le salon, l'hôte clique sur **Lancer la partie**.

L'hôte simule tout (objets, gardes, chrono) et l'envoie aux autres 20 fois par seconde. Le pare-feu Windows peut demander d'autoriser Godot la première fois : accepte pour le réseau privé. Steam remplacera plus tard la connexion par adresse IP.

## Commandes

| Touche | Action |
| --- | --- |
| Z Q S D | Se déplacer |
| Maj | Courir (bruyant) |
| Ctrl | Se baisser : silencieux, et caché derrière les meubles bas |
| Espace | Sauter |
| Clic gauche maintenu | Porter / traîner un objet |
| Clic droit | Lancer l'objet porté |
| E (maintenu, devant le boîtier) | Couper l'alarme |
| F (dans la zone verte) | Partir avec le butin |
| 1, 2, 3 (la balance) | SMS à la police, piéger l'objet visé, saboter la camionnette |
| Échap | Menu pause |
| Entrée | Rejouer après la fin (l'hôte, en multijoueur) |
| Clic gauche (spectateur) | Regarder un autre coéquipier |

## Tests automatiques

Le dossier `tests/` contient des tests qui jouent une petite partie tout seuls, sans fenêtre (gardes, butin, alarme, sac, chien, étage, réseau à deux…). Pour tous les lancer :

```
powershell -ExecutionPolicy Bypass -File tests\lancer_tests.ps1
```

Le résumé affiche « OK » pour chaque test qui s'est déroulé sans erreur.

## Organisation du code

| Dossier | Contenu |
| --- | --- |
| `core/` | Gestion de la partie, commandes, bruit pour les gardes (`noise_bus.gd`), sons (`sfx.gd`), réglages (`tuning.gd`) |
| `player/` | Joueur |
| `loot/` | Objets de butin |
| `levels/` | Cartes, et `props.gd` pour poser les modèles 3D |
| `ui/` | Interface |
| `ai/` | Gardes |
| `assets/` | Modèles 3D BUTIN (originaux, faits dans Blender) et sons Kenney (CC0), voir `CREDITS.md` |
| `tests/` | Tests automatiques et leur lanceur `lancer_tests.ps1` |
| `tools/` | Petits scripts utilitaires, et `tools/blender/` : les modèles BUTIN construits dans Blender par script |
| `net/` | Connexion réseau et salon d'attente (`net.gd`) |
| `roles/` | L'objectif, la balance (rôle secret, pouvoirs) et le vote |

Pour modifier un modèle : changer son script dans `tools/blender/` (`braqueur.py`, `garde.py`, `decor.py`), puis le régénérer avec Blender, sans l'ouvrir :

```
blender.exe --background --factory-startup --python tools/blender/decor.py -- <dossier_du_projet> [planche.png] [nom_du_modele]
```

Les réglages d'équilibrage (durée, force, fragilité, vue et ouïe des gardes) sont tous dans `core/tuning.gd`.
