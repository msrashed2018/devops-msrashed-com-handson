# INSECURE — see QUESTION.md. Everything below is a real, common mistake:
# unpinned floating base image, full OS instead of minimal, root user,
# a hardcoded credential baked into a layer, single-stage build carrying
# build tooling into the final image.

FROM ubuntu:latest

RUN apt-get update && apt-get install -y python3 python3-pip

COPY . /app
WORKDIR /app
RUN pip3 install -r requirements.txt

ENV AWS_SECRET_ACCESS_KEY=wJalrXUtnFEMI/K7MDENG/bPxRfiCYEXAMPLEKEY

CMD ["python3", "app.py"]
