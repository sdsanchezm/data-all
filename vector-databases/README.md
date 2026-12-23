**Vector databases** store and query data as high-dimensional vectors (embeddings) so you can find items by *semantic similarity* rather than exact keyword matches.

## Table of Contents

- [Core idea](#core-idea)
- [Why not a normal database?](#why-not-a-normal-database)
- [Key concepts](#key-concepts)
- [Popular vector databases (local-friendly first)](#popular-vector-databases-local-friendly-first)
- [Local examples you can run today](#local-examples-you-can-run-today)
  - [1. Chroma (simplest for quick testing)](#1-chroma-simplest-for-quick-testing)
  - [2. FAISS (maximum speed, pure library)](#2-faiss-maximum-speed-pure-library)
  - [3. Qdrant (local Docker or pure Python)](#3-qdrant-local-docker-or-pure-python)
  - [4. LanceDB (embedded + Pandas-friendly)](#4-lancedb-embedded--pandas-friendly)
- [Practical tips for local testing](#practical-tips-for-local-testing)
- [Minimal RAG sketch (Chroma + any local LLM)](#minimal-rag-sketch-chroma--any-local-llm)

### Core idea
1. Convert text, images, audio, etc. into dense numerical vectors (embeddings) using a model (e.g. sentence-transformers, OpenAI, CLIP).
2. Store those vectors + metadata in a specialized index.
3. Query by converting a new piece of data into a vector and finding the nearest neighbors (cosine similarity, Euclidean distance, dot product, etc.).

This powers RAG (Retrieval-Augmented Generation), semantic search, recommendation systems, duplicate detection, and multimodal search.

### Why not a normal database?
Traditional databases excel at exact matches, filters, and joins. Vector databases add approximate nearest-neighbor (ANN) search that remains fast even with millions of vectors in hundreds of dimensions.

### Key concepts
- **Embedding model**: Turns raw data into vectors. Local examples: `all-MiniLM-L6-v2`, `bge-small-en-v1.5`, `nomic-embed-text`.
- **Distance / similarity metric**: Cosine (most common for text), L2, inner product.
- **Index types**: HNSW (hierarchical navigable small world – great balance of speed/accuracy), IVF, PQ (product quantization for compression), flat (exact but slow).
- **Metadata filtering**: Combine vector search with normal filters (“find similar documents *and* published after 2023”).
- **Hybrid search**: Vector + keyword (BM25) together.

### Popular vector databases (local-friendly first)
| Name              | Local / Easy setup? | Notes                                      | Best for testing |
|-------------------|---------------------|--------------------------------------------|------------------|
| **Chroma**        | Excellent           | Python-first, in-memory or persistent      | Yes – start here |
| **FAISS** (Meta)  | Excellent           | Library, not a full DB; very fast          | Yes              |
| **Qdrant**        | Excellent           | Rust, Docker or local binary, great filters| Yes              |
| **LanceDB**       | Excellent           | Embedded, columnar, works with Arrow/Pandas| Yes              |
| **Milvus / Zilliz**| Docker              | More production-oriented                   | Medium           |
| **Weaviate**      | Docker              | GraphQL, modules for many models           | Medium           |
| **pgvector**      | PostgreSQL extension| Use if you already have Postgres           | Good             |

### Local examples you can run today

#### 1. Chroma (simplest for quick testing)

```bash
pip install chromadb sentence-transformers
```

```python
import chromadb
from chromadb.utils import embedding_functions

# Persistent local client
client = chromadb.PersistentClient(path="./chroma_db")

# Use a local embedding model
ef = embedding_functions.SentenceTransformerEmbeddingFunction(
    model_name="all-MiniLM-L6-v2"
)

collection = client.get_or_create_collection(
    name="docs",
    embedding_function=ef,
    metadata={"hnsw:space": "cosine"}
)

# Add documents
docs = [
    "The cat sat on the mat.",
    "Dogs are loyal companions.",
    "Quantum computing uses qubits.",
    "Machine learning models need data."
]
ids = [f"doc_{i}" for i in range(len(docs))]
collection.add(documents=docs, ids=ids)

# Query
results = collection.query(
    query_texts=["pets and animals"],
    n_results=2
)
print(results)
```

#### 2. FAISS (maximum speed, pure library)

```bash
pip install faiss-cpu sentence-transformers numpy
```

```python
import faiss
import numpy as np
from sentence_transformers import SentenceTransformer

model = SentenceTransformer("all-MiniLM-L6-v2")
docs = [
    "The cat sat on the mat.",
    "Dogs are loyal companions.",
    "Quantum computing uses qubits.",
    "Machine learning models need data."
]

embeddings = model.encode(docs).astype("float32")
dimension = embeddings.shape[1]

# Flat index (exact search) – good for small tests
index = faiss.IndexFlatIP(dimension)  # inner product (normalize first for cosine)
faiss.normalize_L2(embeddings)
index.add(embeddings)

# Query
query = model.encode(["animals and pets"]).astype("float32")
faiss.normalize_L2(query)
distances, indices = index.search(query, k=2)
print(indices, distances)
```

For larger data switch to `IndexHNSWFlat` or IVF variants.

#### 3. Qdrant (local Docker or pure Python)

```bash
# Option A: Docker
docker run -p 6333:6333 qdrant/qdrant

# Option B: pure local (no Docker)
pip install qdrant-client sentence-transformers
```

```python
from qdrant_client import QdrantClient
from qdrant_client.models import Distance, VectorParams, PointStruct
from sentence_transformers import SentenceTransformer

client = QdrantClient(path="./qdrant_db")  # local on-disk
# or client = QdrantClient("http://localhost:6333") for Docker

model = SentenceTransformer("all-MiniLM-L6-v2")
dim = model.get_sentence_embedding_dimension()

client.recreate_collection(
    collection_name="docs",
    vectors_config=VectorParams(size=dim, distance=Distance.COSINE),
)

docs = ["The cat sat on the mat.", "Dogs are loyal companions.",
        "Quantum computing uses qubits.", "Machine learning models need data."]
vectors = model.encode(docs).tolist()

points = [
    PointStruct(id=i, vector=vectors[i], payload={"text": docs[i]})
    for i in range(len(docs))
]
client.upsert(collection_name="docs", points=points)

# Search
query_vector = model.encode("pets").tolist()
hits = client.search(collection_name="docs", query_vector=query_vector, limit=2)
for hit in hits:
    print(hit.payload["text"], hit.score)
```

#### 4. LanceDB (embedded + Pandas-friendly)

```bash
pip install lancedb sentence-transformers
```

```python
import lancedb
from sentence_transformers import SentenceTransformer
import pandas as pd

db = lancedb.connect("./lancedb")
model = SentenceTransformer("all-MiniLM-L6-v2")

data = [
    {"text": "The cat sat on the mat.", "id": 0},
    {"text": "Dogs are loyal companions.", "id": 1},
    {"text": "Quantum computing uses qubits.", "id": 2},
    {"text": "Machine learning models need data.", "id": 3},
]
df = pd.DataFrame(data)
df["vector"] = model.encode(df["text"].tolist()).tolist()

table = db.create_table("docs", data=df, mode="overwrite")

results = table.search(model.encode("animals")[0]).limit(2).to_pandas()
print(results[["text", "_distance"]])
```

### Practical tips for local testing
- Start with **Chroma** or **LanceDB** — almost zero setup.
- Use small models (`all-MiniLM-L6-v2` ≈ 80 MB, fast on CPU).
- For larger collections, switch to HNSW indexes and measure recall vs latency.
- Always normalize vectors when using cosine / inner-product.
- Persist the store so you don’t re-embed every run.
- Combine with a local LLM (Ollama, llama.cpp, etc.) for a full local RAG pipeline.

### Minimal RAG sketch (Chroma + any local LLM)
```python
# after you have a collection as above
query = "What do we know about pets?"
results = collection.query(query_texts=[query], n_results=3)
context = "\n".join(results["documents"][0])

prompt = f"Context:\n{context}\n\nQuestion: {query}\nAnswer:"
# feed prompt to Ollama / llama.cpp / etc.
```

These examples run completely offline once the embedding model is downloaded. They are ideal for learning, prototyping, and verifying retrieval quality before moving to production-scale systems.