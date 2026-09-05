"""checkout-notifier: reads order status from Postgres.

This is the "before" state: it works, but every instance of this app —
today, and forever, until someone manually rotates it — uses the exact same
static database user and password. See QUESTION.md.
"""

import psycopg2
from flask import Flask, jsonify

app = Flask(__name__)

# STATIC credential: one shared username/password, hardcoded here, used by
# every instance of this app indefinitely. If this leaks, it's valid until
# someone notices and manually rotates it — and every instance's database
# activity is indistinguishable from every other instance's.
DB_CONFIG = {
    "host": "localhost",
    "port": 5432,
    "dbname": "checkout",
    "user": "checkout_app",
    "password": "checkout_app_static_password",
}


@app.get("/healthz")
def healthz():
    return {"status": "ok"}


@app.get("/orders/<order_id>")
def get_order(order_id: str):
    conn = psycopg2.connect(**DB_CONFIG)
    cur = conn.cursor()
    cur.execute("SELECT id, customer_email, status FROM orders WHERE id = %s", (order_id,))
    row = cur.fetchone()
    conn.close()
    if not row:
        return {"error": "not found"}, 404
    return jsonify({"id": row[0], "customer_email": row[1], "status": row[2]})


if __name__ == "__main__":
    app.run(port=8080)
