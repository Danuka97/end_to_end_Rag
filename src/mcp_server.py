import os

import vertexai
from dotenv import load_dotenv
from mcp.server.fastmcp import FastMCP

from src.tools.search import search_documents, search_with_score
from src.tools.sources import list_sources

load_dotenv()

vertexai.init(project=os.getenv("GCP_PROJECT_ID"), location=os.getenv("GCP_REGION"))

mcp = FastMCP(
    name="rag-retrieval-server",
    instructions="Search and retrieve content from stored PDF documents.",
)


@mcp.tool()
def search(query: str, k: int = 4) -> str:
    """Search PDF documents using semantic similarity.
    Args:
        query: The search query
        k: Number of results to return
    """
    return search_documents(query, k)


@mcp.tool()
def search_scored(query: str, k: int = 4, score_threshold: float = 0.5) -> str:
    """Search documents and return with relevance scores.
    Args:
        query: The search query
        k: Number of results to return
        score_threshold: Minimum similarity score 0-1
    """
    return search_with_score(query, k, score_threshold)


@mcp.tool()
def sources() -> str:
    """List all PDF sources stored in the vector database."""
    return list_sources()


if __name__ == "__main__":
    port = int(os.getenv("PORT", 8080))
    mcp.run(transport="streamable-http", host="0.0.0.0", port=port)
