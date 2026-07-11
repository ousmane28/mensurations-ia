# Marem

Application mobile de mensuration intelligente. Le client prend 2 photos
(face et profil), entre sa taille, et le moteur d'analyse (MediaPipe,
detection reelle de la silhouette) calcule ses mensurations : epaules,
hanches, fesses, taille, ventre, bras, jambe.

Tout tourne en local, sur la machine de demonstration : aucun service
en ligne n'est necessaire (voir `INSTALLATION_LOCALE_PROMPT.md` a la
racine du projet pour un guide d'installation assiste par IA).

## Lancer l'application

### 1. PostgreSQL local

Installer PostgreSQL (Homebrew sur Mac, apt sur Linux, installeur sur
Windows) et creer une base `marem`. Par defaut le backend se connecte
avec `localhost:5432`, base `marem`, utilisateur `postgres`, mot de
passe `postgres` — sinon definir les variables d'environnement
`DB_HOST`, `DB_PORT`, `DB_NAME`, `DB_USER`, `DB_PASSWORD` (ou une seule
variable `DATABASE_URL` au format `postgresql://user:pass@host:port/db`).

### 2. Le backend (analyse MediaPipe + comptes + mesures)

Depuis la racine du projet :

```bash
python3 -m venv .venv
source .venv/bin/activate
pip install -r backend/requirements.txt
python backend/api.py
```

L'API demarre sur le port 5001. Au premier lancement elle cree les
tables necessaires et un compte admin par defaut (telephone
`770000000`, mot de passe `admin123`). Verifier avec :

```bash
curl http://127.0.0.1:5001/health
```

### 3. L'application mobile

```bash
cd mobile
flutter pub get
flutter run --dart-define=API_URL=http://127.0.0.1:5001
```

Sur simulateur iOS ou emulateur Android sur la meme machine, l'URL
par defaut (`127.0.0.1:5001`) suffit. Sur un vrai telephone connecte
au meme Wi-Fi que l'ordinateur qui heberge le backend, remplacer par
l'adresse IP locale de cet ordinateur :

```bash
flutter run --dart-define=API_URL=http://ADRESSE_IP_LOCALE:5001
```

Si le serveur est injoignable, l'app propose un mode demonstration
explicite (calcul local par ratios anthropometriques, non persiste).

## Comptes de test

| Role | Telephone | Mot de passe |
|------|-----------|--------------|
| Admin | 770000000 | admin123 |
| Client / Tailleur | a creer via l'inscription | |

Le telephone est l'identifiant de connexion et est obligatoire pour tous
les roles. Pour un tailleur, il sert aussi a la verification du compte
et permet aux clients de le retrouver (badge Verifie).

## Scenario de demo (soutenance)

1. Lancer PostgreSQL, puis le backend (`python backend/api.py`).
2. Inscription tailleur : creer un compte avec le role Tailleur (numero
   obligatoire), puis se deconnecter via l'espace profil.
3. Inscription client : creer un compte Client.
4. Nouvelle mesure : photo de face en pied + photo de profil, taille en cm.
5. Analyse : la silhouette est detectee par MediaPipe, les mesures sont
   calculees a partir des points du corps, calibres par la taille.
6. Resultats : Copier, PDF, Partager, Envoyer a un tailleur (suggestions
   en temps reel au fur et a mesure de la saisie du nom ou du numero,
   badge Verifie).
7. Se reconnecter en tailleur : la mesure recue apparait dans le
   dashboard, detail et telechargement PDF.
8. Se connecter en admin : liste des utilisateurs, suppression possible.

## Architecture

```
backend/api.py                    API Flask : MediaPipe + comptes + mesures
core/
  measurement_service.py          Orchestration des calculs de mensurations
  measurements_advanced.py        Formules anthropometriques (core/)
  user_service.py                 Comptes utilisateurs (PostgreSQL)
  client_service.py               Mesures et partage tailleur (PostgreSQL)
database/db.py                    Connexion PostgreSQL locale

mobile/lib/
  main.dart                       Entree, theme Material 3, providers
  models/                         AppUser, Measurement
  services/
    api_service.dart              Analyse MediaPipe (upload photos)
    backend_service.dart          Auth, recherche tailleur, mesures, admin
    ai_engine.dart                Etapes d'analyse + mode demonstration
    pdf_service.dart              Generation et partage PDF
  viewmodels/                     AuthViewModel, MeasurementViewModel
  screens/
    splash_screen.dart            Ecran de demarrage
    profile_screen.dart           Espace profil (infos, deconnexion)
    auth/                         Connexion, inscription
    client/                       Accueil, upload, analyse, resultats
    tailor/                       Dashboard tailleur
    admin/                        Panneau admin
```

## Mesures calculees (moteur reel, core/)

La photo de face passe dans MediaPipe Pose qui detecte les points du
corps (epaules, poignets, hanches, chevilles). Les distances en pixels
sont converties en cm grace a la taille reelle de la personne :

- Largeur epaules : distance epaule gauche / epaule droite
- Tour de hanches : distance hanche gauche / hanche droite
- Tour de fesses : hanches x 1.08
- Tour de taille : hanches x 0.75
- Tour de ventre : taille x 1.05
- Longueur de bras : distance epaule / poignet
- Longueur de jambe : distance hanche / cheville

## Packages Flutter

- provider : state management (MVVM)
- http : appels vers le backend
- image_picker : photos camera / galerie
- pdf et printing : generation et partage de PDF
- share_plus : partage texte natif
- shared_preferences : session de connexion (utilisateur courant)
