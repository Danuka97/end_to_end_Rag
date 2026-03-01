#!/bin/bash
# filepath: /home/danukatheja/rag_agents/scripts/setup.sh
set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

echo -e "${YELLOW}🚀 RAG Setup Starting...${NC}\n"

# ── Step 1: Terraform ────────────────────────────────────
echo -e "${YELLOW}[1/5] Running Terraform...${NC}"
cd /home/danukatheja/rag_agents/infra
terraform init -upgrade
terraform apply -auto-approve

# ── Step 2: Get Outputs ──────────────────────────────────
echo -e "${YELLOW}[2/5] Reading Outputs...${NC}"
BUCKET_NAME=$(terraform output -raw bucket_name)
DB_IP=$(terraform output -raw db_public_ip)
DB_CONNECTION=$(terraform output -raw db_connection_name)
DB_PASSWORD=$(terraform output -raw db_password)
echo -e "${GREEN}✅ Outputs fetched${NC}\n"

# ── Step 3: Generate .env ────────────────────────────────
echo -e "${YELLOW}[3/5] Generating .env...${NC}"
cat > /home/danukatheja/rag_agents/.env << EOF
GCP_PROJECT_ID=project-0a7702f3-9f47-4f42-a38
GCP_REGION=europe-west4
GCS_BUCKET_NAME=$BUCKET_NAME
DB_HOST=$DB_IP
DB_NAME=rag_db
DB_USER=rag_user
DB_PASSWORD=$DB_PASSWORD
DB_CONNECTION_NAME=$DB_CONNECTION
EOF
echo -e "${GREEN}✅ .env created${NC}\n"

# ── Step 4: Upload PDFs ──────────────────────────────────
echo -e "${YELLOW}[4/5] Uploading PDFs...${NC}"
cd /home/danukatheja/rag_agents
if ls pdfs/*.pdf 2>/dev/null; then
  gsutil -m cp pdfs/*.pdf gs://$BUCKET_NAME/pdfs/
  echo -e "${GREEN}✅ PDFs Uploaded${NC}\n"
else
  echo -e "${RED}⚠️  No PDFs found in ./pdfs - add PDFs first!${NC}\n"
fi

# ── Step 5: Run Pipeline ─────────────────────────────────
echo -e "${YELLOW}[5/5] Running Pipeline...${NC}"
cd /home/danukatheja/rag_agents
uv run python src/pipeline.py

echo -e "${GREEN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${GREEN}✅ All Done!${NC}"
echo -e "📦 Bucket : gs://$BUCKET_NAME"
echo -e "🗄️  DB IP   : $DB_IP"
echo -e "${GREEN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"