# INSECURE — see QUESTION.md Task 2. Runs as root, no non-root USER —
# a Conftest target, not something we build/run in this exercise.
FROM python:3.12.5-slim
WORKDIR /app
COPY . .
RUN pip install --no-cache-dir -r requirements.txt
CMD ["python", "orders_api.py"]
