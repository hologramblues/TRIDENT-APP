# HANDOFF — TRIDENT-APP

> Archive de septembre. Pour reprendre le développement, lire [HANDOFF_6_3.md](HANDOFF_6_3.md) et [l'audit du 13 décembre 2026](AUDIT_2026-12-13.md). Les ajouts Oracle/SubVox/Watch/préparation sont plus avancés que l'état décrit ci-dessous ; Jérémie a demandé leur publication intégrale après l'audit. Le nouveau handoff décrit cet état sauvegardé et ses validations restantes.

État au 2026-09-05. À lire avec `CLAUDE.md` (règles), `GAUNTLET.md` (méthode) et `PROJET.md` (historique complet).

---

## 1. Ce qu'est le projet

Outil de scène de mentalisme pour Jérémie Galan, en trois couches :

- **`index.html`** — webapp « Master Word » (Trident) : le spectateur donne trois mots, l'API Anthropic déduit son mot secret. Servie par GitHub Pages depuis `main`.
- **`enigma-remote.html`** — le hub multi-effets (~2600 lignes, vanilla, un seul fichier) : Enigma, Prénoms, PIN, Anagrammes, Date de naissance, Cryptogramme, Carte pensée, L'Oracle, + tuile Trident.
- **`ios/`** — l'app iOS native SwiftUI qui contient tout : Trident en natif, le hub en WKWebView avec pont natif, PeekSmith en CoreBluetooth, verrou d'entrée à deux codes.

Le tout est **une seule app sur l'iPhone**, déguisée en « Notes ».

---

## 2. Architecture de l'app iOS

```
LockView (faux code iOS)
   ├── 111111 ──▶ HubView (WKWebView : enigma-remote.html + HubBridge)
   │                 └── tuile Trident ──▶ NotesView
   └── 222222 ──▶ NotesView (Trident natif, faux Apple Notes)
                     └── double tap « Notes » ──▶ SettingsView ──▶ bouton HUB
URL trident://x?w=… / ?mode=notes / ?stealth=1  ──▶ court-circuite le verrou
```

**Codes par défaut** : `111111` → hub, `222222` → faux Notes. Modifiables dans RÉGLAGES.

**Gestes Trident (faux Notes)** : OK lance la déduction en silence → l'heure passe de `17:35` à `17.35` quand le résultat est prêt → appui long révèle le candidat en gris → tap = suivant, tiers gauche = précédent → **appui long sur le mot = prédiction** (la note devient ce mot, antidatée du délai réglé) → **triple tap sur la date = remise à zéro**. Double tap sur « Notes » = réglages.

**Gestes hub** : 2 doigts vers le bas = accueil · 1 doigt horizontal = undo · 1 doigt bas = écran précédent. Mode guide (réglages du hub) affiche les scripts ; **le désactiver en performance**.

---

## 3. Ce qui est fait et vérifié

| Élément | État |
|---|---|
| Webapp Trident (prompt, parsing, rattrapage) | ✅ en production |
| App iOS native complète | ✅ sur l'iPhone de Jérémie |
| Verrou 2 codes + faux Notes + prédiction antidatée | ✅ |
| Journal des tours (validation appui long, export) | ✅ |
| Hub embarqué + pont natif (7 commandes) | ✅ vérifié en simulateur |
| PeekSmith CoreBluetooth (UUIDs réels) | ⚠️ codé, **jamais testé avec le matériel** |
| Effet Cryptogramme (3CSC) | ✅ 3 chemins vérifiés |
| Effet Carte pensée (force + divination) | ✅ tous chemins vérifiés |
| Oracle **phase 1** (socle local, saisie, file) | ✅ vérifié par exécution JS |
| Backend Vercel (`api/deduire.js`) | ⚠️ **écrit, jamais déployé** |
| Banc de test `tools/bench.py` | ✅ opérationnel |

---

## 4. Où on s'est arrêtés — L'Oracle, phases 2 à 4

Le module de readings (`ORACLE-MODULE.md` = la spec de Jérémie) est découpé en 4 phases. **La phase 1 est livrée** (commit `cfc223f`).

**Phase 2 — moteur IA (prochaine étape)**
1. Ajouter la commande **`apiCall`** dans `ios/Trident/Services/HubBridge.swift`. ⚠️ **Indispensable** : le hub tourne en `file://` dans la WKWebView, un appel direct à `api.anthropic.com` serait bloqué par CORS. Contrat : `{cmd:"apiCall", id, system, user, maxTokens}` → Swift appelle avec la clé du Keychain → retour `{type:"apiResult", id, text}` ou `{type:"apiError", id, error}`. Côté JS : table de promesses indexée par `id`.
2. `orEnrich(fiche)` — sortie JSON stricte, parsing défensif, **jamais de modal bloquant** (génération en arrière-plan).
3. `OR_REPERTOIRE` — textes originaux français des codes (O1, O3, HK, RR, VN, FF, PO, SL, FW, CO, RA, LV30/40/50, SR, ERG, PR, TA, NU, AS, BR, CH) + écran `#orCodes` éditable.
4. **Partition : 14 caractères par ligne maximum** (largeur PeekSmith) — vérifier par assertion automatique, pas à l'œil.
5. `tools/oracle_bench.py` — A/B en aveugle contre un leurre Barnum. **Si le Barnum gagne, c'est le moteur qu'on corrige, pas l'interface.**

**Phase 3 — mode scène** : noir absolu, 4 filtres de couleur, 3 niveaux cyclables (glance → standard → script), gestes, **sortie uniquement par appui long coin haut-gauche**, ⚠️ neutraliser les gestes globaux du hub pendant ce mode, navigation par `psButton`/`remoteKey` sans toucher le téléphone, saisie aveugle.

**Phase 4** : modèles de billets (Standard/Précis/Nucléaire — c'est un layer de deception, pas de la config) + tirage tarot imposé **formulé au futur de la vision**.

---

## 5. Ce qui attend Jérémie

1. **`loracle-v4.jsx`** — le prototype React jamais fourni. Il contient SES textes de répertoire appris par cœur. Décision prise : j'écris des textes originaux. **S'il le retrouve, les siens remplacent les miens** et il n'a rien à réapprendre.
2. **Déployer Vercel** — le code est prêt (`api/README.md`). Importer le repo, poser `ANTHROPIC_API_KEY` et `APP_TOKEN`, deploy. Puis me donner l'URL (pas les secrets).
3. **Tester le PeekSmith avec le matériel** — impossible en simulateur.
4. **Tester le micro du hub et le clavier dans ses panneaux** sur iPhone réel.
5. ⚠️ **Le repo est PUBLIC** (contrainte GitHub Pages) et contient tout son arsenal de méthodes. Quand Vercel sera en place, on pourra passer le repo en privé et servir la webapp depuis Vercel.

---

## 6. Pièges et leçons acquises

- **`max_tokens` couvre AUSSI le raisonnement interne du modèle.** À 2000, les trios ambigus rendaient des réponses **vides ou coupées** (les fameux « Réponse sans candidats »). Passé à **8000 partout**. Ne jamais redescendre.
- **`temperature: 0` ne garantit pas le déterminisme.** Un échec sur une exécution ne prouve rien : rejouer 2-3 fois avant de conclure à une régression.
- **Le prompt de déduction ne se « nettoie » jamais.** Chaque phrase corrige un échec réel (12 affinages). Modifications par ajouts ciblés uniquement, **mesurées au banc avant/après**.
- **L'affinage n°12 a coûté un tour annulé** : forcer l'exhaustivité (« représenter chaque sens ») a réarmé les lectures concurrentes et fait régresser PORTEFEUILLE de 3/3 à 0/3. La mesure l'a condamné, pas l'intuition.
- **Limite connue** : `flamand baguette orange` reste à 0/3 (double correction homophone + sens minoritaire). **Ne pas tenter de la corriger en chargeant le prompt.** Pistes : prétraitement code ou few-shot serveur.
- **`sync_prompt.py` après CHAQUE patch du prompt** (injecte dans Swift et `api/_prompt.js`), puis `--check`.
- **XcodeGen écrase le projet** : les fichiers Swift nouveaux exigent `cd ios && xcodegen`. La signature est préservée (`DEVELOPMENT_TEAM` est dans `project.yml`).
- Le panneau de prévisualisation du navigateur charge en `data:` URL → **localStorage désactivé**. Pour tester la persistance : `python3 -m http.server 8777` puis ouvrir `http://localhost:8777/enigma-remote.html`.

---

## 7. Commandes utiles

```bash
# Régénérer le projet iOS après ajout de fichiers Swift
cd ios && xcodegen

# Build simulateur
cd ios && xcodebuild -project Trident.xcodeproj -scheme Trident \
  -destination 'platform=iOS Simulator,name=iPhone 17' -derivedDataPath build -quiet build

# Banc de test de la déduction (clé posée par Jérémie dans SON terminal)
export ANTHROPIC_API_KEY=sk-ant-…
python3 tools/bench.py -n 3
python3 tools/bench.py -n 3 --dump tools/bench_out   # réponses brutes pour diagnostic

# Synchroniser le prompt après un patch de index.html
python3 ios/scripts/sync_prompt.py && python3 ios/scripts/sync_prompt.py --check

# Harness de logique Swift (15 tests)
cd ios && cp scripts/harness.swift /tmp/main.swift && xcrun swiftc -o /tmp/harness \
  Trident/Models/DeductionResult.swift Trident/Services/DeductionService.swift \
  Trident/Services/URLRouter.swift Trident/Services/SpeechTokenizer.swift /tmp/main.swift && /tmp/harness

# Servir le hub pour tester le localStorage
python3 -m http.server 8777
```

**Mise à jour de l'iPhone** : ⌘R dans Xcode (iPhone sur le même Wi-Fi, sans câble). **L'app expire tous les 7 jours** (compte Apple gratuit) — re-signer la veille de chaque prestation.

---

## 8. Méthode de travail

`GAUNTLET.md` est le master prompt : barre de qualité **concrète définie avant de construire**, critique à **contexte frais** qui inspecte les **artefacts réels** (captures, sorties de banc, diffs — jamais le résumé du constructeur), boucle sans nombre de tours fixe, **le constructeur ne se note jamais lui-même**. « Build OK » n'est pas un verdict de qualité, c'est le ticket d'entrée.

Après chaque modification validée : **commit en français + push sur `main`** (chaque push déploie la webapp en production).
