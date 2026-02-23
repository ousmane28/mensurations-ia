"""
SERVICE DE MESURATION
Orchestre tous les calculs de mensurations
"""

from core.measurements_advanced import (
    calcul_epaules,
    calcul_hanches,
    calcul_fesses,
    calcul_taille,
    calcul_ventre,
    calcul_bras,
    calcul_jambe,
    distance
)


def calculer_mensurations(points, taille_cm):

    try:
        # =========================
        # Vérification points essentiels
        # =========================
        required_points = [
            "LEFT_SHOULDER",
            "RIGHT_SHOULDER",
            "LEFT_HIP",
            "RIGHT_HIP",
            "LEFT_ANKLE",
            "LEFT_WRIST"
        ]

        for p in required_points:
            if p not in points:
                return None

        # =========================
        # Hauteur corps
        # =========================
        hauteur_px = distance(
            points["LEFT_SHOULDER"],
            points["LEFT_ANKLE"]
        )

        if hauteur_px == 0:
            return None

        # =========================
        # Calculs
        # =========================
        epaules = calcul_epaules(points, hauteur_px, taille_cm)
        hanches = calcul_hanches(points, hauteur_px, taille_cm)
        fesses = calcul_fesses(hanches)
        taille = calcul_taille(hanches)
        ventre = calcul_ventre(taille)
        bras = calcul_bras(points, hauteur_px, taille_cm)
        jambe = calcul_jambe(points, hauteur_px, taille_cm)

        return {
            "epaules": epaules,
            "hanches": hanches,
            "fesses": fesses,
            "taille": taille,
            "ventre": ventre,
            "bras": bras,
            "jambe": jambe
        }

    except Exception as e:
        print("Erreur calcul mensurations :", e)
        return None
