"""
API HTTP de Marem.
Expose le moteur de mensuration existant (MediaPipe + core/) a
l'application mobile Flutter.

Lancement :
    python backend/api.py
"""

import os
import sys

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
# CORS ouvert : l'app web (domaine Vercel/Netlify) doit pouvoir appeler
# cette API hebergee sur un domaine different (Render).
CORS(app)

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


@app.post("/analyze")
def analyze():
    photo_face = request.files.get("photo_face")
    photo_profil = request.files.get("photo_profil")
    taille_cm = request.form.get("taille_cm", type=float)
    nom_client = request.form.get("nom_client", "")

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

    # Sauvegarde PostgreSQL (optionnelle : ignoree si la base est absente)
    try:
        from database.db import create_table
        from core.client_service import save_client
        create_table()
        save_client(nom_client, taille_cm, mensurations)
    except Exception as e:
        print("Sauvegarde PostgreSQL ignoree :", e)

    return jsonify({
        "mensurations": {k: round(v, 1) for k, v in mensurations.items()},
        "taille_cm": taille_cm,
        "client": nom_client,
    })


if __name__ == "__main__":
    # 0.0.0.0 : accessible depuis un telephone sur le meme reseau, ou
    # depuis l'exterieur en production (Render fournit PORT).
    # En local, port 5001 par defaut (5000 est occupe par AirPlay sur macOS).
    port = int(os.environ.get("PORT", 5001))
    app.run(host="0.0.0.0", port=port, debug=False)
