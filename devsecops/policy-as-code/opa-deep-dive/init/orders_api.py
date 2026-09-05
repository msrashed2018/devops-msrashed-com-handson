"""orders-api: a tiny internal service managing order records.

Nothing is authorized yet — this is the bootstrap skeleton. See start/ for
the first working version, which has no authorization at all.
"""

from flask import Flask

app = Flask(__name__)


@app.get("/healthz")
def healthz():
    return {"status": "ok"}


if __name__ == "__main__":
    app.run(port=8080)
