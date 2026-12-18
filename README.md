# Zero-Trust DevSecOps Platform

A Zero-Trust FastAPI + PostgreSQL + HashiCorp Vault reference architecture with hardened containers, dynamic database credentials via AppRole, and automated GitHub Actions security gates (Gitleaks, Bandit, Trivy Config, Trivy Image SARIF, and CycloneDX SBOM).

## Engineering Case Study & Interview Notes

- AppRole Credential Isolation (vault-data :ro): init-vault.sh provisions AppRole credentials into shared storage while the api container mounts /vault/secrets as read-only (:ro).
- Container Hardening (cap_drop: ALL + read_only: true): Dropping Linux capabilities and enforcing a read-only root filesystem shrinks blast radius; runtime scratch paths use tmpfs.
- Non-Root Multi-Stage Build: app/Dockerfile separates dependency installation from runtime and runs uvicorn under UID/GID 10001:10001.
- Shift-Left & Supply-Chain Gates: Every push/PR to main runs Gitleaks, Bandit, Trivy Config, Trivy Image SARIF, and CycloneDX SBOM.
- Real-World Gate Trade-offs: Catching transitive CVEs (such as the Starlette 0.41.3 -> 1.11.0 fix in commit 22ad8a1) demonstrates that severity gates work without weakening security controls.

## Repository Structure

- .github/workflows/devsecops-pipeline.yml
- .gitleaks.toml & .trivyignore
- app/Dockerfile, app/main.py, app/requirements.txt
- vault/scripts/init-vault.sh
- docker-compose.yml
