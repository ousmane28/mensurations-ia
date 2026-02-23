import sys
import os

sys.path.append(
    os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
)

from database.db import create_table
from core.client_service import save_client, get_all_clients
from core.measurement_service import calculer_mensurations
from core.pdf_service import generer_pdf_client

import streamlit as st
import cv2
import numpy as np
import mediapipe as mp

# ==============================
# CONFIG STREAMLIT
# ==============================
st.set_page_config(
    page_title="Mensurations IA",
    page_icon="📊",
    layout="wide"
)

# ==============================
# STYLE DASHBOARD ANALYTIQUE
# ==============================
st.markdown("""
<style>

/* Background général */
.main {
    background-color: #F4F6F9;
}

/* Sidebar */
section[data-testid="stSidebar"] {
    background-color: #E9ECEF;
}

/* Titres */
h1 {
    color: #1f4e79;
    font-weight: 700;
}

h2, h3 {
    color: #2E4053;
}

/* Cards KPI */
.stMetric {
    background-color: white;
    padding: 20px;
    border-radius: 10px;
    box-shadow: 0px 2px 8px rgba(0,0,0,0.08);
}

/* Boutons */
.stButton > button {
    background-color: #1f4e79;
    color: white;
    border-radius: 8px;
    height: 40px;
    font-weight: 500;
}

/* Inputs */
.stTextInput input,
.stNumberInput input {
    border-radius: 8px;
}

/* Séparateur */
hr {
    border: 1px solid #D6DBDF;
}

</style>
""", unsafe_allow_html=True)

# ==============================
# CREATE TABLE
# ==============================
create_table()

# ==============================
# SIDEBAR STYLE ANALYTIQUE
# ==============================
with st.sidebar:
    st.markdown("## 📊 Dashboard Mensurations")
    st.markdown("---")

    menu = st.radio(
        "Navigation",
        ["🏠 Tableau de Bord", "📏 Analyse Mensuration", "👤 Clients"]
    )

    st.markdown("---")
    st.caption("Application d'analyse et gestion des mensurations")

# ==============================
# 🏠 TABLEAU DE BORD
# ==============================
if menu == "🏠 Tableau de Bord":

    st.markdown("# 📊 Tableau de Bord des Mensurations")
    st.markdown("Analyse complète et interactive des données clients")
    st.markdown("---")

    col1, col2, col3, col4 = st.columns(4)

    with col1:
        st.metric("Clients Totaux", "120")

    with col2:
        st.metric("Mesures Aujourd'hui", "18")

    with col3:
        st.metric("Précision IA", "95%")

    with col4:
        st.metric("Anomalies détectées", "2")

    st.markdown("---")
    st.subheader("📈 Statistiques générales")

    st.info("Les visualisations analytiques seront affichées ici.")

# ==============================
# INITIALISATION MEDIAPIPE
# ==============================
mp_pose = mp.solutions.pose
pose = mp_pose.Pose(static_image_mode=True, min_detection_confidence=0.5)
mp_draw = mp.solutions.drawing_utils

TAILLEUR_LANDMARKS = {
    "LEFT_SHOULDER": mp_pose.PoseLandmark.LEFT_SHOULDER,
    "RIGHT_SHOULDER": mp_pose.PoseLandmark.RIGHT_SHOULDER,
    "LEFT_WRIST": mp_pose.PoseLandmark.LEFT_WRIST,
    "LEFT_HIP": mp_pose.PoseLandmark.LEFT_HIP,
    "RIGHT_HIP": mp_pose.PoseLandmark.RIGHT_HIP,
    "LEFT_ANKLE": mp_pose.PoseLandmark.LEFT_ANKLE
}

def lire_image_streamlit(file):
    file_bytes = np.asarray(bytearray(file.read()), dtype=np.uint8)
    image = cv2.imdecode(file_bytes, cv2.IMREAD_COLOR)
    return image

# ==============================
# 📏 ANALYSE MENSURATION
# ==============================
if menu == "📏 Analyse Mensuration":

    st.markdown("# 📏 Analyse des Mensurations")
    st.markdown("---")

    photo_face = st.file_uploader("Photo de face", type=["jpg", "png"])
    photo_profil = st.file_uploader("Photo de profil", type=["jpg", "png"])

    taille_cm = st.number_input("Taille réelle (cm)", 100, 250, 165)
    nom_client = st.text_input("Nom du client")

    if photo_face and photo_profil:

        image_face = lire_image_streamlit(photo_face)
        image_face_rgb = cv2.cvtColor(image_face, cv2.COLOR_BGR2RGB)
        results_face = pose.process(image_face_rgb)

        if results_face.pose_landmarks:

            st.success("Pose détectée avec succès")

            mp_draw.draw_landmarks(
                image_face,
                results_face.pose_landmarks,
                mp_pose.POSE_CONNECTIONS
            )

            st.image(image_face, channels="BGR")

            h, w, _ = image_face.shape
            points_face = {}

            for name, landmark_id in TAILLEUR_LANDMARKS.items():
                lm = results_face.pose_landmarks.landmark[landmark_id]
                points_face[name] = (int(lm.x * w), int(lm.y * h))

            mensurations = calculer_mensurations(points_face, taille_cm)

            if mensurations:

                st.markdown("## 📊 Résultats d'Analyse")

                col1, col2, col3 = st.columns(3)
                col1.metric("Épaules", f"{mensurations['epaules']:.1f} cm")
                col2.metric("Hanches", f"{mensurations['hanches']:.1f} cm")
                col3.metric("Taille", f"{mensurations['taille']:.1f} cm")

                col4, col5, col6 = st.columns(3)
                col4.metric("Ventre", f"{mensurations['ventre']:.1f} cm")
                col5.metric("Bras", f"{mensurations['bras']:.1f} cm")
                col6.metric("Jambe", f"{mensurations['jambe']:.1f} cm")

                st.markdown("---")

                colA, colB = st.columns(2)

                with colA:
                    if st.button("Enregistrer"):
                        save_client(nom_client, taille_cm, mensurations)
                        st.success("Client enregistré")

                with colB:
                    if st.button("Générer PDF"):
                        chemin_pdf = generer_pdf_client(nom_client, mensurations)
                        with open(chemin_pdf, "rb") as f:
                            st.download_button(
                                "Télécharger PDF",
                                data=f,
                                file_name=os.path.basename(chemin_pdf),
                                mime="application/pdf"
                            )

# ==============================
# 👤 CLIENTS
# ==============================
if menu == "👤 Clients":

    st.markdown("# 👤 Liste des Clients")
    st.markdown("---")

    if st.button("Afficher les clients"):

        clients = get_all_clients()

        if clients:
            st.dataframe(clients, use_container_width=True)
        else:
            st.info("Aucun client enregistré")