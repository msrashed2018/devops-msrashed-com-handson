"""checkout-notifier: sends an order-confirmation event to S3 + a payment-webhook log.

Nothing is configured yet — this is the bootstrap skeleton. See start/ for the
naive (and insecure) first pass at wiring in real credentials.
"""

from flask import Flask

app = Flask(__name__)


@app.get("/healthz")
def healthz():
    return {"status": "ok"}


if __name__ == "__main__":
    app.run(port=8080)
