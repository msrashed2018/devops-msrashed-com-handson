"""invoice-generator: renders a PDF-ready invoice payload for an order.

Nothing is containerized yet — this is the bootstrap skeleton. See start/
for the first working Dockerfile.
"""

from flask import Flask

app = Flask(__name__)


@app.get("/healthz")
def healthz():
    return {"status": "ok"}


if __name__ == "__main__":
    app.run(port=8080)
