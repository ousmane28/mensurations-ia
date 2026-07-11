# Marem

Application mobile de mensuration intelligente. Le client prend 2 photos
(face et profil), entre sa taille, et le moteur d'analyse (MediaPipe,
detection reelle de la silhouette) calcule ses mensurations : epaules,
hanches, fesses, taille, ventre, bras, jambe.

## Lancer l'application

### 1. Le backend (analyse reelle des photos)

Depuis la racine du projet :

```bash
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
python backend/api.py
```

L'API demarre sur le port 5001. Elle reutilise le moteur de mensuration
du projet (core/measurement_service.py + MediaPipe) et sauvegarde les
clients dans PostgreSQL si la base est disponible.

### 2. L'application mobile

```bash
cd mobile
flutter pub get
flutter run
```

Sur simulateur iOS, l'app trouve le backend automatiquement (localhost).
Sur un emulateur Android ou un vrai telephone, indiquez l'adresse du Mac :

```bash
flutter run --dart-define=API_URL=http://ADRESSE_IP_DU_MAC:5001
```

Si le serveur est injoignable, l'app propose un mode demonstration
explicite (calcul local par ratios anthropometriques).

## Comptes de test

| Role | Telephone | Mot de passe |
|------|-----------|--------------|
| Admin | 770000000 | admin123 |
| Client / Tailleur | a creer via l'inscription | |

Le telephone est l'identifiant de connexion et est obligatoire pour tous
les roles. Pour un tailleur, il sert aussi a la verification du compte
et permet aux clients de le retrouver (badge Verifie).

## Scenario de demo (soutenance)

1. Lancer le backend (python backend/api.py).
2. Inscription tailleur : creer un compte avec le role Tailleur (numero
   obligatoire), puis se deconnecter via l'espace profil.
3. Inscription client : creer un compte Client.
4. Nouvelle mesure : photo de face en pied + photo de profil, taille en cm.
5. Analyse : la silhouette est detectee par MediaPipe, les mesures sont
   calculees a partir des points du corps, calibres par la taille.
6. Resultats : Copier, PDF, Partager, Envoyer a un tailleur (recherche
   par nom ou telephone, badge Verifie).
7. Se reconnecter en tailleur : la mesure recue apparait dans le
   dashboard, detail et telechargement PDF.
8. Se connecter en admin : liste des utilisateurs, suppression possible.

## Deploiement en ligne (soutenance a distance)

Pour qu'une personne sans acces a ce Mac puisse tester l'app (ex : sur
son propre iPhone via Safari), le projet se deploie en deux parties.

### 1. Backend sur Render (gratuit)

1. Pousser le projet sur GitHub (le remote existe deja : `origin`).
2. Sur [render.com](https://render.com), "New +" -> "Blueprint",
   connecter le depot GitHub `mensurations-ia`. Render detecte
   `render.yaml` a la racine et configure le service automatiquement.
3. Une fois deploye, Render fournit une URL publique du type
   `https://marem-api.onrender.com`. Verifier avec :
   ```bash
   curl https://marem-api.onrender.com/health
   ```

Note : le plan gratuit de Render met le service en veille apres
15 minutes d'inactivite (le premier appel apres une pause prend
20-30s le temps du reveil). Pour une soutenance, ouvrir `/health`
quelques minutes avant la demo pour "reveiller" le serveur.

### 2. Application web sur Vercel (gratuit)

1. Sur [vercel.com](https://vercel.com), "Add New" -> "Project",
   importer le meme depot GitHub, avec `mobile/` comme repertoire racine.
2. Dans les variables d'environnement du projet Vercel, ajouter
   `API_URL` = l'URL Render obtenue a l'etape precedente.
3. Vercel utilise `mobile/vercel.json`, qui execute
   `mobile/vercel-build.sh` (installe Flutter puis compile la version
   web) et publie `build/web`.
4. Vercel fournit un lien du type `https://marem.vercel.app`, ouvrable
   depuis n'importe quel navigateur, y compris Safari sur iPhone (on
   peut l'ajouter a l'ecran d'accueil pour une experience quasi native).

## Architecture

```
backend/api.py                    API Flask : reutilise le moteur reel
core/                             Moteur de mensuration (MediaPipe, calculs)
database/db.py                    PostgreSQL (sauvegarde des clients)

mobile/lib/
  main.dart                       Entree, theme Material 3, providers
  models/                         AppUser, Measurement
  services/
    api_service.dart              Appel HTTP vers le backend reel
    ai_engine.dart                Etapes d'analyse + mode demonstration
    local_db.dart                 Comptes et historique (local)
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
- shared_preferences : comptes et historique en local
