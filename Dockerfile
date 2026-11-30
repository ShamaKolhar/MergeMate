FROM python:3.12-slim

# LightGBM needs the OpenMP runtime on Linux
RUN apt-get update && apt-get install -y --no-install-recommends libgomp1 \
    && rm -rf /var/lib/apt/lists/*

# Hugging Face runs containers as user 1000, so we do the same
RUN useradd -m -u 1000 user
USER user
ENV PATH="/home/user/.local/bin:$PATH" \
    ANONYMIZED_TELEMETRY=False
WORKDIR /home/user/app

# 1. CPU-only PyTorch (about 1 GB instead of 3-4 GB). Slowest step, so it comes first.
RUN pip install --no-cache-dir torch --index-url https://download.pytorch.org/whl/cpu

# 2. The other packages. This layer is rebuilt only when requirements-app.txt changes.
COPY --chown=user requirements-app.txt .
RUN pip install --no-cache-dir -r requirements-app.txt

# 3. Download the embedding model now, so the app starts instantly
RUN python -c "from sentence_transformers import SentenceTransformer; SentenceTransformer('BAAI/bge-small-en-v1.5')"

# 4. Your code and data last: the part that changes most often
COPY --chown=user . .

EXPOSE 7860
CMD ["streamlit", "run", "app.py", "--server.port=7860", "--server.address=0.0.0.0", "--browser.gatherUsageStats=false"]