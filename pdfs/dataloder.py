import os

from langchain_community.document_loaders import DirectoryLoader, PyPDFLoader
from langchain_text_splitters import RecursiveCharacterTextSplitter  # ✅ Fixed import


def load_single_pdf(file_path: str):
    """Load a single PDF file"""
    loader = PyPDFLoader(file_path)
    documents = loader.load()
    print(f"✅ Loaded {len(documents)} pages from {file_path}")
    return documents


def load_pdfs_from_directory(dir_path: str):
    """Load all PDFs from a directory"""
    loader = DirectoryLoader(
        dir_path, glob="**/*.pdf", loader_cls=PyPDFLoader, show_progress=True
    )
    documents = loader.load()
    print(f"✅ Loaded {len(documents)} pages from directory: {dir_path}")
    return documents


def split_documents(documents, chunk_size=1000, chunk_overlap=200):
    """Split documents into chunks"""
    text_splitter = RecursiveCharacterTextSplitter(
        chunk_size=chunk_size,
        chunk_overlap=chunk_overlap,
        length_function=len,
        add_start_index=True,
    )
    chunks = text_splitter.split_documents(documents)
    print(f"✅ Split into {len(chunks)} chunks")
    return chunks


def process_pdfs(path: str):
    """Main function to process PDFs"""

    # Check if path is file or directory
    if os.path.isfile(path):
        documents = load_single_pdf(path)
    elif os.path.isdir(path):
        documents = load_pdfs_from_directory(path)
    else:
        raise ValueError(f"❌ Path does not exist: {path}")

    # Split documents
    chunks = split_documents(documents)

    # Print sample chunk
    print("\n--- Sample Chunk ---")
    print(f"Content: {chunks[0].page_content[:200]}")
    print(f"Metadata: {chunks[0].metadata}")
    print("--------------------\n")

    return chunks


if __name__ == "__main__":
    # Test with a single PDF or directory
    PDF_PATH = (
        "/home/danukatheja/rag_agents/pdfs/data"  # Change to your PDF path or directory
    )

    chunks = process_pdfs(PDF_PATH)
    print(f"\n✅ Total chunks processed: {len(chunks)}")
