# Civic Atlas - Auto-Update Workflow

## Overview

The auto-update system keeps Civic Atlas current without manual intervention. It combines scheduled scraping, intelligent change detection, multi-source verification, and automated term management.

---

## Architecture Overview

```
┌─────────────────────────────────────────────────────────────────┐
│                     CRON SCHEDULER                              │
│  Every 6 hours: National positions                             │
│  Every 24 hours: State positions                               │
│  Every 1 hour: WHO/UN positions                                │
│  Every 30 min: PIB RSS feed                                    │
└────────────────────┬────────────────────────────────────────────┘
                     │
                     ▼
┌─────────────────────────────────────────────────────────────────┐
│                  SCRAPER ORCHESTRATOR                           │
│  • Selects data sources based on schedule                      │
│  • Distributes work to scraper workers                         │
│  • Handles rate limiting and retries                           │
│  • Logs all runs to scrape_logs table                          │
└────────────────────┬────────────────────────────────────────────┘
                     │
        ┌────────────┴────────────┬──────────────┐
        ▼                         ▼              ▼
┌──────────────┐         ┌──────────────┐  ┌──────────────┐
│  Scraper     │         │  Scraper     │  │  Scraper     │
│  Worker 1    │         │  Worker 2    │  │  Worker 3    │
│  (gov.in)    │         │  (PIB)       │  │  (WHO)       │
└──────┬───────┘         └──────┬───────┘  └──────┬───────┘
       │                        │                 │
       └────────────────────────┼─────────────────┘
                                │
                     Raw Data (JSON)
                                │
                                ▼
┌─────────────────────────────────────────────────────────────────┐
│                    DATA VALIDATOR                               │
│  • Parse and normalize data                                    │
│  • Cross-reference with existing database                      │
│  • Detect mismatches (change candidates)                       │
│  • Calculate confidence scores                                 │
└────────────────────┬────────────────────────────────────────────┘
                     │
            ┌────────┴────────┐
            │                 │
    HIGH CONFIDENCE    LOW CONFIDENCE
    (score > 0.8)      (score < 0.8)
            │                 │
            ▼                 ▼
┌──────────────────┐  ┌──────────────────┐
│  AUTO-APPROVER   │  │  MULTI-SOURCE    │
│                  │  │  VERIFIER        │
│  • Auto-apply    │  │                  │
│    updates       │  │  • Fetch from    │
│                  │  │    2+ sources    │
│  • Close old     │  │  • Re-calculate  │
│    terms         │  │    confidence    │
│                  │  │  • Queue for     │
│  • Create new    │  │    manual review │
│    terms         │  │    if still low  │
└────────┬─────────┘  └────────┬─────────┘
         │                     │
         └──────────┬──────────┘
                    │
                    ▼
┌─────────────────────────────────────────────────────────────────┐
│                   DATABASE UPDATER                              │
│  • Begin transaction                                           │
│  • Update terms table (set end_date on old, insert new)       │
│  • Insert into change_events                                   │
│  • Update persons table if needed                             │
│  • Commit transaction                                          │
│  • Invalidate caches                                           │
│  • Update search index                                         │
└────────────────────┬────────────────────────────────────────────┘
                     │
                     ▼
┌─────────────────────────────────────────────────────────────────┐
│                  POST-PROCESSING                                │
│  • Send notifications (Slack, email)                           │
│  • Update metrics/dashboards                                   │
│  • Archive old scrape results                                  │
└─────────────────────────────────────────────────────────────────┘
```

---

## 1. Data Source Configuration

### 1.1 Source Registry

All data sources are registered in the `data_sources` table:

```python
# Example data source configurations
SOURCES = [
    {
        "name": "India.gov.in My Government",
        "type": "web_scrape",
        "base_url": "https://www.india.gov.in/my-government",
        "country": "IND",
        "frequency_hours": 24,
        "scraper_class": "IndiaGovScraper",
        "selectors": {
            "president": "#president-section .official-name",
            "prime_minister": "#pm-section .official-name",
        }
    },
    {
        "name": "Press Information Bureau",
        "type": "rss",
        "base_url": "https://pib.gov.in/allRss.aspx",
        "country": "IND",
        "frequency_hours": 1,
        "scraper_class": "PIBRSSParser",
        "keywords": ["appointed", "takes charge", "assumes office", "new minister"]
    },
    {
        "name": "Parliament of India",
        "type": "web_scrape",
        "base_url": "https://sansad.in/ls/members",
        "country": "IND",
        "frequency_hours": 24,
        "scraper_class": "ParliamentScraper"
    },
    {
        "name": "WHO Leadership",
        "type": "api",
        "base_url": "https://www.who.int/about/governance",
        "organization": "WHO",
        "frequency_hours": 168,  # Weekly
        "scraper_class": "WHOAPIScraper"
    }
]
```

### 1.2 State-Specific Sources

Each Indian state has dedicated sources:

```python
STATE_SOURCES = [
    {
        "name": "Andhra Pradesh Official Portal",
        "base_url": "https://www.ap.gov.in/government/",
        "state": "AP",
        "frequency_hours": 24
    },
    {
        "name": "Telangana State Portal",
        "base_url": "https://telangana.gov.in/about/state-profile",
        "state": "TG",
        "frequency_hours": 24
    },
    # ... all 28 states + 8 UTs
]
```

---

## 2. Scraper Implementation

### 2.1 Base Scraper Class

```python
from abc import ABC, abstractmethod
from typing import List, Dict, Optional
import requests
from bs4 import BeautifulSoup
import logging
from datetime import datetime
import time

class BaseScraper(ABC):
    """Base class for all scrapers"""
    
    def __init__(self, source_config: Dict):
        self.source = source_config
        self.session = requests.Session()
        self.session.headers.update({
            'User-Agent': 'CivicAtlasBot/1.0 (contact@civicatlas.org)'
        })
        self.logger = logging.getLogger(self.__class__.__name__)
        
    @abstractmethod
    def scrape(self) -> List[Dict]:
        """
        Scrape data from source.
        Returns list of dicts with structure:
        {
            'role_code': 'prime-minister',
            'person_name': 'Narendra Modi',
            'start_date': '2014-05-26',
            'source_url': 'https://...',
            'raw_html': '<div>...</div>',  # For debugging
            'metadata': {}
        }
        """
        pass
    
    def fetch_page(self, url: str, max_retries: int = 3) -> Optional[str]:
        """Fetch page with retry logic"""
        for attempt in range(max_retries):
            try:
                response = self.session.get(url, timeout=30)
                response.raise_for_status()
                
                # Rate limiting: be respectful
                time.sleep(1)
                
                return response.text
                
            except requests.RequestException as e:
                self.logger.warning(f"Attempt {attempt + 1} failed for {url}: {e}")
                if attempt < max_retries - 1:
                    time.sleep(2 ** attempt)  # Exponential backoff
                    
        return None
    
    def parse_date(self, date_str: str) -> Optional[str]:
        """Parse various date formats to ISO format"""
        formats = [
            '%d-%m-%Y',
            '%d/%m/%Y',
            '%Y-%m-%d',
            '%B %d, %Y',
            '%d %B %Y'
        ]
        
        for fmt in formats:
            try:
                dt = datetime.strptime(date_str.strip(), fmt)
                return dt.strftime('%Y-%m-%d')
            except ValueError:
                continue
                
        self.logger.warning(f"Could not parse date: {date_str}")
        return None


class IndiaGovScraper(BaseScraper):
    """Scraper for india.gov.in"""
    
    def scrape(self) -> List[Dict]:
        results = []
        
        html = self.fetch_page(self.source['base_url'])
        if not html:
            return results
            
        soup = BeautifulSoup(html, 'html.parser')
        
        # President
        pres_elem = soup.select_one(self.source['selectors']['president'])
        if pres_elem:
            results.append({
                'role_code': 'president',
                'person_name': pres_elem.text.strip(),
                'source_url': self.source['base_url'],
                'scraped_at': datetime.utcnow().isoformat()
            })
        
        # Prime Minister
        pm_elem = soup.select_one(self.source['selectors']['prime_minister'])
        if pm_elem:
            results.append({
                'role_code': 'prime-minister',
                'person_name': pm_elem.text.strip(),
                'source_url': self.source['base_url'],
                'scraped_at': datetime.utcnow().isoformat()
            })
        
        return results


class PIBRSSParser(BaseScraper):
    """Parser for PIB RSS feed - detects new appointments from news"""
    
    def scrape(self) -> List[Dict]:
        import feedparser
        
        results = []
        
        feed = feedparser.parse(self.source['base_url'])
        
        for entry in feed.entries[:50]:  # Last 50 items
            title = entry.title.lower()
            
            # Keyword detection
            if any(kw in title for kw in self.source['keywords']):
                # Extract role and person using NLP or patterns
                # This is simplified - real implementation would use NER
                results.append({
                    'source_type': 'news',
                    'title': entry.title,
                    'link': entry.link,
                    'published': entry.published,
                    'summary': entry.summary,
                    'confidence': 0.6  # Lower confidence for news sources
                })
        
        return results
```

### 2.2 Scraper Orchestrator (Celery Task)

```python
from celery import Celery
from celery.schedules import crontab
from datetime import datetime
import importlib

app = Celery('civic_atlas', broker='redis://localhost:6379/0')

# Configure beat schedule
app.conf.beat_schedule = {
    'scrape-india-national-6h': {
        'task': 'scrapers.tasks.run_scraper_batch',
        'schedule': crontab(minute=0, hour='*/6'),
        'args': ('IND', 'national')
    },
    'scrape-india-states-daily': {
        'task': 'scrapers.tasks.run_scraper_batch',
        'schedule': crontab(minute=0, hour=2),  # 2 AM daily
        'args': ('IND', 'state')
    },
    'scrape-who-weekly': {
        'task': 'scrapers.tasks.run_scraper_batch',
        'schedule': crontab(minute=0, hour=0, day_of_week=1),  # Monday
        'args': ('WHO', None)
    }
}

@app.task(bind=True, max_retries=3)
def run_scraper_batch(self, country_or_org: str, level: str):
    """
    Run all scrapers for a given country/org and level
    """
    from models import DataSource, ScrapeLog
    from database import SessionLocal
    
    db = SessionLocal()
    log_id = None
    
    try:
        # Get relevant data sources
        if level == 'national':
            sources = db.query(DataSource).filter(
                DataSource.country_code == country_or_org,
                DataSource.enabled == True
            ).all()
        elif level == 'state':
            sources = db.query(DataSource).filter(
                DataSource.state_id.isnot(None),
                DataSource.enabled == True
            ).all()
        else:
            sources = db.query(DataSource).filter(
                DataSource.organization_code == country_or_org
            ).all()
        
        total_fetched = 0
        total_validated = 0
        
        for source in sources:
            # Create scrape log
            log = ScrapeLog(
                data_source_id=source.id,
                started_at=datetime.utcnow(),
                status='running'
            )
            db.add(log)
            db.commit()
            log_id = log.id
            
            try:
                # Dynamically load scraper class
                module = importlib.import_module('scrapers')
                scraper_class = getattr(module, source.scraper_class)
                
                # Instantiate and run
                scraper = scraper_class(source.config)
                raw_data = scraper.scrape()
                
                # Queue for validation
                for item in raw_data:
                    validate_and_update.delay(item, source.id, log_id)
                
                # Update log
                log.status = 'success'
                log.records_fetched = len(raw_data)
                log.completed_at = datetime.utcnow()
                total_fetched += len(raw_data)
                
                # Update source
                source.last_scraped_at = datetime.utcnow()
                source.last_success_at = datetime.utcnow()
                source.consecutive_failures = 0
                
            except Exception as e:
                log.status = 'failed'
                log.error_message = str(e)
                log.completed_at = datetime.utcnow()
                
                source.consecutive_failures += 1
                
                # Disable source after 5 consecutive failures
                if source.consecutive_failures >= 5:
                    source.enabled = False
                    
                raise
            
            finally:
                db.commit()
        
        return {
            'status': 'completed',
            'sources_processed': len(sources),
            'total_records': total_fetched
        }
        
    except Exception as e:
        db.rollback()
        # Retry with exponential backoff
        raise self.retry(exc=e, countdown=60 * (2 ** self.request.retries))
        
    finally:
        db.close()
```

---

## 3. Data Validation & Change Detection

### 3.1 Validator Task

```python
@app.task(bind=True)
def validate_and_update(self, scraped_data: Dict, source_id: str, log_id: str):
    """
    Validate scraped data and detect changes
    """
    from models import Role, Person, Term, ChangeEvent
    from database import SessionLocal
    from fuzzywuzzy import fuzz
    
    db = SessionLocal()
    
    try:
        # 1. Find the role
        role = db.query(Role).filter(
            Role.code == scraped_data['role_code']
        ).first()
        
        if not role:
            self.logger.warning(f"Role not found: {scraped_data['role_code']}")
            return {'status': 'skipped', 'reason': 'role_not_found'}
        
        # 2. Find or create person
        person_name = scraped_data['person_name']
        
        # Fuzzy match existing persons (handle typos, different formats)
        existing_persons = db.query(Person).filter(
            Person.nationality == 'Indian'  # Narrow search
        ).all()
        
        best_match = None
        best_score = 0
        
        for p in existing_persons:
            score = fuzz.ratio(person_name.lower(), p.full_name.lower())
            if score > best_score:
                best_score = score
                best_match = p
        
        if best_score > 90:  # High confidence match
            person = best_match
        elif best_score > 75:  # Medium confidence - needs verification
            # Queue for multi-source verification
            verify_person_identity.delay(person_name, best_match.id, scraped_data)
            return {'status': 'queued_for_verification'}
        else:
            # Create new person
            person = Person(
                full_name=person_name,
                data_quality_score=0.5  # Low initial score
            )
            db.add(person)
            db.commit()
        
        # 3. Check current term
        current_term = db.query(Term).filter(
            Term.role_id == role.id,
            Term.end_date.is_(None)
        ).first()
        
        # 4. Detect change
        if current_term and current_term.person_id != person.id:
            # CHANGE DETECTED!
            
            # Calculate confidence based on source reliability
            source = db.query(DataSource).get(source_id)
            confidence = source.reliability_score
            
            # Create change event
            change = ChangeEvent(
                event_type='role_assigned',
                role_id=role.id,
                old_person_id=current_term.person_id,
                new_person_id=person.id,
                change_date=datetime.utcnow().date(),
                confidence_score=confidence,
                source_urls=[scraped_data['source_url']],
                auto_approved=False
            )
            db.add(change)
            db.commit()
            
            # If high confidence, auto-approve
            if confidence > 0.8:
                apply_term_change.delay(change.id)
            else:
                # Request multi-source verification
                verify_change_event.delay(change.id)
        
        elif not current_term:
            # No current term exists - create one
            new_term = Term(
                person_id=person.id,
                role_id=role.id,
                start_date=scraped_data.get('start_date', datetime.utcnow().date()),
                source_url=scraped_data['source_url'],
                source_type='web_scrape',
                confidence_score=db.query(DataSource).get(source_id).reliability_score
            )
            db.add(new_term)
            db.commit()
        
        return {'status': 'processed'}
        
    except Exception as e:
        db.rollback()
        raise
        
    finally:
        db.close()
```

### 3.2 Multi-Source Verification

```python
@app.task
def verify_change_event(change_event_id: str):
    """
    Fetch from additional sources to verify a detected change
    """
    from models import ChangeEvent, Role, DataSource
    from database import SessionLocal
    
    db = SessionLocal()
    
    try:
        change = db.query(ChangeEvent).get(change_event_id)
        role = db.query(Role).get(change.role_id)
        
        # Get alternative sources for this role
        alt_sources = db.query(DataSource).filter(
            DataSource.country_id == role.country_id,
            DataSource.enabled == True,
            DataSource.id != change.source_urls[0]  # Different source
        ).limit(2).all()
        
        confirmations = 0
        
        for source in alt_sources:
            # Run scraper
            module = importlib.import_module('scrapers')
            scraper_class = getattr(module, source.scraper_class)
            scraper = scraper_class(source.config)
            
            results = scraper.scrape()
            
            # Check if new person is mentioned
            for result in results:
                if result['role_code'] == role.code:
                    new_person = db.query(Person).get(change.new_person_id)
                    
                    # Fuzzy match
                    score = fuzz.ratio(
                        result['person_name'].lower(),
                        new_person.full_name.lower()
                    )
                    
                    if score > 85:
                        confirmations += 1
                        change.source_urls.append(result['source_url'])
        
        # Update confidence
        change.verified_sources_count = confirmations + 1
        change.confidence_score = min(1.0, 0.5 + (confirmations * 0.25))
        
        # Auto-approve if 2+ sources confirm
        if confirmations >= 2:
            change.auto_approved = True
            apply_term_change.delay(change.id)
        
        db.commit()
        
    finally:
        db.close()
```

### 3.3 Apply Term Change

```python
@app.task
def apply_term_change(change_event_id: str):
    """
    Apply an approved change event to the database
    """
    from models import ChangeEvent, Term
    from database import SessionLocal
    from datetime import datetime, timedelta
    
    db = SessionLocal()
    
    try:
        change = db.query(ChangeEvent).get(change_event_id)
        
        if not change.auto_approved and not change.manually_verified:
            raise ValueError("Change not approved")
        
        # Begin transaction
        db.begin_nested()
        
        # 1. Close old term
        if change.old_person_id:
            old_term = db.query(Term).filter(
                Term.role_id == change.role_id,
                Term.person_id == change.old_person_id,
                Term.end_date.is_(None)
            ).first()
            
            if old_term:
                # Set end date to yesterday (assume change happened today)
                old_term.end_date = change.change_date - timedelta(days=1)
                old_term.updated_at = datetime.utcnow()
        
        # 2. Create new term
        new_term = Term(
            person_id=change.new_person_id,
            role_id=change.role_id,
            start_date=change.change_date,
            end_date=None,
            source_url=change.source_urls[0],
            source_type='verified',
            confidence_score=change.confidence_score,
            verified_sources_count=len(change.source_urls),
            verified_at=datetime.utcnow()
        )
        db.add(new_term)
        
        # 3. Update change event
        change.term_id = new_term.id
        
        # Commit transaction
        db.commit()
        
        # 4. Post-processing
        invalidate_cache.delay(f"role:{change.role_id}")
        update_search_index.delay('person', change.new_person_id)
        
        # 5. Send notification
        send_change_notification.delay(change.id)
        
        return {'status': 'applied', 'new_term_id': str(new_term.id)}
        
    except Exception as e:
        db.rollback()
        raise
        
    finally:
        db.close()
```

---

## 4. Cache Invalidation

```python
import redis

redis_client = redis.Redis(host='localhost', port=6379, db=0)

@app.task
def invalidate_cache(pattern: str):
    """
    Invalidate cached data matching pattern
    """
    keys = redis_client.keys(pattern + '*')
    if keys:
        redis_client.delete(*keys)
        
    # Also refresh materialized view
    from database import engine
    with engine.connect() as conn:
        conn.execute("REFRESH MATERIALIZED VIEW CONCURRENTLY current_officials")
```

---

## 5. Search Index Update

```python
import meilisearch

meili_client = meilisearch.Client('http://localhost:7700')

@app.task
def update_search_index(entity_type: str, entity_id: str):
    """
    Update Meilisearch index when data changes
    """
    from models import Person, Role, Term
    from database import SessionLocal
    
    db = SessionLocal()
    
    try:
        if entity_type == 'person':
            person = db.query(Person).get(entity_id)
            
            # Get current roles
            current_terms = db.query(Term).filter(
                Term.person_id == entity_id,
                Term.end_date.is_(None)
            ).all()
            
            roles = [db.query(Role).get(t.role_id) for t in current_terms]
            
            doc = {
                'id': f'person_{entity_id}',
                'type': 'person',
                'name': person.full_name,
                'current_roles': [r.title for r in roles],
                'political_party': person.political_party,
                'searchable_text': f"{person.full_name} {' '.join([r.title for r in roles])}"
            }
            
            meili_client.index('civic_atlas').add_documents([doc])
            
    finally:
        db.close()
```

---

## 6. Monitoring & Alerting

### 6.1 Metrics Collection

```python
from prometheus_client import Counter, Histogram, Gauge

scrape_runs = Counter('scraper_runs_total', 'Total scraper runs', ['source', 'status'])
scrape_duration = Histogram('scraper_duration_seconds', 'Scraper duration', ['source'])
terms_updated = Counter('terms_updated_total', 'Total terms updated')
change_events = Counter('change_events_total', 'Change events detected', ['auto_approved'])
data_quality = Gauge('data_quality_score', 'Average data quality score')

# In scraper tasks
scrape_runs.labels(source=source.name, status='success').inc()
```

### 6.2 Alerting Rules

```yaml
# Prometheus alerting rules (alerts.yml)
groups:
  - name: civic_atlas_scrapers
    interval: 5m
    rules:
      - alert: ScraperFailureRate
        expr: rate(scraper_runs_total{status="failed"}[1h]) > 0.1
        for: 15m
        annotations:
          summary: "High scraper failure rate"
          
      - alert: NoUpdatesDetected
        expr: rate(terms_updated_total[24h]) == 0
        for: 2d
        annotations:
          summary: "No term updates in 48 hours"
          
      - alert: LowDataQuality
        expr: data_quality_score < 0.7
        for: 1h
        annotations:
          summary: "Data quality score dropped below threshold"
```

---

## 7. Manual Override Workflow

For cases where auto-update fails or produces incorrect data:

```python
from fastapi import APIRouter, Depends, HTTPException
from models import AdminOverride, Term
from schemas import TermUpdate
from auth import get_admin_user

router = APIRouter(prefix="/admin")

@router.post("/override/term/{term_id}")
def override_term_data(
    term_id: str,
    update: TermUpdate,
    reason: str,
    evidence_url: str,
    admin_user = Depends(get_admin_user)
):
    """
    Manually override term data (rare, for corrections)
    """
    db = SessionLocal()
    
    try:
        term = db.query(Term).get(term_id)
        if not term:
            raise HTTPException(404, "Term not found")
        
        # Log override
        override = AdminOverride(
            entity_type='term',
            entity_id=term_id,
            field_name=update.field,
            old_value=getattr(term, update.field),
            new_value=update.new_value,
            reason=reason,
            evidence_url=evidence_url,
            admin_user=admin_user.email
        )
        db.add(override)
        
        # Apply change
        setattr(term, update.field, update.new_value)
        term.confidence_score = 1.0  # Manual overrides are highest confidence
        
        db.commit()
        
        # Invalidate caches
        invalidate_cache.delay(f"term:{term_id}")
        
        return {"status": "updated", "override_id": str(override.id)}
        
    finally:
        db.close()
```

---

## 8. Schedule Summary

| Job | Frequency | Purpose |
|-----|-----------|---------|
| India National Scrape | Every 6 hours | President, PM, Cabinet |
| India State Scrape | Daily at 2 AM | All state governors, CMs |
| PIB RSS Monitor | Every 30 minutes | Catch breaking appointments |
| WHO/UN Scrape | Weekly | International orgs |
| Data Quality Audit | Daily at 3 AM | Flag low-confidence entries |
| Materialized View Refresh | Every 10 minutes | Update current_officials |
| Old Log Cleanup | Weekly | Archive logs >90 days |
| Backup | Daily at 1 AM | PostgreSQL dump |

---

## 9. Error Handling & Recovery

### 9.1 Failure Scenarios

| Scenario | Detection | Recovery |
|----------|-----------|----------|
| Source website down | HTTP timeout/error | Retry 3x, then skip until next cycle |
| HTML structure changed | Selector returns None | Alert admin, disable source |
| Ambiguous person match | Fuzzy score 75-90 | Queue for multi-source verification |
| Conflicting data from sources | Different names for same role | Manual review queue |
| Database deadlock | SQL exception | Retry with exponential backoff |

### 9.2 Dead Letter Queue

```python
@app.task(bind=True, max_retries=5)
def handle_failed_validation(self, data: Dict):
    """
    Handle validation failures - send to dead letter queue after retries
    """
    try:
        validate_and_update(data)
    except Exception as e:
        if self.request.retries >= self.max_retries:
            # Send to dead letter queue for manual review
            store_in_dlq(data, str(e))
        else:
            raise self.retry(exc=e, countdown=60 * (2 ** self.request.retries))
```

---

## 10. Performance Optimizations

1. **Batch Processing**: Group updates in transactions
2. **Parallel Scraping**: 10+ concurrent workers
3. **Rate Limiting**: Respect robots.txt, 1 req/sec per domain
4. **Caching**: Cache scraped HTML for 1 hour (dedupe requests)
5. **Selective Updates**: Only update changed fields
6. **Index Optimization**: Partial indexes on active terms

---

## Summary

This auto-update system ensures Civic Atlas stays current with minimal human intervention. It combines:

- **Scheduled scraping** from official sources
- **Intelligent change detection** via database comparison
- **Multi-source verification** for accuracy
- **Automated term management** (close old, create new)
- **Comprehensive logging** for auditing
- **Manual override** for exceptional cases

**Expected Accuracy**: >95% with auto-approval, >99% after manual review.
**Update Latency**: National changes within 6 hours, state changes within 24 hours.

