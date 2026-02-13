import json
import random
import os

INPUT_FILE = "data/corpus_finetune.jsonl"
TRAIN_FILE = "data/train.jsonl"
VALID_FILE = "data/valid.jsonl"
SPLIT_RATIO = 0.95

def split_data():
    print(f"Loading {INPUT_FILE}...")
    with open(INPUT_FILE, "r") as f:
        lines = f.readlines()
        
    random.shuffle(lines)
    
    split_idx = int(len(lines) * SPLIT_RATIO)
    train_data = lines[:split_idx]
    valid_data = lines[split_idx:]
    
    print(f"Splitting {len(lines)} records:")
    print(f"  Train: {len(train_data)}")
    print(f"  Valid: {len(valid_data)}")
    
    with open(TRAIN_FILE, "w") as f:
        f.writelines(train_data)
        
    with open(VALID_FILE, "w") as f:
        f.writelines(valid_data)
        
    print("Done.")

if __name__ == "__main__":
    split_data()
