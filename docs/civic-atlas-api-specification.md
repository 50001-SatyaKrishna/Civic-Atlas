# Civic Atlas - API Specification

## Base URL

```
Production: https://api.civicatlas.org/v1
Staging: https://staging-api.civicatlas.org/v1
```

## Authentication

Public endpoints are read-only and require no authentication.
Admin endpoints require JWT bearer token.

```http
Authorization: Bearer <jwt_token>
```

---

## API Versioning

- Current version: `v1`
- Version specified in URL path
- Breaking changes require new version

---

## Common Response Format

### Success Response

```json
{
  "success": true,
  "data": { ... },
  "meta": {
    "timestamp": "2026-02-10T10:30:00Z",
    "version": "v1"
  }
}
```

### Error Response

```json
{
  "success": false,
  "error": {
    "code": "RESOURCE_NOT_FOUND",
    "message": "Role with ID '123' not found",
    "details": {}
  },
  "meta": {
    "timestamp": "2026-02-10T10:30:00Z",
    "version": "v1"
  }
}
```

### Paginated Response

```json
{
  "success": true,
  "data": [ ... ],
  "pagination": {
    "page": 1,
    "per_page": 20,
    "total": 150,
    "total_pages": 8,
    "has_next": true,
    "has_prev": false
  }
}
```

---

## 1. Countries

### GET /countries

List all countries in the system.

**Query Parameters:**
- `enabled` (boolean, optional): Filter by enabled status (default: true)
- `region` (string, optional): Filter by region (e.g., "Asia", "Europe")
- `page` (integer, optional): Page number (default: 1)
- `per_page` (integer, optional): Items per page (default: 50, max: 100)

**Response:**

```json
{
  "success": true,
  "data": [
    {
      "id": "550e8400-e29b-41d4-a716-446655440000",
      "code": "IND",
      "name": "India",
      "official_name": "Republic of India",
      "capital": "New Delhi",
      "region": "Asia",
      "population": 1428627663,
      "flag_url": "https://cdn.civicatlas.org/flags/ind.svg",
      "stats": {
        "total_roles": 1247,
        "total_states": 36,
        "active_officials": 1180
      }
    }
  ]
}
```

### GET /countries/{country_code}

Get detailed information about a specific country.

**Path Parameters:**
- `country_code` (string): ISO 3166-1 alpha-3 code (e.g., "IND", "USA")

**Response:**

```json
{
  "success": true,
  "data": {
    "id": "550e8400-e29b-41d4-a716-446655440000",
    "code": "IND",
    "name": "India",
    "official_name": "Republic of India",
    "capital": "New Delhi",
    "region": "Asia",
    "population": 1428627663,
    "flag_url": "https://cdn.civicatlas.org/flags/ind.svg",
    "government_type": "Federal Parliamentary Democratic Republic",
    "branches": [
      {
        "id": "...",
        "code": "executive",
        "name": "Executive",
        "description": "Executive branch of government"
      },
      {
        "id": "...",
        "code": "legislature",
        "name": "Legislature",
        "description": "Legislative branch (Parliament)"
      }
    ],
    "stats": {
      "total_roles": 1247,
      "total_states": 36,
      "active_officials": 1180,
      "last_updated": "2026-02-10T08:30:00Z"
    }
  }
}
```

---

## 2. States

### GET /countries/{country_code}/states

List all states/provinces for a country.

**Path Parameters:**
- `country_code` (string): ISO 3166-1 alpha-3 code

**Query Parameters:**
- `type` (string, optional): Filter by type (e.g., "State", "Union Territory")
- `page`, `per_page`: Pagination

**Response:**

```json
{
  "success": true,
  "data": [
    {
      "id": "...",
      "code": "AP",
      "name": "Andhra Pradesh",
      "capital": "Amaravati",
      "type": "State",
      "population": 49577103,
      "current_governor": {
        "person_id": "...",
        "name": "S. Abdul Nazeer",
        "since": "2024-07-18"
      },
      "current_chief_minister": {
        "person_id": "...",
        "name": "N. Chandrababu Naidu",
        "party": "Telugu Desam Party",
        "since": "2024-06-12"
      }
    }
  ]
}
```

### GET /states/{state_id}

Get detailed information about a specific state.

**Response:**

```json
{
  "success": true,
  "data": {
    "id": "...",
    "code": "AP",
    "name": "Andhra Pradesh",
    "official_name": "Andhra Pradesh",
    "capital": "Amaravati",
    "type": "State",
    "population": 49577103,
    "area_sq_km": 160205,
    "official_languages": ["Telugu", "Urdu"],
    "branches": [
      {
        "id": "...",
        "code": "executive",
        "name": "Executive",
        "key_roles": [
          {
            "role_id": "...",
            "title": "Governor",
            "current_holder": "S. Abdul Nazeer"
          },
          {
            "role_id": "...",
            "title": "Chief Minister",
            "current_holder": "N. Chandrababu Naidu"
          }
        ]
      }
    ],
    "stats": {
      "total_roles": 45,
      "active_officials": 42
    }
  }
}
```

---

## 3. Roles

### GET /roles

Search and list roles across the system.

**Query Parameters:**
- `country` (string, optional): Country code filter
- `state` (string, optional): State code filter
- `branch` (string, optional): Branch code filter
- `level` (string, optional): "national", "state", or "international"
- `category` (string, optional): "ministerial", "constitutional", "administrative"
- `search` (string, optional): Free-text search in role titles
- `has_current_holder` (boolean, optional): Filter roles with/without current holders
- `page`, `per_page`: Pagination

**Response:**

```json
{
  "success": true,
  "data": [
    {
      "id": "...",
      "code": "prime-minister",
      "title": "Prime Minister",
      "official_title": "Prime Minister of India",
      "level": "national",
      "category": "ministerial",
      "hierarchy_level": 1,
      "country": {
        "code": "IND",
        "name": "India"
      },
      "branch": {
        "code": "executive",
        "name": "Executive"
      },
      "current_holder": {
        "person_id": "...",
        "name": "Narendra Modi",
        "since": "2014-05-26",
        "tenure_days": 4277
      },
      "metadata": {
        "typical_term_years": 5,
        "election_type": "indirect",
        "appointing_authority": "President (leader of majority party)"
      }
    }
  ],
  "pagination": { ... }
}
```

### GET /roles/{role_id}

Get detailed information about a specific role, including current and historical holders.

**Query Parameters:**
- `include_history` (boolean, optional): Include past terms (default: true)
- `history_limit` (integer, optional): Max historical terms to return (default: 10)

**Response:**

```json
{
  "success": true,
  "data": {
    "id": "...",
    "code": "prime-minister",
    "title": "Prime Minister",
    "official_title": "Prime Minister of India",
    "description": "The Prime Minister is the head of government...",
    "level": "national",
    "category": "ministerial",
    "hierarchy_level": 1,
    "country": {
      "code": "IND",
      "name": "India"
    },
    "branch": {
      "code": "executive",
      "name": "Executive"
    },
    "current_term": {
      "term_id": "...",
      "person": {
        "id": "...",
        "name": "Narendra Modi",
        "portrait_url": "https://cdn.civicatlas.org/portraits/narendra-modi.jpg"
      },
      "start_date": "2014-05-26",
      "tenure_days": 4277,
      "appointed_by": "President of India",
      "confidence_score": 1.0
    },
    "historical_terms": [
      {
        "term_id": "...",
        "person": {
          "id": "...",
          "name": "Manmohan Singh"
        },
        "start_date": "2004-05-22",
        "end_date": "2014-05-26",
        "duration_days": 3656
      }
    ],
    "metadata": {
      "typical_term_years": 5,
      "max_consecutive_terms": null,
      "election_type": "indirect",
      "appointing_authority": "President (leader of majority party)",
      "removal_authority": "No-confidence motion in Lok Sabha",
      "powers_description": "Head of government, chairs Cabinet meetings..."
    },
    "statistics": {
      "total_terms": 15,
      "average_tenure_days": 1095,
      "longest_serving": {
        "person": "Jawaharlal Nehru",
        "days": 6131
      }
    }
  }
}
```

### GET /roles/{role_id}/at/{date}

Get who held a role on a specific date (historical lookup).

**Path Parameters:**
- `role_id` (string): UUID of the role
- `date` (string): ISO date (YYYY-MM-DD)

**Response:**

```json
{
  "success": true,
  "data": {
    "role": {
      "id": "...",
      "code": "president",
      "title": "President"
    },
    "date_queried": "2020-06-15",
    "holder": {
      "term_id": "...",
      "person": {
        "id": "...",
        "name": "Ram Nath Kovind",
        "portrait_url": "..."
      },
      "start_date": "2017-07-25",
      "end_date": "2022-07-25",
      "days_in_office_on_date": 1056
    }
  }
}
```

---

## 4. Persons

### GET /persons

Search for persons by name or attributes.

**Query Parameters:**
- `search` (string, optional): Free-text search in name
- `political_party` (string, optional): Filter by party
- `nationality` (string, optional): Filter by nationality
- `has_current_role` (boolean, optional): Filter by current employment status
- `page`, `per_page`: Pagination

**Response:**

```json
{
  "success": true,
  "data": [
    {
      "id": "...",
      "full_name": "Narendra Modi",
      "commonly_known_as": "Modi",
      "date_of_birth": "1950-09-17",
      "age": 75,
      "political_party": "Bharatiya Janata Party",
      "portrait_url": "...",
      "current_roles": [
        {
          "role_id": "...",
          "title": "Prime Minister",
          "since": "2014-05-26"
        }
      ]
    }
  ],
  "pagination": { ... }
}
```

### GET /persons/{person_id}

Get complete profile and career history of a person.

**Response:**

```json
{
  "success": true,
  "data": {
    "id": "...",
    "full_name": "Narendra Modi",
    "native_name": "નરેન્દ્ર મોદી",
    "commonly_known_as": "Modi",
    "date_of_birth": "1950-09-17",
    "age": 75,
    "place_of_birth": "Vadnagar, Gujarat, India",
    "nationality": "Indian",
    "political_party": "Bharatiya Janata Party",
    "education_summary": "MA in Political Science, Gujarat University",
    "portrait_url": "...",
    "official_website": "https://www.narendramodi.in",
    "wikipedia_url": "https://en.wikipedia.org/wiki/Narendra_Modi",
    "current_positions": [
      {
        "term_id": "...",
        "role": {
          "id": "...",
          "code": "prime-minister",
          "title": "Prime Minister",
          "level": "national"
        },
        "start_date": "2014-05-26",
        "tenure_days": 4277,
        "country": "India"
      }
    ],
    "past_positions": [
      {
        "term_id": "...",
        "role": {
          "id": "...",
          "code": "chief-minister",
          "title": "Chief Minister"
        },
        "state": "Gujarat",
        "start_date": "2001-10-07",
        "end_date": "2014-05-22",
        "duration_days": 4610
      }
    ],
    "career_summary": {
      "total_positions_held": 2,
      "total_days_in_office": 8887,
      "first_position": {
        "title": "Chief Minister",
        "start_date": "2001-10-07"
      }
    },
    "data_quality": {
      "score": 0.98,
      "last_verified": "2026-02-10T08:30:00Z"
    }
  }
}
```

---

## 5. Terms

### GET /terms

List terms with flexible filtering (for analysis/research).

**Query Parameters:**
- `person_id` (string, optional): Filter by person
- `role_id` (string, optional): Filter by role
- `state_id` (string, optional): Filter by state
- `active` (boolean, optional): Only current terms (end_date IS NULL)
- `start_date_from` (date, optional): Terms starting after date
- `start_date_to` (date, optional): Terms starting before date
- `min_confidence` (float, optional): Minimum confidence score (0-1)
- `page`, `per_page`: Pagination

**Response:**

```json
{
  "success": true,
  "data": [
    {
      "id": "...",
      "person": {
        "id": "...",
        "name": "Narendra Modi"
      },
      "role": {
        "id": "...",
        "code": "prime-minister",
        "title": "Prime Minister"
      },
      "start_date": "2014-05-26",
      "end_date": null,
      "is_current": true,
      "tenure_days": 4277,
      "appointed_by": "President of India",
      "appointment_method": "election",
      "term_number": 3,
      "confidence_score": 1.0,
      "verified_sources_count": 3,
      "source_url": "https://pib.gov.in/..."
    }
  ],
  "pagination": { ... }
}
```

---

## 6. Organizations

### GET /organizations

List international organizations.

**Response:**

```json
{
  "success": true,
  "data": [
    {
      "id": "...",
      "code": "WHO",
      "name": "WHO",
      "full_name": "World Health Organization",
      "type": "UN Agency",
      "headquarters": "Geneva, Switzerland",
      "founded_year": 1948,
      "website_url": "https://www.who.int",
      "current_leadership": {
        "director_general": {
          "person_id": "...",
          "name": "Tedros Adhanom Ghebreyesus",
          "since": "2017-07-01"
        }
      }
    }
  ]
}
```

---

## 7. Search

### GET /search

Global search across roles, persons, and entities.

**Query Parameters:**
- `q` (string, required): Search query
- `type` (string, optional): "role", "person", "all" (default: "all")
- `country` (string, optional): Filter by country
- `limit` (integer, optional): Max results (default: 20, max: 50)

**Response:**

```json
{
  "success": true,
  "data": {
    "query": "chief minister karnataka",
    "results": [
      {
        "type": "role",
        "id": "...",
        "title": "Chief Minister",
        "state": "Karnataka",
        "current_holder": "Siddaramaiah",
        "match_score": 0.95,
        "url": "/roles/..."
      },
      {
        "type": "person",
        "id": "...",
        "name": "Siddaramaiah",
        "current_role": "Chief Minister",
        "state": "Karnataka",
        "match_score": 0.87,
        "url": "/persons/..."
      }
    ],
    "total_results": 2,
    "search_time_ms": 23
  }
}
```

---

## 8. Comparisons

### GET /compare/chief-ministers

Compare all Chief Ministers across Indian states.

**Query Parameters:**
- `fields` (array, optional): Fields to include (default: ["name", "party", "tenure"])
- `sort_by` (string, optional): "tenure_days", "start_date", "state_name"

**Response:**

```json
{
  "success": true,
  "data": {
    "comparison_type": "chief_ministers",
    "as_of_date": "2026-02-10",
    "entries": [
      {
        "state": "Andhra Pradesh",
        "person": "N. Chandrababu Naidu",
        "party": "Telugu Desam Party",
        "start_date": "2024-06-12",
        "tenure_days": 243,
        "term_number": 4
      },
      {
        "state": "Karnataka",
        "person": "Siddaramaiah",
        "party": "Indian National Congress",
        "start_date": "2023-05-20",
        "tenure_days": 631,
        "term_number": 2
      }
      // ... all states
    ],
    "statistics": {
      "average_tenure_days": 456,
      "longest_serving": {
        "person": "Pinarayi Vijayan",
        "state": "Kerala",
        "days": 3012
      },
      "party_distribution": {
        "Bharatiya Janata Party": 12,
        "Indian National Congress": 3,
        "Regional Parties": 13
      }
    }
  }
}
```

### GET /compare/governors

Similar structure for Governors comparison.

---

## 9. Historical Snapshots

### GET /snapshot

Get a complete snapshot of all positions at a specific date.

**Query Parameters:**
- `date` (string, required): ISO date (YYYY-MM-DD)
- `country` (string, optional): Filter by country
- `level` (string, optional): "national" or "state"

**Response:**

```json
{
  "success": true,
  "data": {
    "snapshot_date": "2020-06-15",
    "country": "India",
    "national_positions": [
      {
        "role": "President",
        "holder": "Ram Nath Kovind",
        "party": "Bharatiya Janata Party"
      },
      {
        "role": "Prime Minister",
        "holder": "Narendra Modi",
        "party": "Bharatiya Janata Party"
      }
      // ... all national roles
    ],
    "state_positions": [
      {
        "state": "Andhra Pradesh",
        "governor": "Biswabhusan Harichandan",
        "chief_minister": "Y. S. Jagan Mohan Reddy",
        "cm_party": "YSR Congress Party"
      }
      // ... all states
    ]
  }
}
```

---

## 10. Change Events (Admin)

### GET /admin/change-events

List detected change events (requires authentication).

**Query Parameters:**
- `status` (string, optional): "pending", "approved", "rejected"
- `confidence_min` (float, optional): Minimum confidence
- `date_from`, `date_to`: Date range
- `page`, `per_page`: Pagination

**Response:**

```json
{
  "success": true,
  "data": [
    {
      "id": "...",
      "event_type": "role_assigned",
      "role": {
        "id": "...",
        "title": "Minister of Finance"
      },
      "old_holder": "Nirmala Sitharaman",
      "new_holder": "New Person Name",
      "change_date": "2026-02-08",
      "detected_at": "2026-02-08T14:30:00Z",
      "confidence_score": 0.75,
      "verified_sources_count": 1,
      "source_urls": ["https://pib.gov.in/..."],
      "status": "pending_verification",
      "auto_approved": false
    }
  ],
  "pagination": { ... }
}
```

### POST /admin/change-events/{event_id}/approve

Manually approve a change event.

**Request Body:**

```json
{
  "reason": "Verified from official gazette",
  "evidence_url": "https://..."
}
```

**Response:**

```json
{
  "success": true,
  "data": {
    "event_id": "...",
    "status": "approved",
    "applied_at": "2026-02-10T10:45:00Z",
    "new_term_id": "..."
  }
}
```

---

## 11. Data Quality

### GET /data-quality/report

Get data quality metrics and issues.

**Response:**

```json
{
  "success": true,
  "data": {
    "overall_score": 0.92,
    "as_of": "2026-02-10T10:00:00Z",
    "metrics": {
      "total_roles": 10247,
      "roles_with_current_holder": 9834,
      "coverage_percentage": 95.97,
      "average_confidence_score": 0.91,
      "entries_below_threshold": 124
    },
    "issues": [
      {
        "role_id": "...",
        "role_title": "Minister of Tourism",
        "state": "Goa",
        "issue": "low_confidence",
        "confidence_score": 0.65,
        "last_verified": "2026-01-15T08:00:00Z"
      }
    ],
    "recent_updates": {
      "last_24h": 12,
      "last_7d": 78,
      "last_30d": 342
    }
  }
}
```

---

## 12. Statistics

### GET /stats/overview

Global system statistics.

**Response:**

```json
{
  "success": true,
  "data": {
    "countries": 4,
    "states": 36,
    "organizations": 12,
    "total_roles": 10247,
    "active_officials": 9834,
    "total_persons": 54231,
    "total_terms": 187456,
    "historical_coverage_years": 75,
    "last_update": "2026-02-10T08:30:00Z",
    "data_freshness": {
      "india_national": "6 hours ago",
      "india_states": "12 hours ago",
      "international": "2 days ago"
    }
  }
}
```

---

## Rate Limiting

- **Public endpoints**: 100 requests/minute per IP
- **Authenticated**: 1000 requests/minute
- **Search endpoint**: 30 requests/minute

**Headers:**

```http
X-RateLimit-Limit: 100
X-RateLimit-Remaining: 87
X-RateLimit-Reset: 1707562800
```

**Error Response (429):**

```json
{
  "success": false,
  "error": {
    "code": "RATE_LIMIT_EXCEEDED",
    "message": "Rate limit exceeded. Retry after 32 seconds.",
    "retry_after": 32
  }
}
```

---

## Error Codes

| Code | HTTP Status | Description |
|------|-------------|-------------|
| RESOURCE_NOT_FOUND | 404 | Resource doesn't exist |
| INVALID_PARAMETER | 400 | Invalid query parameter |
| UNAUTHORIZED | 401 | Authentication required |
| FORBIDDEN | 403 | Insufficient permissions |
| RATE_LIMIT_EXCEEDED | 429 | Too many requests |
| INTERNAL_ERROR | 500 | Server error |
| SERVICE_UNAVAILABLE | 503 | Temporary outage |

---

## Webhooks (Future)

Subscribers can register webhooks for real-time notifications:

```json
POST /admin/webhooks
{
  "url": "https://your-app.com/webhook",
  "events": ["role_assigned", "role_vacated"],
  "filters": {
    "country": "IND",
    "level": "national"
  }
}
```

Webhook payload:

```json
{
  "event": "role_assigned",
  "timestamp": "2026-02-10T10:30:00Z",
  "data": {
    "role": {
      "id": "...",
      "title": "Minister of Finance"
    },
    "new_holder": "Person Name",
    "start_date": "2026-02-10"
  }
}
```

---

## SDK Examples

### Python

```python
from civic_atlas import CivicAtlas

client = CivicAtlas()

# Get current Prime Minister
pm_role = client.roles.get_by_code("prime-minister", country="IND")
current_pm = pm_role.current_holder
print(f"Current PM: {current_pm.name}")

# Search for a person
results = client.search("Narendra Modi")
person = results[0]
print(f"Current positions: {[r.title for r in person.current_positions]}")

# Historical lookup
president_2020 = client.roles.get_holder_at(
    role_code="president",
    country="IND",
    date="2020-06-15"
)
print(f"President on 2020-06-15: {president_2020.name}")
```

### JavaScript

```javascript
const CivicAtlas = require('civic-atlas-sdk');

const client = new CivicAtlas();

// Get all Chief Ministers
const cms = await client.comparisons.chiefMinisters();
console.log(`Total CMs: ${cms.length}`);

// Get person history
const person = await client.persons.get('person-id');
console.log(`Career: ${person.past_positions.length} positions`);
```

---

## OpenAPI Specification

Full OpenAPI 3.0 specification available at:
```
https://api.civicatlas.org/v1/openapi.json
```

---

## Support

- **Documentation**: https://docs.civicatlas.org
- **API Status**: https://status.civicatlas.org
- **Email**: api-support@civicatlas.org

