FROM python:3.12-slim

# The code is root's and read-only to the process, so Python could not
# write its bytecode cache next to it anyway; this stops it trying.
ENV PYTHONDONTWRITEBYTECODE=1

# An unprivileged user to run as: the code and the installed packages stay
# root's, so the process can read them but not change them. A fixed uid,
# the same in every build; 10001 is the usual choice for images.
RUN useradd --system --uid 10001 --no-create-home --shell /usr/sbin/nologin bluenode

WORKDIR /app

COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

# blue-node-admin, the account commands (admin_cli.py), on the PATH:
#   podman compose exec api blue-node-admin --help
RUN printf '#!/bin/sh\nexec python /app/admin_cli.py "$@"\n' > /usr/local/bin/blue-node-admin \
 && chmod 755 /usr/local/bin/blue-node-admin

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

USER 10001

CMD ["uvicorn", "main:app", "--host", "0.0.0.0", "--port", "8000"]
