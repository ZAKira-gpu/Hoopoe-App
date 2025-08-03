# Hoopoe App - Backend Architecture Documentation

## Table of Contents
1. [Overview](#overview)
2. [Technology Stack](#technology-stack)
3. [Backend Infrastructure](#backend-infrastructure)
4. [Database Schema](#database-schema)
5. [Authentication System](#authentication-system)
6. [API Operations](#api-operations)
7. [Data Flow](#data-flow)
8. [Security Implementation](#security-implementation)
9. [File Structure](#file-structure)
10. [Dependencies](#dependencies)
11. [Configuration](#configuration)
12. [Error Handling](#error-handling)
13. [Performance Considerations](#performance-considerations)
14. [Future Enhancements](#future-enhancements)

---

## Overview

Hoopoe is a Flutter-based content aggregation and personalization app that provides users with curated articles based on their selected topics. The backend is built using **Supabase**, a modern open-source alternative to Firebase, providing a complete backend-as-a-service solution with PostgreSQL database, real-time subscriptions, authentication, and storage.

### Key Features
- User authentication and authorization
- Topic-based content personalization
- Article management and categorization
- User preferences and reading history
- Collections and saved articles
- Real-time data synchronization

---

## Technology Stack

### Backend Services
- **Supabase**: Primary backend service
  - PostgreSQL database
  - Real-time subscriptions
  - Row Level Security (RLS)
  - Authentication service
  - Storage service

### Frontend Framework
- **Flutter**: Cross-platform mobile development
- **Dart**: Programming language

### Key Dependencies
```yaml
supabase_flutter: ^2.3.4    # Backend integration
shared_preferences: ^2.2.2  # Local storage
url_launcher: ^6.2.5        # External link handling
```

---

## Backend Infrastructure

### Supabase Configuration
The app connects to Supabase using the following configuration:

```dart
await Supabase.initialize(
  url: '*************************',
  anonKey: '***********************************',
);
```

### Project Structure
```
hoopoeapp/
├── lib/
│   ├── main.dart              # App entry point & Supabase initialization
│   ├── signin.dart            # Authentication logic
│   ├── signup.dart            # User registration
│   ├── homepage.dart          # Main app interface
│   ├── topic_selection.dart   # Topic management
│   └── pages/                 # Feature-specific pages
├── *.sql                      # Database schema files
└── pubspec.yaml              # Dependencies configuration
```

---

## Database Schema

### Core Tables

#### 1. User Topics Table
```sql
-- Manages user topic preferences
CREATE TABLE public.user_topics (
  id uuid NOT NULL DEFAULT extensions.uuid_generate_v4(),
  user_id uuid NOT NULL,
  topic_name text NOT NULL,
  created_at timestamp with time zone DEFAULT timezone('utc'::text, now()),
  CONSTRAINT user_topics_pkey PRIMARY KEY (id),
  CONSTRAINT user_topics_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE
);
```

#### 2. Articles Table
```sql
-- Stores article content and metadata
CREATE TABLE public.articles (
  id uuid NOT NULL DEFAULT extensions.uuid_generate_v4(),
  title text NOT NULL,
  content text,
  topic text,
  created_at timestamp with time zone DEFAULT timezone('utc'::text, now()),
  -- Additional fields for article management
);
```

#### 3. Read Articles Table
```sql
-- Tracks user reading history
CREATE TABLE public.read_articles (
  id uuid NOT NULL DEFAULT extensions.uuid_generate_v4(),
  user_id uuid NOT NULL,
  article_id uuid NOT NULL,
  read_at timestamp with time zone DEFAULT timezone('utc'::text, now()),
  CONSTRAINT read_articles_pkey PRIMARY KEY (id),
  CONSTRAINT read_articles_user_article_unique UNIQUE (user_id, article_id),
  CONSTRAINT read_articles_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE,
  CONSTRAINT read_articles_article_id_fkey FOREIGN KEY (article_id) REFERENCES public.articles(id) ON DELETE CASCADE
);
```

#### 4. Collections Table
```sql
-- User-created article collections
CREATE TABLE public.collections (
  id uuid NOT NULL DEFAULT extensions.uuid_generate_v4(),
  user_id uuid NOT NULL,
  name text NOT NULL,
  description text,
  created_at timestamp with time zone DEFAULT timezone('utc'::text, now()),
  updated_at timestamp with time zone DEFAULT timezone('utc'::text, now()),
  CONSTRAINT collections_pkey PRIMARY KEY (id),
  CONSTRAINT collections_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE
);
```

#### 5. Collection Articles Table
```sql
-- Junction table for collections and articles
CREATE TABLE public.collection_articles (
  id uuid NOT NULL DEFAULT extensions.uuid_generate_v4(),
  collection_id uuid NOT NULL,
  article_id uuid NOT NULL,
  added_at timestamp with time zone DEFAULT timezone('utc'::text, now()),
  CONSTRAINT collection_articles_pkey PRIMARY KEY (id),
  CONSTRAINT collection_articles_collection_article_unique UNIQUE (collection_id, article_id),
  CONSTRAINT collection_articles_collection_id_fkey FOREIGN KEY (collection_id) REFERENCES public.collections(id) ON DELETE CASCADE,
  CONSTRAINT collection_articles_article_id_fkey FOREIGN KEY (article_id) REFERENCES public.articles(id) ON DELETE CASCADE
);
```

#### 6. Saved Articles Table
```sql
-- User's saved articles
CREATE TABLE public.saved_articles (
  id uuid NOT NULL DEFAULT extensions.uuid_generate_v4(),
  user_id uuid NOT NULL,
  article_id uuid NOT NULL,
  saved_at timestamp with time zone DEFAULT timezone('utc'::text, now()),
  CONSTRAINT saved_articles_pkey PRIMARY KEY (id),
  CONSTRAINT saved_articles_user_article_unique UNIQUE (user_id, article_id),
  CONSTRAINT saved_articles_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE,
  CONSTRAINT saved_articles_article_id_fkey FOREIGN KEY (article_id) REFERENCES public.articles(id) ON DELETE CASCADE
);
```

---

## Authentication System

### User Registration Flow
1. **Email/Password Validation**: Client-side validation for email format and password strength
2. **Supabase Sign Up**: Uses Supabase Auth service
3. **Email Verification**: Automatic email verification process
4. **Session Management**: Local storage of user session data

### User Login Flow
1. **Credential Validation**: Email and password verification
2. **Supabase Authentication**: Secure authentication via Supabase
3. **Session Creation**: Automatic session management
4. **Topic Check**: Verifies if user has selected topics

### Session Management
```dart
// Local session storage
final prefs = await SharedPreferences.getInstance();
await prefs.setString('user_id', response.user!.id);
await prefs.setString('user_email', response.user!.email ?? '');
await prefs.setBool('is_logged_in', true);
```

---

## API Operations

### 1. User Authentication
```dart
// Sign Up
final response = await Supabase.instance.client.auth.signUp(
  email: email,
  password: password,
);

// Sign In
final response = await Supabase.instance.client.auth.signInWithPassword(
  email: email,
  password: password,
);
```

### 2. Topic Management
```dart
// Save user topics
final inserts = selectedTopics
    .map((topic) => {'user_id': user.id, 'topic_name': topic})
    .toList();
await Supabase.instance.client.from('user_topics').insert(inserts);

// Load user topics
final response = await Supabase.instance.client
    .from('user_topics')
    .select('topic_name')
    .eq('user_id', user.id);
```

### 3. Article Operations
```dart
// Load latest articles
final response = await Supabase.instance.client
    .from('articles')
    .select('id, title, topic, created_at')
    .order('created_at', ascending: false)
    .limit(5);

// Mark article as read
await Supabase.instance.client
    .from('read_articles')
    .insert({'user_id': user.id, 'article_id': articleId});
```

### 4. Collection Management
```dart
// Create collection
await Supabase.instance.client
    .from('collections')
    .insert({
      'user_id': user.id,
      'name': collectionName,
      'description': description
    });

// Add article to collection
await Supabase.instance.client
    .from('collection_articles')
    .insert({
      'collection_id': collectionId,
      'article_id': articleId
    });
```

---

## Data Flow

### 1. App Initialization
```
App Start → Supabase Initialization → Session Check → Navigation Decision
```

### 2. User Authentication Flow
```
Login/Register → Supabase Auth → Session Storage → Topic Check → Home/Topic Selection
```

### 3. Content Loading Flow
```
User Request → Supabase Query → Data Processing → UI Update
```

### 4. Real-time Updates
```
Database Change → Supabase Realtime → Client Update → UI Refresh
```

---

## Security Implementation

### Row Level Security (RLS)
All tables implement RLS policies to ensure data isolation:

```sql
-- Example: Read articles table
ALTER TABLE public.read_articles ENABLE ROW LEVEL SECURITY;

-- Users can only see their own read articles
CREATE POLICY "Users can view their own read articles" ON public.read_articles
  FOR SELECT USING (auth.uid() = user_id);

-- Users can only insert their own read articles
CREATE POLICY "Users can insert their own read articles" ON public.read_articles
  FOR INSERT WITH CHECK (auth.uid() = user_id);
```

### Authentication Security
- JWT-based authentication
- Automatic token refresh
- Secure password hashing (handled by Supabase)
- Email verification requirement

### Data Validation
- Client-side input validation
- Server-side constraint enforcement
- SQL injection prevention (via Supabase ORM)

---

## File Structure

### Core Backend Files
```
lib/
├── main.dart                 # App initialization & Supabase setup
├── signin.dart              # Authentication logic
├── signup.dart              # User registration
├── homepage.dart            # Main app with data loading
├── topic_selection.dart     # Topic management
└── pages/
    ├── articles_page.dart   # Article display & management
    ├── library_page.dart    # Collections & saved articles
    └── account_page.dart    # User account management
```

### Database Schema Files
```
/
├── read_articles_table.sql    # Reading history schema
├── collections_table.sql      # Collections schema
└── saved_articles_table.sql   # Saved articles schema
```

---

## Dependencies

### Backend Dependencies
```yaml
dependencies:
  supabase_flutter: ^2.3.4    # Backend service integration
  shared_preferences: ^2.2.2  # Local data persistence
  url_launcher: ^6.2.5        # External link handling
```

### Development Dependencies
```yaml
dev_dependencies:
  flutter_lints: ^5.0.0       # Code quality enforcement
  flutter_launcher_icons: ^0.13.1  # App icon management
```

---

## Configuration

### Environment Variables
- **Supabase URL**: `*****************************************`
- **Supabase Anon Key**: JWT token for anonymous access
- **Database Schema**: Public schema with RLS enabled

### Build Configuration
```yaml
environment:
  sdk: ^3.8.1

flutter:
  uses-material-design: true
  assets:
    - assets/hoopoe log.json
    - assets/s.png
    - assets/mixkit.wav
    - assets/earth_connection_map.riv
    # ... other assets
```

---

## Error Handling

### Authentication Errors
```dart
try {
  final response = await Supabase.instance.client.auth.signInWithPassword(
    email: email,
    password: password,
  );
} catch (e) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text('Error: ${e.toString()}')),
  );
}
```

### Database Operation Errors
```dart
try {
  final response = await Supabase.instance.client
      .from('user_topics')
      .select()
      .eq('user_id', user.id);
} catch (error) {
  print('Error loading user topics: $error');
  setState(() {
    isLoadingTopics = false;
  });
}
```

### Network Error Handling
- Automatic retry mechanisms
- Offline state management
- User-friendly error messages

---

## Performance Considerations

### Database Optimization
- Indexed foreign keys for faster joins
- Efficient query patterns with proper WHERE clauses
- Pagination for large datasets

### Caching Strategy
- Local storage for user preferences
- Session data caching
- Offline-first approach where possible

### Real-time Performance
- Selective real-time subscriptions
- Efficient data synchronization
- Minimal payload sizes

---

## Future Enhancements

### Planned Backend Improvements
1. **Advanced Analytics**: User behavior tracking and insights
2. **Content Recommendation Engine**: AI-powered article suggestions
3. **Social Features**: User interactions and sharing
4. **Advanced Search**: Full-text search capabilities
5. **Push Notifications**: Real-time content alerts
6. **Data Export**: User data portability
7. **API Rate Limiting**: Enhanced security and performance
8. **Multi-language Support**: Internationalization
9. **Advanced Caching**: Redis integration for better performance
10. **Microservices Architecture**: Scalable service decomposition

### Technical Debt
- Implement comprehensive error logging
- Add automated testing for backend operations
- Optimize database queries for large datasets
- Implement proper data backup strategies
- Add monitoring and alerting systems

---

## Conclusion

The Hoopoe app's backend architecture leverages Supabase's powerful features to provide a robust, scalable, and secure foundation for content personalization. The combination of PostgreSQL database, real-time subscriptions, and built-in authentication creates a modern backend solution that supports the app's core functionality while maintaining excellent performance and security standards.

The architecture is designed to be:
- **Scalable**: Can handle growing user base and content
- **Secure**: Implements proper authentication and data isolation
- **Maintainable**: Clean code structure and documentation
- **Extensible**: Easy to add new features and integrations

This backend foundation provides a solid base for future enhancements and ensures the app can grow with user needs and business requirements. 