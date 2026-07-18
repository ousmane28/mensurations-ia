"""
API HTTP de Marem.
Expose le moteur de mensuration existant (MediaPipe + core/) a
l'application mobile Flutter. Stateless : ne persiste rien, le
stockage (comptes, historique, partage tailleur) est gere localement
cote application (SharedPreferences).

Lancement :
    python backend/api.py
"""

import os
import sys
import json
import uuid
from datetime import datetime, timezone

sys.path.append(
    os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
)

import cv2
import mediapipe as mp
import numpy as np
from flask import Flask, jsonify, request
from flask_cors import CORS

from core.measurement_service import calculer_mensurations

app = Flask(__name__)
# CORS ouvert : l'app (web ou mobile) doit pouvoir appeler cette API
# meme si elle tourne sur un port ou une adresse differente.
CORS(app)

mp_pose = mp.solutions.pose
DATA_FILE = os.environ.get(
    "MAREM_API_DATA_FILE",
    os.path.join(os.path.dirname(__file__), "admin_data.json"),
)
USER_ROLES = {"client", "tailleur", "admin"}

# Points du squelette utilises par le moteur de mensuration (core/)
TAILLEUR_LANDMARKS = {
    "LEFT_SHOULDER": mp_pose.PoseLandmark.LEFT_SHOULDER,
    "RIGHT_SHOULDER": mp_pose.PoseLandmark.RIGHT_SHOULDER,
    "LEFT_WRIST": mp_pose.PoseLandmark.LEFT_WRIST,
    "LEFT_HIP": mp_pose.PoseLandmark.LEFT_HIP,
    "RIGHT_HIP": mp_pose.PoseLandmark.RIGHT_HIP,
    "LEFT_ANKLE": mp_pose.PoseLandmark.LEFT_ANKLE,
}


def now_iso():
    return datetime.now(timezone.utc).isoformat()


def default_data():
    return {
        "users": [
            {
                "id": "admin",
                "firstName": "Super",
                "lastName": "Admin",
                "phone": "770000000",
                "password": "admin123",
                "role": "admin",
                "createdAt": now_iso(),
            }
        ],
        "measurements": [],
    }


def load_data():
    if not os.path.exists(DATA_FILE):
        data = default_data()
        save_data(data)
        return data

    with open(DATA_FILE, "r", encoding="utf-8") as file:
        data = json.load(file)

    data.setdefault("users", [])
    data.setdefault("measurements", [])
    if not any(user.get("role") == "admin" for user in data["users"]):
        data["users"].append(default_data()["users"][0])
        save_data(data)
    return data


def save_data(data):
    os.makedirs(os.path.dirname(DATA_FILE), exist_ok=True)
    with open(DATA_FILE, "w", encoding="utf-8") as file:
        json.dump(data, file, ensure_ascii=False, indent=2)


def public_user(user):
    return {key: value for key, value in user.items() if key != "password"}


def validate_user_payload(payload):
    first_name = str(payload.get("firstName", "")).strip()
    last_name = str(payload.get("lastName", "")).strip()
    phone = str(payload.get("phone", "")).strip()
    password = str(payload.get("password", ""))
    role = str(payload.get("role", "client")).strip()

    if not first_name or not last_name:
        return None, "Le prénom et le nom sont requis."
    if not phone.isdigit() or len(phone) != 9:
        return None, "Le téléphone doit contenir exactement 9 chiffres."
    if len(password) < 4:
        return None, "Le mot de passe doit contenir au moins 4 caractères."
    if role not in USER_ROLES:
        return None, "Rôle invalide."

    return {
        "firstName": first_name,
        "lastName": last_name,
        "phone": phone,
        "password": password,
        "role": role,
    }, None


def lire_image(file_storage):
    """Decode un fichier uploade en image OpenCV."""
    file_bytes = np.frombuffer(file_storage.read(), dtype=np.uint8)
    return cv2.imdecode(file_bytes, cv2.IMREAD_COLOR)


def detecter_points(image):
    """Detection de pose MediaPipe. Retourne les points en pixels ou None."""
    with mp_pose.Pose(static_image_mode=True) as pose:
        results = pose.process(cv2.cvtColor(image, cv2.COLOR_BGR2RGB))

    if not results.pose_landmarks:
        return None

    h, w, _ = image.shape
    points = {}
    for name, landmark_id in TAILLEUR_LANDMARKS.items():
        lm = results.pose_landmarks.landmark[landmark_id]
        points[name] = (int(lm.x * w), int(lm.y * h))
    return points


@app.get("/health")
def health():
    return jsonify({"status": "ok", "service": "marem-api"})


@app.get("/admin/users")
def admin_users():
    data = load_data()
    users = [
        public_user(user)
        for user in data["users"]
        if user.get("role") != "admin"
    ]
    return jsonify({"users": users})


@app.delete("/admin/users/<user_id>")
def admin_delete_user(user_id):
    data = load_data()
    before = len(data["users"])
    data["users"] = [
        user
        for user in data["users"]
        if not (str(user.get("id")) == str(user_id) and user.get("role") != "admin")
    ]

    if len(data["users"]) == before:
        return jsonify({"error": "Utilisateur introuvable."}), 404

    data["measurements"] = [
        measurement
        for measurement in data["measurements"]
        if str(measurement.get("clientId")) != str(user_id)
        and str(user_id) not in [str(value) for value in measurement.get("sharedWith", [])]
    ]
    save_data(data)
    return jsonify({"status": "deleted"})


@app.post("/auth/register")
def register():
    payload = request.get_json(silent=True) or {}
    user_fields, error = validate_user_payload(payload)
    if error:
        return jsonify({"error": error}), 400

    data = load_data()
    if any(user.get("phone") == user_fields["phone"] for user in data["users"]):
        return jsonify({"error": "Ce numéro de téléphone est déjà utilisé."}), 409

    user = {
        "id": str(uuid.uuid4()),
        **user_fields,
        "createdAt": now_iso(),
    }
    data["users"].append(user)
    save_data(data)
    return jsonify({"user": public_user(user)}), 201


@app.get("/measurements/client/<client_id>")
def measurements_for_client(client_id):
    data = load_data()
    measurements = [
        measurement
        for measurement in data["measurements"]
        if str(measurement.get("clientId")) == str(client_id)
    ]
    return jsonify({"measurements": measurements})


@app.get("/measurements/tailor/<tailor_id>")
def measurements_for_tailor(tailor_id):
    data = load_data()
    measurements = [
        measurement
        for measurement in data["measurements"]
        if str(tailor_id) in [str(value) for value in measurement.get("sharedWith", [])]
    ]
    return jsonify({"measurements": measurements})


@app.post("/analyze")
def analyze():
    photo_face = request.files.get("photo_face")
    photo_profil = request.files.get("photo_profil")
    taille_cm = request.form.get("taille_cm", type=float)

    if photo_face is None or photo_profil is None:
        return jsonify({"error": "Les deux photos (face et profil) sont requises."}), 400
    if taille_cm is None or not (100 <= taille_cm <= 230):
        return jsonify({"error": "Taille invalide (entre 100 et 230 cm)."}), 400

    image_face = lire_image(photo_face)
    if image_face is None:
        return jsonify({"error": "Photo de face illisible."}), 400

    points = detecter_points(image_face)
    if points is None:
        return jsonify({
            "error": "Aucune silhouette detectee sur la photo de face. "
                     "Prenez la photo en pied, corps entier visible, sur fond uni."
        }), 422

    mensurations = calculer_mensurations(points, taille_cm)
    if mensurations is None:
        return jsonify({
            "error": "Silhouette incomplete : certains points du corps "
                     "ne sont pas visibles sur la photo."
        }), 422

    return jsonify({
        "mensurations": {k: round(v, 1) for k, v in mensurations.items()},
        "taille_cm": taille_cm,
    })


if __name__ == "__main__":
    # 0.0.0.0 : accessible depuis un telephone sur le meme reseau, ou
    # depuis l'exterieur en production (Render fournit PORT).
    # En local, port 5001 par defaut (5000 est occupe par AirPlay sur macOS).
    port = int(os.environ.get("PORT", 5001))
    app.run(host="0.0.0.0", port=port, debug=False)
