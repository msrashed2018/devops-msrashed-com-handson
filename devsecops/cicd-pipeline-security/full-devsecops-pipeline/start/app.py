"""checkout-api: the capstone app — nothing new to break here.

Every OTHER demo in this series introduced a specific vulnerability to fix;
this one is intentionally already clean application code. The exercise here
is entirely about ORCHESTRATING the tools from every earlier demo into one
coherent, correctly-ordered, correctly-gated pipeline — not finding a new bug.
"""

from flask import Flask, jsonify

app = Flask(__name__)


@app.get("/healthz")
def healthz():
    return {"status": "ok"}


@app.get("/orders/<order_id>")
def get_order(order_id: str):
    return jsonify({"order_id": order_id, "status": "confirmed"})


if __name__ == "__main__":
    app.run(port=8080)
