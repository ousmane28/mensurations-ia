# Guide PlantUML — Diagramme de cas d'utilisation

> Application de prise de mensurations à partir de photos
> Acteurs : **Client**, **Tailleur**, **Administrateur**

Ce dossier contient :

```
diagrammes-mensurations/
├── GUIDE-PLANTUML.md          ← ce document
├── puml/                      ← code source des diagrammes (texte)
│   ├── cas-utilisation.puml   ← le diagramme principal
│   └── exemple-symboles.puml  ← mini-diagramme pédagogique
├── png/                       ← images générées (format binaire PNG)
│   ├── cas-utilisation-mensurations.png
│   └── exemple-symboles.png
└── svg/                       ← images vectorielles (zoom sans perte)
    ├── cas-utilisation-mensurations.svg
    └── exemple-symboles.svg
```

---

## 1. C'est quoi PlantUML ?

PlantUML est un outil qui transforme du **texte** en **diagrammes** (UML et autres).
On écrit le diagramme dans un fichier `.puml` (du code lisible), et PlantUML
génère l'image (`.png`, `.svg`, ...).

**Pourquoi c'est pratique ?**
- On écrit du texte → rapide, versionnable avec Git, modifiable en 2 secondes.
- Pas besoin de glisser-déposer des formes à la souris.
- Le même fichier produit toujours la même image.

---

## 2. Installation

### Pré-requis : Java
PlantUML est un programme Java. Il faut donc Java installé (JDK ou JRE ≥ 8).
Pour vérifier, ouvre un terminal (PowerShell sur Windows) :

```powershell
java -version
```

Si une version s'affiche (ex. `openjdk version "21..."`), Java est prêt.
Sinon, installe Java : <https://adoptium.net> (Temurin, gratuit).

### Récupérer PlantUML
Télécharge le fichier `plantuml.jar` (≈ 12 Mo) ici :
<https://plantuml.com/download>

Place `plantuml.jar` dans un dossier facile à retrouver, par exemple à côté
de ce guide.

### Graphviz : utile mais PAS obligatoire ici
Historiquement, les diagrammes de cas d'utilisation ont besoin de **Graphviz**
(le programme `dot`) pour calculer le placement des formes.

👉 **Astuce employée dans ces diagrammes** : on ajoute la ligne
`!pragma layout smetana` en haut du fichier. *Smetana* est un moteur de
rendu **intégré à PlantUML, 100 % Java**. Résultat : **aucune installation de
Graphviz nécessaire**. (Si un jour tu veux un rendu plus joli, installe
Graphviz depuis <https://graphviz.org/download> et retire cette ligne.)

### (Optionnel) Le plus confortable : l'extension VS Code
1. Installe **Visual Studio Code**.
2. Dans les extensions, cherche **« PlantUML »** (éditeur : jebbs).
3. Ouvre un fichier `.puml`, puis `Alt + D` → aperçu en direct pendant que tu
   écris.

### (Optionnel) Sans rien installer du tout : le serveur en ligne
Colle ton code sur <https://www.plantuml.com/plantuml> et tu obtiens l'image
immédiatement (pratique pour tester, à éviter pour des données confidentielles).

---

## 3. Comment générer les images (ligne de commande)

Depuis le terminal, place-toi dans le dossier `diagrammes-mensurations`.
La syntaxe générale est :

```
java -jar plantuml.jar  -t<format>  -o <dossier_sortie>  <fichier.puml>
```

- `-tpng` → PNG (image classique) · `-tsvg` → SVG (vectoriel, zoom sans perte)
- `-o`    → dossier où ranger l'image
- on peut passer `*.puml` pour traiter tous les fichiers d'un coup

**Commandes exactes utilisées pour ce dossier :**

```powershell
# Remplace le chemin par l'emplacement de TON plantuml.jar
$jar = "C:\chemin\vers\plantuml.jar"

# Générer les PNG
java -jar $jar -tpng -o "png" "puml\*.puml"

# Générer les SVG
java -jar $jar -tsvg -o "svg" "puml\*.puml"
```

Le nom de l'image vient du nom donné après `@startuml` (ici
`cas-utilisation-mensurations`), pas du nom du fichier `.puml`.

---

## 4. Le code expliqué (diagramme principal)

Voici le contenu de `puml/cas-utilisation.puml`, commenté bloc par bloc.

### a) En-tête et style
```plantuml
@startuml cas-utilisation-mensurations   ' début + nom de l'image générée
!pragma layout smetana                    ' moteur de rendu interne (pas de Graphviz)
left to right direction                   ' acteurs à gauche, cas à droite (plus lisible)
skinparam actorStyle awesome              ' style des bonshommes "acteurs"
title Diagramme de cas d'utilisation ...  ' titre affiché en haut
```

### b) Les acteurs
```plantuml
actor "Client" as client
actor "Tailleur" as tailleur
actor "Administrateur" as admin
```
`actor "Nom" as alias` : `alias` est un nom court pour relier l'acteur ensuite.

### c) La frontière du système + les cas d'utilisation
```plantuml
rectangle "Application de Mensurations" {
  usecase "Generer les mensurations" as UC_generer
  ...
}
```
Le `rectangle { ... }` dessine la **frontière du système** : tout ce qui est
dedans est une fonctionnalité offerte par l'application.

### d) Les associations (qui peut faire quoi)
```plantuml
client   --> UC_generer
tailleur --> UC_consulter
admin    --> UC_superviser
```
La flèche `-->` relie un **acteur** à un **cas d'utilisation** qu'il déclenche.

### e) Les relations `<<include>>` (étapes obligatoires)
```plantuml
UC_generer ..> UC_face   : <<include>>
UC_generer ..> UC_profil : <<include>>
UC_generer ..> UC_taille : <<include>>
```
« Générer les mensurations » **inclut toujours** : téléverser la photo de face,
la photo de profil, et saisir la taille. La flèche pointillée part du **cas de
base** vers l'**étape incluse**.

### f) La relation `<<extend>>` (comportement optionnel)
```plantuml
UC_pdf ..> UC_consulter : <<extend>>
```
« Télécharger le PDF » est une **option** qui **étend** « Consulter les
mensurations ». La flèche part du cas **optionnel** vers le cas **de base**.

---

## 5. Que signifie chaque symbole ?

| Symbole | Code PlantUML | Signification |
|--------|----------------|---------------|
| 🧍 Bonhomme | `actor "Nom"` | **Acteur** : un rôle externe qui utilise le système (Client, Tailleur, Admin). Ce n'est pas une personne précise mais un *rôle*. |
| ⬭ Ovale | `usecase "Action"` | **Cas d'utilisation** : une fonctionnalité que le système rend à un acteur. Toujours un verbe d'action. |
| ▭ Rectangle | `rectangle "Système" { }` | **Frontière du système** : sépare l'intérieur (ce que fait l'app) de l'extérieur (les acteurs). |
| → Ligne / flèche pleine | `acteur --> cas` | **Association** : l'acteur participe à / déclenche ce cas d'utilisation. |
| ⤏ `<<include>>` (pointillé) | `base ..> etape : <<include>>` | **Inclusion** : le cas de base exécute **toujours** ce sous-cas. Sert à factoriser une étape commune (DRY). Flèche : base → étape incluse. |
| ⤏ `<<extend>>` (pointillé) | `option ..> base : <<extend>>` | **Extension** : comportement **optionnel/conditionnel** qui s'ajoute au cas de base. Flèche : cas optionnel → cas de base. |
| ◁— Triangle creux | `enfant --|> parent` | **Généralisation** : héritage entre acteurs ou entre cas (un cas spécialise un cas général). *Non utilisé ici, mais bon à connaître.* |

### `include` vs `extend` — le piège classique
- **`include`** = « j'ai **besoin** de cette étape pour fonctionner » (obligatoire).
  Ex. : générer les mensurations a *besoin* des photos.
- **`extend`** = « je **peux** ajouter ce comportement, mais pas toujours » (optionnel).
  Ex. : après avoir consulté ses mensurations, on peut *éventuellement* télécharger le PDF.

Moyen mnémotechnique : **inc**lude → **in**dispensable · **ext**end → **ext**ra.

---

## 6. Modifier puis régénérer

1. Ouvre `puml/cas-utilisation.puml` dans un éditeur de texte.
2. Modifie / ajoute des lignes (ex. un nouveau `usecase`).
3. Relance la commande PNG/SVG de la section 3.

C'est tout : le texte est la source de vérité, l'image se régénère en une commande.
