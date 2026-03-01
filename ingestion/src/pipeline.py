import os

import psycopg2
import vertexai
from dotenv import load_dotenv
from langchain_community.document_loaders import PyPDFLoader
from langchain_google_community import GCSDirectoryLoader
from langchain_google_vertexai import VertexAIEmbeddings
from langchain_postgres.vectorstores import PGVector
from langchain_text_splitters import RecursiveCharacterTextSplitter

load_dotenv()

PROJECT_ID = os.getenv("GCP_PROJECT_ID")
REGION = os.getenv("GCP_REGION")
BUCKET_NAME = os.getenv("GCS_BUCKET_NAME")
COLLECTION_NAME = "pdf_documents"
CONNECTION_STRING = (
    f"postgresql+psycopg://{os.getenv('DB_USER')}:{os.getenv('DB_PASSWORD')}"
    f"@{os.getenv('DB_HOST')}/{os.getenv('DB_NAME')}"
)

vertexai.init(project=PROJECT_ID, location=REGION)


def enable_pgvector():
    print("⚙️  Enabling pgvector...")
    conn = psycopg2.connect(
        host=os.getenv("DB_HOST"),
        database=os.getenv("DB_NAME"),
        user=os.getenv("DB_USER"),
        password=os.getenv("DB_PASSWORD"),
    )
    conn.autocommit = True
    conn.cursor().execute("CREATE EXTENSION IF NOT EXISTS vector;")
    conn.close()
    print("✅ pgvector ready\n")


def load_documents():
    print(f"📂 Loading PDFs from gs://{BUCKET_NAME}/pdfs/...")
    loader = GCSDirectoryLoader(
        project_name=PROJECT_ID,
        bucket=BUCKET_NAME,
        prefix="pdfs/",
        loader_func=PyPDFLoader,
    )
    docs = loader.load()
    print(f"✅ Loaded {len(docs)} pages\n")
    return docs


def split_documents(documents):
    print("✂️  Splitting documents...")
    chunks = RecursiveCharacterTextSplitter(
        chunk_size=500,  # ✅ reduced from 1000 to stay under token limit
        chunk_overlap=50,  # ✅ reduced overlap
        add_start_index=True,
    ).split_documents(documents)
    print(f"✅ {len(chunks)} chunks created\n")
    return chunks


# ✅ Batch embedding to avoid token limit
def store_in_pgvector(chunks):
    print("🔢 Embedding & storing in PGVector...")
    embeddings = VertexAIEmbeddings(
        model_name="text-embedding-004", project=PROJECT_ID, location=REGION
    )

    BATCH_SIZE = 5  # ✅ process 5 chunks at a time

    vectorstore = None
    for i in range(0, len(chunks), BATCH_SIZE):
        batch = chunks[i : i + BATCH_SIZE]
        print(
            f"  Processing batch {i//BATCH_SIZE + 1}/{(len(chunks)//BATCH_SIZE) + 1}..."
        )

        if vectorstore is None:
            vectorstore = PGVector.from_documents(
                documents=batch,
                embedding=embeddings,
                collection_name=COLLECTION_NAME,
                connection=CONNECTION_STRING,
                pre_delete_collection=False,
            )
        else:
            vectorstore.add_documents(batch)

    print(f"✅ Stored {len(chunks)} chunks in PGVector\n")
    return vectorstore


def verify(vectorstore):
    print("🔍 Verifying stored data...")
    results = vectorstore.similarity_search("test", k=2)
    for i, doc in enumerate(results):
        print(f"  [{i+1}] Source : {doc.metadata.get('source')}")
        print(f"       Page   : {doc.metadata.get('page')}")
        print(f"       Text   : {doc.page_content[:150]}...\n")


if __name__ == "__main__":
    print("🚀 Starting RAG Pipeline...\n")
    enable_pgvector()
    docs = load_documents()
    chunks = split_documents(docs)
    vs = store_in_pgvector(chunks)
    verify(vs)
    print("✅ Pipeline Complete!")
