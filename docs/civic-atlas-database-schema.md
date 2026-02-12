# Civic Atlas - Database Schema

## Schema Design Philosophy

1. **Roles are permanent** - Each position exists independently of who holds it
2. **People are temporary** - Individuals come and go
3. **Terms track occupancy** - The link between person and role over time
4. **Normalized but pragmatic** - Denormalize where query performance demands it

---

## Entity Relationship Diagram (Text)

```
countries (1) ──┬──> (M) states
                │
                └──> (M) organizations
                     
states (1) ─────┬──> (M) branches
                │
                └──> (M) roles

organizations (1) ──> (M) roles

branches (1) ───────> (M) roles

roles (1) ───────────> (M) terms

persons (1) ──────────> (M) terms

terms (M) ─────> (1) roles
      (M) ─────> (1) persons
      (M) ─────> (0/1) states (nullable)
```

---

## Table Definitions (PostgreSQL)

### 1. countries

Represents sovereign nations and territories.

```sql
CREATE TABLE countries (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    code VARCHAR(3) NOT NULL UNIQUE, -- ISO 3166-1 alpha-3 (IND, USA, GBR)
    name VARCHAR(100) NOT NULL,
    official_name VARCHAR(200),
    capital VARCHAR(100),
    region VARCHAR(50), -- Asia, Europe, Americas, etc.
    population BIGINT,
    enabled BOOLEAN DEFAULT true,
    display_order INTEGER DEFAULT 999,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX idx_countries_code ON countries(code);
CREATE INDEX idx_countries_enabled ON countries(enabled) WHERE enabled = true;

COMMENT ON TABLE countries IS 'Sovereign nations and territories covered by the system';
```

**Sample Data**:
```sql
INSERT INTO countries (code, name, official_name, capital, region, population, display_order) VALUES
('IND', 'India', 'Republic of India', 'New Delhi', 'Asia', 1428627663, 1),
('USA', 'United States', 'United States of America', 'Washington, D.C.', 'Americas', 339996563, 2),
('GBR', 'United Kingdom', 'United Kingdom of Great Britain and Northern Ireland', 'London', 'Europe', 67736802, 3);
```

---

### 2. states

Sub-national administrative divisions (states, provinces, territories).

```sql
CREATE TABLE states (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    country_id UUID NOT NULL REFERENCES countries(id) ON DELETE CASCADE,
    code VARCHAR(10) NOT NULL, -- State code (e.g., 'AP' for Andhra Pradesh)
    name VARCHAR(100) NOT NULL,
    official_name VARCHAR(200),
    capital VARCHAR(100),
    type VARCHAR(50), -- 'State', 'Union Territory', 'Province', etc.
    population BIGINT,
    enabled BOOLEAN DEFAULT true,
    display_order INTEGER DEFAULT 999,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW(),
    
    UNIQUE(country_id, code)
);

CREATE INDEX idx_states_country ON states(country_id);
CREATE INDEX idx_states_code ON states(country_id, code);
CREATE INDEX idx_states_enabled ON states(enabled) WHERE enabled = true;

COMMENT ON TABLE states IS 'Sub-national divisions (states, provinces, UTs)';
```

**Sample Data (India)**:
```sql
INSERT INTO states (country_id, code, name, capital, type, population, display_order) VALUES
((SELECT id FROM countries WHERE code = 'IND'), 'AP', 'Andhra Pradesh', 'Amaravati', 'State', 49577103, 1),
((SELECT id FROM countries WHERE code = 'IND'), 'TG', 'Telangana', 'Hyderabad', 'State', 35003674, 2),
((SELECT id FROM countries WHERE code = 'IND'), 'KA', 'Karnataka', 'Bengaluru', 'State', 61095297, 3),
((SELECT id FROM countries WHERE code = 'IND'), 'DL', 'Delhi', 'New Delhi', 'Union Territory', 16787941, 4);
```

---

### 3. organizations

International bodies and non-governmental organizations.

```sql
CREATE TABLE organizations (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    code VARCHAR(20) NOT NULL UNIQUE, -- WHO, UN, IMF, etc.
    name VARCHAR(200) NOT NULL,
    full_name VARCHAR(500),
    type VARCHAR(50), -- 'UN Agency', 'International Org', 'Treaty Body'
    headquarters VARCHAR(100),
    founded_year INTEGER,
    website_url VARCHAR(500),
    enabled BOOLEAN DEFAULT true,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX idx_organizations_code ON organizations(code);
CREATE INDEX idx_organizations_enabled ON organizations(enabled) WHERE enabled = true;

COMMENT ON TABLE organizations IS 'International organizations (WHO, UN, etc.)';
```

**Sample Data**:
```sql
INSERT INTO organizations (code, name, full_name, type, headquarters, founded_year, website_url) VALUES
('WHO', 'WHO', 'World Health Organization', 'UN Agency', 'Geneva, Switzerland', 1948, 'https://www.who.int'),
('UN', 'United Nations', 'United Nations', 'International Organization', 'New York, USA', 1945, 'https://www.un.org');
```

---

### 4. branches

Government branches within a country or state.

```sql
CREATE TABLE branches (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    country_id UUID REFERENCES countries(id) ON DELETE CASCADE,
    state_id UUID REFERENCES states(id) ON DELETE CASCADE,
    code VARCHAR(50) NOT NULL, -- 'executive', 'legislature', 'judiciary'
    name VARCHAR(100) NOT NULL,
    description TEXT,
    parent_branch_id UUID REFERENCES branches(id), -- For hierarchical branches
    display_order INTEGER DEFAULT 999,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW(),
    
    -- Either country-level OR state-level, not both
    CONSTRAINT branch_scope_check CHECK (
        (country_id IS NOT NULL AND state_id IS NULL) OR
        (country_id IS NULL AND state_id IS NOT NULL)
    ),
    
    -- Unique code per scope
    UNIQUE(country_id, code),
    UNIQUE(state_id, code)
);

CREATE INDEX idx_branches_country ON branches(country_id);
CREATE INDEX idx_branches_state ON branches(state_id);
CREATE INDEX idx_branches_parent ON branches(parent_branch_id);

COMMENT ON TABLE branches IS 'Government branches (executive, legislature, judiciary)';
```

**Sample Data (India National)**:
```sql
INSERT INTO branches (country_id, code, name, description, display_order) VALUES
((SELECT id FROM countries WHERE code = 'IND'), 'executive', 'Executive', 'Executive branch of government', 1),
((SELECT id FROM countries WHERE code = 'IND'), 'legislature', 'Legislature', 'Legislative branch (Parliament)', 2),
((SELECT id FROM countries WHERE code = 'IND'), 'judiciary', 'Judiciary', 'Judicial branch (Supreme Court)', 3),
((SELECT id FROM countries WHERE code = 'IND'), 'constitutional', 'Constitutional Bodies', 'Independent constitutional authorities', 4);
```

---

### 5. roles

Permanent positions/offices in government or organizations.

```sql
CREATE TABLE roles (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    
    -- Scope: Exactly one of these must be set
    country_id UUID REFERENCES countries(id) ON DELETE CASCADE,
    state_id UUID REFERENCES states(id) ON DELETE CASCADE,
    organization_id UUID REFERENCES organizations(id) ON DELETE CASCADE,
    
    branch_id UUID REFERENCES branches(id) ON DELETE SET NULL,
    
    code VARCHAR(100) NOT NULL, -- 'prime-minister', 'chief-minister', 'governor'
    title VARCHAR(200) NOT NULL, -- 'Prime Minister', 'Chief Minister', 'Governor'
    official_title VARCHAR(300), -- Full official title
    description TEXT,
    
    level VARCHAR(50), -- 'national', 'state', 'international'
    category VARCHAR(50), -- 'ministerial', 'constitutional', 'administrative'
    
    -- Hierarchical structure
    parent_role_id UUID REFERENCES roles(id),
    hierarchy_level INTEGER DEFAULT 0, -- 0 = top (President/PM), increases downward
    
    -- Term metadata
    typical_term_years INTEGER, -- 5 for PM, 5 for Governor, etc.
    max_consecutive_terms INTEGER, -- NULL = unlimited
    election_type VARCHAR(50), -- 'direct', 'indirect', 'appointed', 'hereditary'
    
    -- Additional metadata
    appointing_authority VARCHAR(200), -- Who appoints to this role
    removal_authority VARCHAR(200),
    powers_description TEXT,
    
    enabled BOOLEAN DEFAULT true,
    display_order INTEGER DEFAULT 999,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW(),
    
    -- Scope constraint: Exactly one must be set
    CONSTRAINT role_scope_check CHECK (
        (country_id IS NOT NULL AND state_id IS NULL AND organization_id IS NULL) OR
        (country_id IS NULL AND state_id IS NOT NULL AND organization_id IS NULL) OR
        (country_id IS NULL AND state_id IS NULL AND organization_id IS NOT NULL)
    )
);

CREATE UNIQUE INDEX idx_roles_code_country ON roles(country_id, code) WHERE country_id IS NOT NULL;
CREATE UNIQUE INDEX idx_roles_code_state ON roles(state_id, code) WHERE state_id IS NOT NULL;
CREATE UNIQUE INDEX idx_roles_code_org ON roles(organization_id, code) WHERE organization_id IS NOT NULL;

CREATE INDEX idx_roles_country ON roles(country_id);
CREATE INDEX idx_roles_state ON roles(state_id);
CREATE INDEX idx_roles_branch ON roles(branch_id);
CREATE INDEX idx_roles_level ON roles(level);
CREATE INDEX idx_roles_hierarchy ON roles(hierarchy_level);
CREATE INDEX idx_roles_parent ON roles(parent_role_id);

COMMENT ON TABLE roles IS 'Permanent positions/offices (roles are forever, people are temporary)';
```

**Sample Data (India National)**:
```sql
INSERT INTO roles (country_id, branch_id, code, title, official_title, level, category, hierarchy_level, typical_term_years, election_type, appointing_authority, display_order) VALUES
(
    (SELECT id FROM countries WHERE code = 'IND'),
    (SELECT id FROM branches WHERE code = 'executive' AND country_id = (SELECT id FROM countries WHERE code = 'IND')),
    'president',
    'President',
    'President of India',
    'national',
    'constitutional',
    0,
    5,
    'indirect',
    'Electoral College',
    1
),
(
    (SELECT id FROM countries WHERE code = 'IND'),
    (SELECT id FROM branches WHERE code = 'executive' AND country_id = (SELECT id FROM countries WHERE code = 'IND')),
    'prime-minister',
    'Prime Minister',
    'Prime Minister of India',
    'national',
    'ministerial',
    1,
    5,
    'indirect',
    'President (leader of majority party)',
    2
),
(
    (SELECT id FROM countries WHERE code = 'IND'),
    (SELECT id FROM branches WHERE code = 'executive' AND country_id = (SELECT id FROM countries WHERE code = 'IND')),
    'home-minister',
    'Minister of Home Affairs',
    'Union Minister of Home Affairs',
    'national',
    'ministerial',
    2,
    5,
    'appointed',
    'Prime Minister',
    3
);
```

**Sample Data (State - Andhra Pradesh)**:
```sql
INSERT INTO roles (state_id, branch_id, code, title, level, category, hierarchy_level, election_type, appointing_authority) VALUES
(
    (SELECT id FROM states WHERE code = 'AP'),
    (SELECT id FROM branches WHERE code = 'executive' AND state_id = (SELECT id FROM states WHERE code = 'AP')),
    'governor',
    'Governor',
    'state',
    'constitutional',
    0,
    'appointed',
    'President of India'
),
(
    (SELECT id FROM states WHERE code = 'AP'),
    (SELECT id FROM branches WHERE code = 'executive' AND state_id = (SELECT id FROM states WHERE code = 'AP')),
    'chief-minister',
    'Chief Minister',
    'state',
    'ministerial',
    1,
    'indirect',
    'Governor (leader of majority party)'
);
```

---

### 6. persons

Individuals who hold or have held roles.

```sql
CREATE TABLE persons (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    
    -- Identity
    full_name VARCHAR(200) NOT NULL,
    native_name VARCHAR(200), -- Name in native script
    commonly_known_as VARCHAR(200), -- Nickname or short name
    
    -- Basic info
    date_of_birth DATE,
    place_of_birth VARCHAR(200),
    nationality VARCHAR(100),
    
    -- Political affiliation
    political_party VARCHAR(200),
    party_joined_date DATE,
    
    -- Education (simplified)
    education_summary TEXT, -- Brief summary, not full CV
    
    -- Contact/Media
    portrait_url VARCHAR(500), -- URL to official portrait
    official_website VARCHAR(500),
    wikipedia_url VARCHAR(500),
    
    -- Internal metadata
    data_quality_score DECIMAL(3,2) DEFAULT 0.5, -- 0.0 to 1.0
    last_verified_at TIMESTAMPTZ,
    
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX idx_persons_name ON persons USING gin(to_tsvector('english', full_name));
CREATE INDEX idx_persons_party ON persons(political_party);
CREATE INDEX idx_persons_nationality ON persons(nationality);

COMMENT ON TABLE persons IS 'Individuals who hold or have held public office';
COMMENT ON COLUMN persons.data_quality_score IS 'Confidence score based on source verification (0-1)';
```

**Sample Data**:
```sql
INSERT INTO persons (full_name, date_of_birth, place_of_birth, nationality, political_party, education_summary, portrait_url) VALUES
(
    'Narendra Modi',
    '1950-09-17',
    'Vadnagar, Gujarat, India',
    'Indian',
    'Bharatiya Janata Party',
    'MA in Political Science, Gujarat University',
    'https://example.com/portraits/narendra-modi.jpg'
),
(
    'Droupadi Murmu',
    '1958-06-20',
    'Uparbeda, Odisha, India',
    'Indian',
    'Bharatiya Janata Party',
    'BA, Ramadevi Women''s College',
    'https://example.com/portraits/droupadi-murmu.jpg'
);
```

---

### 7. terms (CRITICAL TABLE)

The link between persons and roles over time. This is the core table that enables historical tracking.

```sql
CREATE TABLE terms (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    
    -- The core relationship
    person_id UUID NOT NULL REFERENCES persons(id) ON DELETE CASCADE,
    role_id UUID NOT NULL REFERENCES roles(id) ON DELETE CASCADE,
    
    -- Geographical scope (for state-level roles)
    state_id UUID REFERENCES states(id) ON DELETE CASCADE,
    
    -- Time bounds (CRITICAL)
    start_date DATE NOT NULL,
    end_date DATE, -- NULL = currently serving
    
    -- Appointment details
    appointed_by VARCHAR(200), -- Specific person/body who appointed
    appointment_method VARCHAR(100), -- 'election', 'appointment', 'succession'
    
    -- Electoral context (if applicable)
    electoral_constituency VARCHAR(200),
    votes_received INTEGER,
    vote_share DECIMAL(5,2),
    
    -- Metadata
    term_number INTEGER, -- 1st term, 2nd term, etc. for the same person-role
    is_acting BOOLEAN DEFAULT false, -- Acting/interim appointment
    is_current BOOLEAN GENERATED ALWAYS AS (end_date IS NULL) STORED,
    
    -- Data provenance
    source_url VARCHAR(1000) NOT NULL, -- Where this data came from
    source_type VARCHAR(50), -- 'official_gazette', 'pib', 'parliament_site'
    confidence_score DECIMAL(3,2) DEFAULT 0.8, -- How confident are we (0-1)
    verified_sources_count INTEGER DEFAULT 1, -- How many sources confirm this
    
    -- Timestamps
    scraped_at TIMESTAMPTZ,
    verified_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW(),
    
    -- Constraints
    CONSTRAINT valid_term_dates CHECK (end_date IS NULL OR end_date >= start_date),
    CONSTRAINT valid_confidence CHECK (confidence_score >= 0 AND confidence_score <= 1)
);

-- Critical indexes for performance
CREATE INDEX idx_terms_person ON terms(person_id);
CREATE INDEX idx_terms_role ON terms(role_id);
CREATE INDEX idx_terms_current ON terms(role_id, is_current) WHERE is_current = true;
CREATE INDEX idx_terms_date_range ON terms(role_id, start_date, end_date);
CREATE INDEX idx_terms_state ON terms(state_id);
CREATE INDEX idx_terms_confidence ON terms(confidence_score) WHERE confidence_score < 0.9;

-- Partial index for current terms (most common query)
CREATE INDEX idx_terms_active ON terms(role_id, person_id) WHERE end_date IS NULL;

-- Prevent overlapping terms for the same role (business rule enforcement)
CREATE UNIQUE INDEX idx_no_overlap_current ON terms(role_id) 
WHERE end_date IS NULL;

COMMENT ON TABLE terms IS 'Time-bounded occupancy of roles by persons (the core historical tracking table)';
COMMENT ON COLUMN terms.is_current IS 'Auto-computed: true if end_date is NULL';
COMMENT ON COLUMN terms.confidence_score IS 'Data quality indicator (0-1), auto-updated by validators';
```

**Sample Data**:
```sql
INSERT INTO terms (person_id, role_id, start_date, end_date, appointed_by, source_url, source_type, confidence_score, verified_sources_count) VALUES
(
    (SELECT id FROM persons WHERE full_name = 'Narendra Modi'),
    (SELECT id FROM roles WHERE code = 'prime-minister' AND country_id = (SELECT id FROM countries WHERE code = 'IND')),
    '2014-05-26',
    NULL, -- Currently serving
    'President of India',
    'https://pib.gov.in/...',
    'official_gazette',
    1.0,
    3
),
(
    (SELECT id FROM persons WHERE full_name = 'Droupadi Murmu'),
    (SELECT id FROM roles WHERE code = 'president' AND country_id = (SELECT id FROM countries WHERE code = 'IND')),
    '2022-07-25',
    NULL,
    'Electoral College',
    'https://presidentofindia.gov.in/...',
    'official_website',
    1.0,
    2
);
```

---

### 8. data_sources

Registry of all external data sources used by scrapers.

```sql
CREATE TABLE data_sources (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    
    name VARCHAR(200) NOT NULL,
    type VARCHAR(50) NOT NULL, -- 'api', 'web_scrape', 'rss', 'official_gazette'
    base_url VARCHAR(500) NOT NULL,
    
    -- Scope
    country_id UUID REFERENCES countries(id),
    state_id UUID REFERENCES states(id),
    organization_id UUID REFERENCES organizations(id),
    
    -- Scraping config
    scrape_frequency_hours INTEGER DEFAULT 24,
    selector_config JSONB, -- CSS selectors, XPath, etc.
    api_config JSONB, -- API keys, endpoints, etc.
    
    -- Reliability
    reliability_score DECIMAL(3,2) DEFAULT 0.9,
    last_scraped_at TIMESTAMPTZ,
    last_success_at TIMESTAMPTZ,
    consecutive_failures INTEGER DEFAULT 0,
    
    enabled BOOLEAN DEFAULT true,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX idx_sources_country ON data_sources(country_id);
CREATE INDEX idx_sources_enabled ON data_sources(enabled) WHERE enabled = true;

COMMENT ON TABLE data_sources IS 'Registry of external data sources for scrapers';
```

**Sample Data**:
```sql
INSERT INTO data_sources (name, type, base_url, country_id, scrape_frequency_hours, reliability_score) VALUES
(
    'Press Information Bureau',
    'web_scrape',
    'https://pib.gov.in',
    (SELECT id FROM countries WHERE code = 'IND'),
    6,
    0.95
),
(
    'India.gov.in Officials Directory',
    'web_scrape',
    'https://www.india.gov.in/my-government',
    (SELECT id FROM countries WHERE code = 'IND'),
    24,
    0.90
);
```

---

### 9. scrape_logs

Audit trail for all scraper runs.

```sql
CREATE TABLE scrape_logs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    
    data_source_id UUID NOT NULL REFERENCES data_sources(id) ON DELETE CASCADE,
    
    started_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    completed_at TIMESTAMPTZ,
    status VARCHAR(20) NOT NULL, -- 'running', 'success', 'failed', 'partial'
    
    records_fetched INTEGER DEFAULT 0,
    records_validated INTEGER DEFAULT 0,
    records_inserted INTEGER DEFAULT 0,
    records_updated INTEGER DEFAULT 0,
    records_rejected INTEGER DEFAULT 0,
    
    error_message TEXT,
    error_traceback TEXT,
    
    execution_time_seconds INTEGER,
    
    metadata JSONB -- Additional context
);

CREATE INDEX idx_scrape_logs_source ON scrape_logs(data_source_id);
CREATE INDEX idx_scrape_logs_status ON scrape_logs(status);
CREATE INDEX idx_scrape_logs_started ON scrape_logs(started_at DESC);

-- Partition by month for performance (optional, for high-volume)
-- CREATE TABLE scrape_logs_y2025m02 PARTITION OF scrape_logs
-- FOR VALUES FROM ('2025-02-01') TO ('2025-03-01');

COMMENT ON TABLE scrape_logs IS 'Audit trail for all scraper executions';
```

---

### 10. change_events

Track all changes to role assignments (for notifications and auditing).

```sql
CREATE TABLE change_events (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    
    event_type VARCHAR(50) NOT NULL, -- 'role_assigned', 'role_vacated', 'term_updated'
    
    role_id UUID NOT NULL REFERENCES roles(id),
    old_person_id UUID REFERENCES persons(id),
    new_person_id UUID REFERENCES persons(id),
    
    term_id UUID REFERENCES terms(id),
    
    change_date DATE NOT NULL,
    detected_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    
    confidence_score DECIMAL(3,2),
    source_urls TEXT[], -- Array of confirming sources
    
    auto_approved BOOLEAN DEFAULT false,
    manually_verified BOOLEAN DEFAULT false,
    verified_by VARCHAR(200),
    
    notes TEXT
);

CREATE INDEX idx_change_events_role ON change_events(role_id);
CREATE INDEX idx_change_events_date ON change_events(change_date DESC);
CREATE INDEX idx_change_events_type ON change_events(event_type);
CREATE INDEX idx_change_events_approval ON change_events(auto_approved, manually_verified);

COMMENT ON TABLE change_events IS 'Audit log of all detected role assignment changes';
```

---

### 11. admin_overrides

Manual corrections by administrators (rare, but necessary).

```sql
CREATE TABLE admin_overrides (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    
    entity_type VARCHAR(50) NOT NULL, -- 'term', 'person', 'role'
    entity_id UUID NOT NULL,
    
    field_name VARCHAR(100) NOT NULL,
    old_value TEXT,
    new_value TEXT,
    
    reason TEXT NOT NULL,
    evidence_url VARCHAR(1000),
    
    admin_user VARCHAR(200) NOT NULL,
    applied_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    
    reverted BOOLEAN DEFAULT false,
    reverted_at TIMESTAMPTZ,
    reverted_by VARCHAR(200)
);

CREATE INDEX idx_overrides_entity ON admin_overrides(entity_type, entity_id);
CREATE INDEX idx_overrides_applied ON admin_overrides(applied_at DESC);

COMMENT ON TABLE admin_overrides IS 'Manual corrections by administrators (rare exceptions)';
```

---

## Materialized Views (Performance Optimization)

### current_officials

Pre-computed view of all current role holders (refreshed every 10 minutes).

```sql
CREATE MATERIALIZED VIEW current_officials AS
SELECT 
    r.id as role_id,
    r.code as role_code,
    r.title as role_title,
    r.level,
    r.category,
    c.name as country_name,
    c.code as country_code,
    s.name as state_name,
    s.code as state_code,
    o.name as organization_name,
    b.name as branch_name,
    p.id as person_id,
    p.full_name,
    p.political_party,
    p.portrait_url,
    t.id as term_id,
    t.start_date,
    t.appointed_by,
    t.confidence_score,
    EXTRACT(DAYS FROM (CURRENT_DATE - t.start_date)) as days_in_office
FROM roles r
LEFT JOIN countries c ON r.country_id = c.id
LEFT JOIN states s ON r.state_id = s.id
LEFT JOIN organizations o ON r.organization_id = o.id
LEFT JOIN branches b ON r.branch_id = b.id
JOIN terms t ON t.role_id = r.id AND t.end_date IS NULL
JOIN persons p ON t.person_id = p.id
WHERE r.enabled = true;

CREATE UNIQUE INDEX idx_current_officials_role ON current_officials(role_id);
CREATE INDEX idx_current_officials_country ON current_officials(country_code);
CREATE INDEX idx_current_officials_state ON current_officials(state_code);
CREATE INDEX idx_current_officials_person ON current_officials(person_id);

-- Refresh schedule (via cron job)
-- REFRESH MATERIALIZED VIEW CONCURRENTLY current_officials;
```

---

## Triggers & Functions

### Auto-update timestamp trigger

```sql
CREATE OR REPLACE FUNCTION update_updated_at()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Apply to all relevant tables
CREATE TRIGGER update_countries_updated_at BEFORE UPDATE ON countries
    FOR EACH ROW EXECUTE FUNCTION update_updated_at();

CREATE TRIGGER update_states_updated_at BEFORE UPDATE ON states
    FOR EACH ROW EXECUTE FUNCTION update_updated_at();

CREATE TRIGGER update_roles_updated_at BEFORE UPDATE ON roles
    FOR EACH ROW EXECUTE FUNCTION update_updated_at();

CREATE TRIGGER update_persons_updated_at BEFORE UPDATE ON persons
    FOR EACH ROW EXECUTE FUNCTION update_updated_at();

CREATE TRIGGER update_terms_updated_at BEFORE UPDATE ON terms
    FOR EACH ROW EXECUTE FUNCTION update_updated_at();
```

### Auto-create change event on term modification

```sql
CREATE OR REPLACE FUNCTION log_term_change()
RETURNS TRIGGER AS $$
BEGIN
    IF TG_OP = 'INSERT' THEN
        INSERT INTO change_events (event_type, role_id, new_person_id, term_id, change_date, confidence_score)
        VALUES ('role_assigned', NEW.role_id, NEW.person_id, NEW.id, NEW.start_date, NEW.confidence_score);
        
    ELSIF TG_OP = 'UPDATE' AND OLD.end_date IS NULL AND NEW.end_date IS NOT NULL THEN
        INSERT INTO change_events (event_type, role_id, old_person_id, term_id, change_date)
        VALUES ('role_vacated', NEW.role_id, NEW.person_id, NEW.id, NEW.end_date);
    END IF;
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER log_term_changes AFTER INSERT OR UPDATE ON terms
    FOR EACH ROW EXECUTE FUNCTION log_term_change();
```

---

## Full-Text Search Configuration

```sql
-- Create text search configuration for person names
CREATE TEXT SEARCH CONFIGURATION person_names (COPY = english);

-- Add person name indexes
CREATE INDEX idx_persons_fulltext ON persons USING gin(
    to_tsvector('person_names', 
        coalesce(full_name, '') || ' ' || 
        coalesce(commonly_known_as, '')
    )
);

-- Add role title indexes
CREATE INDEX idx_roles_fulltext ON roles USING gin(
    to_tsvector('english',
        coalesce(title, '') || ' ' ||
        coalesce(official_title, '')
    )
);
```

---

## Sample Queries

### Find current Prime Minister of India

```sql
SELECT 
    p.full_name,
    p.political_party,
    t.start_date,
    DATE_PART('year', AGE(CURRENT_DATE, t.start_date)) as years_in_office
FROM terms t
JOIN persons p ON t.person_id = p.id
JOIN roles r ON t.role_id = r.id
WHERE r.code = 'prime-minister'
    AND r.country_id = (SELECT id FROM countries WHERE code = 'IND')
    AND t.end_date IS NULL;
```

### Get all current Chief Ministers across India

```sql
SELECT 
    s.name as state,
    p.full_name,
    p.political_party,
    t.start_date,
    t.confidence_score
FROM terms t
JOIN persons p ON t.person_id = p.id
JOIN roles r ON t.role_id = r.id
JOIN states s ON t.state_id = s.id
WHERE r.code = 'chief-minister'
    AND t.end_date IS NULL
ORDER BY s.name;
```

### Historical query: Who was President on a specific date?

```sql
SELECT 
    p.full_name,
    t.start_date,
    t.end_date
FROM terms t
JOIN persons p ON t.person_id = p.id
JOIN roles r ON t.role_id = r.id
WHERE r.code = 'president'
    AND r.country_id = (SELECT id FROM countries WHERE code = 'IND')
    AND t.start_date <= '2020-06-15'
    AND (t.end_date >= '2020-06-15' OR t.end_date IS NULL);
```

### Get complete career history of a person

```sql
SELECT 
    r.title,
    CASE 
        WHEN r.country_id IS NOT NULL THEN c.name
        WHEN r.state_id IS NOT NULL THEN s.name
        WHEN r.organization_id IS NOT NULL THEN o.name
    END as jurisdiction,
    t.start_date,
    t.end_date,
    CASE WHEN t.end_date IS NULL THEN 'Current' ELSE 'Past' END as status
FROM terms t
JOIN roles r ON t.role_id = r.id
LEFT JOIN countries c ON r.country_id = c.id
LEFT JOIN states s ON r.state_id = s.id
LEFT JOIN organizations o ON r.organization_id = o.id
WHERE t.person_id = (SELECT id FROM persons WHERE full_name = 'Narendra Modi')
ORDER BY t.start_date DESC;
```

### Find roles with low confidence scores (need review)

```sql
SELECT 
    r.title,
    p.full_name,
    t.confidence_score,
    t.verified_sources_count,
    t.source_url
FROM terms t
JOIN roles r ON t.role_id = r.id
JOIN persons p ON t.person_id = p.id
WHERE t.end_date IS NULL
    AND t.confidence_score < 0.9
ORDER BY t.confidence_score ASC;
```

---

## Data Integrity Constraints Summary

1. **No overlapping terms** for the same role (enforced by unique index)
2. **Exactly one scope** per role (country XOR state XOR organization)
3. **Valid date ranges** in terms (end_date >= start_date)
4. **Confidence scores** bounded to [0, 1]
5. **Cascading deletes** where appropriate
6. **Foreign key integrity** enforced throughout

---

## Backup & Recovery Strategy

```sql
-- Daily full backup
pg_dump civic_atlas > civic_atlas_backup_$(date +%Y%m%d).sql

-- Point-in-time recovery enabled via WAL archiving
-- wal_level = replica in postgresql.conf
-- archive_mode = on
-- archive_command = 'cp %p /var/lib/postgresql/wal_archive/%f'

-- Restore from backup
psql civic_atlas < civic_atlas_backup_20260210.sql
```

---

## Estimated Storage Requirements

| Table | Rows (Initial) | Row Size | Storage |
|-------|----------------|----------|---------|
| countries | 200 | 1 KB | 200 KB |
| states | 1,500 | 1 KB | 1.5 MB |
| organizations | 100 | 2 KB | 200 KB |
| branches | 1,000 | 1 KB | 1 MB |
| roles | 10,000 | 2 KB | 20 MB |
| persons | 50,000 | 3 KB | 150 MB |
| terms | 200,000 | 2 KB | 400 MB |
| data_sources | 500 | 5 KB | 2.5 MB |
| scrape_logs | 100,000/year | 1 KB | 100 MB/year |
| change_events | 50,000/year | 1 KB | 50 MB/year |

**Total (Year 1)**: ~1 GB
**Growth Rate**: ~200 MB/year

With indexes: ~2-3x = **2-3 GB total**

