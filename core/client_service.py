from database.db import get_connection


def save_client(nom, taille, mensurations):

    conn = get_connection()
    cursor = conn.cursor()

    cursor.execute("""
        INSERT INTO client (
            nom,
            taille,
            epaules,
            hanches,
            fesses,
            tour_taille,
            ventre,
            bras,
            jambe
        )
        VALUES (%s, %s, %s, %s, %s, %s, %s, %s, %s)
    """, (
        nom,
        taille,
        mensurations["epaules"],
        mensurations["hanches"],
        mensurations["fesses"],
        mensurations["taille"],
        mensurations["ventre"],
        mensurations["bras"],
        mensurations["jambe"]
    ))

    conn.commit()
    conn.close()


def get_all_clients():
    conn = get_connection()
    cursor = conn.cursor()

    cursor.execute("""
        SELECT *
        FROM client
        ORDER BY id DESC
    """)

    data = cursor.fetchall()

    conn.close()
    return data
