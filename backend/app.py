import sys
import os

sys.path.append(
    os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
)

from database.db import create_table
from core.client_service import save_client
from core.measurement_service import calculer_mensurations
from core.pdf_service import generer_pdf_client

import streamlit as st
import cv2
import numpy as np
import mediapipe as mp

# ==============================
# CONFIG
# ==============================
st.set_page_config(
    page_title="Mensurations IA",
    page_icon="📐",
    layout="wide"
)

# ==============================
# STYLE
# ==============================
st.markdown("""
<style>

/* Background */
[data-testid="stAppViewContainer"] {
    background: linear-gradient(135deg, #5f0a87, #ff0080);
}

[data-testid="stHeader"] {
    background: transparent;
}

/* BIG BLOCK */
.big-block {
    background: linear-gradient(135deg, #6a11cb, #ff0080);
    padding: 100px;
    border-radius: 45px;
    text-align: center;
    color: white;
    box-shadow: 0 30px 80px rgba(0,0,0,0.4);
    margin-bottom: 50px;
}

.big-block h1 {
    font-size: 55px;
    letter-spacing: 3px;
}

/* INNER BLOCK */
.inner-block {
    background: linear-gradient(135deg, #6a11cb, #ff0080);
    padding: 60px;
    border-radius: 35px;
    text-align: center;
    color: white;
    margin-bottom: 40px;
}

/* Remove white input look */
div[data-baseweb="input"] > div {
    background: transparent !important;
    border: none !important;
}

input {
    background: transparent !important;
    color: white !important;
    border: none !important;
    text-align: center;
    font-size: 20px !important;
}

/* Buttons */
.stButton>button {
    background: linear-gradient(135deg, #6a11cb, #ff0080);
    color: white;
    border-radius: 30px;
    height: 55px;
    font-size: 18px;
    border: none;
}

</style>
""", unsafe_allow_html=True)

create_table()

# ==============================
# STATE
# ==============================
if "page" not in st.session_state:
    st.session_state.page = "home"

# ==============================
# HOME
# ==============================
if st.session_state.page == "home":

    st.markdown("""
    <div class="big-block">
        <h1>BIENVENUE</h1>
        <h3>Application intelligente de mensurations</h3>
    </div>
    """, unsafe_allow_html=True)

    # GRAND BLOC TELECHARGEMENT
    if st.button("TELECHARGEMENT", use_container_width=True):
        st.session_state.page = "upload"


# ==============================
# UPLOAD PAGE
# ==============================
elif st.session_state.page == "upload":

    mp_pose = mp.solutions.pose
    pose = mp_pose.Pose(static_image_mode=True)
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
        return cv2.imdecode(file_bytes, cv2.IMREAD_COLOR)

    # BLOCS PHOTOS
    col1, col2 = st.columns(2)

    with col1:
        st.markdown('<div class="inner-block"><h2>PHOTO FACE</h2></div>', unsafe_allow_html=True)
        photo_face = st.file_uploader("", type=["jpg", "png"], key="face")

    with col2:
        st.markdown('<div class="inner-block"><h2>PHOTO PROFIL</h2></div>', unsafe_allow_html=True)
        photo_profil = st.file_uploader("", type=["jpg", "png"], key="profil")

    # BLOCS INFOS
    col3, col4 = st.columns(2)

    with col3:
        st.markdown('<div class="inner-block"><h2>NOM CLIENT</h2></div>', unsafe_allow_html=True)
        nom_client = st.text_input("", key="nom")

    with col4:
        st.markdown('<div class="inner-block"><h2>TAILLE (CM)</h2></div>', unsafe_allow_html=True)
        taille_cm = st.number_input("", 100, 250, 165, key="taille")

    # RETOUR
    if st.button("RETOUR"):
        st.session_state.page = "home"

    # ================= ANALYSE =================
    if photo_face and photo_profil:

        image_face = lire_image_streamlit(photo_face)
        image_face_rgb = cv2.cvtColor(image_face, cv2.COLOR_BGR2RGB)
        results = pose.process(image_face_rgb)

        if results.pose_landmarks:

            mp_draw.draw_landmarks(
                image_face,
                results.pose_landmarks,
                mp_pose.POSE_CONNECTIONS
            )

            st.image(image_face, channels="BGR")

            h, w, _ = image_face.shape
            points_face = {}

            for name, landmark_id in TAILLEUR_LANDMARKS.items():
                lm = results.pose_landmarks.landmark[landmark_id]
                points_face[name] = (int(lm.x * w), int(lm.y * h))

            mensurations = calculer_mensurations(points_face, taille_cm)

            if mensurations:

                st.subheader("RESULTATS")

                colA, colB, colC = st.columns(3)
                colA.metric("Épaules", f"{mensurations['epaules']:.1f} cm")
                colB.metric("Hanches", f"{mensurations['hanches']:.1f} cm")
                colC.metric("Taille", f"{mensurations['taille']:.1f} cm")

                colD, colE, colF = st.columns(3)
                colD.metric("Ventre", f"{mensurations['ventre']:.1f} cm")
                colE.metric("Bras", f"{mensurations['bras']:.1f} cm")
                colF.metric("Jambe", f"{mensurations['jambe']:.1f} cm")

                # BOUTONS ACTION
                colX, colY = st.columns(2)

                with colX:
                    if st.button("ENREGISTRER CLIENT"):
                        save_client(nom_client, taille_cm, mensurations)
                        st.success("Client enregistré avec succès")

                with colY:
                    if st.button("GENERER PDF"):
                        chemin_pdf = generer_pdf_client(nom_client, mensurations)
                        with open(chemin_pdf, "rb") as f:
                            st.download_button(
                                "TELECHARGER PDF",
                                data=f,
                                file_name=os.path.basename(chemin_pdf),
                                mime="application/pdf"
                            )