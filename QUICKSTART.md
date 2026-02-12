# Quick Start Guide

## 🚀 Get Running in 5 Minutes

### Option 1: View the Demo (Instant)

```bash
# Simply open the preview in your browser
open preview/index.html
# or
firefox preview/index.html
```

### Option 2: Run with Docker Compose (5 minutes)

1. **Create docker-compose.yml**:

```yaml
version: '3.8'
services:
  postgres:
    image: postgres:15-alpine
    environment:
      POSTGRES_DB: civic_atlas
      POSTGRES_USER: civicatlas
      POSTGRES_PASSWORD: changeme
    ports:
      - "5432:5432"
    volumes:
      - ./database/civic-atlas-sample-data.sql:/docker-entrypoint-initdb.d/init.sql

  redis:
    image: redis:7-alpine
    ports:
      - "6379:6379"
```

2. **Start services**:

```bash
docker-compose up -d
```

3. **You're done!** Database is ready with sample data.

### Option 3: Manual Setup (10 minutes)

#### Prerequisites
- PostgreSQL 15+
- Python 3.11+
- Node.js 18+

#### Steps

```bash
# 1. Create database
createdb civic_atlas

# 2. Load sample data
psql civic_atlas < database/civic-atlas-sample-data.sql

# 3. Verify data loaded
psql civic_atlas -c "SELECT COUNT(*) FROM persons;"
# Should show: 13 rows

# 4. Create Python backend (see docs/civic-atlas-implementation-guide.md)
# 5. Create Next.js frontend (see docs/civic-atlas-implementation-guide.md)
```

## 📚 Next Steps

1. **Read**: `README.md` - Full project overview
2. **Explore**: `preview/index.html` - Interactive demo
3. **Implement**: `docs/civic-atlas-implementation-guide.md` - Detailed setup
4. **Customize**: Modify for your specific needs

## 🎯 What You Get

- ✅ Interactive demo (no setup needed)
- ✅ Complete database schema
- ✅ Sample data (India + WHO)
- ✅ Full API specification
- ✅ Auto-update workflow
- ✅ Image management strategy
- ✅ Production architecture guide

## 💡 Pro Tips

1. Start with the **preview** to understand the UI/UX
2. Read the **architecture doc** to understand system design
3. Follow the **implementation guide** step-by-step
4. Use **Docker Compose** for easiest local development

## ❓ Need Help?

Check the docs:
- `docs/civic-atlas-implementation-guide.md` - Setup troubleshooting
- `docs/civic-atlas-architecture.md` - System overview
- `README.md` - Full documentation index

Happy building! 🎉
