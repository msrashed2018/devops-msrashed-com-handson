"""invoice-generator: renders a PDF-ready invoice payload for an order."""

from flask import Flask, jsonify

app = Flask(__name__)


@app.get("/healthz")
def healthz():
    return {"status": "ok"}


@app.get("/invoices/<order_id>")
def render_invoice(order_id: str):
    return jsonify({"order_id": order_id, "line_items": [], "total": 0})


if __name__ == "__main__":
    app.run(port=8080)
