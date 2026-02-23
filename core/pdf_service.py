from reportlab.lib.pagesizes import A4
from reportlab.pdfgen import canvas
import os
from datetime import datetime


def generer_pdf_client(nom_client, mensurations):

    # Créer dossier exports si existe pas
    os.makedirs("exports", exist_ok=True)

    # Nom fichier
    date_str = datetime.now().strftime("%Y%m%d_%H%M%S")
    filename = f"exports/mensurations_{nom_client}_{date_str}.pdf"

    c = canvas.Canvas(filename, pagesize=A4)

    # ======================
    # TITRE
    # ======================
    c.setFont("Helvetica-Bold", 18)
    c.drawString(180, 800, "FICHE MENSURATIONS CLIENT")

    # ======================
    # INFOS CLIENT
    # ======================
    c.setFont("Helvetica", 12)
    c.drawString(50, 760, f"Client : {nom_client}")
    c.drawString(50, 740, f"Date : {datetime.now().strftime('%d/%m/%Y')}")

    # ======================
    # MENSURATIONS
    # ======================
    y = 700

    for key, value in mensurations.items():
        texte = f"{key.capitalize()} : {value:.1f} cm"
        c.drawString(50, y, texte)
        y -= 25

    c.save()

    return filename
