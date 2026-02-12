# Civic Atlas - Image Management Strategy

## The Challenge

You need profile photos of government officials that:
1. **Stay current** - Update automatically when officials change
2. **Don't bloat the database** - Images shouldn't be stored as BLOB data
3. **Load fast** - Optimized delivery with CDN
4. **Maintain quality** - Professional, consistent appearance
5. **Handle missing images** - Graceful fallback when no photo available

---

## Recommended Solution: URL-Based with Multi-Source Strategy

### Database Schema Approach

**Store only URLs, not image data:**

```sql
-- In the persons table
ALTER TABLE persons ADD COLUMN portrait_url VARCHAR(500);
ALTER TABLE persons ADD COLUMN portrait_source VARCHAR(50); -- 'official', 'wikipedia', 'fallback'
ALTER TABLE persons ADD COLUMN portrait_updated_at TIMESTAMPTZ;

-- Example data
UPDATE persons 
SET 
    portrait_url = 'https://cdn.civicatlas.org/portraits/narendra-modi.jpg',
    portrait_source = 'official',
    portrait_updated_at = NOW()
WHERE id = 'person-uuid';
```

**Benefits:**
- Database stays lean (< 1KB per person vs 50-500KB for image data)
- Images served by CDN (fast, cached)
- Easy to update URLs when sources change

---

## Image Source Strategy (Priority Order)

### 1. Official Government Websites (Primary)

Most reliable and legally safe source.

```python
OFFICIAL_SOURCES = {
    'IND_NATIONAL': {
        'president': 'https://presidentofindia.gov.in/images/president.jpg',
        'prime_minister': 'https://pmindia.gov.in/images/pm.jpg',
        # Use official ministry/department websites
    },
    'IND_STATES': {
        'AP': {
            'governor': 'https://ap.gov.in/governor/photo.jpg',
            'chief_minister': 'https://ap.gov.in/cm/photo.jpg'
        }
    }
}

def get_official_portrait(role_code, country, state=None):
    """
    Scrape official government website for portrait
    """
    source_config = get_source_config(role_code, country, state)
    
    try:
        response = requests.get(source_config['url'], timeout=10)
        if response.status_code == 200:
            # Upload to our CDN/S3
            cdn_url = upload_to_cdn(response.content, person_id)
            return cdn_url, 'official'
    except:
        return None, None
```

**Advantages:**
- Most authoritative
- Usually high quality
- No copyright issues

**Challenges:**
- URLs change unpredictably
- Requires per-site scraping logic
- Some sites don't have structured photo URLs

---

### 2. Wikipedia/Wikimedia Commons (Secondary)

Excellent fallback with structured API access.

```python
import requests

def get_wikipedia_portrait(person_name):
    """
    Get portrait from Wikipedia using their API
    """
    # Step 1: Search for person's Wikipedia page
    search_url = "https://en.wikipedia.org/w/api.php"
    search_params = {
        'action': 'opensearch',
        'search': person_name,
        'limit': 1,
        'format': 'json'
    }
    
    search_response = requests.get(search_url, params=search_params)
    results = search_response.json()
    
    if not results[1]:  # No results
        return None, None
    
    page_title = results[1][0]
    
    # Step 2: Get page image
    image_url = f"https://en.wikipedia.org/w/api.php"
    image_params = {
        'action': 'query',
        'titles': page_title,
        'prop': 'pageimages',
        'format': 'json',
        'pithumbsize': 500  # 500px width
    }
    
    image_response = requests.get(image_url, params=image_params)
    data = image_response.json()
    
    pages = data['query']['pages']
    page = next(iter(pages.values()))
    
    if 'thumbnail' in page:
        return page['thumbnail']['source'], 'wikipedia'
    
    return None, None

# Example usage
portrait_url, source = get_wikipedia_portrait("Narendra Modi")
# Returns: https://upload.wikimedia.org/wikipedia/commons/thumb/.../500px-Modi.jpg
```

**Advantages:**
- Structured API
- Good image quality
- Licensed (public domain or CC)
- Available for most prominent officials

**Challenges:**
- Not real-time (lag when officials change)
- Quality varies
- Not available for all officials

---

### 3. Wikidata Integration (Most Scalable)

Wikidata provides structured data including image URLs.

```python
def get_wikidata_portrait(person_name):
    """
    Get portrait from Wikidata
    """
    # Step 1: Search for person entity
    search_url = "https://www.wikidata.org/w/api.php"
    search_params = {
        'action': 'wbsearchentities',
        'search': person_name,
        'language': 'en',
        'format': 'json',
        'limit': 1
    }
    
    response = requests.get(search_url, params=search_params)
    results = response.json()
    
    if not results.get('search'):
        return None, None
    
    entity_id = results['search'][0]['id']
    
    # Step 2: Get entity data including image (P18 property)
    entity_url = f"https://www.wikidata.org/wiki/Special:EntityData/{entity_id}.json"
    entity_response = requests.get(entity_url)
    entity_data = entity_response.json()
    
    entity = entity_data['entities'][entity_id]
    
    if 'P18' in entity['claims']:  # P18 = image property
        image_filename = entity['claims']['P18'][0]['mainsnak']['datavalue']['value']
        # Convert filename to Wikimedia Commons URL
        image_url = get_wikimedia_commons_url(image_filename)
        return image_url, 'wikidata'
    
    return None, None

def get_wikimedia_commons_url(filename, width=500):
    """Convert Wikimedia filename to direct URL"""
    import hashlib
    
    filename = filename.replace(' ', '_')
    md5 = hashlib.md5(filename.encode('utf-8')).hexdigest()
    
    return f"https://upload.wikimedia.org/wikipedia/commons/thumb/{md5[0]}/{md5[0:2]}/{filename}/{width}px-{filename}"
```

---

### 4. CDN/Object Storage (Our Copy)

Store a cached copy on your infrastructure.

**Architecture:**

```
Official Source → Scrape → Validate → Upload to S3/CDN → Store URL in DB
                     ↓
                If unavailable → Try Wikipedia → Upload to S3/CDN
                                       ↓
                                If unavailable → Use fallback avatar
```

**S3/MinIO Implementation:**

```python
import boto3
from PIL import Image
from io import BytesIO

s3_client = boto3.client('s3',
    endpoint_url='https://s3.amazonaws.com',  # or MinIO endpoint
    aws_access_key_id='YOUR_KEY',
    aws_secret_access_key='YOUR_SECRET'
)

def upload_portrait_to_cdn(image_data, person_id, source_url):
    """
    Download, optimize, and upload portrait to CDN
    """
    # Download image
    response = requests.get(source_url, timeout=10)
    img = Image.open(BytesIO(response.content))
    
    # Optimize (resize, compress)
    img.thumbnail((500, 500), Image.LANCZOS)
    img = img.convert('RGB')
    
    # Save to buffer
    buffer = BytesIO()
    img.save(buffer, format='JPEG', quality=85, optimize=True)
    buffer.seek(0)
    
    # Upload to S3
    s3_key = f"portraits/{person_id}.jpg"
    s3_client.upload_fileobj(
        buffer,
        'civic-atlas-cdn',
        s3_key,
        ExtraArgs={
            'ContentType': 'image/jpeg',
            'CacheControl': 'max-age=31536000',  # 1 year cache
            'ACL': 'public-read'
        }
    )
    
    cdn_url = f"https://cdn.civicatlas.org/portraits/{person_id}.jpg"
    
    # Update database
    update_person_portrait(person_id, cdn_url, 'official')
    
    return cdn_url
```

**Benefits:**
- Full control over caching, optimization
- Fast delivery via CloudFront/CDN
- Reliable even if source goes down
- Can apply consistent processing (crop, resize, format)

---

## Automated Update Workflow

### Background Job: Portrait Sync

```python
from celery import Celery
from celery.schedules import crontab

app = Celery('civic_atlas')

@app.task
def sync_portraits():
    """
    Scheduled job to update portraits (run weekly)
    """
    db = get_db()
    
    # Get persons with outdated portraits (>30 days)
    persons = db.query(Person).filter(
        or_(
            Person.portrait_updated_at < datetime.now() - timedelta(days=30),
            Person.portrait_url.is_(None)
        )
    ).all()
    
    for person in persons:
        try:
            # Try sources in priority order
            url, source = get_official_portrait(person.current_role_code)
            
            if not url:
                url, source = get_wikipedia_portrait(person.full_name)
            
            if not url:
                url, source = get_wikidata_portrait(person.full_name)
            
            if url:
                # Upload to our CDN
                cdn_url = upload_portrait_to_cdn(None, person.id, url)
                
                # Update database
                person.portrait_url = cdn_url
                person.portrait_source = source
                person.portrait_updated_at = datetime.now()
                
                db.commit()
                
        except Exception as e:
            logger.error(f"Failed to sync portrait for {person.full_name}: {e}")
            continue

# Schedule
app.conf.beat_schedule = {
    'sync-portraits-weekly': {
        'task': 'tasks.sync_portraits',
        'schedule': crontab(day_of_week=1, hour=2)  # Every Monday 2 AM
    }
}
```

---

## Fallback Strategy

### Generate Default Avatars

When no photo available, generate consistent, attractive placeholders:

```python
from PIL import Image, ImageDraw, ImageFont
import hashlib

def generate_fallback_avatar(person_name, person_id):
    """
    Generate consistent colored avatar with initials
    """
    # Use person_id for consistent color
    hash_int = int(hashlib.md5(person_id.encode()).hexdigest(), 16)
    
    # Color palette (professional, muted tones)
    colors = [
        '#2C3E50', '#34495E', '#7F8C8D', '#95A5A6',
        '#16A085', '#27AE60', '#2980B9', '#8E44AD',
        '#C0392B', '#D35400', '#F39C12'
    ]
    
    bg_color = colors[hash_int % len(colors)]
    
    # Create image
    size = 500
    img = Image.new('RGB', (size, size), bg_color)
    draw = ImageDraw.Draw(img)
    
    # Get initials
    names = person_name.split()
    if len(names) >= 2:
        initials = names[0][0] + names[-1][0]
    else:
        initials = names[0][0:2]
    
    # Draw initials
    font_size = 200
    font = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", font_size)
    
    # Center text
    bbox = draw.textbbox((0, 0), initials.upper(), font=font)
    text_width = bbox[2] - bbox[0]
    text_height = bbox[3] - bbox[1]
    
    position = ((size - text_width) / 2, (size - text_height) / 2 - 20)
    
    draw.text(position, initials.upper(), fill='white', font=font)
    
    # Save
    buffer = BytesIO()
    img.save(buffer, format='JPEG', quality=90)
    buffer.seek(0)
    
    # Upload to CDN
    s3_key = f"portraits/fallback/{person_id}.jpg"
    s3_client.upload_fileobj(buffer, 'civic-atlas-cdn', s3_key, 
                             ExtraArgs={'ContentType': 'image/jpeg', 'ACL': 'public-read'})
    
    return f"https://cdn.civicatlas.org/portraits/fallback/{person_id}.jpg"
```

---

## Frontend Display Logic

### Progressive Loading

```javascript
// React component example
function OfficialPortrait({ person }) {
    const [imgSrc, setImgSrc] = useState(person.portrait_url);
    const [loading, setLoading] = useState(true);
    
    const handleError = () => {
        // Try fallback avatar
        setImgSrc(`https://cdn.civicatlas.org/portraits/fallback/${person.id}.jpg`);
    };
    
    return (
        <div className="portrait-container">
            {loading && <div className="skeleton-loader" />}
            <img 
                src={imgSrc}
                alt={person.name}
                onLoad={() => setLoading(false)}
                onError={handleError}
                className={loading ? 'hidden' : 'visible'}
            />
        </div>
    );
}
```

### Responsive Images

```html
<!-- Serve different sizes based on device -->
<img 
    srcset="
        https://cdn.civicatlas.org/portraits/person-id-200.jpg 200w,
        https://cdn.civicatlas.org/portraits/person-id-400.jpg 400w,
        https://cdn.civicatlas.org/portraits/person-id-800.jpg 800w
    "
    sizes="(max-width: 600px) 200px, (max-width: 1200px) 400px, 800px"
    src="https://cdn.civicatlas.org/portraits/person-id-400.jpg"
    alt="Official Name"
/>
```

---

## Image Processing Pipeline

### On Upload/Sync

1. **Download** from source
2. **Validate** (check dimensions, format, file size)
3. **Face detection** (optional - ensure portrait is centered)
4. **Crop & Resize** (consistent 1:1 aspect ratio)
5. **Optimize** (compress, convert to WebP + JPEG)
6. **Generate thumbnails** (200px, 400px, 800px)
7. **Upload to CDN** with proper cache headers
8. **Update database** with URL + metadata

```python
def process_portrait(source_url, person_id):
    """
    Complete processing pipeline
    """
    # Download
    response = requests.get(source_url, timeout=10)
    img = Image.open(BytesIO(response.content))
    
    # Face detection (optional - requires opencv/face_recognition)
    # faces = detect_faces(img)
    # if faces:
    #     img = crop_to_face(img, faces[0])
    
    # Ensure square aspect ratio
    width, height = img.size
    size = min(width, height)
    
    # Center crop
    left = (width - size) / 2
    top = (height - size) / 2
    right = (width + size) / 2
    bottom = (height + size) / 2
    
    img = img.crop((left, top, right, bottom))
    
    # Generate multiple sizes
    sizes = {
        'small': 200,
        'medium': 400,
        'large': 800
    }
    
    urls = {}
    
    for size_name, size_px in sizes.items():
        # Resize
        resized = img.copy()
        resized.thumbnail((size_px, size_px), Image.LANCZOS)
        
        # Save as JPEG
        jpeg_buffer = BytesIO()
        resized.save(jpeg_buffer, format='JPEG', quality=85, optimize=True)
        jpeg_buffer.seek(0)
        
        # Upload
        s3_key = f"portraits/{person_id}-{size_px}.jpg"
        s3_client.upload_fileobj(jpeg_buffer, 'civic-atlas-cdn', s3_key,
                                ExtraArgs={'ContentType': 'image/jpeg', 'ACL': 'public-read'})
        
        urls[size_name] = f"https://cdn.civicatlas.org/portraits/{person_id}-{size_px}.jpg"
        
        # Also save as WebP (better compression)
        webp_buffer = BytesIO()
        resized.save(webp_buffer, format='WEBP', quality=80)
        webp_buffer.seek(0)
        
        s3_key_webp = f"portraits/{person_id}-{size_px}.webp"
        s3_client.upload_fileobj(webp_buffer, 'civic-atlas-cdn', s3_key_webp,
                                ExtraArgs={'ContentType': 'image/webp', 'ACL': 'public-read'})
    
    return urls['medium']  # Return default size
```

---

## Change Detection & Notification

When a new official is appointed:

```python
@app.task
def on_term_change(change_event_id):
    """
    When a new person takes a role, fetch their portrait
    """
    change = db.query(ChangeEvent).get(change_event_id)
    new_person = db.query(Person).get(change.new_person_id)
    
    if not new_person.portrait_url:
        # Priority fetch for new officials
        portrait_url = fetch_portrait_priority(new_person)
        
        if portrait_url:
            new_person.portrait_url = portrait_url
            new_person.portrait_updated_at = datetime.now()
            db.commit()
        else:
            # Generate fallback immediately
            fallback_url = generate_fallback_avatar(new_person.full_name, new_person.id)
            new_person.portrait_url = fallback_url
            new_person.portrait_source = 'fallback'
            db.commit()
            
            # Queue for later retry
            retry_portrait_fetch.apply_async((new_person.id,), countdown=3600)  # Retry in 1 hour
```

---

## Legal & Copyright Considerations

### Best Practices

1. **Prefer official government sources** (public domain in most countries)
2. **Use Wikimedia Commons** (properly licensed)
3. **Attribute when required** (some Creative Commons licenses)
4. **Never scrape from news sites** (copyright protected)
5. **Terms of Service compliance** (respect robots.txt, rate limits)

### Image Metadata

Store licensing information:

```sql
ALTER TABLE persons ADD COLUMN portrait_license VARCHAR(100);
ALTER TABLE persons ADD COLUMN portrait_attribution TEXT;

-- Example
UPDATE persons SET
    portrait_license = 'Public Domain',
    portrait_attribution = 'Government of India Official Website'
WHERE id = 'person-uuid';
```

---

## Performance Optimization

### CDN Configuration

```nginx
# Nginx CDN config
location /portraits/ {
    proxy_cache portrait_cache;
    proxy_cache_valid 200 365d;  # Cache for 1 year
    proxy_cache_valid 404 1h;    # Cache 404s briefly
    
    proxy_pass https://s3.amazonaws.com/civic-atlas-cdn/;
    
    # Add cache headers
    add_header Cache-Control "public, max-age=31536000, immutable";
    add_header X-Cache-Status $upstream_cache_status;
}
```

### Lazy Loading

```javascript
// Intersection Observer for lazy loading
const observer = new IntersectionObserver((entries) => {
    entries.forEach(entry => {
        if (entry.isIntersecting) {
            const img = entry.target;
            img.src = img.dataset.src;
            observer.unobserve(img);
        }
    });
});

document.querySelectorAll('img[data-src]').forEach(img => {
    observer.observe(img);
});
```

---

## Cost Estimation

**For 50,000 persons:**

| Service | Usage | Cost/Month |
|---------|-------|------------|
| S3 Storage | 50,000 × 3 sizes × 50KB = 7.5GB | $0.18 |
| S3 Requests | 100,000 uploads/year = 8,333/mo | $0.04 |
| CloudFront | 1TB transfer (10M views) | $85 |
| Lambda (processing) | 50,000 × 1 sec = 13.9 hrs | $0.23 |
| **Total** | | **~$85-90/month** |

Self-hosted (MinIO + Nginx):
- Storage: Negligible (<10GB)
- Bandwidth: Depends on traffic
- Server: Included in application hosting

---

## Summary: Recommended Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                    PORTRAIT MANAGEMENT                      │
└─────────────────────────────────────────────────────────────┘

[Official Gov Site] ──┐
                      │
[Wikipedia API] ──────┼──> Scraper Worker
                      │         │
[Wikidata API] ───────┘         │
                                ▼
                        Image Processor
                         (resize, optimize)
                                │
                                ▼
                        S3 / MinIO Storage
                                │
                                ▼
                            CloudFront CDN
                                │
                                ▼
        ┌────────────────────────────────────┐
        │     PostgreSQL Database            │
        │  portrait_url: CDN URL only        │
        │  portrait_source: 'official'       │
        │  portrait_updated_at: timestamp    │
        └────────────────────────────────────┘
                                │
                                ▼
                          Frontend (React)
                     (Progressive loading + fallback)
```

**Key Points:**
- ✅ Database stores URLs, not images
- ✅ Multi-source fallback strategy
- ✅ Automatic weekly sync
- ✅ Graceful degradation with generated avatars
- ✅ Optimized delivery via CDN
- ✅ Legal compliance with public domain sources

