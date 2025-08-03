# Hoopoe News Backend - Technical Documentation

## Table of Contents
1. [System Overview](#system-overview)
2. [Architecture](#architecture)
3. [Project Structure](#project-structure)
4. [API Integration](#api-integration)
5. [Database Schema](#database-schema)
6. [Core Components](#core-components)
7. [Scheduling System](#scheduling-system)
8. [Web Interface](#web-interface)
9. [Deployment](#deployment)
10. [Configuration](#configuration)
11. [Troubleshooting](#troubleshooting)
12. [API Endpoints](#api-endpoints)

---

## System Overview

The Hoopoe News Backend is a Python-based automated news article processing system that:

- **Fetches** news articles from NewsAPI based on user-selected topics
- **Summarizes** articles using Hugging Face's AI models
- **Stores** processed articles in Supabase database
- **Schedules** daily processing at 6:00 AM and 6:00 PM
- **Detects** new users automatically and processes articles for them
- **Provides** REST API endpoints for manual operations

### Key Features
- ✅ Automated article fetching and summarization
- ✅ User-specific topic processing
- ✅ Scheduled daily runs (morning/evening)
- ✅ Real-time new user detection
- ✅ REST API for manual operations
- ✅ Comprehensive logging and error handling
- ✅ Cloud deployment ready (Render)

---

## Architecture

```
┌─────────────────┐    ┌─────────────────┐    ┌─────────────────┐
│   NewsAPI       │    │   Hugging Face  │    │   Supabase      │
│   (Article      │    │   (Summarization│    │   (Database)    │
│   Fetching)     │    │   AI Models)    │    │                 │
└─────────────────┘    └─────────────────┘    └─────────────────┘
         │                       │                       │
         ▼                       ▼                       ▼
┌─────────────────────────────────────────────────────────────────┐
│                    Python Backend System                        │
│  ┌─────────────┐ ┌─────────────┐ ┌─────────────┐ ┌─────────────┐ │
│  │  Scheduler  │ │  Flask Web  │ │  Article    │ │  User       │ │
│  │  (Daily     │ │  Interface  │ │  Processor  │ │  Detection  │ │
│  │  Tasks)     │ │  (REST API) │ │  (Fetch/    │ │  (Auto      │ │
│  │             │ │             │ │  Summarize) │ │  Detection) │ │
│  └─────────────┘ └─────────────┘ └─────────────┘ └─────────────┘ │
└─────────────────────────────────────────────────────────────────┘
```

### System Flow
1. **Scheduler** triggers daily runs at 6:00 AM and 6:00 PM
2. **User Detection** checks for new users every 5 minutes
3. **Article Processor** fetches articles from NewsAPI
4. **Summarization** processes articles through Hugging Face
5. **Database Storage** uploads results to Supabase
6. **Web Interface** provides manual control endpoints

---

## Project Structure

```
Hoopoe_Backend/
├── main.py                 # Main application entry point
├── config.py              # Configuration and API keys
├── fetch_articles.py      # NewsAPI integration
├── summarize.py           # Hugging Face summarization
├── upload_to_supabase.py  # Supabase database operations
├── requirements.txt       # Python dependencies
├── .env                   # Environment variables (not in git)
├── .env.example          # Example environment file
├── render.yaml           # Render deployment configuration
├── .gitignore           # Git ignore rules
├── README.md            # Project documentation
└── LICENSE              # MIT License
```

---

## API Integration

### 1. NewsAPI Integration
- **Purpose**: Fetch news articles by topic
- **Endpoint**: `https://newsapi.org/v2/everything`
- **Rate Limit**: 1,000 requests/day (free tier)
- **Authentication**: API key in headers

```python
# Example request
headers = {'X-API-Key': NEWSAPI_KEY}
params = {
    'q': topic,
    'from': (datetime.now() - timedelta(days=7)).strftime('%Y-%m-%d'),
    'sortBy': 'publishedAt',
    'pageSize': min(50, num_articles * 10)
}
```

### 2. Hugging Face Integration
- **Purpose**: AI-powered article summarization
- **Model**: `facebook/bart-large-cnn`
- **Endpoint**: `https://api-inference.huggingface.co/models/facebook/bart-large-cnn`
- **Authentication**: API key in headers

```python
# Example request
headers = {'Authorization': f'Bearer {HUGGINGFACE_API_KEY}'}
data = {'inputs': text[:2000]}  # Limit input to 2000 characters
```

### 3. Supabase Integration
- **Purpose**: Database storage and user management
- **Authentication**: Service role key (bypasses RLS)
- **Tables**: `articles`, `user_topics`

```python
# Example request
headers = {
    'apikey': SUPABASE_KEY,
    'Authorization': f'Bearer {SUPABASE_KEY}',
    'Content-Type': 'application/json'
}
```

---

## Database Schema

### Articles Table
```sql
CREATE TABLE articles (
    id SERIAL PRIMARY KEY,
    title TEXT NOT NULL,
    summary TEXT NOT NULL,
    source VARCHAR(255),
    url TEXT,
    user_id UUID NOT NULL,
    topic VARCHAR(100),
    description TEXT,
    published_at TIMESTAMP,
    created_at TIMESTAMP DEFAULT NOW()
);
```

### User Topics Table
```sql
CREATE TABLE user_topics (
    id SERIAL PRIMARY KEY,
    user_id UUID NOT NULL,
    topic_name VARCHAR(100) NOT NULL,
    created_at TIMESTAMP DEFAULT NOW()
);
```

### Row Level Security (RLS)
```sql
-- Enable RLS
ALTER TABLE articles ENABLE ROW LEVEL SECURITY;
ALTER TABLE user_topics ENABLE ROW LEVEL SECURITY;

-- Articles policies
CREATE POLICY "Users can view their own articles" ON articles
    FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "Service can insert articles" ON articles
    FOR INSERT WITH CHECK (true);

-- User topics policies
CREATE POLICY "Users can view their own topics" ON user_topics
    FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "Service can select all topics" ON user_topics
    FOR SELECT USING (true);
```

---

## Core Components

### 1. Main Application (`main.py`)
**Responsibilities:**
- Orchestrates the entire system
- Manages scheduling and threading
- Provides web interface
- Handles new user detection

**Key Functions:**
- `run_scheduler()`: Manages daily schedules
- `check_for_new_users()`: Detects and processes new users
- `process_user()`: Handles individual user processing
- `keep_alive()`: Prevents service from sleeping

### 2. Configuration (`config.py`)
**Responsibilities:**
- Loads environment variables
- Manages API keys and URLs
- Provides centralized configuration

**Key Variables:**
```python
NEWSAPI_KEY = os.getenv('NEWSAPI_KEY')
HUGGINGFACE_API_KEY = os.getenv('HUGGINGFACE_API_KEY')
SUPABASE_URL = os.getenv('SUPABASE_URL')
SUPABASE_KEY = os.getenv('SUPABASE_KEY')
```

### 3. Article Fetching (`fetch_articles.py`)
**Responsibilities:**
- Fetches articles from NewsAPI
- Filters and cleans article data
- Handles API rate limiting

**Key Function:**
```python
def fetch_articles_by_topic(topic: str, user_id: str, num_articles: int) -> list:
    # Fetches articles for specific topic and user
    # Returns cleaned article data
```

### 4. Summarization (`summarize.py`)
**Responsibilities:**
- Processes articles through Hugging Face AI
- Generates comprehensive summaries
- Handles API errors and retries

**Key Function:**
```python
def summarize_text(text: str) -> str:
    # Sends text to Hugging Face for summarization
    # Returns enhanced, detailed summary
```

### 5. Database Upload (`upload_to_supabase.py`)
**Responsibilities:**
- Uploads processed articles to Supabase
- Handles database errors
- Manages data formatting

**Key Function:**
```python
def upload_article(article: dict) -> bool:
    # Uploads single article to database
    # Returns success/failure status
```

---

## Scheduling System

### Daily Schedule
- **6:00 AM**: Morning article processing
- **6:00 PM**: Evening article processing
- **Every 5 minutes**: New user detection

### Article Distribution Logic
```python
def get_articles_distribution(topics, total_articles=10):
    # 1 topic: 10 articles
    # 2 topics: 6 + 4 articles
    # 3 topics: 4 + 3 + 3 articles
    # 4 topics: 3 + 3 + 2 + 2 articles
    # 5+ topics: 2 articles each for first 4, 1 for rest
```

### Processing Flow
1. **Fetch User Topics**: Get all users and their topics from Supabase
2. **Calculate Distribution**: Determine articles per topic per user
3. **Fetch Articles**: Get articles from NewsAPI for each topic
4. **Summarize**: Process articles through Hugging Face
5. **Upload**: Store results in Supabase database
6. **Log Results**: Record processing statistics

---

## Web Interface

### Flask Application
The backend includes a Flask web server that provides:

- **Health checks** for deployment platforms
- **Manual triggers** for testing
- **New user processing** endpoints
- **Keep-alive mechanism** to prevent service sleeping

### Available Endpoints

#### 1. Health Check
```
GET /
GET /health
```
**Response:**
```json
{
    "status": "healthy",
    "message": "News article processing service is running",
    "scheduled_times": ["06:00 AM", "18:00 PM"],
    "processed_users_count": 5
}
```

#### 2. Manual Processing
```
GET /manual-run
```
**Triggers:** Morning article processing for testing

#### 3. New User Check
```
GET /check-new-users
```
**Triggers:** Manual new user detection and processing

#### 4. New User Signup
```
POST /new-user
Content-Type: application/json

{
    "user_id": "uuid-string"
}
```
**Triggers:** Immediate article processing for specific user

---

## Deployment

### Render Deployment
The system is configured for deployment on Render's free tier:

#### `render.yaml` Configuration
```yaml
services:
  - type: web
    name: news-backend
    env: python
    buildCommand: pip install -r requirements.txt
    startCommand: python main.py
    plan: free
    envVars:
      - key: NEWSAPI_KEY
        sync: false
      - key: HUGGINGFACE_API_KEY
        sync: false
      - key: SUPABASE_URL
        sync: false
      - key: SUPABASE_KEY
        sync: false
```

#### Environment Variables Required
```bash
NEWSAPI_KEY=your_newsapi_key
HUGGINGFACE_API_KEY=your_huggingface_key
SUPABASE_URL=https://your-project.supabase.co
SUPABASE_KEY=your_service_role_key
```

### Local Development
```bash
# Install dependencies
pip install -r requirements.txt

# Set up environment variables
cp .env.example .env
# Edit .env with your API keys

# Run the application
python main.py
```

---

## Configuration

### Environment Variables
Create a `.env` file in the project root:

```bash
# NewsAPI Configuration
NEWSAPI_KEY=03d619fafea943988f748f60ddd43b6c

# Hugging Face Configuration
HUGGINGFACE_API_KEY=your_huggingface_api_key

# Supabase Configuration
SUPABASE_URL=https://your-project.supabase.co
SUPABASE_KEY=your_service_role_key
```

### API Key Setup

#### 1. NewsAPI
1. Visit [newsapi.org](https://newsapi.org)
2. Sign up for free account
3. Get API key from dashboard
4. Add to `.env` file

#### 2. Hugging Face
1. Visit [huggingface.co](https://huggingface.co)
2. Create account
3. Go to Settings → Access Tokens
4. Create new token
5. Add to `.env` file

#### 3. Supabase
1. Create Supabase project
2. Go to Settings → API
3. Copy Project URL and service_role key
4. Add to `.env` file

---

## Troubleshooting

### Common Issues

#### 1. NewsAPI 401 Unauthorized
**Cause:** Invalid or missing API key
**Solution:** Check NewsAPI key in `.env` file

#### 2. Hugging Face 402 Payment Required
**Cause:** API quota exceeded
**Solution:** Check Hugging Face account limits

#### 3. Supabase 404 Not Found
**Cause:** Table doesn't exist or RLS blocking access
**Solution:** Create tables and configure RLS policies

#### 4. No Articles Being Processed
**Cause:** No users in `user_topics` table
**Solution:** Add test users to database

#### 5. Service Not Responding
**Cause:** Render free tier sleeping
**Solution:** Check keep-alive logs and health endpoint

### Debugging Steps
1. **Check Logs**: Monitor application logs for errors
2. **Test Endpoints**: Use manual endpoints to trigger processing
3. **Verify API Keys**: Ensure all API keys are valid
4. **Check Database**: Verify tables exist and have data
5. **Test Connectivity**: Ensure all external APIs are accessible

### Log Analysis
The system provides comprehensive logging:
- **INFO**: Normal operations and processing status
- **WARNING**: Non-critical issues (no articles found)
- **ERROR**: Critical failures requiring attention

---

## API Endpoints Reference

### Internal Functions

#### `fetch_user_topics()`
- **Purpose**: Fetch all users and their topics from Supabase
- **Returns**: `{user_id: [topic_name, ...], ...}`

#### `check_for_new_users()`
- **Purpose**: Detect new users and process articles for them
- **Frequency**: Every 5 minutes (scheduled)

#### `process_user(user_id, topics, session)`
- **Purpose**: Process articles for specific user
- **Parameters**: user_id, topics list, session name
- **Returns**: None (logs results)

#### `run_morning_process()` / `run_evening_process()`
- **Purpose**: Daily scheduled processing for all users
- **Schedule**: 6:00 AM and 6:00 PM daily

### External API Calls

#### NewsAPI
- **Base URL**: `https://newsapi.org/v2/everything`
- **Method**: GET
- **Headers**: `X-API-Key: {NEWSAPI_KEY}`

#### Hugging Face
- **Base URL**: `https://api-inference.huggingface.co/models/facebook/bart-large-cnn`
- **Method**: POST
- **Headers**: `Authorization: Bearer {HUGGINGFACE_API_KEY}`

#### Supabase
- **Base URL**: `{SUPABASE_URL}/rest/v1/`
- **Method**: GET/POST
- **Headers**: `apikey: {SUPABASE_KEY}`, `Authorization: Bearer {SUPABASE_KEY}`

---

## Performance Considerations

### Rate Limiting
- **NewsAPI**: 1,000 requests/day (free tier)
- **Hugging Face**: Varies by plan
- **Supabase**: Generous limits on free tier

### Optimization Strategies
1. **Batch Processing**: Process multiple articles per API call
2. **Caching**: Store processed articles to avoid duplicates
3. **Error Handling**: Retry failed requests with exponential backoff
4. **Logging**: Comprehensive logging for monitoring and debugging

### Scalability
- **Horizontal Scaling**: Can run multiple instances
- **Database**: Supabase handles scaling automatically
- **API Limits**: Monitor usage and upgrade plans as needed

---

## Security Considerations

### API Key Management
- Store API keys in environment variables
- Never commit keys to version control
- Use service role keys for backend operations
- Rotate keys regularly

### Database Security
- Enable Row Level Security (RLS)
- Use service role key for backend operations
- Implement proper access policies
- Regular security audits

### Network Security
- Use HTTPS for all external API calls
- Validate input data
- Implement proper error handling
- Monitor for suspicious activity

---

## Future Enhancements

### Potential Improvements
1. **Real-time Webhooks**: Replace polling with Supabase webhooks
2. **Advanced Summarization**: Use more sophisticated AI models
3. **Content Filtering**: Implement content quality filters
4. **Analytics**: Add processing statistics and monitoring
5. **Caching**: Implement Redis for performance optimization
6. **Multi-language Support**: Process articles in multiple languages

### Monitoring and Alerting
1. **Health Checks**: Automated monitoring of all components
2. **Error Alerting**: Notifications for critical failures
3. **Performance Metrics**: Track processing times and success rates
4. **Usage Analytics**: Monitor API usage and costs

---

## Conclusion

The Hoopoe News Backend is a robust, scalable system for automated news article processing. It provides:

- **Reliable Operation**: Comprehensive error handling and logging
- **Scalable Architecture**: Modular design for easy maintenance
- **Cloud Ready**: Configured for deployment on Render
- **User Focused**: Automatic processing for new users
- **Developer Friendly**: Clear documentation and debugging tools

The system successfully bridges multiple external APIs to create a seamless news processing pipeline that serves users with personalized, summarized content on a daily basis.

---

*Documentation Version: 1.0*  
*Last Updated: January 2025*  
*System: Hoopoe News Backend* 