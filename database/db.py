"""
Acces PostgreSQL local (utilisateurs, mesures, partage tailleur).
Prevu pour tourner entierement sur la machine de demonstration, sans
aucun service en ligne.

Parametres de connexion lus depuis des variables d'environnement, avec
des valeurs par defaut adaptees a une installation locale standard :
  DB_HOST     (defaut: localhost)
  DB_PORT     (defaut: 5432)
  DB_NAME     (defaut: marem)
  DB_USER     (defaut: postgres)
  DB_PASSWORD (defaut: postgres)

Alternative : definir DATABASE_URL (postgresql://user:pass@host:port/db)
qui prend le pas sur les variables individuelles si presente.
"""

import os

import psycopg2
import psycopg2.extras


def get_connection():
    url = os.environ.get("DATABASE_URL")
    if url:
        return psycopg2.connect(url, cursor_factory=psycopg2.extras.RealDictCursor)

    return psycopg2.connect(
        host=os.environ.get("DB_HOST", "localhost"),
        port=os.environ.get("DB_PORT", "5432"),
        dbname=os.environ.get("DB_NAME", "marem"),
        user=os.environ.get("DB_USER", "postgres"),
        password=os.environ.get("DB_PASSWORD", "postgres"),
        cursor_factory=psycopg2.extras.RealDictCursor,
    )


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
