# rag-agents

A production-ready **Retrieval-Augmented Generation (RAG)** system built on Google Cloud Platform. It ingests PDFs from Cloud Storage, embeds them with Vertex AI, stores vectors in PostgreSQL (pgvector), and exposes a semantic search interface via a **Model Context Protocol (MCP)** server deployed on Cloud Run.

---

## Architecture

```
PDFs in GCS
    │
    ▼
Ingestion Pipeline
    │  Load → Split (500 token chunks) → Embed (text-embedding-004)
    ▼
PostgreSQL + pgvector (Cloud SQL)
    │
    ▼
MCP Server (FastMCP / Cloud Run)
    │  search · search_scored · sources
    ▼
MCP Client (Claude Desktop, VS Code, etc.)
```

**Stack:**
- **Embeddings** – Vertex AI `text-embedding-004`
- **Vector store** – PostgreSQL 16 + pgvector via `langchain-postgres`
- **Document loading** – LangChain `GCSDirectoryLoader` + `PyPDFLoader`
- **MCP server** – FastMCP over `streamable-http`
- **Infra** – Terraform (GCS, Cloud SQL, Cloud Run, Secret Manager, Artifact Registry)
- **Container** – Docker / Google Cloud Run

---

## Project Structure

```
rag-agents/
├── src/
│   ├── mcp_server.py         # FastMCP server – exposes search tools
│   ├── pipeline.py           # Ingestion pipeline (load → split → embed → store)
│   └── tools/
│       ├── search.py         # Semantic search helpers
│       └── sources.py        # List all indexed PDF sources
├── ingestion/
│   └── src/pipeline.py       # Standalone ingestion entry point
├── infra/
│   ├── main.tf               # GCS bucket, Cloud SQL, Secret Manager
│   └── mcp/main.tf           # Cloud Run MCP server deployment
├── Dockerfile                # Container image for the MCP server
├── pyproject.toml
└── .env.example
```

---

## Prerequisites

- Python 3.10+
- [uv](https://github.com/astral-sh/uv) (or pip)
- [Terraform](https://developer.hashicorp.com/terraform/install) ≥ 1.0
- [Google Cloud SDK](https://cloud.google.com/sdk/docs/install) authenticated (`gcloud auth application-default login`)
- A GCP project with billing enabled

---

## Quick Start

### 1. Clone & install dependencies

```bash
git clone <repo-url>
cd rag-agents
cp .env.example .env     # fill in your values
uv pip install -e .
```

### 2. Provision infrastructure

```bash
cd infra
cp terraform.tfvars.example terraform.tfvars   # edit variables
terraform init
terraform apply
```

This creates:
- GCS bucket for PDFs
- Cloud SQL (PostgreSQL 16) instance with pgvector enabled
- Secret Manager secret for the DB password
- Artifact Registry repository
- Cloud Run service for the MCP server

### 3. Upload PDFs

```bash
gsutil cp *.pdf gs://<your-bucket>/pdfs/
```

### 4. Run the ingestion pipeline

```bash
python -m ingestion.src.pipeline
```

### 5. Start the MCP server locally

```bash
python -m src.mcp_server
# Server runs on http://0.0.0.0:8080
```

---

## Environment Variables

Copy `.env.example` to `.env` and populate:

| Variable | Description |
|---|---|
| `GCP_PROJECT_ID` | Your GCP project ID |
| `GCP_REGION` | Region (e.g. `europe-west4`) |
| `GCS_BUCKET_NAME` | GCS bucket containing PDFs |
| `DB_HOST` | Cloud SQL public IP |
| `DB_NAME` | Database name (`rag_db`) |
| `DB_USER` | Database user (`rag_user`) |
| `DB_PASSWORD` | Database password |
| `MCP_SERVER_URL` | Deployed Cloud Run URL |

---

## MCP Tools

The MCP server exposes three tools consumable by any MCP-compatible client (Claude Desktop, VS Code Copilot, etc.):

| Tool | Description |
|---|---|
| `search(query, k=4)` | Semantic similarity search, returns top-k chunks |
| `search_scored(query, k=4, score_threshold=0.5)` | Same as above with relevance scores |
| `sources()` | List all indexed PDF sources |

### Connect Claude Desktop

Add to `claude_desktop_config.json`:

```json
{
  "mcpServers": {
    "rag-retrieval": {
      "url": "https://<your-cloud-run-url>/mcp"
    }
  }
}
```

---

## Docker

Build and run locally:

```bash
docker build -t rag-agents .
docker run --env-file .env -p 8080:8080 rag-agents
```

Deploy to Cloud Run (handled by Terraform in `infra/mcp/`):

```bash
cd infra/mcp
terraform apply
```

---

## Development

```bash
# Install dev dependencies
uv pip install -e ".[dev]"

# Run tests
pytest tests/
```

---

## License

MIT
