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


def search_documents(query: str, k: int = 4) -> str:
    vs = get_vectorstore()
    results = vs.similarity_search(query, k=k)
    if not results:
        return "No documents found."
    output = f"🔍 Found {len(results)} results for: '{query}'\n\n"
    for i, doc in enumerate(results):
        output += f"[{i+1}] Source: {doc.metadata.get('source', 'N/A')}\n"
        output += f"     Page  : {doc.metadata.get('page', 'N/A')}\n"
        output += f"     Text  : {doc.page_content}\n\n"
    return output


def search_with_score(query: str, k: int = 4, score_threshold: float = 0.5) -> str:
    vs = get_vectorstore()
    results = vs.similarity_search_with_score(query, k=k)
    results = [(doc, score) for doc, score in results if score >= score_threshold]
    if not results:
        return f"No documents found above score {score_threshold}."
    output = f"🔍 Found {len(results)} results for: '{query}'\n\n"
    for i, (doc, score) in enumerate(results):
        output += f"[{i+1}] Source: {doc.metadata.get('source', 'N/A')}\n"
        output += f"     Page  : {doc.metadata.get('page', 'N/A')}\n"
        output += f"     Score : {score:.4f}\n"
        output += f"     Text  : {doc.page_content}\n\n"
    return output
