"""
Acces PostgreSQL partage (utilisateurs, mesures, partage tailleur).
L'URL de connexion vient de la variable d'environnement DATABASE_URL,
fournie automatiquement par Render quand la base est liee au service.
En local, definir DATABASE_URL avant de lancer le backend, sinon les
fonctions ci-dessous levent une erreur explicite.
"""

import os

import psycopg2
import psycopg2.extras


def get_connection():
    url = os.environ.get("DATABASE_URL")
    if not url:
        raise RuntimeError(
            "DATABASE_URL n'est pas definie. Sur Render, liez le service "
            "a la base PostgreSQL (elle injecte automatiquement cette "
            "variable). En local, exportez-la avant de lancer l'API."
        )
    return psycopg2.connect(url, cursor_factory=psycopg2.extras.RealDictCursor)


def create_tables():
    conn = get_connection()
    cursor = conn.cursor()

    cursor.execute("""
    CREATE TABLE IF NOT EXISTS users (
        id SERIAL PRIMARY KEY,
        first_name VARCHAR(100) NOT NULL,
        last_name VARCHAR(100) NOT NULL,
        phone VARCHAR(9) UNIQUE NOT NULL,
        password VARCHAR(255) NOT NULL,
        role VARCHAR(20) NOT NULL,
        created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
    )
    """)

    cursor.execute("""
    CREATE TABLE IF NOT EXISTS measurements (
        id SERIAL PRIMARY KEY,
        client_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
        height_cm FLOAT NOT NULL,
        values_json JSONB NOT NULL,
        created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
    )
    """)

    cursor.execute("""
    CREATE TABLE IF NOT EXISTS measurement_shares (
        measurement_id INTEGER NOT NULL REFERENCES measurements(id) ON DELETE CASCADE,
        tailor_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
        shared_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
        PRIMARY KEY (measurement_id, tailor_id)
    )
    """)

    conn.commit()
    cursor.close()
    conn.close()
