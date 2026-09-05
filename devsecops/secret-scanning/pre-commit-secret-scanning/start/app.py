"""checkout-notifier: sends an order-confirmation event to S3 + verifies a
payment-provider webhook signature.

This is the "before" state: it works, but config.py hardcodes real-shaped
credentials directly in source control. See QUESTION.md for the exercise.
"""

import boto3
from flask import Flask, request

import config

app = Flask(__name__)


def s3_client():
    return boto3.client(
        "s3",
        region_name=config.AWS_REGION,
        aws_access_key_id=config.AWS_ACCESS_KEY_ID,
        aws_secret_access_key=config.AWS_SECRET_ACCESS_KEY,
    )


@app.get("/healthz")
def healthz():
    return {"status": "ok"}


@app.post("/orders/<order_id>/confirm")
def confirm_order(order_id: str):
    s3 = s3_client()
    s3.put_object(
        Bucket=config.ORDER_EVENTS_BUCKET,
        Key=f"orders/{order_id}/confirmed.json",
        Body=b"{}",
    )
    return {"order_id": order_id, "status": "confirmed"}


@app.post("/webhooks/stripe")
def stripe_webhook():
    signature = request.headers.get("Stripe-Signature", "")
    if signature != config.STRIPE_WEBHOOK_SIGNING_SECRET:
        return {"error": "invalid signature"}, 400
    return {"received": True}


if __name__ == "__main__":
    app.run(port=8080)
