# Civic Atlas - Quick Start Implementation Guide

## Overview

This guide provides step-by-step instructions to get Civic Atlas running locally for development, and deployment instructions for production.

---

## Prerequisites

### Required Software
- **Python**: 3.11+
- **Node.js**: 18+ (for Next.js frontend)
- **PostgreSQL**: 15+
- **Redis**: 7+
- **Git**: Latest version

### Optional (for production)
- **Docker** & **Docker Compose**: Latest
- **Nginx**: For reverse proxy
- **Meilisearch**: For fast search (or use PostgreSQL full-text)

---

## Local Development Setup

### 1. Clone Repository (Hypothetical)

```bash
git clone https://github.com/your-org/civic-atlas.git
cd civic-atlas
```

### 2. Database Setup

```bash
# Create PostgreSQL database
createdb civic_atlas

# Run schema migrations
psql civic_atlas < database/schema.sql

# Load sample data
psql civic_atlas < database/sample_data.sql

# Create materialized view
psql civic_atlas -c "REFRESH MATERIALIZED VIEW current_officials;"
```

### 3. Backend Setup (FastAPI)

```bash
cd backend

# Create virtual environment
python -m venv venv
source venv/bin/activate  # On Windows: venv\Scripts\activate

# Install dependencies
pip install -r requirements.txt

# Create .env file
cat > .env << EOF
DATABASE_URL=postgresql://localhost/civic_atlas
REDIS_URL=redis://localhost:6379/0
MEILISEARCH_URL=http://localhost:7700
SECRET_KEY=$(openssl rand -hex 32)
ENVIRONMENT=development
EOF

# Run database migrations (if using Alembic)
alembic upgrade head

# Start development server
uvicorn app.main:app --reload --host 0.0.0.0 --port 8000
```

Backend will be available at: `http://localhost:8000`
API docs at: `http://localhost:8000/docs`

### 4. Frontend Setup (Next.js)

```bash
cd frontend

# Install dependencies
npm install

# Create .env.local
cat > .env.local << EOF
NEXT_PUBLIC_API_URL=http://localhost:8000/v1
NEXT_PUBLIC_SITE_URL=http://localhost:3000
EOF

# Start development server
npm run dev
```

Frontend will be available at: `http://localhost:3000`

### 5. Background Workers Setup (Celery)

```bash
cd backend

# Start Celery worker
celery -A app.workers.celery_app worker --loglevel=info

# In a separate terminal, start Celery beat (scheduler)
celery -A app.workers.celery_app beat --loglevel=info

# Optional: Start Flower (monitoring UI)
celery -A app.workers.celery_app flower --port=5555
```

Worker monitoring at: `http://localhost:5555`

### 6. Search Engine Setup (Optional - Meilisearch)

```bash
# Download and run Meilisearch
curl -L https://install.meilisearch.com | sh
./meilisearch --master-key=masterKey123

# Create index and configure
curl -X POST 'http://localhost:7700/indexes' \
  -H 'Authorization: Bearer masterKey123' \
  -H 'Content-Type: application/json' \
  --data-binary '{
    "uid": "civic_atlas",
    "primaryKey": "id"
  }'

# Populate initial data
python scripts/populate_search_index.py
```

---

## Docker Compose Setup (Recommended for Development)

### docker-compose.yml

```yaml
version: '3.8'

services:
  postgres:
    image: postgres:15-alpine
    environment:
      POSTGRES_DB: civic_atlas
      POSTGRES_USER: civicatlas
      POSTGRES_PASSWORD: changeme123
    ports:
      - "5432:5432"
    volumes:
      - postgres_data:/var/lib/postgresql/data
      - ./database/schema.sql:/docker-entrypoint-initdb.d/01-schema.sql
      - ./database/sample_data.sql:/docker-entrypoint-initdb.d/02-data.sql
    healthcheck:
      test: ["CMD-SHELL", "pg_isready -U civicatlas"]
      interval: 10s
      timeout: 5s
      retries: 5

  redis:
    image: redis:7-alpine
    ports:
      - "6379:6379"
    healthcheck:
      test: ["CMD", "redis-cli", "ping"]
      interval: 10s
      timeout: 5s
      retries: 5

  meilisearch:
    image: getmeili/meilisearch:v1.5
    environment:
      MEILI_MASTER_KEY: masterKey123
    ports:
      - "7700:7700"
    volumes:
      - meili_data:/meili_data

  backend:
    build:
      context: ./backend
      dockerfile: Dockerfile
    command: uvicorn app.main:app --host 0.0.0.0 --port 8000 --reload
    ports:
      - "8000:8000"
    environment:
      DATABASE_URL: postgresql://civicatlas:changeme123@postgres/civic_atlas
      REDIS_URL: redis://redis:6379/0
      MEILISEARCH_URL: http://meilisearch:7700
      MEILISEARCH_KEY: masterKey123
      SECRET_KEY: dev-secret-key-change-in-production
      ENVIRONMENT: development
    volumes:
      - ./backend:/app
    depends_on:
      postgres:
        condition: service_healthy
      redis:
        condition: service_healthy

  celery_worker:
    build:
      context: ./backend
      dockerfile: Dockerfile
    command: celery -A app.workers.celery_app worker --loglevel=info
    environment:
      DATABASE_URL: postgresql://civicatlas:changeme123@postgres/civic_atlas
      REDIS_URL: redis://redis:6379/0
      CELERY_BROKER_URL: redis://redis:6379/0
      CELERY_RESULT_BACKEND: redis://redis:6379/0
    volumes:
      - ./backend:/app
    depends_on:
      - postgres
      - redis

  celery_beat:
    build:
      context: ./backend
      dockerfile: Dockerfile
    command: celery -A app.workers.celery_app beat --loglevel=info
    environment:
      DATABASE_URL: postgresql://civicatlas:changeme123@postgres/civic_atlas
      REDIS_URL: redis://redis:6379/0
      CELERY_BROKER_URL: redis://redis:6379/0
    volumes:
      - ./backend:/app
    depends_on:
      - postgres
      - redis

  frontend:
    build:
      context: ./frontend
      dockerfile: Dockerfile
    command: npm run dev
    ports:
      - "3000:3000"
    environment:
      NEXT_PUBLIC_API_URL: http://localhost:8000/v1
    volumes:
      - ./frontend:/app
      - /app/node_modules
    depends_on:
      - backend

volumes:
  postgres_data:
  meili_data:
```

### Start Everything

```bash
# Start all services
docker-compose up -d

# View logs
docker-compose logs -f

# Stop all services
docker-compose down

# Reset everything (including data)
docker-compose down -v
```

Access points:
- Frontend: `http://localhost:3000`
- Backend API: `http://localhost:8000`
- API Docs: `http://localhost:8000/docs`
- Meilisearch: `http://localhost:7700`

---

## Project Structure

```
civic-atlas/
├── backend/
│   ├── app/
│   │   ├── api/
│   │   │   └── v1/
│   │   │       ├── endpoints/
│   │   │       │   ├── countries.py
│   │   │       │   ├── states.py
│   │   │       │   ├── roles.py
│   │   │       │   ├── persons.py
│   │   │       │   ├── terms.py
│   │   │       │   └── search.py
│   │   │       └── router.py
│   │   ├── core/
│   │   │   ├── config.py
│   │   │   ├── security.py
│   │   │   └── database.py
│   │   ├── models/
│   │   │   ├── country.py
│   │   │   ├── state.py
│   │   │   ├── role.py
│   │   │   ├── person.py
│   │   │   └── term.py
│   │   ├── schemas/
│   │   │   ├── country.py
│   │   │   ├── role.py
│   │   │   └── person.py
│   │   ├── services/
│   │   │   ├── role_service.py
│   │   │   └── search_service.py
│   │   ├── workers/
│   │   │   ├── celery_app.py
│   │   │   ├── scrapers/
│   │   │   │   ├── base.py
│   │   │   │   ├── india_gov.py
│   │   │   │   └── pib_rss.py
│   │   │   └── tasks.py
│   │   └── main.py
│   ├── tests/
│   ├── alembic/
│   ├── requirements.txt
│   └── Dockerfile
├── frontend/
│   ├── app/
│   │   ├── (pages)/
│   │   │   ├── page.tsx
│   │   │   ├── countries/
│   │   │   ├── search/
│   │   │   └── compare/
│   │   ├── components/
│   │   │   ├── HierarchyTree.tsx
│   │   │   ├── SearchBar.tsx
│   │   │   ├── PersonCard.tsx
│   │   │   └── TermTimeline.tsx
│   │   ├── lib/
│   │   │   ├── api.ts
│   │   │   └── utils.ts
│   │   └── layout.tsx
│   ├── public/
│   ├── package.json
│   └── Dockerfile
├── database/
│   ├── schema.sql
│   ├── sample_data.sql
│   └── migrations/
├── docs/
│   ├── architecture.md
│   ├── api-specification.md
│   └── auto-update-workflow.md
├── scripts/
│   ├── populate_search_index.py
│   ├── backup_db.sh
│   └── seed_data.py
├── docker-compose.yml
└── README.md
```

---

## Key Implementation Files

### Backend: app/main.py

```python
from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from app.api.v1.router import api_router
from app.core.config import settings

app = FastAPI(
    title="Civic Atlas API",
    version="1.0.0",
    description="Role-centric directory of government officials"
)

# CORS
app.add_middleware(
    CORSMiddleware,
    allow_origins=settings.ALLOWED_ORIGINS,
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# Include API routes
app.include_router(api_router, prefix="/v1")

@app.get("/health")
def health_check():
    return {"status": "healthy"}
```

### Backend: app/api/v1/endpoints/roles.py (Sample)

```python
from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session
from typing import List
from app.core.database import get_db
from app.models.role import Role
from app.models.term import Term
from app.schemas.role import RoleOut, RoleDetail

router = APIRouter(prefix="/roles", tags=["roles"])

@router.get("/", response_model=List[RoleOut])
def list_roles(
    country: str = None,
    state: str = None,
    level: str = None,
    has_current_holder: bool = None,
    skip: int = 0,
    limit: int = 50,
    db: Session = Depends(get_db)
):
    query = db.query(Role)
    
    if country:
        query = query.filter(Role.country_code == country)
    if state:
        query = query.filter(Role.state_code == state)
    if level:
        query = query.filter(Role.level == level)
    if has_current_holder is not None:
        # Join with terms to filter
        if has_current_holder:
            query = query.join(Term).filter(Term.end_date.is_(None))
        else:
            query = query.outerjoin(Term).filter(Term.id.is_(None))
    
    roles = query.offset(skip).limit(limit).all()
    return roles

@router.get("/{role_id}", response_model=RoleDetail)
def get_role(role_id: str, db: Session = Depends(get_db)):
    role = db.query(Role).filter(Role.id == role_id).first()
    if not role:
        raise HTTPException(status_code=404, detail="Role not found")
    
    # Get current term
    current_term = db.query(Term).filter(
        Term.role_id == role_id,
        Term.end_date.is_(None)
    ).first()
    
    # Get historical terms
    historical_terms = db.query(Term).filter(
        Term.role_id == role_id,
        Term.end_date.isnot(None)
    ).order_by(Term.start_date.desc()).limit(10).all()
    
    return {
        **role.__dict__,
        "current_term": current_term,
        "historical_terms": historical_terms
    }
```

### Frontend: app/page.tsx (Home Page)

```typescript
import { SearchBar } from '@/components/SearchBar';
import { CountryGrid } from '@/components/CountryGrid';

export default function Home() {
  return (
    <main className="container mx-auto px-4 py-8">
      <div className="text-center mb-12">
        <h1 className="text-4xl font-bold mb-4">Civic Atlas</h1>
        <p className="text-xl text-gray-600">
          Role-centric directory of government and institutional officials
        </p>
      </div>
      
      <div className="max-w-2xl mx-auto mb-12">
        <SearchBar />
      </div>
      
      <section>
        <h2 className="text-2xl font-semibold mb-6">Browse by Country</h2>
        <CountryGrid />
      </section>
    </main>
  );
}
```

---

## Production Deployment

### Environment Variables (Production)

```bash
# Backend (.env.production)
DATABASE_URL=postgresql://user:pass@db-host:5432/civic_atlas
REDIS_URL=redis://redis-host:6379/0
MEILISEARCH_URL=https://search.civicatlas.org
SECRET_KEY=<strong-random-key>
ENVIRONMENT=production
ALLOWED_ORIGINS=https://civicatlas.org,https://www.civicatlas.org

# Frontend (.env.production)
NEXT_PUBLIC_API_URL=https://api.civicatlas.org/v1
NEXT_PUBLIC_SITE_URL=https://civicatlas.org
```

### Deployment Steps

#### Option 1: AWS (Recommended)

```bash
# 1. Database: AWS RDS PostgreSQL
# 2. Cache: AWS ElastiCache Redis
# 3. Backend: AWS ECS Fargate
# 4. Workers: AWS ECS Fargate (separate task)
# 5. Frontend: Vercel or AWS Amplify
# 6. CDN: CloudFront
# 7. Search: Self-hosted Meilisearch on EC2

# Deploy backend
aws ecs update-service --cluster civic-atlas --service api --force-new-deployment

# Deploy workers
aws ecs update-service --cluster civic-atlas --service workers --force-new-deployment
```

#### Option 2: Kubernetes

```bash
# Apply Kubernetes manifests
kubectl apply -f k8s/namespace.yaml
kubectl apply -f k8s/secrets.yaml
kubectl apply -f k8s/postgres.yaml
kubectl apply -f k8s/redis.yaml
kubectl apply -f k8s/backend.yaml
kubectl apply -f k8s/workers.yaml
kubectl apply -f k8s/ingress.yaml

# Check status
kubectl get pods -n civic-atlas
```

---

## Testing

### Backend Tests

```bash
cd backend

# Install test dependencies
pip install pytest pytest-cov pytest-asyncio

# Run tests
pytest tests/ -v

# With coverage
pytest tests/ --cov=app --cov-report=html
```

### Frontend Tests

```bash
cd frontend

# Run tests
npm test

# E2E tests (Playwright)
npx playwright test
```

---

## Monitoring & Maintenance

### Daily Tasks
- Check scraper logs for failures
- Monitor data quality scores
- Review pending change events

### Weekly Tasks
- Review low-confidence entries
- Update manual overrides if needed
- Check system performance metrics

### Monthly Tasks
- Archive old logs
- Review and optimize queries
- Update documentation

---

## Troubleshooting

### Database Connection Issues

```bash
# Test connection
psql postgresql://localhost/civic_atlas -c "SELECT version();"

# Check connections
SELECT * FROM pg_stat_activity WHERE datname = 'civic_atlas';
```

### Scraper Failures

```bash
# Check Celery worker logs
docker-compose logs celery_worker

# Manually trigger scrape
python scripts/manual_scrape.py --source="PIB" --test
```

### Search Not Working

```bash
# Check Meilisearch health
curl http://localhost:7700/health

# Rebuild index
python scripts/populate_search_index.py --rebuild
```

---

## Performance Optimization

### Database Indexes

```sql
-- Already created in schema, but verify:
SELECT tablename, indexname 
FROM pg_indexes 
WHERE schemaname = 'public' 
ORDER BY tablename;
```

### Query Optimization

```sql
-- Use EXPLAIN ANALYZE for slow queries
EXPLAIN ANALYZE
SELECT r.*, p.full_name 
FROM roles r
JOIN terms t ON t.role_id = r.id
JOIN persons p ON t.person_id = p.id
WHERE t.end_date IS NULL;
```

### Caching Strategy

```python
# Add to API endpoints
from functools import lru_cache

@lru_cache(maxsize=1000)
def get_current_official(role_id: str):
    # ... query database
    pass
```

---

## Next Steps

1. ✅ Set up development environment
2. ✅ Load sample data
3. ✅ Test API endpoints
4. ⬜ Add remaining Indian states
5. ⬜ Implement state-specific scrapers
6. ⬜ Add USA government structure
7. ⬜ Build admin dashboard
8. ⬜ Deploy to production
9. ⬜ Set up monitoring
10. ⬜ Launch!

---

## Resources

- **Documentation**: See `/docs` folder
- **Database Schema**: `database/schema.sql`
- **API Specification**: `docs/api-specification.md`
- **Architecture**: `docs/architecture.md`

---

## Support

For issues and questions:
- GitHub Issues: `https://github.com/your-org/civic-atlas/issues`
- Email: `dev@civicatlas.org`
- Documentation: `https://docs.civicatlas.org`

