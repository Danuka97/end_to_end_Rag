#!/bin/bash
set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

PROJECT_ID="project-0a7702f3-9f47-4f42-a38"
REGION="europe-west4"
IMAGE="$REGION-docker.pkg.dev/$PROJECT_ID/rag-mcp/mcp-server:latest"

echo -e "${YELLOW}🚀 Deploying MCP Server...${NC}\n"

# ── Step 1: Ensure Artifact Registry exists ──────────────
echo -e "${YELLOW}[1/4] Checking Artifact Registry...${NC}"
gcloud artifacts repositories describe rag-mcp \
  --location=$REGION 2>/dev/null || \
gcloud artifacts repositories create rag-mcp \
  --repository-format=docker \
  --location=$REGION \
  --description="RAG MCP Server"
echo -e "${GREEN}✅ Registry ready${NC}\n"

# ── Step 2: Build Docker Image ───────────────────────────
echo -e "${YELLOW}[2/4] Building Docker Image...${NC}"
cd /home/danukatheja/rag_agents/mcp
docker build -t $IMAGE .
echo -e "${GREEN}✅ Image built${NC}\n"

# ── Step 3: Push Image ───────────────────────────────────
echo -e "${YELLOW}[3/4] Pushing Image...${NC}"
gcloud auth configure-docker $REGION-docker.pkg.dev --quiet
docker push $IMAGE
echo -e "${GREEN}✅ Image pushed${NC}\n"

# ── Step 4: Deploy Cloud Run via Terraform ───────────────
echo -e "${YELLOW}[4/4] Deploying to Cloud Run...${NC}"

# Read outputs from base infra
cd /home/danukatheja/rag_agents/infra
DB_HOST=$(terraform output -raw db_public_ip)
BUCKET_NAME=$(terraform output -raw bucket_name)
DB_SECRET_ID=$(terraform output -raw db_password_secret_id)

# Apply MCP-specific Terraform module (separate state from base infra)
cd /home/danukatheja/rag_agents/infra/mcp
terraform init -upgrade
terraform apply -auto-approve \
  -var="project_id=$PROJECT_ID" \
  -var="region=$REGION" \
  -var="db_host=$DB_HOST" \
  -var="bucket_name=$BUCKET_NAME" \
  -var="db_password_secret_id=$DB_SECRET_ID"

URL=$(terraform output -raw cloud_run_url)

echo -e "${GREEN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${GREEN}✅ MCP Server Deployed!${NC}"
echo -e "🌍 URL   : $URL"
echo -e "🐳 Image : $IMAGE"
echo -e "${GREEN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
