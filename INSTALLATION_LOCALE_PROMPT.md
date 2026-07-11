# Prompt à donner à ChatGPT pour l'installation locale complète de Marem

Copie-colle tout le texte ci-dessous dans ChatGPT (ou un autre assistant), en l'adaptant si besoin selon ton système d'exploitation (Windows, Mac, Linux).

---

Je dois installer et lancer en local, sur ma machine, une application appelée **Marem** pour une soutenance académique. Je n'ai pas besoin de la déployer en ligne : tout doit tourner uniquement sur mon ordinateur pendant la présentation. J'ai besoin de ton aide pour l'installation pas à pas, en m'expliquant chaque commande.

## Contexte du projet

Le projet a cette structure :
```
mensurations-ia/
├── backend/
│   ├── api.py              (API Flask : analyse MediaPipe + comptes + mesures + partage tailleur)
│   └── requirements.txt    (dépendances Python du backend)
├── core/                    (moteur de calcul des mensurations, MediaPipe, accès aux données)
├── database/
│   └── db.py                (connexion PostgreSQL)
├── mobile/                  (application Flutter)
│   └── lib/
├── requirements.txt          (dépendances Python globales, pour l'ancien prototype Streamlit)
```

## Ce que je dois installer

1. **Python 3.12** (ou compatible) avec un environnement virtuel
2. **PostgreSQL** installé et lancé localement sur ma machine (pas en ligne)
3. **Flutter SDK** pour lancer l'application mobile/web
4. Les dépendances du fichier `backend/requirements.txt`

## Ce que je veux faire

1. Installer PostgreSQL localement (via le gestionnaire de paquets adapté à mon OS : Homebrew sur Mac, un installeur .exe sur Windows, ou apt sur Linux — demande-moi mon OS si tu ne le sais pas).
2. Créer une base de données locale PostgreSQL nommée `marem`, avec un utilisateur et un mot de passe que je choisis (ou utiliser l'utilisateur par défaut `postgres`).
3. Définir des variables d'environnement pour que le backend s'y connecte :
   - `DB_HOST=localhost`
   - `DB_PORT=5432`
   - `DB_NAME=marem`
   - `DB_USER=` (l'utilisateur que j'ai créé, ex: `postgres`)
   - `DB_PASSWORD=` (le mot de passe que j'ai choisi)

   Le fichier `database/db.py` lit déjà ces variables automatiquement (avec des valeurs par défaut `localhost`/`5432`/`marem`/`postgres`/`postgres` si je ne les définis pas). Je n'ai donc rien à modifier dans le code, seulement à définir ces variables d'environnement avant de lancer le backend (ou à utiliser les valeurs par défaut si elles me conviennent).
4. Créer un environnement virtuel Python, installer les dépendances de `backend/requirements.txt` (`pip install -r backend/requirements.txt`).
5. Lancer le backend Flask localement (`python backend/api.py`), qui doit écouter sur le port 5001. Au premier démarrage, il crée automatiquement les tables nécessaires dans la base PostgreSQL (comptes utilisateurs, mesures, partages), ainsi qu'un compte administrateur par défaut (téléphone `770000000`, mot de passe `admin123`).
6. Vérifier que l'API répond avec : `curl http://127.0.0.1:5001/health` (doit renvoyer `{"status":"ok"}`).
7. Installer Flutter SDK si ce n'est pas déjà fait, et me montrer comment lancer l'application en local avec `flutter run`, en pointant vers l'API locale :
   ```
   flutter run --dart-define=API_URL=http://127.0.0.1:5001
   ```
   Si je teste depuis un téléphone physique sur le même réseau Wi-Fi que mon ordinateur (au lieu d'un simulateur), il faut utiliser l'adresse IP locale de ma machine au lieu de `127.0.0.1` (par exemple `http://192.168.1.15:5001`), et je dois trouver cette adresse IP.
8. Vérifier que tout communique bien ensemble : créer un compte, se connecter, faire une mesure test, et confirmer qu'elle apparaît bien dans l'historique.

## Contraintes importantes

- Tout doit fonctionner **sans connexion internet** une fois installé (sauf éventuellement pour télécharger les dépendances au départ).
- Je ne veux **aucun service en ligne** (pas de Render, pas de Vercel, pas de base de données cloud) : uniquement des services qui tournent sur ma machine physique pendant la présentation.
- Guide-moi étape par étape, en vérifiant à chaque étape que ça fonctionne avant de passer à la suivante (par exemple : vérifier que PostgreSQL répond avant de configurer le backend, vérifier que le backend répond avant de lancer l'app).
- Si une commande échoue, aide-moi à comprendre le message d'erreur et à le résoudre avant de continuer.

Peux-tu commencer par me demander mon système d'exploitation (Mac, Windows ou Linux) et la version de Python que j'ai déjà installée, puis me guider dans l'ordre ?
