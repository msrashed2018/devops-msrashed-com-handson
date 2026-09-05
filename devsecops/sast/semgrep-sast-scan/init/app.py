"""checkout-api: order search + host diagnostics endpoints.

Nothing is wired to a real database or shell yet — this is the bootstrap
skeleton. See start/ for the first working (and insecure) implementation.
"""

from flask import Flask

app = Flask(__name__)


@app.get("/healthz")
def healthz():
    return {"status": "ok"}


if __name__ == "__main__":
    app.run(port=8080)
