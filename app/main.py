import os
from fastapi import FastAPI, HTTPException
import httpx

app = FastAPI(title="Zero-Trust DevSecOps API")

VAULT_ADDR = os.getenv("VAULT_ADDR", "http://vault:8200")
ROLE_ID_FILE = os.getenv("VAULT_ROLE_ID_FILE", "/run/secrets/vault_role_id")
SECRET_ID_FILE = os.getenv("VAULT_SECRET_ID_FILE", "/run/secrets/vault_secret_id")


def _read_secret_file(path: str) -> str:
    if not os.path.exists(path):
        raise RuntimeError(f"Missing secret file: {path}")
    with open(path, "r", encoding="utf-8") as f:
        return f.read().strip()


@app.get("/health")
def health():
    return {"status": "ok", "auth_mode": "vault-approle-dynamic-db"}


@app.get("/db-lease-check")
def db_lease_check():
    try:
        role_id = _read_secret_file(ROLE_ID_FILE)
        secret_id = _read_secret_file(SECRET_ID_FILE)
        with httpx.Client(timeout=5.0) as client:
            login = client.post(
                f"{VAULT_ADDR}/v1/auth/approle/login",
                json={"role_id": role_id, "secret_id": secret_id},
            )
            login.raise_for_status()
            token = login.json()["auth"]["client_token"]

            creds = client.get(
                f"{VAULT_ADDR}/v1/database/creds/readonly-role",
                headers={"X-Vault-Token": token},
            )
            creds.raise_for_status()
            data = creds.json()
            return {
                "lease_id": data.get("lease_id"),
                "lease_duration_sec": data.get("lease_duration"),
                "username_issued": bool(data["data"].get("username")),
            }
    except Exception as exc:
        raise HTTPException(status_code=503, detail=str(exc)) from exc
