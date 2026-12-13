FROM python:3.12-alpine AS builder

WORKDIR /app

RUN apk add --no-cache --virtual .build-deps \
    build-base \
    postgresql-dev \
    mariadb-connector-c-dev \
    pkgconf

RUN python -m venv /venv
ENV PATH="/venv/bin:$PATH"

COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt


FROM python:3.12-alpine AS runtime

WORKDIR /app

RUN apk add --no-cache libpq mariadb-connector-c

COPY --from=builder /venv /venv
ENV PATH="/venv/bin:$PATH"
ENV PYTHONDONTWRITEBYTECODE=1

COPY app.py .

ARG VERSION=5.0
RUN echo "$VERSION" > /app/VERSION

STOPSIGNAL SIGINT
CMD ["python", "app.py"]
