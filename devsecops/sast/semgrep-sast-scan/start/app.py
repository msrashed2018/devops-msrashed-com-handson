"""checkout-api: order search + host diagnostics endpoints.

This is the "before" state: it works, and it ships with two of the OWASP
Top 10's most common, most damaging injection patterns (A03:2021). See
QUESTION.md for the exercise.
"""

import os
import sqlite3

from flask import Flask, jsonify, request

app = Flask(__name__)
DB_PATH = "/tmp/checkout-api.db"


def init_db():
    conn = sqlite3.connect(DB_PATH)
    conn.execute(
        "CREATE TABLE IF NOT EXISTS orders (id INTEGER PRIMARY KEY, customer_email TEXT, status TEXT)"
    )
    conn.execute(
        "INSERT OR IGNORE INTO orders (id, customer_email, status) VALUES "
        "(1, 'alice@example.com', 'shipped'), (2, 'bob@example.com', 'pending')"
    )
    conn.commit()
    conn.close()


@app.get("/healthz")
def healthz():
    return {"status": "ok"}


@app.get("/orders/search")
def search_orders():
    """Search orders by customer email.

    VULNERABLE: user input is concatenated directly into the SQL string
    instead of using a parameterized query — classic SQL injection
    (OWASP A03:2021 Injection). A request like
    /orders/search?email=' OR '1'='1 returns every order in the table.
    """
    email = request.args.get("email", "")
    conn = sqlite3.connect(DB_PATH)
    query = "SELECT id, customer_email, status FROM orders WHERE customer_email = '" + email + "'"
    rows = conn.execute(query).fetchall()
    conn.close()
    return jsonify(rows)


@app.get("/diagnostics/ping")
def diagnostics_ping():
    """Ping a host for on-call diagnostics.

    VULNERABLE: the host parameter is passed straight into a shell command
    (OWASP A03:2021 Injection — OS command injection). A request like
    /diagnostics/ping?host=example.com;cat%20/etc/passwd runs an arbitrary
    second command.
    """
    host = request.args.get("host", "localhost")
    result = os.popen(f"ping -c 1 {host}").read()
    return {"output": result}


if __name__ == "__main__":
    init_db()
    app.run(port=8080)
