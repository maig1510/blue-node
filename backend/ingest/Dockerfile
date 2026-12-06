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

COPY *.py .

USER 10001

CMD ["python", "-u", "main.py"]
