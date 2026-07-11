"""
Gestion des utilisateurs (clients, tailleurs, admin) en base partagee.
Le telephone est l'identifiant de connexion, obligatoire pour tous.
"""

from database.db import get_connection

ROLE_CLIENT = "client"
ROLE_TAILLEUR = "tailleur"
ROLE_ADMIN = "admin"


def find_by_phone(phone):
    conn = get_connection()
    cursor = conn.cursor()
    cursor.execute("SELECT * FROM users WHERE phone = %s", (phone,))
    user = cursor.fetchone()
    cursor.close()
    conn.close()
    return user


def find_by_id(user_id):
    conn = get_connection()
    cursor = conn.cursor()
    cursor.execute("SELECT * FROM users WHERE id = %s", (user_id,))
    user = cursor.fetchone()
    cursor.close()
    conn.close()
    return user


def create_user(first_name, last_name, phone, password, role):
    conn = get_connection()
    cursor = conn.cursor()
    cursor.execute("""
        INSERT INTO users (first_name, last_name, phone, password, role)
        VALUES (%s, %s, %s, %s, %s)
        RETURNING *
    """, (first_name, last_name, phone, password, role))
    user = cursor.fetchone()
    conn.commit()
    cursor.close()
    conn.close()
    return user


def search_tailors(query, limit=10):
    """Suggestions de tailleurs par prefixe de telephone ou par nom,
    utilisees pour l'autocompletion pendant la saisie du client."""
    conn = get_connection()
    cursor = conn.cursor()
    like_pattern = f"{query}%"
    cursor.execute("""
        SELECT id, first_name, last_name, phone, role
        FROM users
        WHERE role = %s
          AND (phone LIKE %s OR (first_name || ' ' || last_name) ILIKE %s)
        ORDER BY phone
        LIMIT %s
    """, (ROLE_TAILLEUR, like_pattern, f"%{query}%", limit))
    tailors = cursor.fetchall()
    cursor.close()
    conn.close()
    return tailors


def list_users(exclude_role=ROLE_ADMIN):
    conn = get_connection()
    cursor = conn.cursor()
    cursor.execute(
        "SELECT * FROM users WHERE role != %s ORDER BY created_at DESC",
        (exclude_role,),
    )
    users = cursor.fetchall()
    cursor.close()
    conn.close()
    return users


def delete_user(user_id):
    conn = get_connection()
    cursor = conn.cursor()
    cursor.execute("DELETE FROM users WHERE id = %s", (user_id,))
    conn.commit()
    cursor.close()
    conn.close()


def ensure_default_admin():
    """Cree le compte admin par defaut s'il n'existe pas encore
    (telephone 770000000 / mot de passe admin123, pour la soutenance)."""
    if find_by_phone("770000000") is None:
        create_user("Super", "Admin", "770000000", "admin123", ROLE_ADMIN)
