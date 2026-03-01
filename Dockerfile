FROM python:3.11-slim

WORKDIR /app

RUN apt-get update && apt-get install -y \
    gcc \
    libpq-dev \
    && rm -rf /var/lib/apt/lists/*

RUN pip install uv

COPY pyproject.toml .
COPY src/ ./src/

RUN uv pip install --system \
    "mcp[cli]" \
    langchain \
    langchain-community \
    langchain-google-vertexai \
    langchain-google-community \
    langchain-postgres \
    langchain-text-splitters \
    google-cloud-storage \
    google-cloud-aiplatform \
    psycopg2-binary \
    python-dotenv \
    pypdf \
    vertexai

EXPOSE 8080

CMD ["python", "-m", "src.mcp_server"]
