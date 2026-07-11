"""
API HTTP de Marem.
Expose le moteur de mensuration existant (MediaPipe + core/) et la
gestion des comptes/mesures a l'application Flutter, via une base
PostgreSQL locale (voir database/db.py).

Lancement :
    python backend/api.py
"""

import os
import re
import sys

sys.path.append(
    os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
)

import cv2
import mediapipe as mp
import numpy as np
from flask import Flask, jsonify, request
from flask_cors import CORS

from core import client_service, user_service
from core.measurement_service import calculer_mensurations
from database.db import create_tables

app = Flask(__name__)
# CORS ouvert : l'app (web ou mobile) doit pouvoir appeler cette API
# meme si elle tourne sur un port ou une adresse differente.
CORS(app)

PHONE_RE = re.compile(r"^\d{9}$")


def _user_public(user):
    """Retire le mot de passe avant de renvoyer un utilisateur au client."""
    return {
        "id": user["id"],
        "firstName": user["first_name"],
        "lastName": user["last_name"],
        "phone": user["phone"],
        "role": user["role"],
    }


def _measurement_public(row, shared_with=None):
    return {
        "id": row["id"],
        "clientId": row["client_id"],
        "heightCm": row["height_cm"],
        "values": row["values_json"],
        "createdAt": row["created_at"].isoformat(),
        "sharedWith": shared_with or [],
    }


def _init_schema():
    """Cree les tables si besoin et le compte admin par defaut.
    Appele une seule fois au demarrage du process."""
    try:
        create_tables()
        user_service.ensure_default_admin()
    except Exception as e:
        print(
            "Base de donnees indisponible au demarrage :", e,
            "\nVerifiez que PostgreSQL tourne localement et que les "
            "variables DB_HOST/DB_NAME/DB_USER/DB_PASSWORD (ou "
            "DATABASE_URL) sont correctes.",
        )


_init_schema()

mp_pose = mp.solutions.pose

# Points du squelette utilises par le moteur de mensuration (core/)
TAILLEUR_LANDMARKS = {
    "LEFT_SHOULDER": mp_pose.PoseLandmark.LEFT_SHOULDER,
    "RIGHT_SHOULDER": mp_pose.PoseLandmark.RIGHT_SHOULDER,
    "LEFT_WRIST": mp_pose.PoseLandmark.LEFT_WRIST,
    "LEFT_HIP": mp_pose.PoseLandmark.LEFT_HIP,
    "RIGHT_HIP": mp_pose.PoseLandmark.RIGHT_HIP,
    "LEFT_ANKLE": mp_pose.PoseLandmark.LEFT_ANKLE,
}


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


# ==============================
# AUTHENTIFICATION
# ==============================

@app.post("/auth/register")
def register():
    data = request.get_json(silent=True) or {}
    first_name = (data.get("firstName") or "").strip()
    last_name = (data.get("lastName") or "").strip()
    phone = (data.get("phone") or "").strip()
    password = data.get("password") or ""
    role = data.get("role") or ""

    if not first_name or not last_name:
        return jsonify({"error": "Prenom et nom sont requis."}), 400
    if not PHONE_RE.match(phone):
        return jsonify({"error": "Le numero doit contenir exactement 9 chiffres."}), 400
    if len(password) < 4:
        return jsonify({"error": "Mot de passe trop court (4 caracteres minimum)."}), 400
    if role not in (user_service.ROLE_CLIENT, user_service.ROLE_TAILLEUR):
        return jsonify({"error": "Role invalide."}), 400
    if user_service.find_by_phone(phone) is not None:
        return jsonify({"error": "Ce numero de telephone est deja utilise."}), 409

    user = user_service.create_user(first_name, last_name, phone, password, role)
    return jsonify({"user": _user_public(user)}), 201


@app.post("/auth/login")
def login():
    data = request.get_json(silent=True) or {}
    phone = (data.get("phone") or "").strip()
    password = data.get("password") or ""

    user = user_service.find_by_phone(phone)
    if user is None or user["password"] != password:
        return jsonify({"error": "Telephone ou mot de passe incorrect."}), 401

    return jsonify({"user": _user_public(user)})


# ==============================
# TAILLEURS
# ==============================

@app.get("/tailors/search")
def search_tailors():
    query = (request.args.get("q") or "").strip()
    if not query:
        return jsonify({"tailors": []})
    tailors = user_service.search_tailors(query)
    return jsonify({"tailors": [_user_public(t) for t in tailors]})


# ==============================
# MESURES
# ==============================

@app.get("/measurements/client/<int:client_id>")
def list_client_measurements(client_id):
    rows = client_service.measurements_for_client(client_id)
    return jsonify({"measurements": [_measurement_public(r) for r in rows]})


@app.get("/measurements/tailor/<int:tailor_id>")
def list_tailor_measurements(tailor_id):
    rows = client_service.measurements_for_tailor(tailor_id)
    result = []
    for r in rows:
        item = _measurement_public(r)
        item["clientName"] = f"{r['first_name']} {r['last_name']}"
        item["clientPhone"] = r["client_phone"]
        result.append(item)
    return jsonify({"measurements": result})


@app.post("/measurements/<int:measurement_id>/share")
def share_measurement(measurement_id):
    data = request.get_json(silent=True) or {}
    tailor_id = data.get("tailorId")

    if client_service.get_measurement(measurement_id) is None:
        return jsonify({"error": "Mesure introuvable."}), 404
    tailor = user_service.find_by_id(tailor_id) if tailor_id else None
    if tailor is None or tailor["role"] != user_service.ROLE_TAILLEUR:
        return jsonify({"error": "Tailleur introuvable."}), 404

    client_service.share_with_tailor(measurement_id, tailor_id)
    return jsonify({"status": "ok"})


# ==============================
# ADMIN
# ==============================

@app.get("/admin/users")
def admin_list_users():
    users = user_service.list_users()
    return jsonify({"users": [_user_public(u) for u in users]})


@app.delete("/admin/users/<int:user_id>")
def admin_delete_user(user_id):
    user_service.delete_user(user_id)
    return jsonify({"status": "ok"})


# ==============================
# ANALYSE (moteur reel MediaPipe)
# ==============================

@app.post("/analyze")
def analyze():
    photo_face = request.files.get("photo_face")
    photo_profil = request.files.get("photo_profil")
    taille_cm = request.form.get("taille_cm", type=float)
    client_id = request.form.get("client_id", type=int)

    if photo_face is None or photo_profil is None:
        return jsonify({"error": "Les deux photos (face et profil) sont requises."}), 400
    if taille_cm is None or not (100 <= taille_cm <= 230):
        return jsonify({"error": "Taille invalide (entre 100 et 230 cm)."}), 400
    if client_id is None:
        return jsonify({"error": "client_id est requis."}), 400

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

    mensurations = {k: round(v, 1) for k, v in mensurations.items()}
    measurement = client_service.save_measurement(client_id, taille_cm, mensurations)

    return jsonify({
        "measurement": _measurement_public(measurement),
        "mensurations": mensurations,
        "taille_cm": taille_cm,
    })


if __name__ == "__main__":
    # 0.0.0.0 : accessible depuis un telephone sur le meme reseau Wi-Fi
    # que la machine qui heberge l'API. Port 5001 par defaut (5000 est
    # occupe par AirPlay sur macOS).
    port = int(os.environ.get("PORT", 5001))
    app.run(host="0.0.0.0", port=port, debug=False)
