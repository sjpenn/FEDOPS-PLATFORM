import os
import sys
import subprocess

def run_training():
    print("🚀 Starting GovCon LoRA Training (MLX)...")
    print("Model: Qwen 2.5 7B Instruct (4-bit)")
    print("Data: data/train.jsonl (19.5k records)")
    
    # Using the CLI interface via subprocess is most robust as it handles arguments parsing perfectly
    cmd = [
        sys.executable, "-m", "mlx_lm.lora",
        "--config", "lora_config.yaml"
    ]
    
    try:
        # Stream output
        process = subprocess.Popen(cmd, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)
        
        # Read stdout line by line
        for line in process.stdout:
            print(line, end="")
            
        process.wait()
        
        if process.returncode == 0:
            print("\n✅ Training Complete!")
            print("Adapter saved to: adapters/")
            print("To fuse and upload: python -m mlx_lm.fuse --upload-name my-govcon-model")
        else:
            print("\n❌ Training Failed.")
            print(process.stderr.read())
            
    except KeyboardInterrupt:
        print("\nTraining interrupted by user.")
        
if __name__ == "__main__":
    # Ensure data exists containing train.jsonl and valid.jsonl
    if not os.path.exists("data/train.jsonl") or not os.path.exists("data/valid.jsonl"):
        print("Error: data/train.jsonl or data/valid.jsonl missing.")
        print("Run scripts/processing/split_train_valid.py first.")
        sys.exit(1)
        
    run_training()
