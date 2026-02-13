import os
import glob
import json
import sys
sys.path.append(os.path.abspath(os.path.join(os.path.dirname(__file__), "../..")))
from scripts.processing.clean_text import clean_text

INPUT_DIR = "data/raw/sam"
OUTPUT_FILE = "data/ready/sam_opportunities.jsonl"

def process_sam():
    print("Processing SAM.gov Raw Data...")
    
    files = glob.glob(os.path.join(INPUT_DIR, "*.json"))
    if not files:
        print("No SAM data found in data/raw/sam/")
        return

    count = 0
    with open(OUTPUT_FILE, "w") as out_f:
        for filepath in files:
            try:
                with open(filepath, "r") as in_f:
                    data = json.load(in_f)
                    
                    for opp in data:
                        # Extract relevant fields
                        title = opp.get("title", "")
                        desc = opp.get("description", "")
                        
                        # Sometimes description is a link or just metadata.
                        # Real training data needs the actual text content.
                        # For now, we use title + type as input, and description if available.
                        # SAM API description often contains HTML or just links.
                        
                        # Handle Type (Can be string or dict)
                        raw_type = opp.get("type", "Opportunity")
                        if isinstance(raw_type, dict):
                            solType = raw_type.get("value", "Opportunity")
                        else:
                            solType = str(raw_type)

                        # Handle Hierarchy
                        orgStructure = opp.get("organizationHierarchy")
                        if orgStructure and isinstance(orgStructure, list) and len(orgStructure) > 0:
                            agency = orgStructure[0].get("name", "Unknown Agency")
                        else:
                            agency = "Unknown Agency"
                        
                        if not title:
                            continue
                            
                        # Cleaning
                        # Remove HTML tags if any (simple regex)
                        import re
                        clean_desc = re.sub(r'<[^>]+>', '', desc)
                        clean_desc = clean_text(clean_desc)
                        
                        # Create Training Pair:
                        # Task: Summarize/Classify
                        
                        # 1. Summarization / Extraction
                        ft_record = {
                            "instruction": f"Extract the key requirements for this {solType} from {agency}.",
                            "input": f"Title: {title}\nDescription: {clean_desc}",
                            "output": f"This is a {solType} from {agency} regarding {title}." 
                            # Note: Real output requires better heuristics or existing summaries.
                            # For pre-training/RAG, the raw content is most valuable.
                        }
                        
                        # RAG Record
                        rag_record = {
                            "source": "sam_gov",
                            "content": f"{title}\n{clean_desc}",
                            "metadata": {
                                "id": opp.get("solicitationNumber"),
                                "agency": agency,
                                "date": opp.get("postedDate")
                            }
                        }
                        
                        # We save RAG format into the JSONL for format_rag.py to pick up
                        # We save FT format for finetuning
                        
                        # Let's save a combined record or just the FT one?
                        # format_rag.py looks for "content" or "input/output".
                        # Let's save rag_record style for maximum flexibility per Plan.
                        
                        out_f.write(json.dumps(rag_record) + "\n")
                        count += 1
                        
            except Exception as e:
                print(f"Error processing {filepath}: {e}")
                
    print(f"Processed {count} SAM opportunities into {OUTPUT_FILE}")

if __name__ == "__main__":
    # Ensure package import works from script root
    import sys
    sys.path.append(".")
    process_sam()
