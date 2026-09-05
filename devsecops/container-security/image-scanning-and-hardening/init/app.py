"""order-worker: polls a queue and processes order events.

Nothing is containerized yet — this is the bootstrap skeleton. See start/
for the first working Dockerfile.
"""

import time


def process_one_tick():
    print("order-worker: no orders to process")


if __name__ == "__main__":
    while True:
        process_one_tick()
        time.sleep(5)
