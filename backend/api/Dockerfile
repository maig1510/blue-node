FROM python:3.12-slim

WORKDIR /app

COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

COPY *.py .
COPY calculators/ ./calculators/
COPY routers/ ./routers/

# The release, shown by GET /healthz: passed by the release build
# (--build-arg BLUE_NODE_VERSION=1.2.3), "dev" otherwise. Declared after the
# pip install so a new version does not invalidate that layer.
#
# The RUN is not decoration: buildah (podman build) keys its layer cache on
# the text of an ENV instruction, not on the value it expands to, so after a
# plain build a build with --build-arg would reuse the "dev" layer. A RUN
# records the build arguments it sees, which makes the value part of the key.
ARG BLUE_NODE_VERSION=dev
RUN echo "$BLUE_NODE_VERSION" > VERSION
ENV BLUE_NODE_VERSION=${BLUE_NODE_VERSION}

CMD ["uvicorn", "main:app", "--host", "0.0.0.0", "--port", "8000"]
