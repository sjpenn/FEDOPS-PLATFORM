import os
import glob
import json
import re

INPUT_DIR = "data/ready"
OUTPUT_DIR = "data/corpus_rag"
CHUNK_SIZE = 1000  # Characters approx
OVERLAP = 100

def clean(text):
    return re.sub(r'\s+', ' ', text).strip()

def chunk_text(text, size=CHUNK_SIZE, overlap=OVERLAP):
    chunks = []
    start = 0
    while start < len(text):
        end = start + size
        chunk = text[start:end]
        chunks.append(chunk)
        start += (size - overlap)
    return chunks

def format_rag():
    os.makedirs(OUTPUT_DIR, exist_ok=True)
    print("Formatting RAG Corpus...")
    
    files = glob.glob(os.path.join(INPUT_DIR, "*.jsonl"))
    count = 0
    
    for filepath in files:
        filename = os.path.basename(filepath).replace(".jsonl", "")
        print(f"Processing {filename}...")
        
        with open(filepath, "r") as f:
            for i, line in enumerate(f):
                try:
                    data = json.loads(line)
                    content = ""
                    
                    # Extract content based on source type
                    if "content" in data:
                        content = data["content"]
                    elif "input" in data and "output" in data:
                        content = f"{data['instruction']}\nInput: {data['input']}\nOutput: {data['output']}"
                    elif "description" in data:
                         content = f"{data.get('code','')} - {data.get('title','')}: {data.get('description','')}"
                    
                    if not content:
                        continue
                        
                    content = clean(content)
                    chunks = chunk_text(content)
                    
                    for j, chunk in enumerate(chunks):
                        out_name = f"{filename}_{i}_{j}.txt"
                        out_path = os.path.join(OUTPUT_DIR, out_name)
                        with open(out_path, "w") as out_f:
                            out_f.write(chunk)
                        count += 1
                        
                except Exception as e:
                    continue

    print(f"Generated {count} RAG chunks in {OUTPUT_DIR}")

if __name__ == "__main__":
    format_rag()
