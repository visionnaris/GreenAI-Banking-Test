# GCP Deployment Guide for Gmail Validator

This guide provides step-by-step instructions to deploy the Playwright Gmail validator to Google Cloud Platform.

## Prerequisites

- Google Cloud Project with billing enabled
- `gcloud` CLI installed and configured
- `docker` installed locally
- Access to the GreenAI-Banking-Test repository

## Step 1: Set Up GCP Project

```bash
# Set your project ID
export PROJECT_ID="your-gcp-project-id"

# Set your preferred region
export REGION="us-central1"

# Initialize gcloud with your project
gcloud config set project $PROJECT_ID
```

## Step 2: Enable Required APIs

```bash
# Enable Container Registry API
gcloud services enable containerregistry.googleapis.com

# Enable Cloud Build API
gcloud services enable cloudbuild.googleapis.com

# Enable Cloud Run API
gcloud services enable run.googleapis.com

# Enable Kubernetes Engine API (for GKE deployment)
gcloud services enable container.googleapis.com

# Enable Cloud Logging API
gcloud services enable logging.googleapis.com
```

## Step 3: Build and Push Docker Image

### Option A: Build Locally and Push

```bash
# Clone the repository
git clone https://github.com/visionnaris/GreenAI-Banking-Test.git
cd GreenAI-Banking-Test

# Build the Docker image
docker build -t gmail-validator:latest .

# Tag for GCP Container Registry
docker tag gmail-validator:latest gcr.io/$PROJECT_ID/gmail-validator:latest

# Configure Docker authentication
gcloud auth configure-docker

# Push to Google Container Registry
docker push gcr.io/$PROJECT_ID/gmail-validator:latest
```

### Option B: Use Cloud Build (Recommended)

```bash
# Clone the repository
git clone https://github.com/visionnaris/GreenAI-Banking-Test.git
cd GreenAI-Banking-Test

# Trigger Cloud Build
gcloud builds submit --config=cloudbuild.yaml --substitutions=_PROJECT_ID=$PROJECT_ID

# Monitor the build
gcloud builds log --stream
```

## Step 4: Deploy to Cloud Run

### Quick Deployment

```bash
gcloud run deploy gmail-validator \
  --image gcr.io/$PROJECT_ID/gmail-validator:latest \
  --platform managed \
  --region $REGION \
  --memory 512Mi \
  --cpu 1 \
  --timeout 3600 \
  --set-env-vars PLAYWRIGHT_HEADLESS=true
```

### With Advanced Options

```bash
gcloud run deploy gmail-validator \
  --image gcr.io/$PROJECT_ID/gmail-validator:latest \
  --platform managed \
  --region $REGION \
  --memory 1Gi \
  --cpu 2 \
  --timeout 3600 \
  --max-instances 10 \
  --set-env-vars PLAYWRIGHT_HEADLESS=true \
  --allow-unauthenticated
```

## Step 5: Deploy to GKE (Kubernetes)

### Create a GKE Cluster

```bash
# Create a cluster
gcloud container clusters create gmail-validator-cluster \
  --region $REGION \
  --num-nodes 2 \
  --machine-type n1-standard-2 \
  --enable-autorepair \
  --enable-autoupgrade

# Get cluster credentials
gcloud container clusters get-credentials gmail-validator-cluster --region $REGION
```

### Deploy to Kubernetes

```bash
# Update the image in k8s-deployment.yaml
sed -i "s/YOUR_PROJECT_ID/$PROJECT_ID/g" k8s-deployment.yaml

# Apply the deployment
kubectl apply -f k8s-deployment.yaml

# Check deployment status
kubectl get deployments
kubectl get pods
kubectl get services
```

### Access the Service

```bash
# Get the external IP
kubectl get service gmail-validator-service

# Get service URL
EXTERNAL_IP=$(kubectl get service gmail-validator-service -o jsonpath='{.status.loadBalancer.ingress[0].ip}')
echo "Service URL: http://$EXTERNAL_IP:8080"
```

## Step 6: Configure CI/CD Pipeline

### Option A: GitHub Actions

Create `.github/workflows/deploy-to-gcp.yml`:

```yaml
name: Deploy to GCP

on:
  push:
    branches: [main, develop]

jobs:
  deploy:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v3
      
      - name: Set up Cloud SDK
        uses: google-github-actions/setup-gcloud@v1
        with:
          project_id: ${{ secrets.GCP_PROJECT_ID }}
          service_account_key: ${{ secrets.GCP_SA_KEY }}
          export_default_credentials: true
      
      - name: Build and push Docker image
        run: |
          gcloud builds submit --config=cloudbuild.yaml
      
      - name: Deploy to Cloud Run
        run: |
          gcloud run deploy gmail-validator \
            --image gcr.io/${{ secrets.GCP_PROJECT_ID }}/gmail-validator:latest \
            --platform managed \
            --region us-central1
```

### Option B: Cloud Build Trigger

```bash
# Create a build trigger connected to your GitHub repository
gcloud builds create gmail-validator-trigger \
  --repo-url https://github.com/visionnaris/GreenAI-Banking-Test \
  --repo-branch main \
  --build-config cloudbuild.yaml
```

## Step 7: Monitor and Manage

### View Logs

```bash
# Cloud Run logs
gcloud run logs read gmail-validator --region $REGION

# GKE logs
kubectl logs -f deployment/gmail-validator

# Cloud Logging
gcloud logging read "resource.type=cloud_run_revision AND resource.labels.service_name=gmail-validator" --limit 50
```

### Update Deployment

```bash
# Cloud Run
gcloud run deploy gmail-validator \
  --image gcr.io/$PROJECT_ID/gmail-validator:latest \
  --region $REGION

# Kubernetes
kubectl set image deployment/gmail-validator \
  gmail-validator=gcr.io/$PROJECT_ID/gmail-validator:latest
```

### Delete Deployment

```bash
# Cloud Run
gcloud run services delete gmail-validator --region $REGION

# Kubernetes
kubectl delete -f k8s-deployment.yaml
gcloud container clusters delete gmail-validator-cluster --region $REGION
```

## Step 8: Set Up Secrets (Optional)

For storing sensitive credentials:

```bash
# Create secret for test credentials
echo -n "your-test-email@gmail.com" | gcloud secrets create test-email --data-file=-
echo -n "your-test-password" | gcloud secrets create test-password --data-file=-

# Reference in Cloud Run
gcloud run deploy gmail-validator \
  --set-env-vars TEST_EMAIL=test-email,TEST_PASSWORD=test-password \
  --image gcr.io/$PROJECT_ID/gmail-validator:latest \
  --region $REGION
```

## Troubleshooting

### Issue: Build fails with "No space left"
```bash
# Increase machine type for build
gcloud builds submit --config=cloudbuild.yaml --substitutions=_MACHINE_TYPE=N1_HIGHCPU_8
```

### Issue: Timeout errors
```bash
# Increase timeout in cloudbuild.yaml or deployment
gcloud run deploy gmail-validator \
  --timeout 3600 \
  --image gcr.io/$PROJECT_ID/gmail-validator:latest
```

### Issue: Container cannot start
```bash
# Check logs
gcloud run logs read gmail-validator --region $REGION --limit 50

# Check image exists
gcloud container images list --repository=gcr.io/$PROJECT_ID
```

### Issue: Playwright browser not found
```bash
# Ensure Dockerfile has: RUN playwright install
# Rebuild with: docker build --no-cache -t ...
```

## Cost Optimization

- Use **Cloud Run** for periodic jobs (pay per execution)
- Use **GKE** for continuous workloads with reserved instances
- Set up **resource limits** to prevent runaway costs
- Use **Cloud Scheduler** to trigger jobs at specific times

## Next Steps

1. Configure monitoring alerts
2. Set up automated backups
3. Implement auto-scaling policies
4. Add custom metrics and dashboards
5. Integrate with existing logging systems

For more information, visit:
- [Google Cloud Run Documentation](https://cloud.google.com/run/docs)
- [Google Kubernetes Engine Documentation](https://cloud.google.com/kubernetes-engine/docs)
- [Playwright Documentation](https://playwright.dev)
