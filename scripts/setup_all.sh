#!/bin/bash
set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

echo -e "${YELLOW}🚀 Full RAG + MCP Setup...${NC}\n"

# ── Step 1: Base Infrastructure ──────────────────────────
echo -e "${YELLOW}[1/3] Setting up Infrastructure...${NC}"
cd /home/danukatheja/rag_agents/infra
terraform init -upgrade
terraform apply -auto-approve
echo -e "${GREEN}✅ Infrastructure ready${NC}\n"

# ── Step 2: Run Ingestion ────────────────────────────────
echo -e "${YELLOW}[2/3] Running Ingestion Pipeline...${NC}"
bash /home/danukatheja/rag_agents/ingestion/scripts/run_ingestion.sh
echo -e "${GREEN}✅ Ingestion complete${NC}\n"

# ── Step 3: Deploy MCP ───────────────────────────────────
echo -e "${YELLOW}[3/3] Deploying MCP Server...${NC}"
bash /home/danukatheja/rag_agents/mcp/scripts/deploy_mcp.sh
echo -e "${GREEN}✅ MCP deployed${NC}\n"

echo -e "${GREEN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${GREEN}✅ Everything is ready!${NC}"
echo -e "${GREEN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
