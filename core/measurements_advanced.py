"""
MEASUREMENTS ADVANCED
Calculs avancés pour mensurations tailleur réalistes
"""

import math


# ======================================================
# FONCTION DISTANCE
# ======================================================
def distance(p1, p2):
    return math.sqrt(
        (p1[0] - p2[0]) ** 2 +
        (p1[1] - p2[1]) ** 2
    )


# ======================================================
# CONVERSION PIXEL → CM
# ======================================================
def pixel_to_cm(distance_px, hauteur_px, taille_cm):
    if hauteur_px == 0:
        return 0
    return (distance_px / hauteur_px) * taille_cm


# ======================================================
# CALCUL LARGEUR EPAULES
# ======================================================
def calcul_epaules(points, hauteur_px, taille_cm):

    largeur_px = distance(
        points["LEFT_SHOULDER"],
        points["RIGHT_SHOULDER"]
    )

    return pixel_to_cm(largeur_px, hauteur_px, taille_cm)


# ======================================================
# CALCUL HANCHES
# ======================================================
def calcul_hanches(points, hauteur_px, taille_cm):

    largeur_px = distance(
        points["LEFT_HIP"],
        points["RIGHT_HIP"]
    )

    return pixel_to_cm(largeur_px, hauteur_px, taille_cm)


# ======================================================
# CALCUL FESSES (plus large que hanches)
# ======================================================
def calcul_fesses(hanches_cm):

    # Ajustement morphologique moyen
    return hanches_cm * 1.08


# ======================================================
# CALCUL TAILLE
# ======================================================
def calcul_taille(hanches_cm):

    # La taille est plus petite que hanches
    return hanches_cm * 0.75


# ======================================================
# CALCUL VENTRE
# ======================================================
def calcul_ventre(taille_cm):

    # Le ventre légèrement plus grand que taille
    return taille_cm * 1.05


# ======================================================
# LONGUEUR BRAS
# ======================================================
def calcul_bras(points, hauteur_px, taille_cm):

    bras_px = distance(
        points["LEFT_SHOULDER"],
        points["LEFT_WRIST"]
    )

    return pixel_to_cm(bras_px, hauteur_px, taille_cm)


# ======================================================
# LONGUEUR JAMBE
# ======================================================
def calcul_jambe(points, hauteur_px, taille_cm):

    jambe_px = distance(
        points["LEFT_HIP"],
        points["LEFT_ANKLE"]
    )

    return pixel_to_cm(jambe_px, hauteur_px, taille_cm)
