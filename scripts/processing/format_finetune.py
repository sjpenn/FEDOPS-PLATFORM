import os
import glob
import json
import random

INPUT_DIR = "data/ready"
OUTPUT_FILE = "data/corpus_finetune.jsonl"

def format_finetune():
    print("Formatting Fine-Tune Corpus...")
    all_records = []
    
    files = glob.glob(os.path.join(INPUT_DIR, "*.jsonl"))
    print(f"Found {len(files)} source files: {files}")
    
    for filepath in files:
        with open(filepath, "r") as f:
            for line in f:
                try:
                    data = json.loads(line)
                    # Check if already in FT format
                    if "instruction" in data and "input" in data and "output" in data:
                        all_records.append(data)
                    else:
                        # Convert if possible (e.g. proposals might need conversion logic)
                        pass
                except:
                    continue
                    
    print(f"Total records processed: {len(all_records)}")
    
    # Shuffle
    random.shuffle(all_records)
    
    with open(OUTPUT_FILE, "w") as f:
        for r in all_records:
            f.write(json.dumps(r) + "\n")
            
    print(f"Saved {len(all_records)} fine-tuning records to {OUTPUT_FILE}")

if __name__ == "__main__":
    format_finetune()
