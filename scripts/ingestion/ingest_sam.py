import os
import time
import requests
import json
from datetime import datetime, timedelta

API_KEY = os.environ.get("SAM_API_KEY")
BASE_URL = "https://api.sam.gov/prod/opportunities/v2/search"
OUTPUT_DIR = "data/raw/sam"
LIMIT = 1000
TARGET_COUNT = 10000

def fetch_sam_opportunities():
    if not API_KEY:
        print("❌ Error: SAM_API_KEY environment variable not set.")
        print("Please export SAM_API_KEY='your_key_here' and try again.")
        return

    os.makedirs(OUTPUT_DIR, exist_ok=True)
    
    # Loop through last 12 months in 30-day chunks to avoid "Date range" errors and depth limits
    # Start from 1 year ago
    current_start = datetime.now() - timedelta(days=365)
    final_end = datetime.now()
    
    offset = 0
    total_fetched = 0
    
    print(f"Starting SAM.gov ingestion. Target: {TARGET_COUNT} records.")
    
    while current_start < final_end and total_fetched < TARGET_COUNT:
        # Define chunk (30 days)
        current_end = current_start + timedelta(days=30)
        if current_end > final_end:
            current_end = final_end
            
        posted_from = current_start.strftime("%m/%d/%Y")
        posted_to = current_end.strftime("%m/%d/%Y")
        
        print(f"Fetching chunk: {posted_from} to {posted_to}...")
        
        chunk_offset = 0
        while True:
            params = {
                "api_key": API_KEY,
                "limit": LIMIT,
                "offset": chunk_offset,
                "postedFrom": posted_from,
                "postedTo": posted_to,
                "active": "true" 
            }
            
            try:
                response = requests.get(BASE_URL, params=params)
                
                if response.status_code != 200:
                    print(f"Error {response.status_code}: {response.text}")
                    break
                    
                data = response.json()
                opportunities = data.get("opportunitiesData", [])
                
                if not opportunities:
                    # No more data in this chunk
                    break
                
                batch_count = len(opportunities)
                total_fetched += batch_count
                
                # Save batch
                batch_file = os.path.join(OUTPUT_DIR, f"sam_{posted_from.replace('/','-')}_{chunk_offset}.json")
                with open(batch_file, "w") as f:
                    json.dump(opportunities, f, indent=2)
                    
                print(f"  Saved {batch_count} records. Total: {total_fetched}")
                
                if total_fetched >= TARGET_COUNT:
                    break
                    
                chunk_offset += batch_count
                
                # Rate limiting
                time.sleep(0.5)
                
            except Exception as e:
                print(f"Exception: {e}")
                break
                
        # Move to next Time Chunk
        current_start = current_end + timedelta(days=1)


    print(f"Ingestion complete. Total records: {total_fetched}")

if __name__ == "__main__":
    fetch_sam_opportunities()
