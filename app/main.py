import os
import socket
from datetime import datetime, timezone
from fastapi import FastAPI

app = FastAPI(
    title="Zero-Trust Azure DevSecOps Microservice",
    version="1.0.0",
)

@app.get("/")
def read_root():
    secret_message = os.getenv(
        "WELCOME_MESSAGE",
        "Running locally (Key Vault secret not attached)",
    )
    return {
        "status": "online",
        "architecture": "Zero-Trust Azure Landing Zone",
        "secret_from_key_vault": secret_message,
        "hostname": socket.gethostname(),
        "timestamp_utc": datetime.now(timezone.utc).isoformat(),
    }

@app.get("/health")
def health_check():
    return {"status": "healthy"}
