# Civic Atlas - System Architecture

## Executive Summary

Civic Atlas is a production-grade, role-centric directory platform for government and institutional officials. The system automatically maintains current and historical position data through scheduled ingestion from official sources.

**Core Principle**: Roles are permanent entities. People occupy roles for terms. Terms have start/end dates and track transitions.

---

## 1. System Architecture Overview

### High-Level Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                    CLIENT TIER                              │
│  ┌─────────────┐  ┌─────────────┐  ┌─────────────┐        │
│  │   Web App   │  │  Mobile Web │  │  Admin UI   │        │
│  │  (Next.js)  │  │ (Responsive)│  │   (React)   │        │
│  └──────┬──────┘  └──────┬──────┘  └──────┬──────┘        │
└─────────┼─────────────────┼─────────────────┼──────────────┘
          │                 │                 │
          └─────────────────┼─────────────────┘
                            │
                     HTTPS/REST API
                            │
┌─────────────────────────────────────────────────────────────┐
│                   APPLICATION TIER                          │
│  ┌────────────────────────────────────────────────────┐    │
│  │            API Gateway (Nginx/Traefik)             │    │
│  └─────────────────────┬──────────────────────────────┘    │
│                        │                                    │
│  ┌─────────────────────┴──────────────────────────────┐    │
│  │         FastAPI Application Servers (3+)           │    │
│  │  ┌──────────────┐  ┌──────────────┐               │    │
│  │  │  REST API    │  │  GraphQL     │               │    │
│  │  │  Endpoints   │  │  (Optional)  │               │    │
│  │  └──────────────┘  └──────────────┘               │    │
│  └─────────────────────┬──────────────────────────────┘    │
└────────────────────────┼───────────────────────────────────┘
                         │
          ┌──────────────┼──────────────┐
          │              │              │
┌─────────▼────────┐ ┌──▼────────┐ ┌──▼─────────────────┐
│   PostgreSQL     │ │ Redis     │ │  Meilisearch       │
│   Primary DB     │ │ Cache +   │ │  Full-Text Search  │
│   (replicated)   │ │ Sessions  │ │  Engine            │
└──────────────────┘ └───────────┘ └────────────────────┘
                         │
┌─────────────────────────────────────────────────────────────┐
│                   BACKGROUND WORKER TIER                    │
│  ┌────────────────────────────────────────────────────┐    │
│  │        Celery Workers (Python) / BullMQ (Node)     │    │
│  │                                                     │    │
│  │  ┌──────────────┐  ┌──────────────┐              │    │
│  │  │  Scraper     │  │  Data        │              │    │
│  │  │  Jobs        │  │  Validator   │              │    │
│  │  └──────────────┘  └──────────────┘              │    │
│  │                                                     │    │
│  │  ┌──────────────┐  ┌──────────────┐              │    │
│  │  │  Term Auto   │  │  Change      │              │    │
│  │  │  Closer      │  │  Detector    │              │    │
│  │  └──────────────┘  └──────────────┘              │    │
│  └─────────────────────┬───────────────────────────────┘    │
└────────────────────────┼───────────────────────────────────┘
                         │
              ┌──────────┴──────────┐
              │                     │
    ┌─────────▼──────────┐  ┌──────▼─────────┐
    │  Message Queue     │  │  Object Store  │
    │  (RabbitMQ/Redis)  │  │  (S3/MinIO)    │
    │                    │  │  for portraits │
    └────────────────────┘  └────────────────┘
                         │
┌─────────────────────────────────────────────────────────────┐
│                   DATA SOURCES (External)                   │
│                                                             │
│  • gov.in APIs          • State Gov Portals                │
│  • PIB RSS/API          • Parliament/Assembly sites        │
│  • WHO Official API     • UN Data API                      │
│  • Wikipedia (fallback) • Official Gazettes               │
└─────────────────────────────────────────────────────────────┘
```

---

## 2. Component Details

### 2.1 Frontend (Next.js)

**Technology**: Next.js 14+ (App Router), React 18+, TypeScript, Tailwind CSS

**Key Features**:
- Server-side rendering for SEO and performance
- Static generation for country/state landing pages
- Client-side navigation for interactive exploration
- Progressive Web App (PWA) support
- Dark mode support

**Pages**:
```
/                           → Home (global search + featured countries)
/countries                  → Country listing
/countries/india            → India overview
/countries/india/national   → National government structure
/countries/india/states     → State listing
/countries/india/states/andhra-pradesh → State detail
/search?q=governor          → Search results
/roles/:roleId              → Role detail + current holder
/people/:personId           → Person profile + term history
/compare/chief-ministers    → Cross-state comparison
/historical?year=2020       → Historical snapshot
```

**Key Components**:
- `<HierarchyTree>` - Expandable org chart
- `<SearchBar>` - Global autocomplete search
- `<PersonCard>` - Compact person display
- `<TermTimeline>` - Visual term history
- `<ComparisonTable>` - Multi-entity comparison
- `<BreadcrumbNav>` - Context navigation

### 2.2 Backend API (FastAPI)

**Technology**: FastAPI (Python 3.11+), SQLAlchemy 2.0, Pydantic v2

**Architecture Pattern**: Clean Architecture / Hexagonal

**Directory Structure**:
```
app/
├── api/
│   ├── v1/
│   │   ├── endpoints/
│   │   │   ├── countries.py
│   │   │   ├── states.py
│   │   │   ├── roles.py
│   │   │   ├── people.py
│   │   │   ├── terms.py
│   │   │   └── search.py
│   │   └── router.py
│   └── dependencies.py
├── core/
│   ├── config.py
│   ├── security.py
│   └── logging.py
├── models/
│   ├── country.py
│   ├── state.py
│   ├── role.py
│   ├── person.py
│   └── term.py
├── schemas/
│   ├── country.py
│   ├── role.py
│   ├── person.py
│   └── term.py
├── services/
│   ├── role_service.py
│   ├── person_service.py
│   └── search_service.py
├── repositories/
│   ├── base.py
│   ├── role_repository.py
│   └── term_repository.py
└── main.py
```

**Key Design Patterns**:
- Repository pattern for data access
- Service layer for business logic
- Dependency injection via FastAPI
- DTO pattern via Pydantic schemas

### 2.3 Database (PostgreSQL)

**Version**: PostgreSQL 15+

**Key Features**:
- Normalized schema with proper foreign keys
- Composite indexes for common query patterns
- Full-text search indexes (GIN)
- Partitioning for large tables (terms, audit logs)
- Streaming replication for read replicas

**Performance Optimizations**:
- Materialized views for current officials
- Partial indexes for active terms
- Connection pooling (PgBouncer)
- Query result caching (Redis)

### 2.4 Search Engine (Meilisearch)

**Purpose**: Fast, typo-tolerant search for roles and people

**Indexed Documents**:
```json
{
  "id": "person_123",
  "type": "person",
  "name": "Narendra Modi",
  "current_role": "Prime Minister of India",
  "current_role_id": "role_45",
  "country": "India",
  "state": null,
  "branch": "Executive",
  "searchable_text": "Narendra Modi Prime Minister India Executive"
}
```

**Search Features**:
- Instant results (<50ms)
- Typo tolerance
- Synonym support (PM → Prime Minister)
- Faceted filtering (country, branch, state)
- Highlighted results

### 2.5 Background Workers (Celery)

**Technology**: Celery + Redis (broker) + PostgreSQL (result backend)

**Worker Types**:

1. **Scraper Workers** (4+ workers)
   - Fetch data from external sources
   - Rate-limited, respects robots.txt
   - Failure retry with exponential backoff

2. **Validator Workers** (2 workers)
   - Validate scraped data
   - Cross-reference multiple sources
   - Calculate confidence scores

3. **Update Workers** (2 workers)
   - Apply validated updates to database
   - Close expired terms
   - Create new terms
   - Update search index

4. **Scheduled Jobs**:
   - Daily: Check all national positions
   - Weekly: Check state positions
   - Monthly: Archive old data
   - Continuous: Monitor PIB/WHO feeds

---

## 3. Data Flow

### 3.1 User Query Flow

```
User enters search "Chief Minister Karnataka"
    ↓
Next.js frontend sends request to /api/v1/search
    ↓
API checks Redis cache (miss)
    ↓
API queries Meilisearch
    ↓
Results returned with person + current term data
    ↓
Response cached in Redis (TTL: 5 minutes)
    ↓
Frontend renders results with current holder
```

### 3.2 Auto-Update Flow

```
Cron triggers daily scraper job
    ↓
Scraper fetches India national executive positions from pib.gov.in
    ↓
Extract current holder names + dates
    ↓
Compare with database current_terms view
    ↓
MISMATCH DETECTED: Prime Minister role shows different person
    ↓
Validator worker fetches from 2+ additional sources
    ↓
Confidence score > 0.8 → Auto-update approved
    ↓
Update worker:
  1. Sets end_date on old term (yesterday)
  2. Creates new term with start_date (today)
  3. Logs change in audit table
    ↓
Invalidate relevant caches
    ↓
Update Meilisearch index
    ↓
Send notification to admin dashboard (optional)
```

### 3.3 Historical Query Flow

```
User requests "Who was PM of India in 2015?"
    ↓
API receives: GET /api/v1/roles/prime-minister-india?date=2015-06-15
    ↓
Query database:
  SELECT p.* FROM persons p
  JOIN terms t ON t.person_id = p.id
  WHERE t.role_id = 'prime-minister-india'
    AND t.start_date <= '2015-06-15'
    AND (t.end_date >= '2015-06-15' OR t.end_date IS NULL)
    ↓
Return: Narendra Modi (term: 2014-05-26 to present)
```

---

## 4. Scalability Considerations

### 4.1 Horizontal Scaling

- **API Servers**: Stateless, can scale to 10+ instances
- **Workers**: Can scale to 20+ workers for scraping workload
- **Database**: Read replicas for query distribution
- **Search**: Meilisearch supports clustering

### 4.2 Caching Strategy

**Layer 1: Browser Cache**
- Static assets: 1 year
- API responses: 5 minutes (with ETag)

**Layer 2: CDN (Cloudflare/Fastly)**
- Country/state landing pages: 1 hour
- Person profile pages: 15 minutes

**Layer 3: Redis Cache**
- Current role holders: 5 minutes
- Search results: 3 minutes
- Historical queries: 1 hour

**Layer 4: PostgreSQL Query Cache**
- Materialized views refreshed every 10 minutes

### 4.3 Performance Targets

- **Page Load**: <2s (First Contentful Paint)
- **Search Response**: <100ms (p95)
- **API Response**: <200ms (p95)
- **Database Query**: <50ms (p95)
- **Update Latency**: <15 minutes from source publication

---

## 5. Security & Compliance

### 5.1 Security Measures

- **Authentication**: JWT tokens for admin panel
- **Authorization**: Role-based access control (RBAC)
- **Rate Limiting**: 100 req/min per IP (public API)
- **Input Validation**: Pydantic schemas + SQL parameterization
- **XSS Protection**: CSP headers, sanitized output
- **HTTPS**: TLS 1.3 only, HSTS enabled
- **Secrets Management**: Environment variables + Vault

### 5.2 Data Privacy

- **No PII**: Only public official information
- **Source Attribution**: All data linked to official sources
- **Right to Accuracy**: Admin override for corrections
- **Audit Trail**: All changes logged with timestamp + source

### 5.3 Reliability

- **Uptime Target**: 99.9% (SLA)
- **Backup Strategy**: Daily PostgreSQL backups (retained 30 days)
- **Disaster Recovery**: Point-in-time recovery (PITR)
- **Monitoring**: Prometheus + Grafana
- **Alerting**: PagerDuty for critical failures

---

## 6. Monitoring & Observability

### 6.1 Metrics (Prometheus)

- API request rate, latency, error rate
- Database connection pool usage
- Cache hit/miss ratio
- Scraper success/failure rate
- Worker queue length
- Search query performance

### 6.2 Logging (Structured)

- Application logs: JSON format, centralized (ELK/Loki)
- Access logs: Nginx format
- Audit logs: All data changes with provenance

### 6.3 Tracing (OpenTelemetry)

- End-to-end request tracing
- Database query tracing
- External API call tracing

---

## 7. Deployment Architecture

### 7.1 Infrastructure (Cloud-Native)

**Option A: AWS**
```
- ECS Fargate for API containers
- RDS PostgreSQL (Multi-AZ)
- ElastiCache Redis
- ECS for Celery workers
- S3 for static assets + portraits
- CloudFront CDN
- Route 53 DNS
- ACM for SSL certificates
```

**Option B: Kubernetes (Self-Hosted or GKE/EKS)**
```
- Kubernetes cluster (3+ nodes)
- PostgreSQL via operator (Zalando/Crunchy)
- Redis via Helm chart
- Celery workers as CronJobs/Deployments
- MinIO for object storage
- Nginx Ingress Controller
- cert-manager for SSL
```

### 7.2 CI/CD Pipeline

```
GitHub → GitHub Actions → Build Docker Images → Push to Registry
    ↓
Run Tests (pytest, integration tests)
    ↓
Staging Deployment (auto)
    ↓
Manual Approval
    ↓
Production Deployment (blue-green)
    ↓
Automated Smoke Tests
    ↓
Rollback on Failure
```

---

## 8. Future Enhancements

### Phase 2 (6-12 months)
- GraphQL API for flexible queries
- Real-time notifications (WebSocket)
- Mobile apps (React Native)
- Email alerts for role changes
- API for third-party integrations

### Phase 3 (12-24 months)
- Machine learning for data validation
- Natural language query interface
- Automatic source discovery
- Expanded country coverage (50+ countries)
- Organizational chart visualization (D3.js)

---

## 9. Cost Estimation (Monthly, AWS Medium Scale)

| Service | Specification | Cost |
|---------|--------------|------|
| EC2 (API) | 3x t3.medium | $75 |
| RDS PostgreSQL | db.t3.large Multi-AZ | $180 |
| ElastiCache | cache.t3.small | $35 |
| S3 + CloudFront | 100GB storage, 1TB transfer | $40 |
| EC2 (Workers) | 4x t3.small spot | $30 |
| Meilisearch | t3.medium | $35 |
| Data Transfer | Estimate | $50 |
| **Total** | | **~$445/month** |

Self-hosted (Kubernetes) could reduce costs by 40-60%.

---

## 10. Success Metrics

**Technical KPIs**:
- API uptime: >99.9%
- Search latency: <100ms p95
- Data freshness: <24 hours
- Scraper success rate: >95%

**Product KPIs**:
- Daily active users
- Search queries per user
- Average session duration
- Return visitor rate
- Data accuracy (manual audit)

**Data Quality KPIs**:
- Coverage: % of roles with current holder
- Accuracy: % of entries verified from 2+ sources
- Timeliness: Avg lag between real-world change and system update
- Completeness: % of fields populated per person/role

