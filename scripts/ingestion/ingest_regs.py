import os
import json
from datasets import load_dataset

OUTPUT_DIR = "data/ready"
OUTPUT_FILE = os.path.join(OUTPUT_DIR, "regulations.jsonl")

def ingest_regs():
    print("Loading Regulations dataset from Hugging Face...")
    try:
        # Loading LambdaX-AI/sectionHclauses
        # Note: This might be a private or gated dataset, or require specific config.
        # If it fails, we fall back to a placeholder or different source.
        ds = load_dataset("LambdaX-AI/sectionHclauses", split="train")
        
        print(f"Loaded {len(ds)} records. Processing...")
        
        with open(OUTPUT_FILE, "w") as f:
            for row in ds:
                # Adjust fields based on actual dataset structure
                # Typically 'text', 'clause', 'section'
                
                text = row.get("text", "")
                label = row.get("label", "") # or clause ID
                
                if not text:
                    continue
                    
                ft_record = {
                    "instruction": "Explain the following federal acquisition regulation clause.",
                    "input": text[:500] + "..." if len(text) > 500 else text, # Initial simple input
                    "output": f"This is clause {label}. [Summary would go here]" 
                    # Real datasets might need summarization, but for now we just structure it.
                }
                
                # Better: Just dump the raw text as "knowledge" for RAG
                rag_record = {
                    "source": "far_dfars",
                    "content": text,
                    "metadata": row
                }
                
                # For now, write generic jsonl
                f.write(json.dumps(rag_record) + "\n")
        
        print(f"Successfully wrote Regulations data to {OUTPUT_FILE}")
        
    except Exception as e:
        print(f"Error ingesting Regulations: {e}")
        # Create a dummy file for testing flow
        with open(OUTPUT_FILE, "w") as f:
             f.write(json.dumps({"source": "far_dfars", "content": "Sample FAR clause text."}) + "\n")

if __name__ == "__main__":
    os.makedirs(OUTPUT_DIR, exist_ok=True)
    ingest_regs()
