import os
import sys
import glob
from PyPDF2 import PdfReader
from docx import Document
import json
import argparse

OUTPUT_FILE = "data/ready/proposals.jsonl"

def extract_text_from_pdf(filepath):
    try:
        reader = PdfReader(filepath)
        text = ""
        for page in reader.pages:
            text += page.extract_text() + "\n"
        return text
    except Exception as e:
        print(f"Error reading PDF {filepath}: {e}")
        return ""

def extract_text_from_docx(filepath):
    try:
        doc = Document(filepath)
        return "\n".join([p.text for p in doc.paragraphs])
    except Exception as e:
        print(f"Error reading Docx {filepath}: {e}")
        return ""

def ingest_proposals(source_dir):
    print(f"Scanning {source_dir} for proposals...")
    
    records = []
    
    # Walk directory
    for root, dirs, files in os.walk(source_dir):
        for file in files:
            filepath = os.path.join(root, file)
            text = ""
            
            if file.lower().endswith(".pdf"):
                text = extract_text_from_pdf(filepath)
            elif file.lower().endswith(".docx"):
                text = extract_text_from_docx(filepath)
            else:
                continue
                
            if len(text.strip()) < 100:
                print(f"Skipping {file}: Too short or empty.")
                continue
                
            # Create generic record
            # Privacy Note: This script runs locally, so data stays local.
            record = {
                "source": "proposal",
                "filename": file,
                "path": filepath,
                "content": text
            }
            records.append(record)
            print(f"Ingested {file} ({len(text)} chars)")

    # Save
    os.makedirs(os.path.dirname(OUTPUT_FILE), exist_ok=True)
    with open(OUTPUT_FILE, "w") as f:
        for r in records:
            f.write(json.dumps(r) + "\n")
            
    print(f"Successfully ingested {len(records)} proposals to {OUTPUT_FILE}")

if __name__ == "__main__":
    parser = argparse.ArgumentParser(description="Ingest local proposal files")
    parser.add_argument("source_dir", help="Directory containing PDF/Docx proposals")
    args = parser.parse_args()
    
    if os.path.isdir(args.source_dir):
        ingest_proposals(args.source_dir)
    else:
        print(f"Invalid directory: {args.source_dir}")
