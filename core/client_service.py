"""
Gestion des mesures : creation, historique client, mesures recues par
un tailleur, partage d'une mesure vers un tailleur.
"""

import json

from database.db import get_connection


def save_measurement(client_id, height_cm, values):
    conn = get_connection()
    cursor = conn.cursor()
    cursor.execute("""
        INSERT INTO measurements (client_id, height_cm, values_json)
        VALUES (%s, %s, %s)
        RETURNING *
    """, (client_id, height_cm, json.dumps(values)))
    measurement = cursor.fetchone()
    conn.commit()
    cursor.close()
    conn.close()
    return measurement


def measurements_for_client(client_id):
    conn = get_connection()
    cursor = conn.cursor()
    cursor.execute("""
        SELECT *
        FROM measurements
        WHERE client_id = %s
        ORDER BY created_at DESC
    """, (client_id,))
    rows = cursor.fetchall()
    cursor.close()
    conn.close()
    return rows


def measurements_for_tailor(tailor_id):
    conn = get_connection()
    cursor = conn.cursor()
    cursor.execute("""
        SELECT m.*, u.first_name, u.last_name, u.phone AS client_phone
        FROM measurements m
        JOIN measurement_shares s ON s.measurement_id = m.id
        JOIN users u ON u.id = m.client_id
        WHERE s.tailor_id = %s
        ORDER BY m.created_at DESC
    """, (tailor_id,))
    rows = cursor.fetchall()
    cursor.close()
    conn.close()
    return rows


def share_with_tailor(measurement_id, tailor_id):
    conn = get_connection()
    cursor = conn.cursor()
    cursor.execute("""
        INSERT INTO measurement_shares (measurement_id, tailor_id)
        VALUES (%s, %s)
        ON CONFLICT DO NOTHING
    """, (measurement_id, tailor_id))
    conn.commit()
    cursor.close()
    conn.close()


def get_measurement(measurement_id):
    conn = get_connection()
    cursor = conn.cursor()
    cursor.execute("SELECT * FROM measurements WHERE id = %s", (measurement_id,))
    row = cursor.fetchone()
    cursor.close()
    conn.close()
    return row
