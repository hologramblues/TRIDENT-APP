# SubVox → Oracle (2026-09-05)

Dans une copie du raccourci TRIDENT-signe, conserver « Encoder l’entrée du raccourci pour URL » et « Ouvrir URL ». Remplacer l’URL GitHub Pages par :

`trident://oracle?source=subvox&text=` suivi de la variable **Texte encodé pour URL**.

Exemple autonome : `trident://oracle?source=subvox&text=un%20nouveau%20d%C3%A9part`.

Installer d’abord la nouvelle version native depuis Xcode. La version déjà sur l’iPhone ne connaît pas cette entrée. L’ouverture du lien amène l’app sur un écran noir ; le hub reçoit et génère la fiche sans l’afficher. Cela ouvre toujours l’app et ne garantit pas une réception iOS en arrière-plan. Un appui long de 1,2 seconde dans le coin haut-gauche retrouve la préparation. Configurer SubVox pour transmettre le texte à ce raccourci.

Le texte libre (12 000 unités UTF-16 maximum) est conservé dans la séance sans exiger prénom ou date. Le pont attend la fin du chargement du hub avant la livraison et acquitte la fiche enregistrée. Un identifiant de livraison empêche de recréer la fiche lors d’une retransmission interne ; deux lancements distincts du raccourci restent deux captures distinctes.

Le script ouverture/corps/chute est généré sans bloquer l’interface, via la clé Anthropic existante du Keychain et le service natif (budget 8 000 tokens). En cas d’erreur, la fiche et tout script précédent restent disponibles ; « GÉNÉRER / RÉESSAYER » relance l’appel. Après suppression d’une fiche, un résultat tardif ne la recrée pas. Une génération interrompue lors d’un relancement est signalée, sans nouvel appel automatique.

Les URL historiques `?w=`, `?mode=notes`, `?stealth=1` sont inchangées. Aucun secret Bridge n’est enregistré dans le dépôt. Le connecteur Bridge n’est pas implémenté dans cette évolution.

## Vérification

- `node tools/oracle_input_test.cjs` : logique JS avec pont simulé (aucun appel payant).
- Harness Swift : 18 contrôles dont anciens routes/parsing, Unicode, vide, limite de longueur.
- Vérification de types de tous les fichiers Swift pour la cible iOS Simulator : réussie.
- Synchronisation du prompt Master Word : identique octet pour octet.
- Build complet tenté : bloqué par CoreSimulator inaccessible dans l’environnement (aucun runtime disponible pour actool).
- À vérifier sur iPhone : ouverture à froid et à chaud via le raccourci, vraie génération avec la clé configurée, erreur réseau et nouvelle tentative.

Il s’agit du raccordement SubVox et d’un premier script Oracle, pas de la phase 2 complète : répertoire de codes, partition 14 caractères, banc A/B de qualité et mode scène restent à développer. Le reading n’a pas été évalué avec un appel réel au modèle.


## Navigation discrète — 2026-09-05

Une cible `TridentWatch` (watchOS 9+) est maintenant embarquée dans l’app iPhone. Sur la montre, ouvrir Notes : un tap avance, un double tap recule ; le double tap est prioritaire et ne doit pas produire de suivant intermédiaire. La position est détenue par l’iPhone. Une commande hors connexion est abandonnée, jamais rejouée plus tard. Au réveil de la montre, le texte reste masqué jusqu’à une synchronisation fraîche.

Le protocole PeekSmith existant est mappé `isb1` = suivant, `isb2` = précédent. À confirmer avec les deux boutons physiques de Jérémie ; `isb0` est ignoré pendant Oracle. Les autres effets ne peuvent pas remplacer l’affichage d’un reading actif. Dans la file, « ARRÊTER LE READING » libère l’afficheur. La connexion PeekSmith se fait dans les réglages habituels du hub avant le tour.

Le premier texte reçu prépare le reading actif. Les captures suivantes restent en file : elles ne remplacent pas le spectateur courant. Les amorces générées sont limitées et contrôlées à 14 caractères par indication (3 à 12 indications). « UTILISER CE READING » choisit explicitement une fiche prête et remet sa position au début ; une régénération tardive ne remet pas le reading en cours à zéro. Les bornes bloquent la navigation, sans changement de spectateur.

Le mode Bluetooth central en arrière-plan est déclaré côté iPhone. La connexion matérielle, la reconnexion et les gestes réels restent à tester téléphone verrouillé. Une fermeture forcée de l’app perd la position native (la fiche reste dans la séance, à resélectionner). Il ne s’agit pas de notifications système Watch : la lecture se fait dans l’app de montre ouverte. Les boutons de volume ne sont pas implémentés : l’API matérielle examinée est réservée aux apps caméra et n’est pas adaptée à ce mode.

Contrôles : 14 tests de logique native dans `ios/scripts/oracle_harness.swift` (copier en main.swift pour compiler avec OraclePlayback.swift), tests JS dans `tools/oracle_input_test.cjs`, typecheck complet iOS et watchOS. Revue indépendante : trois défauts corrigés (ancienne session Watch, régénération active, propriété exclusive PeekSmith), relecture favorable sur ces points. Le rendu réel, les échanges WatchConnectivity et le matériel ne sont pas encore validés.

Validation complémentaire : build complet de la cible TridentWatch réussi (simulateur générique watchOS, signature désactivée). Le comportement visuel et tactile n’a pas encore été exécuté.


## Préparation iOS native

Le code d’entrée du hub ouvre maintenant les onglets Routines, Connexions et Réglages. Ouvrir L’Oracle pour choisir l’habillage et les afficheurs ; les sélections sont conservées. « Saisie et file de spectateurs » retrouve les fiches existantes. Le choix Pluma/Bridge reste désactivé pour la performance tant que le raccordement n’est pas développé. L’aperçu Watch/PeekSmith utilise des exemples locaux et n’envoie rien au matériel. Les sorties sont verrouillées pendant un reading : arrêter celui-ci avant de les modifier.

Les couleurs d’accent sont dans Réglages, ainsi que l’édition sécurisée de la clé et les accès aux réglages existants et aux listes. Le projet Xcode a été régénéré pour inclure les nouveaux fichiers. La validation visuelle sur iPhone reste à faire avant de considérer cette interface prête pour une prestation.
