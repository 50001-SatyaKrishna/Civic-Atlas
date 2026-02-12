# Civic Atlas - Sample Data

This file contains sample data for seeding the database with initial records for India (national level), Andhra Pradesh (state level), and WHO (international organization).

---

## 1. Countries

```sql
INSERT INTO countries (code, name, official_name, capital, region, population, display_order) VALUES
('IND', 'India', 'Republic of India', 'New Delhi', 'Asia', 1428627663, 1),
('USA', 'United States', 'United States of America', 'Washington, D.C.', 'Americas', 339996563, 2),
('GBR', 'United Kingdom', 'United Kingdom of Great Britain and Northern Ireland', 'London', 'Europe', 67736802, 3),
('CHN', 'China', 'People''s Republic of China', 'Beijing', 'Asia', 1425671352, 4),
('RUS', 'Russia', 'Russian Federation', 'Moscow', 'Europe', 144444359, 5);
```

---

## 2. Organizations

```sql
INSERT INTO organizations (code, name, full_name, type, headquarters, founded_year, website_url) VALUES
('WHO', 'WHO', 'World Health Organization', 'UN Agency', 'Geneva, Switzerland', 1948, 'https://www.who.int'),
('UN', 'United Nations', 'United Nations', 'International Organization', 'New York, USA', 1945, 'https://www.un.org'),
('IMF', 'IMF', 'International Monetary Fund', 'International Financial Institution', 'Washington, D.C., USA', 1945, 'https://www.imf.org');
```

---

## 3. States (India)

```sql
-- Sample states (all 28 states + 8 UTs should be added in production)
INSERT INTO states (country_id, code, name, official_name, capital, type, population, display_order) VALUES
((SELECT id FROM countries WHERE code = 'IND'), 'AP', 'Andhra Pradesh', 'Andhra Pradesh', 'Amaravati', 'State', 49577103, 1),
((SELECT id FROM countries WHERE code = 'IND'), 'TG', 'Telangana', 'Telangana', 'Hyderabad', 'State', 35003674, 2),
((SELECT id FROM countries WHERE code = 'IND'), 'KA', 'Karnataka', 'Karnataka', 'Bengaluru', 'State', 61095297, 3),
((SELECT id FROM countries WHERE code = 'IND'), 'TN', 'Tamil Nadu', 'Tamil Nadu', 'Chennai', 'State', 72147030, 4),
((SELECT id FROM countries WHERE code = 'IND'), 'MH', 'Maharashtra', 'Maharashtra', 'Mumbai', 'State', 112374333, 5),
((SELECT id FROM countries WHERE code = 'IND'), 'DL', 'Delhi', 'National Capital Territory of Delhi', 'New Delhi', 'Union Territory', 16787941, 6),
((SELECT id FROM countries WHERE code = 'IND'), 'UP', 'Uttar Pradesh', 'Uttar Pradesh', 'Lucknow', 'State', 199812341, 7),
((SELECT id FROM countries WHERE code = 'IND'), 'GJ', 'Gujarat', 'Gujarat', 'Gandhinagar', 'State', 60439692, 8),
((SELECT id FROM countries WHERE code = 'IND'), 'RJ', 'Rajasthan', 'Rajasthan', 'Jaipur', 'State', 68548437, 9),
((SELECT id FROM countries WHERE code = 'IND'), 'WB', 'West Bengal', 'West Bengal', 'Kolkata', 'State', 91276115, 10);
```

---

## 4. Branches (India National)

```sql
INSERT INTO branches (country_id, code, name, description, display_order) VALUES
((SELECT id FROM countries WHERE code = 'IND'), 'executive', 'Executive', 'Executive branch - President, Prime Minister, and Council of Ministers', 1),
((SELECT id FROM countries WHERE code = 'IND'), 'legislature', 'Legislature', 'Legislative branch - Parliament (Rajya Sabha and Lok Sabha)', 2),
((SELECT id FROM countries WHERE code = 'IND'), 'judiciary', 'Judiciary', 'Judicial branch - Supreme Court and subordinate courts', 3),
((SELECT id FROM countries WHERE code = 'IND'), 'constitutional', 'Constitutional Bodies', 'Independent constitutional authorities (Election Commission, CAG, etc.)', 4);
```

---

## 5. Branches (Andhra Pradesh State)

```sql
INSERT INTO branches (state_id, code, name, description, display_order) VALUES
((SELECT id FROM states WHERE code = 'AP'), 'executive', 'Executive', 'State Executive - Governor, Chief Minister, and Council of Ministers', 1),
((SELECT id FROM states WHERE code = 'AP'), 'legislature', 'Legislature', 'State Legislative Assembly', 2),
((SELECT id FROM states WHERE code = 'AP'), 'judiciary', 'Judiciary', 'High Court of Andhra Pradesh', 3);
```

---

## 6. Roles (India National - Executive)

```sql
INSERT INTO roles (
    country_id, 
    branch_id, 
    code, 
    title, 
    official_title, 
    level, 
    category, 
    hierarchy_level, 
    typical_term_years, 
    election_type, 
    appointing_authority, 
    display_order
) VALUES
-- President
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
    'Electoral College (MPs and MLAs)',
    1
),
-- Vice President
(
    (SELECT id FROM countries WHERE code = 'IND'),
    (SELECT id FROM branches WHERE code = 'executive' AND country_id = (SELECT id FROM countries WHERE code = 'IND')),
    'vice-president',
    'Vice President',
    'Vice President of India',
    'national',
    'constitutional',
    0,
    5,
    'indirect',
    'Electoral College (MPs only)',
    2
),
-- Prime Minister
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
    'President (leader of majority party in Lok Sabha)',
    3
),
-- Home Minister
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
    4
),
-- Finance Minister
(
    (SELECT id FROM countries WHERE code = 'IND'),
    (SELECT id FROM branches WHERE code = 'executive' AND country_id = (SELECT id FROM countries WHERE code = 'IND')),
    'finance-minister',
    'Minister of Finance',
    'Union Minister of Finance',
    'national',
    'ministerial',
    2,
    5,
    'appointed',
    'Prime Minister',
    5
),
-- External Affairs Minister
(
    (SELECT id FROM countries WHERE code = 'IND'),
    (SELECT id FROM branches WHERE code = 'executive' AND country_id = (SELECT id FROM countries WHERE code = 'IND')),
    'external-affairs-minister',
    'Minister of External Affairs',
    'Union Minister of External Affairs',
    'national',
    'ministerial',
    2,
    5,
    'appointed',
    'Prime Minister',
    6
),
-- Defence Minister
(
    (SELECT id FROM countries WHERE code = 'IND'),
    (SELECT id FROM branches WHERE code = 'executive' AND country_id = (SELECT id FROM countries WHERE code = 'IND')),
    'defence-minister',
    'Minister of Defence',
    'Union Minister of Defence',
    'national',
    'ministerial',
    2,
    5,
    'appointed',
    'Prime Minister',
    7
);
```

---

## 7. Roles (India National - Legislature)

```sql
INSERT INTO roles (
    country_id, 
    branch_id, 
    code, 
    title, 
    level, 
    category, 
    hierarchy_level, 
    typical_term_years, 
    election_type, 
    appointing_authority, 
    display_order
) VALUES
-- Lok Sabha Speaker
(
    (SELECT id FROM countries WHERE code = 'IND'),
    (SELECT id FROM branches WHERE code = 'legislature' AND country_id = (SELECT id FROM countries WHERE code = 'IND')),
    'lok-sabha-speaker',
    'Speaker of Lok Sabha',
    'national',
    'constitutional',
    1,
    5,
    'indirect',
    'Elected by Lok Sabha members',
    1
),
-- Rajya Sabha Chairman
(
    (SELECT id FROM countries WHERE code = 'IND'),
    (SELECT id FROM branches WHERE code = 'legislature' AND country_id = (SELECT id FROM countries WHERE code = 'IND')),
    'rajya-sabha-chairman',
    'Chairman of Rajya Sabha',
    'national',
    'constitutional',
    1,
    5,
    'ex-officio',
    'Vice President (ex-officio)',
    2
);
```

---

## 8. Roles (India National - Judiciary)

```sql
INSERT INTO roles (
    country_id, 
    branch_id, 
    code, 
    title, 
    official_title, 
    level, 
    category, 
    hierarchy_level, 
    typical_term_years, 
    election_type, 
    appointing_authority, 
    display_order
) VALUES
-- Chief Justice of India
(
    (SELECT id FROM countries WHERE code = 'IND'),
    (SELECT id FROM branches WHERE code = 'judiciary' AND country_id = (SELECT id FROM countries WHERE code = 'IND')),
    'chief-justice',
    'Chief Justice of India',
    'Chief Justice of India',
    'national',
    'constitutional',
    0,
    NULL, -- Until age 65
    'appointed',
    'President (on recommendation of collegium)',
    1
);
```

---

## 9. Roles (Andhra Pradesh State)

```sql
INSERT INTO roles (
    state_id, 
    branch_id, 
    code, 
    title, 
    level, 
    category, 
    hierarchy_level, 
    typical_term_years, 
    election_type, 
    appointing_authority, 
    display_order
) VALUES
-- Governor
(
    (SELECT id FROM states WHERE code = 'AP'),
    (SELECT id FROM branches WHERE code = 'executive' AND state_id = (SELECT id FROM states WHERE code = 'AP')),
    'governor',
    'Governor',
    'state',
    'constitutional',
    0,
    5,
    'appointed',
    'President of India',
    1
),
-- Chief Minister
(
    (SELECT id FROM states WHERE code = 'AP'),
    (SELECT id FROM branches WHERE code = 'executive' AND state_id = (SELECT id FROM states WHERE code = 'AP')),
    'chief-minister',
    'Chief Minister',
    'state',
    'ministerial',
    1,
    5,
    'indirect',
    'Governor (leader of majority party)',
    2
),
-- Deputy Chief Minister
(
    (SELECT id FROM states WHERE code = 'AP'),
    (SELECT id FROM branches WHERE code = 'executive' AND state_id = (SELECT id FROM states WHERE code = 'AP')),
    'deputy-chief-minister',
    'Deputy Chief Minister',
    'state',
    'ministerial',
    2,
    5,
    'appointed',
    'Chief Minister',
    3
),
-- Home Minister (State)
(
    (SELECT id FROM states WHERE code = 'AP'),
    (SELECT id FROM branches WHERE code = 'executive' AND state_id = (SELECT id FROM states WHERE code = 'AP')),
    'home-minister-state',
    'Minister for Home',
    'state',
    'ministerial',
    2,
    5,
    'appointed',
    'Chief Minister',
    4
),
-- Finance Minister (State)
(
    (SELECT id FROM states WHERE code = 'AP'),
    (SELECT id FROM branches WHERE code = 'executive' AND state_id = (SELECT id FROM states WHERE code = 'AP')),
    'finance-minister-state',
    'Minister for Finance',
    'state',
    'ministerial',
    2,
    5,
    'appointed',
    'Chief Minister',
    5
),
-- Chief Justice of High Court
(
    (SELECT id FROM states WHERE code = 'AP'),
    (SELECT id FROM branches WHERE code = 'judiciary' AND state_id = (SELECT id FROM states WHERE code = 'AP')),
    'high-court-chief-justice',
    'Chief Justice of High Court',
    'state',
    'constitutional',
    0,
    NULL,
    'appointed',
    'President (on recommendation of collegium)',
    1
);
```

---

## 10. Roles (WHO)

```sql
INSERT INTO roles (
    organization_id, 
    code, 
    title, 
    official_title, 
    level, 
    category, 
    hierarchy_level, 
    typical_term_years, 
    election_type, 
    appointing_authority, 
    display_order
) VALUES
-- Director-General
(
    (SELECT id FROM organizations WHERE code = 'WHO'),
    'director-general',
    'Director-General',
    'Director-General of the World Health Organization',
    'international',
    'executive',
    0,
    5,
    'election',
    'World Health Assembly',
    1
),
-- Deputy Director-General
(
    (SELECT id FROM organizations WHERE code = 'WHO'),
    'deputy-director-general',
    'Deputy Director-General',
    'Deputy Director-General of WHO',
    'international',
    'executive',
    1,
    NULL,
    'appointed',
    'Director-General',
    2
);
```

---

## 11. Persons (India National)

```sql
INSERT INTO persons (
    full_name, 
    date_of_birth, 
    place_of_birth, 
    nationality, 
    political_party, 
    education_summary, 
    data_quality_score
) VALUES
-- President
(
    'Droupadi Murmu',
    '1958-06-20',
    'Uparbeda, Mayurbhanj, Odisha',
    'Indian',
    'Bharatiya Janata Party',
    'BA, Ramadevi Women''s College, Bhubaneswar',
    1.0
),
-- Vice President
(
    'Jagdeep Dhankhar',
    '1951-05-18',
    'Kithana, Rajasthan',
    'Indian',
    'Bharatiya Janata Party',
    'LLB, University of Rajasthan',
    1.0
),
-- Prime Minister
(
    'Narendra Modi',
    '1950-09-17',
    'Vadnagar, Gujarat',
    'Indian',
    'Bharatiya Janata Party',
    'MA in Political Science, Gujarat University',
    1.0
),
-- Home Minister
(
    'Amit Shah',
    '1964-10-22',
    'Mumbai, Maharashtra',
    'Indian',
    'Bharatiya Janata Party',
    'BCom, CU Shah Commerce College, Ahmedabad',
    1.0
),
-- Finance Minister
(
    'Nirmala Sitharaman',
    '1959-08-18',
    'Madurai, Tamil Nadu',
    'Indian',
    'Bharatiya Janata Party',
    'MA in Economics, JNU; MPhil in Economics',
    1.0
),
-- External Affairs Minister
(
    'Subrahmanyam Jaishankar',
    '1955-01-09',
    'New Delhi',
    'Indian',
    'Bharatiya Janata Party',
    'MA in Political Science, JNU; PhD in International Relations',
    1.0
),
-- Defence Minister
(
    'Rajnath Singh',
    '1951-07-10',
    'Bhabhaura, Uttar Pradesh',
    'Indian',
    'Bharatiya Janata Party',
    'MA in Physics, Gorakhpur University',
    1.0
),
-- Lok Sabha Speaker
(
    'Om Birla',
    '1962-11-23',
    'Churu, Rajasthan',
    'Indian',
    'Bharatiya Janata Party',
    'MA, MG University, Rajasthan',
    1.0
),
-- Chief Justice of India
(
    'Sanjiv Khanna',
    '1960-05-14',
    'New Delhi',
    'Indian',
    NULL,
    'LLB, Delhi University',
    1.0
);
```

---

## 12. Persons (Andhra Pradesh)

```sql
INSERT INTO persons (
    full_name, 
    date_of_birth, 
    place_of_birth, 
    nationality, 
    political_party, 
    education_summary, 
    data_quality_score
) VALUES
-- Governor
(
    'S. Abdul Nazeer',
    '1958-07-02',
    'Chikkaballapur, Karnataka',
    'Indian',
    NULL,
    'LLB, Bangalore University',
    1.0
),
-- Chief Minister
(
    'N. Chandrababu Naidu',
    '1950-04-20',
    'Naravaripalle, Andhra Pradesh',
    'Indian',
    'Telugu Desam Party',
    'BCom, Sri Venkateswara Arts College, Tirupati; MA in Economics',
    1.0
),
-- Deputy Chief Minister
(
    'Pawan Kalyan',
    '1971-09-02',
    'Bapatla, Andhra Pradesh',
    'Indian',
    'Jana Sena Party',
    'Graduation in Philosophy, Kakatiya University',
    1.0
);
```

---

## 13. Persons (WHO)

```sql
INSERT INTO persons (
    full_name, 
    date_of_birth, 
    place_of_birth, 
    nationality, 
    political_party, 
    education_summary, 
    data_quality_score
) VALUES
(
    'Tedros Adhanom Ghebreyesus',
    '1965-03-03',
    'Asmara, Eritrea',
    'Ethiopian',
    NULL,
    'PhD in Community Health, University of Nottingham; MSc in Immunology of Infectious Diseases, University of London',
    1.0
);
```

---

## 14. Terms (India National - Current)

```sql
INSERT INTO terms (
    person_id, 
    role_id, 
    start_date, 
    end_date, 
    appointed_by, 
    appointment_method, 
    source_url, 
    source_type, 
    confidence_score, 
    verified_sources_count
) VALUES
-- President
(
    (SELECT id FROM persons WHERE full_name = 'Droupadi Murmu'),
    (SELECT id FROM roles WHERE code = 'president' AND country_id = (SELECT id FROM countries WHERE code = 'IND')),
    '2022-07-25',
    NULL,
    'Electoral College',
    'election',
    'https://presidentofindia.gov.in',
    'official_website',
    1.0,
    3
),
-- Vice President
(
    (SELECT id FROM persons WHERE full_name = 'Jagdeep Dhankhar'),
    (SELECT id FROM roles WHERE code = 'vice-president' AND country_id = (SELECT id FROM countries WHERE code = 'IND')),
    '2022-08-11',
    NULL,
    'Electoral College (MPs)',
    'election',
    'https://vicepresidentofindia.gov.in',
    'official_website',
    1.0,
    2
),
-- Prime Minister
(
    (SELECT id FROM persons WHERE full_name = 'Narendra Modi'),
    (SELECT id FROM roles WHERE code = 'prime-minister' AND country_id = (SELECT id FROM countries WHERE code = 'IND')),
    '2014-05-26',
    NULL,
    'President of India',
    'appointment',
    'https://pib.gov.in',
    'official_gazette',
    1.0,
    4
),
-- Home Minister
(
    (SELECT id FROM persons WHERE full_name = 'Amit Shah'),
    (SELECT id FROM roles WHERE code = 'home-minister' AND country_id = (SELECT id FROM countries WHERE code = 'IND')),
    '2019-05-31',
    NULL,
    'Prime Minister Narendra Modi',
    'appointment',
    'https://pib.gov.in',
    'pib',
    1.0,
    2
),
-- Finance Minister
(
    (SELECT id FROM persons WHERE full_name = 'Nirmala Sitharaman'),
    (SELECT id FROM roles WHERE code = 'finance-minister' AND country_id = (SELECT id FROM countries WHERE code = 'IND')),
    '2019-05-31',
    NULL,
    'Prime Minister Narendra Modi',
    'appointment',
    'https://pib.gov.in',
    'pib',
    1.0,
    2
),
-- External Affairs Minister
(
    (SELECT id FROM persons WHERE full_name = 'Subrahmanyam Jaishankar'),
    (SELECT id FROM roles WHERE code = 'external-affairs-minister' AND country_id = (SELECT id FROM countries WHERE code = 'IND')),
    '2019-05-31',
    NULL,
    'Prime Minister Narendra Modi',
    'appointment',
    'https://pib.gov.in',
    'pib',
    1.0,
    2
),
-- Defence Minister
(
    (SELECT id FROM persons WHERE full_name = 'Rajnath Singh'),
    (SELECT id FROM roles WHERE code = 'defence-minister' AND country_id = (SELECT id FROM countries WHERE code = 'IND')),
    '2019-05-31',
    NULL,
    'Prime Minister Narendra Modi',
    'appointment',
    'https://pib.gov.in',
    'pib',
    1.0,
    2
),
-- Lok Sabha Speaker
(
    (SELECT id FROM persons WHERE full_name = 'Om Birla'),
    (SELECT id FROM roles WHERE code = 'lok-sabha-speaker' AND country_id = (SELECT id FROM countries WHERE code = 'IND')),
    '2019-06-19',
    NULL,
    'Lok Sabha Members',
    'election',
    'https://sansad.in',
    'parliament_site',
    1.0,
    1
),
-- Chief Justice
(
    (SELECT id FROM persons WHERE full_name = 'Sanjiv Khanna'),
    (SELECT id FROM roles WHERE code = 'chief-justice' AND country_id = (SELECT id FROM countries WHERE code = 'IND')),
    '2024-11-11',
    NULL,
    'President of India',
    'appointment',
    'https://sci.gov.in',
    'official_website',
    1.0,
    1
);
```

---

## 15. Terms (Andhra Pradesh - Current)

```sql
INSERT INTO terms (
    person_id, 
    role_id, 
    state_id, 
    start_date, 
    end_date, 
    appointed_by, 
    appointment_method, 
    source_url, 
    source_type, 
    confidence_score, 
    verified_sources_count
) VALUES
-- Governor
(
    (SELECT id FROM persons WHERE full_name = 'S. Abdul Nazeer'),
    (SELECT id FROM roles WHERE code = 'governor' AND state_id = (SELECT id FROM states WHERE code = 'AP')),
    (SELECT id FROM states WHERE code = 'AP'),
    '2024-07-18',
    NULL,
    'President of India',
    'appointment',
    'https://ap.gov.in',
    'state_portal',
    1.0,
    2
),
-- Chief Minister
(
    (SELECT id FROM persons WHERE full_name = 'N. Chandrababu Naidu'),
    (SELECT id FROM roles WHERE code = 'chief-minister' AND state_id = (SELECT id FROM states WHERE code = 'AP')),
    (SELECT id FROM states WHERE code = 'AP'),
    '2024-06-12',
    NULL,
    'Governor S. Abdul Nazeer',
    'appointment',
    'https://ap.gov.in',
    'state_portal',
    1.0,
    2
),
-- Deputy Chief Minister
(
    (SELECT id FROM persons WHERE full_name = 'Pawan Kalyan'),
    (SELECT id FROM roles WHERE code = 'deputy-chief-minister' AND state_id = (SELECT id FROM states WHERE code = 'AP')),
    (SELECT id FROM states WHERE code = 'AP'),
    '2024-06-12',
    NULL,
    'Chief Minister N. Chandrababu Naidu',
    'appointment',
    'https://ap.gov.in',
    'state_portal',
    1.0,
    1
);
```

---

## 16. Terms (WHO - Current)

```sql
INSERT INTO terms (
    person_id, 
    role_id, 
    start_date, 
    end_date, 
    appointed_by, 
    appointment_method, 
    source_url, 
    source_type, 
    confidence_score, 
    verified_sources_count
) VALUES
(
    (SELECT id FROM persons WHERE full_name = 'Tedros Adhanom Ghebreyesus'),
    (SELECT id FROM roles WHERE code = 'director-general' AND organization_id = (SELECT id FROM organizations WHERE code = 'WHO')),
    '2017-07-01',
    NULL,
    'World Health Assembly',
    'election',
    'https://www.who.int/director-general',
    'official_website',
    1.0,
    2
);
```

---

## 17. Historical Terms (Sample)

### Prime Minister - Historical

```sql
INSERT INTO terms (
    person_id, 
    role_id, 
    start_date, 
    end_date, 
    appointed_by, 
    source_url, 
    source_type, 
    confidence_score
) VALUES
-- For historical data, we'd need to insert the persons first
-- Example structure:

-- Manmohan Singh (2004-2014)
(
    (SELECT id FROM persons WHERE full_name = 'Manmohan Singh'), -- Would need to insert first
    (SELECT id FROM roles WHERE code = 'prime-minister' AND country_id = (SELECT id FROM countries WHERE code = 'IND')),
    '2004-05-22',
    '2014-05-26',
    'President of India',
    'https://archive.pib.gov.in',
    'official_gazette',
    1.0
);

-- Note: Full historical data would include:
-- - Jawaharlal Nehru (1947-1964)
-- - Lal Bahadur Shastri (1964-1966)
-- - Indira Gandhi (1966-1977, 1980-1984)
-- - Morarji Desai (1977-1979)
-- - Charan Singh (1979-1980)
-- - Rajiv Gandhi (1984-1989)
-- - V. P. Singh (1989-1990)
-- - Chandra Shekhar (1990-1991)
-- - P. V. Narasimha Rao (1991-1996)
-- - Atal Bihari Vajpayee (1996, 1998-2004)
-- - H. D. Deve Gowda (1996-1997)
-- - I. K. Gujral (1997-1998)
-- - Manmohan Singh (2004-2014)
-- - Narendra Modi (2014-present)
```

---

## 18. Data Sources Configuration

```sql
INSERT INTO data_sources (
    name, 
    type, 
    base_url, 
    country_id, 
    scrape_frequency_hours, 
    reliability_score, 
    enabled
) VALUES
(
    'Press Information Bureau',
    'web_scrape',
    'https://pib.gov.in',
    (SELECT id FROM countries WHERE code = 'IND'),
    6,
    0.95,
    true
),
(
    'India.gov.in My Government',
    'web_scrape',
    'https://www.india.gov.in/my-government',
    (SELECT id FROM countries WHERE code = 'IND'),
    24,
    0.90,
    true
),
(
    'Parliament of India',
    'web_scrape',
    'https://sansad.in',
    (SELECT id FROM countries WHERE code = 'IND'),
    24,
    0.95,
    true
),
(
    'Andhra Pradesh Official Portal',
    'web_scrape',
    'https://www.ap.gov.in/government/',
    NULL, -- Would link to state via state_id column
    24,
    0.88,
    true
),
(
    'WHO Official Website',
    'web_scrape',
    'https://www.who.int/about/governance',
    NULL, -- Would link to organization via organization_id column
    168, -- Weekly
    0.98,
    true
);
```

---

## Summary Statistics (After Loading Sample Data)

Expected counts:
- **Countries**: 5
- **Organizations**: 3
- **States**: 10 (sample, should be 36 total)
- **Branches**: 7 (4 national + 3 state)
- **Roles**: ~25 (sample)
- **Persons**: ~13
- **Terms (current)**: ~13
- **Data Sources**: 5

---

## Loading Instructions

### Step 1: Load in Order (Due to Foreign Keys)

```bash
# 1. Countries and Organizations (no dependencies)
psql civic_atlas < 01_countries_organizations.sql

# 2. States (depends on countries)
psql civic_atlas < 02_states.sql

# 3. Branches (depends on countries/states)
psql civic_atlas < 03_branches.sql

# 4. Roles (depends on countries/states/organizations/branches)
psql civic_atlas < 04_roles.sql

# 5. Persons (no dependencies)
psql civic_atlas < 05_persons.sql

# 6. Terms (depends on persons and roles)
psql civic_atlas < 06_terms.sql

# 7. Data Sources (depends on countries/states/organizations)
psql civic_atlas < 07_data_sources.sql
```

### Step 2: Verify Data

```sql
-- Check coverage
SELECT 
    'Countries' as entity, COUNT(*) as count FROM countries
UNION ALL
SELECT 'States', COUNT(*) FROM states
UNION ALL
SELECT 'Organizations', COUNT(*) FROM organizations
UNION ALL
SELECT 'Roles', COUNT(*) FROM roles
UNION ALL
SELECT 'Persons', COUNT(*) FROM persons
UNION ALL
SELECT 'Current Terms', COUNT(*) FROM terms WHERE end_date IS NULL
UNION ALL
SELECT 'Historical Terms', COUNT(*) FROM terms WHERE end_date IS NOT NULL;

-- Check data quality
SELECT 
    AVG(confidence_score) as avg_confidence,
    MIN(confidence_score) as min_confidence,
    COUNT(*) FILTER (WHERE confidence_score < 0.9) as low_confidence_count
FROM terms;
```

### Step 3: Refresh Materialized View

```sql
REFRESH MATERIALIZED VIEW current_officials;

-- Verify
SELECT COUNT(*) FROM current_officials;
```

---

## Expansion Plan

To achieve full coverage, add:

1. **All Indian States**: Remaining 26 states + 8 UTs (with governors, CMs, key ministers)
2. **More Central Ministries**: Education, Health, Railways, etc. (~40 more roles)
3. **Historical Data**: Past 75 years of national leadership
4. **USA Government**: President, VP, Cabinet, Congress leadership
5. **UK Government**: PM, Monarch, Cabinet
6. **More International Orgs**: IMF, World Bank, UNESCO, etc.

Estimated final scale:
- **Roles**: ~10,000
- **Persons**: ~50,000
- **Terms**: ~200,000
- **Database Size**: ~1-2 GB

