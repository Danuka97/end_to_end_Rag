import os

from langchain_google_vertexai import VertexAIEmbeddings
from langchain_postgres.vectorstores import PGVector


def get_vectorstore():
    embeddings = VertexAIEmbeddings(
        model_name="text-embedding-004",
        project=os.getenv("GCP_PROJECT_ID"),
        location=os.getenv("GCP_REGION"),
    )
    return PGVector(
        embeddings=embeddings,
        collection_name="pdf_documents",
        connection=(
            f"postgresql+psycopg://{os.getenv('DB_USER')}:{os.getenv('DB_PASSWORD')}"
            f"@{os.getenv('DB_HOST')}/{os.getenv('DB_NAME')}"
        ),
    )


def list_sources() -> str:
    vs = get_vectorstore()
    results = vs.similarity_search("document", k=100)
    sources = list(set([doc.metadata.get("source", "Unknown") for doc in results]))
    if not sources:
        return "No documents found."
    output = f"📚 Found {len(sources)} PDF sources:\n\n"
    for i, source in enumerate(sources):
        output += f"[{i+1}] {source}\n"
    return output
