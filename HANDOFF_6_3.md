# Reprise de TRIDENT-APP en 6.3 — 13 décembre 2026

## Point de départ

Demande de Jérémie : retrouver le GitHub, auditer le projet et préparer la poursuite du développement en 6.3. Ce passage de relais ne change pas le modèle utilisé par l'application et ne constitue pas une validation scénique.

- Dépôt vérifié : <https://github.com/hologramblues/TRIDENT-APP>, public, branche `main`.
- Dossier de travail : `/Users/jeremiegalan/Desktop/TRIDENT APP/TRIDENT-APP`.
- Au début de l'audit, `HEAD`, `origin/main` et `main` sur GitHub pointaient tous vers **`574c8c90690dbca4882e7b09ab3825a85f2d99b7`**. Sujet : « HANDOFF.md : état du projet, architecture, phases restantes de l'Oracle et leçons acquises ».
- **Mise à jour après l'audit : Jérémie a demandé de publier tous les ajouts Oracle/SubVox/Watch/préparation.** Ils sont désormais versionnés avec leurs dépendances, tests et documents. Un clone de `main` contenant cette mise à jour permet de reprendre le développement sans récupérer des sources supplémentaires sur le Mac. La publication sauvegarde l'état audité ; les bugs et validations matérielles en attente restent décrits dans l'audit.
- L'audit ne modifie aucun comportement de l'app. Ses constats et limites sont dans [AUDIT_2026-12-13.md](AUDIT_2026-12-13.md). L'ancien [HANDOFF.md](HANDOFF.md) décrit septembre et reste une archive.

## Lire avant toute intervention

Lire `AGENTS.md`, `CLAUDE.md`, `GAUNTLET.md`, puis `PROJET.md` en entier, notamment ses dernières sections. Lire ensuite l'audit, `SUBVOX.md`, `ORACLE-MODULE.md` et `CLAUDE-HUB-INTEGRATION.md` pour Oracle/le hub.

Deux erreurs documentaires à connaître : `AGENTS.md` mentionne `Codex-sonnet-5` et `Codex-HUB-INTEGRATION.md`. Le code utilise **`claude-sonnet-5`** et le contrat existant s'appelle **`CLAUDE-HUB-INTEGRATION.md`**. Ne pas renommer le modèle ou le contrat pour suivre ces coquilles. Ne pas transformer « reprendre en 6.3 » en migration du modèle de déduction.

Règles permanentes :

- Travail et commits en français. Après modification validée, commit ciblé et push sur `main` ; le push déploie la webapp.
- Ne jamais embarquer de clé, de jeton ou de données réelles de spectateurs dans un commit ou un handoff. Clé dans le localStorage pour le web, le Keychain pour le natif, variables d'environnement pour Vercel.
- `index.html` reste la source de vérité de `DEDUCTION_PROMPT`. Ne pas reformuler, raccourcir ou « nettoyer » ce prompt. Seulement des ajouts ciblés demandés par Jérémie, mesurés avant/après.
- Préserver l'extraction tolérante du JSON, l'appel de rattrapage, `temperature: 0` avec repli, les paramètres `?w=`, `?mode=notes`, `?stealth=1` et le budget actuel de 8 000 tokens. Le constat API de l'audit doit être traité explicitement, pas par une suppression silencieuse de ces règles.
- Après un patch du prompt : `python3 ios/scripts/sync_prompt.py`, puis `--check`. Ne jamais éditer directement `api/_prompt.js` ou la copie Swift du prompt.
- Un fichier HTML autonome par webapp, JavaScript vanilla, pas de framework/bundler ajouté. Stockage du hub selon son contrat. Aucune méthode visible hors guide, aucun indicateur IA voyant en scène.
- Appliquer Gauntlet : barre mesurable avant réalisation, critique indépendante des artefacts réels, correction jusqu'au franchissement de la barre. Un parse syntaxique ou un build ne démontre ni les gestes, ni le matériel, ni la qualité du reading.

## Méthode et expérience à préserver

**Trident / Master Word** : un mot de la catégorie du secret, un mot « intéressant » commençant par sa première lettre, un mot « simple » par sa deuxième lettre ; les trois sont donnés dans un ordre libre. L'app examine les affectations catégorie/préfixe et classe des mots usuels compatibles. Exemple : `tourbillon marteau oui` → catégorie outil, T-O → TOURNEVIS.

**Faux Notes natif** : OK déclenche la recherche ; le `:` de l'heure devient `.` lorsque le résultat est prêt. Appui long pour révéler discrètement, tap pour avancer, zone gauche pour reculer. Appui long sur le candidat pour remplacer le texte par la prédiction, rétablir les deux-points et enregistrer la validation. Antidatage réglable. Triple tap sur la date/heure pour un nouveau tour. Double tap sur « Notes » pour les réglages. Vérifier les gestes réels après tout changement de cet écran.

**Validation ≠ apprentissage automatique** : le journal conserve des tours et leurs validations. Aucun entraînement automatique, base centrale ou boucle d'apprentissage déployée n'a été démontré. Ne pas présenter le simple enregistrement comme une amélioration automatique du modèle.

## Architecture du code sauvegardé

| Partie | Réalité du code au moment de l'audit |
|---|---|
| `index.html` | Trident web autonome, appel Anthropic direct, journal, Notes, modes URL ; publié dans le commit de départ |
| `enigma-remote.html` | Hub autonome, avec génération Oracle et réception de texte libre, inclus dans la publication de reprise |
| `ios/Trident` | SwiftUI, Notes natif, WKWebView persistante, Keychain, PeekSmith ; ajouts Oracle et préparation inclus dans la publication de reprise |
| `ios/project.yml` | Source XcodeGen ; cible iPhone iOS 16+, nouvelle cible Watch watchOS 9+ embarquée |
| `api/deduire.js` | Backend Vercel avec `APP_TOKEN` et clé serveur ; aucun déploiement effectif vérifié pendant l'audit |
| `tools/bench.py` | Banc API Trident ; ses scores historiques ne sont pas une mesure de cette session |

Navigation locale actuelle :

```text
Faux verrou
  code hub (111111 par défaut) → Préparation native
    Routines / Connexions / Réglages
      routine → hub embarqué ou Notes natif
      Oracle → configuration, saisie et file
  code Trident (222222 par défaut) → faux Notes

trident://oracle?source=subvox&text=<texte encodé>
  → réception native → livraison au hub avec acquittement
  → fiche locale + génération native → amorces → Watch / PeekSmith
  → écran iPhone noir ; appui long coin supérieur gauche pour sortir
```

Les codes sont personnalisables. L'ancien handoff « 111111 ouvre directement le hub » ne décrit plus cette copie locale.

## Oracle : ne pas repartir de la phase 1

Déjà présent localement :

- `HubBridge.swift` implémente **déjà `apiCall`** : requête native avec la clé Keychain, réponse corrélée par identifiant vers JavaScript. Ne pas ajouter un appel navigateur concurrent.
- `URLRouter.swift` reconnaît l'entrée SubVox. Texte libre jusqu'à 12 000 unités UTF-16 ; pas de prénom/date obligatoires ; `+`, `&`, accents doivent être conservés via encodage URL.
- `window.oracleReceive` enregistre une fiche, déduplique les retransmissions d'une même livraison et lance `orEnrich`. Suppression d'une fiche pendant une requête : le résultat ne la recrée pas.
- La génération produit `ouverture`, `corps`, `chute`, `indications`. Les indications sont 3 à 12 amorces de 14 caractères maximum ; ce n'est pas encore le répertoire codé complet demandé dans `ORACLE-MODULE.md`.
- `OraclePlayback.swift` détient la séance active, sa position et ses révisions côté iPhone. Les commandes Watch portent une identité de séance/révision ; certaines réponses tardives et doublons sont rejetés.
- `OracleRemoteService.swift`, `TridentWatchApp.swift` et PeekSmith portent la navigation externe. Les échanges et gestes sur appareils réels restent non vérifiés aujourd'hui.
- `PreparationView.swift` configure routines, habillage, source, sorties et accent. L'option Pluma/Bridge n'est pas raccordée ; les aperçus sont des exemples locaux.
- `OracleStageView.swift` fournit l'écran noir. Le mode scène complet à niveaux et filtres demandé dans la spec reste à terminer.

À ne pas annoncer comme livré : répertoire de codes original/éditable, partition codée complète, évaluation A/B aveugle contre un reading Barnum, niveaux glance/standard/script et filtres, modèles de billets, sélecteur tarot imposé, connecteur Pluma/Bridge. Les sources `loracle-v4.jsx` et `oracle-gauntlet-prompt.md` ne sont pas présentes dans le dossier audité.

## Inventaire des ajouts sauvegardés

État initial avant les documents de cet audit : **10 fichiers suivis modifiés et 11 entrées non suivies** (l'une étant un dossier). Ces fichiers sont maintenant tous versionnés ; les listes ci-dessous gardent la trace de leur statut initial.

Fichiers suivis modifiés :

```text
PROJET.md
enigma-remote.html
ios/Trident/App/AppState.swift
ios/Trident/Services/DeductionService.swift
ios/Trident/Services/HubBridge.swift
ios/Trident/Services/URLRouter.swift
ios/Trident/Views/RootView.swift
ios/Trident/Views/SettingsView.swift
ios/project.yml
ios/scripts/harness.swift
```

Entrées non suivies :

```text
AGENTS.md
SUBVOX.md
ios/Trident/Models/OraclePlayback.swift
ios/Trident/Models/PreparationRoutine.swift
ios/Trident/Services/OracleRemoteService.swift
ios/Trident/Views/OracleStageView.swift
ios/Trident/Views/PreparationView.swift
ios/TridentWatch/
ios/scripts/oracle_harness.swift
tools/oracle_input_test.cjs
tools/preparation_navigation_test.cjs
```

Le commit de sauvegarde inclut cet ensemble cohérent : les modifications Swift et leurs nouveaux modèles, vues, services, cible Watch et tests sont publiés ensemble. Les fichiers générés par XcodeGen, les builds, les dumps de banc et les secrets restent hors versionnement. Pour une nouvelle session, préserver toute modification locale éventuelle avant un reset, nettoyage ou changement de branche ; ne pas supposer que le dossier est encore dans son état initial.

## Première séquence conseillée à 6.3

1. Relever `git status`, `git log -1` et le diff actuel ; préserver la liste ci-dessus. Relire l'audit et fixer la barre de validation du prochain patch avec des cas concrets.
2. Corriger les défauts de séparation des tours et de cycle de vie priorisés dans l'audit (A1/A10), avant de multiplier les fonctionnalités. Tester une réponse lente A arrivant après B, un reset pendant la requête, une erreur après un résultat précédent et les transitions Oracle/Trident. Pour une prestation, traiter aussi la phase année inaccessible après départage et les sorties accidentelles/indications de méthode (A7–A9).
3. Rétablir un environnement Xcode complet, générer le projet, exécuter les deux harnesses puis compiler iPhone et Watch. Les Command Line Tools seules de cette session ne suffisent pas.
4. Valider sur appareils les gestes Notes, capture SubVox à froid/à chaud, fermeture/arrière-plan, Watch déconnectée/reconnectée et vrais boutons PeekSmith. Garder les sorties et méthodes invisibles au spectateur.
5. Stabiliser les diagnostics et le schéma des réponses API. Mesurer la latence et le recours au repli ; ne pas retoucher le prompt pour masquer une panne de transport/parsing.
6. Consigner les validations dans `PROJET.md`, puis commits cohérents en français et push sur `main`. Séparer les fixes des fonctionnalités encore non validées.
7. Reprendre ensuite la spec Oracle manquante. Le chantier « Carte pensée » existe déjà ; le prochain travail doit s'appuyer sur des retours de scène, sans garantir un forçage psychologique à 100 %.

## Vérifications faites et prochaines commandes

Aujourd'hui : tests JavaScript Oracle/navigation OK, syntaxe JavaScript OK, synchronisation des prompts OK, syntaxe de 28 fichiers Swift OK, contrôles API simulés et reproductions de bugs hors réseau effectués. **Aucun build iOS/Watch, harness Swift exécuté, test sur iPhone/montre/PeekSmith, ni banc Anthropic réel validé pendant cet audit.** Détail et causes dans le rapport.

Depuis la racine :

```sh
git status --short
git log -1 --oneline
python3 ios/scripts/sync_prompt.py --check
node tools/oracle_input_test.cjs
node tools/preparation_navigation_test.cjs
git diff --check
```

Avec Xcode complet et XcodeGen disponibles :

```sh
# Depuis ios/, régénérer puis consulter les destinations réellement disponibles.
xcodegen
xcodebuild -project Trident.xcodeproj -scheme Trident -showdestinations
# Choisir un identifiant effectivement listé, puis lancer un build du schéma Trident.
# Compiler aussi le schéma TridentWatch et exécuter les deux harnesses.
```

Les harnesses utilisent des instructions au niveau global : copier **séparément** chaque script en `main.swift` dans un dossier temporaire avant compilation. Le premier dépend de `DeductionResult`, `DeductionService`, `URLRouter`, `SpeechTokenizer` ; le second de `OraclePlayback`. Ils contiennent respectivement 18 et 14 contrôles, non exécutés dans cet audit faute de compilation Foundation fonctionnelle.

## Régression Trident obligatoire après patch du prompt ou du parsing

| Entrée | Premier mot attendu |
|---|---|
| `tourbillon marteau oui` | TOURNEVIS |
| `verre image mammouth` | MIROIR |
| `océan spatule citadelle` | COUTEAU |
| `philosophe "sac à main" oiseau` | PORTEFEUILLE |
| `flamant baguettes orange` | FOURCHETTE |
| `flamand baguette orange` | FOURCHETTE — limite connue, 0/3 au dernier banc historique fourni |

Rappeler à Jérémie de les rejouer après chaque patch concerné. Mesurer avant/après, au moins trois exécutions par trio, et comparer aussi les listes. Ne pas promettre du déterminisme. Le dernier résultat communiqué dans la conversation était **14/18 rang 1 (78 %)** : portefeuille 2/3, flamant/baguettes 3/3, flamand/baguette 0/3. Ce résultat ancien ne qualifie pas le code/API du 13 décembre. La limite homophone + polysémie doit être étudiée par prétraitement ou exemples serveur, pas par accumulation spontanée de règles dans le prompt.

Lorsque l'exécution API est voulue, avec la clé déjà configurée hors dépôt :

```sh
python3 tools/bench.py -n 3 --dump /tmp/trident-bench-nouvelle-session
```

Utiliser un dossier neuf par campagne : le banc actuel écrase les fichiers de mêmes noms. Ne jamais coller une clé dans la conversation pour lancer ce test.
