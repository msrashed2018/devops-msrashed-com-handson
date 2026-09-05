"""order-worker: polls a queue and processes order events."""

import time

import boto3

QUEUE_URL = "https://sqs.us-east-1.amazonaws.com/123456789012/order-events"


def process_one_tick():
    sqs = boto3.client("sqs", region_name="us-east-1")
    response = sqs.receive_message(QueueUrl=QUEUE_URL, MaxNumberOfMessages=1)
    messages = response.get("Messages", [])
    if not messages:
        print("order-worker: no orders to process")
        return
    for message in messages:
        print(f"order-worker: processing {message['MessageId']}")


if __name__ == "__main__":
    while True:
        process_one_tick()
        time.sleep(5)
