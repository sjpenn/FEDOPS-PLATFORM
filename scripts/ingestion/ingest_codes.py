import os
import json
from datasets import load_dataset
import pandas as pd

OUTPUT_DIR = "data/ready"
OUTPUT_FILE = os.path.join(OUTPUT_DIR, "naics_codes.jsonl")

def ingest_naics():
    print("Loading NAICS dataset from Hugging Face...")
    try:
        # Loading Yvnminc/ExioNAICS
        ds = load_dataset("Yvnminc/ExioNAICS", split="train")
        
        print(f"Loaded {len(ds)} records. Processing...")
        
        with open(OUTPUT_FILE, "w") as f:
            for row in ds:
                # Create a training pair: Input=Code, Output=Description
                # Or Input=Description, Output=Code
                # Let's do both for robustness
                
                # Assuming dataset has 'code' and 'description' or similar fields
                # We'll print columns first to be sure if running interactively, 
                # but here we'll just dump generic JSONL 
                
                record = {
                    "source": "naics",
                    "code": row.get("code", ""),
                    "title": row.get("title", ""),
                    "description": row.get("description", ""),
                    "year": row.get("year", "")
                }
                
                # Finetuning format
                ft_record = {
                    "instruction": "Identify the NAICS code for this industry description.",
                    "input": record["description"] or record["title"],
                    "output": str(record["code"])
                }
                
                f.write(json.dumps(ft_record) + "\n")
        
        print(f"Successfully wrote NAICS data to {OUTPUT_FILE}")
        
    except Exception as e:
        print(f"Error ingesting NAICS: {e}")

if __name__ == "__main__":
    os.makedirs(OUTPUT_DIR, exist_ok=True)
    ingest_naics()
