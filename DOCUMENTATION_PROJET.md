# Guide simple du projet Marem

Ce document explique Marem avec des mots simples. Il présente le rôle des dossiers et fichiers, puis les commandes à utiliser pour la soutenance.

## À quoi sert Marem ?

Marem aide une personne à obtenir ses mensurations pour la confection de vêtements. Le client indique sa taille, choisit une photo de face et une photo de profil, puis l'application calcule des valeurs comme les épaules, les hanches, les bras et les jambes.

Trois personnes peuvent utiliser l'application :

- Le **client** crée son compte, réalise une mesure et consulte ses résultats.
- Le **tailleur** reçoit les mensurations que ses clients décident de lui partager.
- L'**administrateur** consulte et gère les comptes.

## Les trois parties qui font marcher le projet

| Partie | Explication simple | Dossier |
| --- | --- | --- |
| L'application | C'est ce qui est visible sur le téléphone ou dans Chrome : les pages, boutons, formulaires et résultats. | `mobile/` |
| Le serveur | C'est le programme qui reçoit les demandes de l'application, analyse les photos et donne les résultats. Il tourne en arrière-plan sur l'ordinateur. | `backend/` et `core/` |
| La base de données | C'est le classeur qui garde les comptes et les mensurations, même lorsque l'application est fermée. | PostgreSQL et `database/` |

Quand le client demande une mesure, voici ce qui se passe :

1. Il se connecte, ajoute deux photos et indique sa taille en centimètres.
2. L'application Flutter envoie ces informations au serveur Python.
3. Le serveur cherche des points importants sur le corps : épaules, hanches, poignet et cheville.
4. Grâce à la taille saisie, il transforme les distances visibles sur la photo en estimations en centimètres.
5. Le résultat est enregistré dans la base de données.
6. Le client voit le résultat et peut le partager avec un tailleur.

## Les dossiers du projet

| Dossier | Rôle |
| --- | --- |
| `mobile/` | L'application utilisée par les personnes. Elle est faite avec Flutter et Dart. |
| `backend/` | Le serveur Python actuel. C'est ce programme qui doit être lancé pour que l'application fonctionne. |
| `core/` | Les règles importantes du projet : calculer les mesures, gérer les comptes et conserver l'historique. |
| `database/` | Le lien entre le serveur et la base PostgreSQL. |
| `diagramme/` | Les diagrammes utilisés dans le rapport et la soutenance. Il n'y a rien à lancer ici. |
| `frontend/` | Ancien essai d'interface Python ; il n'est pas utilisé dans la version actuelle. |
| `future_3d/` | Préparation d'une possible version 3D dans le futur ; non utilisée pendant la démonstration. |

## Les fichiers Python

Python sert au serveur, aux calculs et à l'enregistrement des données.

### Fichiers Python utilisés aujourd'hui

| Fichier | Explication claire |
| --- | --- |
| `backend/api.py` | **Le fichier Python principal.** Quand on le lance, le serveur démarre. Il reçoit les demandes de l'application : connexion, création de compte, photos, calcul des mesures, historique et partage. C'est le fichier à utiliser pendant la soutenance. |
| `backend/requirements.txt` | Liste les outils dont le serveur a besoin : lecture d'images, détection du corps et connexion aux données. |
| `database/db.py` | Indique au serveur comment ouvrir la base PostgreSQL. Il crée les tableaux qui gardent les utilisateurs, les mesures et les partages. |
| `core/user_service.py` | Gère les comptes : créer un client ou un tailleur, trouver une personne et supprimer un compte. Il crée aussi l'administrateur de démonstration. |
| `core/client_service.py` | Enregistre une nouvelle mensuration, affiche l'historique du client et retrouve les mesures reçues par un tailleur. |
| `core/measurement_service.py` | Réunit les étapes nécessaires pour obtenir une mensuration complète à partir des points trouvés sur le corps. |
| `core/measurements_advanced.py` | Contient les calculs : distance entre deux points, passage de pixels à centimètres, épaules, hanches, bras et jambes. |
| `core/pdf_service.py` | Crée une fiche PDF avec le nom du client, la date et ses mensurations. |

### Autres fichiers Python

| Fichier | Explication |
| --- | --- |
| `backend/app.py` | Ancien prototype utilisant Streamlit. Il ne faut pas le lancer pour la version Flutter actuelle. |
| `core/pose_detection.py` | Fichier prévu pour mieux organiser la détection de posture. Aujourd'hui, cette détection est directement faite dans `backend/api.py`. |
| `core/ai_model.py` | Emplacement prévu pour ajouter un autre modèle d'intelligence artificielle. |
| `core/calibration.py` | Emplacement prévu pour améliorer plus tard la précision des mesures. |
| `core/geometry.py` | Emplacement prévu pour ajouter d'autres calculs de formes et de distances. |
| `core/measurements_2d.py` | Emplacement prévu pour une autre méthode de calcul à partir d'une image 2D. |
| `core/__init__.py` et `database/__init__.py` | Petits fichiers qui permettent à Python de reconnaître ces dossiers. Ils ne sont pas à lancer. |
| `frontend/app.py` | Ancien emplacement d'interface Python, non utilisé par la version actuelle. |
| `future_3d/fitting.py` | Préparation de fonctions d'ajustement à un corps en 3D. |
| `future_3d/smpl_model.py` | Préparation d'un modèle de corps humain en 3D. |
| `requirements.txt` | Liste destinée à l'ancien prototype. Pour le serveur actuel, il faut utiliser `backend/requirements.txt`. |

## Les fichiers Dart de l'application Flutter

Dart est le langage utilisé pour les pages et les boutons que voit l'utilisateur.

### Démarrage et données

| Fichier | Explication claire |
| --- | --- |
| `mobile/lib/main.dart` | Premier fichier ouvert au démarrage. Il lance Marem, prépare l'apparence générale et relie les différentes pages. |
| `mobile/pubspec.yaml` | Fiche d'identité de l'application : son nom, les outils Flutter et les images dont elle a besoin. |
| `mobile/test/widget_test.dart` | Petit test de base qui vérifie que Flutter peut démarrer l'application. |
| `mobile/lib/models/app_user.dart` | Décrit un utilisateur : identifiant, prénom, nom, téléphone et rôle. |
| `mobile/lib/models/measurement.dart` | Décrit une mensuration : taille, valeurs calculées et date d'enregistrement. |

### Pages visibles dans l'application

| Fichier | Ce qu'il fait pour l'utilisateur |
| --- | --- |
| `mobile/lib/screens/splash_screen.dart` | Petit écran de démarrage. Il vérifie si une personne est déjà connectée et ouvre la bonne page. |
| `mobile/lib/screens/auth/login_screen.dart` | Page où l'on écrit son téléphone et son mot de passe pour se connecter. |
| `mobile/lib/screens/auth/register_screen.dart` | Page qui permet de créer un compte client ou tailleur. |
| `mobile/lib/screens/auth/google_role_sheet.dart` | Élément prévu pour choisir un rôle lors d'une connexion avec Google. |
| `mobile/lib/screens/client/home_screen.dart` | Page d'accueil du client : elle donne accès à une nouvelle mesure et à l'historique. |
| `mobile/lib/screens/client/upload_screen.dart` | Page où le client prend ou choisit les photos de face et de profil. |
| `mobile/lib/screens/client/analysis_screen.dart` | Page affichée pendant que les photos sont envoyées et analysées. |
| `mobile/lib/screens/client/result_screen.dart` | Page des résultats. Le client y voit ses mensurations et peut les partager avec un tailleur. |
| `mobile/lib/screens/tailor/tailor_dashboard.dart` | Page du tailleur : elle affiche les mensurations reçues de ses clients. |
| `mobile/lib/screens/admin/admin_panel.dart` | Page de l'administrateur, pour voir et gérer les comptes. |
| `mobile/lib/screens/profile_screen.dart` | Page contenant les informations de la personne connectée. |

### Fichiers qui relient les pages au serveur

| Fichier | Explication claire |
| --- | --- |
| `mobile/lib/services/api_service.dart` | Envoie les deux photos et la taille au serveur Python, puis récupère les résultats. C'est le lien principal avec l'analyse d'images. |
| `mobile/lib/services/backend_service.dart` | Envoie les demandes de connexion, création de compte, historique, recherche de tailleur et partage. |
| `mobile/lib/services/ai_engine.dart` | Regroupe des fonctions liées aux calculs ou à l'analyse côté application. |
| `mobile/lib/services/pdf_service.dart` | Aide l'application à préparer ou partager une fiche de mensurations en PDF. |
| `mobile/lib/viewmodels/auth_viewmodel.dart` | Garde en mémoire la personne connectée ; les pages savent ainsi si la connexion a réussi. |
| `mobile/lib/viewmodels/measurement_viewmodel.dart` | Garde en mémoire les mesures affichées et aide les pages à les charger ou les mettre à jour. |
| `mobile/lib/theme/app_colors.dart` | Regroupe les couleurs pour que toutes les pages gardent la même apparence. |
| `mobile/lib/widgets/glass_scaffold.dart` | Regroupe des éléments visuels réutilisables : arrière-plan, cartes, champs de texte et boutons. |

## Démarrer Marem pour la soutenance

Ouvrez **deux terminaux**. Le premier fait tourner le serveur Python. Le deuxième ouvre l'application Flutter. PostgreSQL doit être démarré avant les deux.

### Étape 1 — Démarrer PostgreSQL

PostgreSQL est le programme qui garde les comptes et les mensurations. Dans un terminal, tapez :

```bash
sudo systemctl start postgresql
```

L'ordinateur peut demander le mot de passe de votre session Ubuntu. C'est normal : cela autorise le démarrage de PostgreSQL.

Vérifiez ensuite que la base est prête :

```bash
pg_isready -h 127.0.0.1 -p 5432
```

Le résultat attendu contient :

```text
127.0.0.1:5432 - accepting connections
```

Cela signifie simplement : « la base de données est prête ».

### Étape 2 — Créer la base `marem` (une seule fois)

Ne faites cette étape que si la base n'a jamais été créée. Tapez :

```bash
sudo -u postgres psql
```

Copiez ensuite ces lignes, une par une :

```sql
ALTER USER postgres WITH PASSWORD 'marem123';
CREATE DATABASE marem;
\q
```

Si PostgreSQL indique que la base existe déjà, ce n'est pas grave : elle est déjà prête.

### Étape 3 — Installer les outils Python (une seule fois)

Allez dans le dossier principal du projet :

```bash
cd ~/Bureau/mensurations-ia
```

Créez l'espace Python réservé au projet :

```bash
python3 -m venv .venv
```

Installez les outils du serveur. Cette première installation peut prendre quelques minutes et demande Internet :

```bash
.venv/bin/pip install -r backend/requirements.txt
```

### Étape 4 — Lancer le serveur Python

Dans le **premier terminal**, tapez exactement :

```bash
cd ~/Bureau/mensurations-ia

export DB_HOST=localhost
export DB_PORT=5432
export DB_NAME=marem
export DB_USER=postgres
export DB_PASSWORD=marem123

.venv/bin/python backend/api.py
```

Ne fermez pas ce terminal : le serveur doit rester ouvert pendant toute la démonstration.

Au premier démarrage, le compte administrateur suivant est créé :

| Téléphone | Mot de passe |
| --- | --- |
| `770000000` | `admin123` |

Dans un autre terminal, vérifiez que le serveur répond :

```bash
curl http://127.0.0.1:5001/health
```

Vous devez voir un résultat proche de :

```json
{"service":"marem-api","status":"ok"}
```

### Étape 5 — Préparer Flutter (une seule fois)

Dans le **deuxième terminal**, tapez :

```bash
cd ~/Bureau/mensurations-ia/mobile
flutter pub get
```

Cette commande récupère ce dont l'application Flutter a besoin. Pour voir les appareils disponibles :

```bash
flutter devices
```

### Étape 6 — Lancer l'application Flutter

#### Solution la plus simple : Chrome

Le serveur et Chrome sont sur le même ordinateur :

```bash
flutter run -d chrome --dart-define=API_URL=http://127.0.0.1:5001
```

#### Sur un émulateur Android

```bash
flutter run --dart-define=API_URL=http://10.0.2.2:5001
```

L'adresse est différente car l'émulateur est comme un petit téléphone séparé à l'intérieur de l'ordinateur.

#### Sur un vrai téléphone Android, connecté au même Wi-Fi

Trouvez l'adresse de votre ordinateur :

```bash
hostname -I
```

Choisissez en général l'adresse qui commence par `192.168.`, puis utilisez-la, par exemple :

```bash
flutter run --dart-define=API_URL=http://192.168.1.15:5001
```

Le téléphone et l'ordinateur doivent être sur le même réseau Wi-Fi.

## Résumé très court pour la démonstration

Dans le premier terminal :

```bash
sudo systemctl start postgresql
cd ~/Bureau/mensurations-ia
export DB_HOST=localhost DB_PORT=5432 DB_NAME=marem DB_USER=postgres DB_PASSWORD=marem123
.venv/bin/python backend/api.py
```

Dans le deuxième terminal, pour ouvrir dans Chrome :

```bash
cd ~/Bureau/mensurations-ia/mobile
flutter run -d chrome --dart-define=API_URL=http://127.0.0.1:5001
```

Pour arrêter le serveur ou Flutter, appuyez sur `Ctrl+C` dans le terminal correspondant. PostgreSQL peut rester démarré. Pour l'arrêter volontairement :

```bash
sudo systemctl stop postgresql
```

## Le tableau de bord administrateur

Le dossier `admin_dashboard/` contient une page web séparée de l'application Flutter. Elle est faite pour l'administrateur pendant une démonstration ou pour gérer les comptes plus facilement.

### Ce que le tableau de bord permet de faire

- Voir tous les comptes **clients** et **tailleurs** enregistrés dans Marem.
- Chercher une personne par son nom ou son numéro de téléphone.
- Filtrer la liste pour afficher seulement les clients ou seulement les tailleurs.
- Ajouter un nouveau compte client ou tailleur avec le bouton **Ajouter un compte**.
- Supprimer un compte après confirmation. Attention : supprimer un compte supprime également ses mensurations enregistrées.
- Voir combien de clients, de tailleurs et de mesures existent dans l'application.
- Cliquer sur l'activité d'une personne pour voir ses mesures : celles qu'un client a créées ou celles qu'un tailleur a reçues.
- Voir les dernières mesures dans la partie **Activité récente**.
- Cliquer sur **Actualiser** pour récupérer les dernières informations depuis la base de données.

### Ce que signifient les activités affichées

Une activité est une mensuration enregistrée par un client ou partagée avec un tailleur. Le tableau de bord ne peut pas afficher les connexions, les clics ou les actions qui ne sont pas enregistrées dans la base de données. Il affiche donc les activités que le serveur Marem conserve actuellement : les mesures créées et les mesures reçues par les tailleurs.

### Comment lancer le tableau de bord

Le backend Python doit déjà être lancé, car le tableau de bord lui demande toutes ses informations. Ouvrez un **troisième terminal** et tapez :

```bash
cd ~/Bureau/mensurations-ia/admin_dashboard
python3 -m http.server 8081
```

Utilisez le port `8081`, car le port `8080` est déjà occupé sur l'ordinateur. Laissez ce terminal ouvert, puis ouvrez cette adresse dans Chrome :

```text
http://127.0.0.1:8081
```

En haut à droite du tableau de bord, le champ **Adresse API** doit garder cette valeur si le serveur Python tourne sur le même ordinateur :

```text
http://127.0.0.1:5001
```

Le message en bas à gauche doit devenir **Connectée**. S'il indique que l'API est indisponible, vérifiez que le backend a bien été lancé avec :

```bash
cd ~/Bureau/mensurations-ia
.venv/bin/python backend/api.py
```

Pour arrêter le tableau de bord, revenez dans son terminal et appuyez sur `Ctrl+C`.
