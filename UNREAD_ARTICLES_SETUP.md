# 📚 Unread Articles Setup Guide

## 🗄️ Database Setup

Run this SQL script in your Supabase SQL Editor:

```sql
-- Create read_articles table to track which articles users have read
CREATE TABLE IF NOT EXISTS read_articles (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
    article_id UUID REFERENCES articles(id) ON DELETE CASCADE,
    read_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    UNIQUE(user_id, article_id)
);

-- Create indexes for better performance
CREATE INDEX IF NOT EXISTS idx_read_articles_user_id ON read_articles(user_id);
CREATE INDEX IF NOT EXISTS idx_read_articles_article_id ON read_articles(article_id);
CREATE INDEX IF NOT EXISTS idx_read_articles_read_at ON read_articles(read_at);

-- Enable Row Level Security (RLS)
ALTER TABLE read_articles ENABLE ROW LEVEL SECURITY;

-- Create RLS policies
-- Policy to allow users to read their own read articles
CREATE POLICY "Users can read their own read articles" ON read_articles
    FOR SELECT USING (auth.uid() = user_id);

-- Policy to allow users to insert their own read articles
CREATE POLICY "Users can insert their own read articles" ON read_articles
    FOR INSERT WITH CHECK (auth.uid() = user_id);

-- Policy to allow users to update their own read articles
CREATE POLICY "Users can update their own read articles" ON read_articles
    FOR UPDATE USING (auth.uid() = user_id);

-- Policy to allow users to delete their own read articles
CREATE POLICY "Users can delete their own read articles" ON read_articles
    FOR DELETE USING (auth.uid() = user_id);
```

## 🎯 How It Works

### **Badge Count Logic:**
- ✅ **Shows unread articles count** in Articles tab badge
- ✅ **Updates automatically** when articles are read
- ✅ **Hides badge** when all articles are read
- ✅ **Real-time updates** when navigating to Articles tab

### **Article Reading Tracking:**
- ✅ **Marks articles as read** when user opens them
- ✅ **Stores read status** in Supabase database
- ✅ **User-specific tracking** (each user has their own read list)
- ✅ **Automatic cleanup** when articles are deleted

## 📱 Features

### **What You'll See:**
- **Badge shows "3"** → 3 unread articles
- **Badge shows "1"** → 1 unread article  
- **No badge** → All articles read
- **Real-time updates** → Badge updates when you read articles

### **How to Mark Articles as Read:**
```dart
// In your article detail page
await ArticleService().markArticleAsRead(articleId);
```

## 🚀 Next Steps

1. **Run the SQL script** in Supabase
2. **Test the app** - badge should show unread count
3. **Open articles** - badge count should decrease
4. **Navigate to Articles tab** - count should refresh

---

**Your app will now show the actual number of unread articles!** 🎉 