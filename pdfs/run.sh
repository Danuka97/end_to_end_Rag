#!/bin/bash
set -e  # Exit on any error

# ── Colors ───────────────────────────────────────────────
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# ── Config ───────────────────────────────────────────────
PROJECT_ID="project-0a7702f3-9f47-4f42-a38"
REGION="europe-west4"
ZONE="europe-west4-c"
BUCKET_NAME="${PROJECT_ID}-rag-pdfs"
SQL_INSTANCE="rag-instance"
DB_NAME="rag_db"
DB_USER="rag_user"
DB_PASSWORD="yourpassword"

echo -e "${YELLOW}🚀 Starting GCP RAG Setup...${NC}\n"

# ── Step 1: Auth & Project ───────────────────────────────
echo -e "${YELLOW}[1/8] Setting up GCP Project...${NC}"
gcloud config set project $PROJECT_ID
gcloud config set compute/region $REGION
gcloud config set compute/zone $ZONE
echo -e "${GREEN}✅ Project set to $PROJECT_ID${NC}\n"

# ── Step 2: Enable APIs ──────────────────────────────────
echo -e "${YELLOW}[2/8] Enabling Required APIs...${NC}"
gcloud services enable \
  storage.googleapis.com \
  sqladmin.googleapis.com \
  aiplatform.googleapis.com \
  compute.googleapis.com \
  servicenetworking.googleapis.com
echo -e "${GREEN}✅ APIs Enabled${NC}\n"

# ── Step 3: Create GCS Bucket ────────────────────────────
echo -e "${YELLOW}[3/8] Creating GCS Bucket...${NC}"
if gsutil ls gs://$BUCKET_NAME 2>/dev/null; then
  echo -e "${YELLOW}⚠️  Bucket already exists, skipping...${NC}"
else
  gsutil mb -l $REGION gs://$BUCKET_NAME

  # Create a placeholder file to simulate pdfs/ folder
  echo "placeholder" | gsutil cp - gs://$BUCKET_NAME/pdfs/.keep

  echo -e "${GREEN}✅ Bucket created: gs://$BUCKET_NAME${NC}"
fi
echo ""

# ── Step 4: Create Cloud SQL Instance ───────────────────
echo -e "${YELLOW}[4/8] Creating Cloud SQL Instance (this takes ~5 mins)...${NC}"
if gcloud sql instances describe $SQL_INSTANCE 2>/dev/null; then
  echo -e "${YELLOW}⚠️  SQL Instance already exists, skipping...${NC}"
else
  gcloud sql instances create $SQL_INSTANCE \
    --database-version=POSTGRES_16 \
    --tier=db-custom-1-3840 \
    --edition=ENTERPRISE \
    --region=$REGION \
    --storage-type=SSD \
    --storage-size=10GB \
    --backup-start-time=02:00
  echo -e "${GREEN}✅ Cloud SQL Instance created${NC}"
fi
echo ""
# ── Step 5: Create Database ──────────────────────────────
echo -e "${YELLOW}[5/8] Creating Database...${NC}"
gcloud sql databases create $DB_NAME \
  --instance=$SQL_INSTANCE 2>/dev/null || \
  echo -e "${YELLOW}⚠️  Database already exists, skipping...${NC}"
echo -e "${GREEN}✅ Database: $DB_NAME${NC}\n"

# ── Step 6: Create DB User ───────────────────────────────
echo -e "${YELLOW}[6/8] Creating Database User...${NC}"
gcloud sql users create $DB_USER \
  --instance=$SQL_INSTANCE \
  --password=$DB_PASSWORD 2>/dev/null || \
  echo -e "${YELLOW}⚠️  User already exists, skipping...${NC}"
echo -e "${GREEN}✅ User: $DB_USER created${NC}\n"

# ── Step 7: Enable pgvector Extension ───────────────────
echo -e "${YELLOW}[7/8] Enabling pgvector Extension...${NC}"
gcloud sql connect $SQL_INSTANCE --user=$DB_USER --database=$DB_NAME << EOF
CREATE EXTENSION IF NOT EXISTS vector;
\q
EOF
echo -e "${GREEN}✅ pgvector extension enabled${NC}\n"

# ── Step 8: Create .env File ─────────────────────────────
echo -e "${YELLOW}[8/8] Creating .env file...${NC}"
SQL_HOST=$(gcloud sql instances describe $SQL_INSTANCE \
  --format='get(connectionName)')

cat > /home/danukatheja/rag_agents/.env << EOF
# GCP Config
GCP_PROJECT_ID=$PROJECT_ID
GCP_REGION=$REGION
GCS_BUCKET_NAME=$BUCKET_NAME

# Cloud SQL
DB_HOST=/cloudsql/$SQL_HOST
DB_NAME=$DB_NAME
DB_USER=$DB_USER
DB_PASSWORD=$DB_PASSWORD
DB_CONNECTION_NAME=$SQL_HOST
EOF

echo -e "${GREEN}✅ .env file created${NC}\n"

# ── Summary ──────────────────────────────────────────────
echo -e "${GREEN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${GREEN}✅ GCP RAG Setup Complete!${NC}"
echo -e "${GREEN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "📦 GCS Bucket:     gs://$BUCKET_NAME"
echo -e "🗄️  SQL Instance:   $SQL_INSTANCE"
echo -e "🗄️  Database:       $DB_NAME"
echo -e "📄 .env file:      /home/danukatheja/rag_agents/.env"
echo -e "${GREEN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo ""
echo -e "${YELLOW}Next Steps:${NC}"
echo -e "1. Upload PDFs:  gsutil cp ./pdfs/*.pdf gs://$BUCKET_NAME/pdfs/"
echo -e "2. Run pipeline: uv run python src/pipeline.py"