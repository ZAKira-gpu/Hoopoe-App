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

-- Function to get unread article count for a user
CREATE OR REPLACE FUNCTION get_unread_article_count(user_uuid UUID)
RETURNS INTEGER AS $$
BEGIN
    RETURN (
        SELECT COUNT(*)
        FROM articles a
        WHERE a.id NOT IN (
            SELECT ra.article_id 
            FROM read_articles ra 
            WHERE ra.user_id = user_uuid
        )
    );
END;
$$ LANGUAGE plpgsql; 