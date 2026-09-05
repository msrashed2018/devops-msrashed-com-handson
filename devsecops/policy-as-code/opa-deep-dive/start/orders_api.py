"""orders-api: a tiny internal service managing order records.

This is the "before" state — it works, but it has NO authorization at all.
Any caller, regardless of role, can delete any order. See QUESTION.md.
"""

from flask import Flask, jsonify, request

app = Flask(__name__)

ORDERS = {
    "1001": {"customer": "alice@example.com", "status": "shipped"},
    "1002": {"customer": "bob@example.com", "status": "pending"},
}


@app.get("/healthz")
def healthz():
    return {"status": "ok"}


@app.get("/orders/<order_id>")
def get_order(order_id: str):
    order = ORDERS.get(order_id)
    if not order:
        return {"error": "not found"}, 404
    return jsonify(order)


@app.delete("/orders/<order_id>")
def delete_order(order_id: str):
    # VULNERABLE: no check at all on who is calling this. Any caller —
    # including a role that should only ever be able to READ orders — can
    # delete any order.
    ORDERS.pop(order_id, None)
    return {"deleted": order_id}


if __name__ == "__main__":
    app.run(port=8080)
