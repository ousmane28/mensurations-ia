import psycopg2


def get_connection():
    conn = psycopg2.connect(
        host="localhost",
        database="mesuration",
        user="postgres",
        password="mareme28@"   # ton mot de passe
    )
    return conn


def create_table():
    conn = get_connection()
    cursor = conn.cursor()

    cursor.execute("""
    CREATE TABLE IF NOT EXISTS client (
        id SERIAL PRIMARY KEY,
        nom VARCHAR(100),
        taille FLOAT,
        epaules FLOAT,
        hanches FLOAT,
        fesses FLOAT,
        tour_taille FLOAT,
        ventre FLOAT,
        bras FLOAT,
        jambe FLOAT,
        date_creation TIMESTAMP DEFAULT CURRENT_TIMESTAMP
    )
    """)

    conn.commit()
    conn.close()
