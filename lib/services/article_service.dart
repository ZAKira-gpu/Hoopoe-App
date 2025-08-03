import 'package:supabase_flutter/supabase_flutter.dart';

class ArticleService {
  static final ArticleService _instance = ArticleService._internal();
  factory ArticleService() => _instance;
  ArticleService._internal();

  // Get unread article count for current user
  Future<int> getUnreadArticleCount() async {
    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user == null) return 0;

      // Get all articles
      final articlesResponse = await Supabase.instance.client
          .from('articles')
          .select('id')
          .order('created_at', ascending: false);

      if (articlesResponse == null || (articlesResponse as List).isEmpty) {
        return 0;
      }

      // Get read articles for this user
      final readArticlesResponse = await Supabase.instance.client
          .from('read_articles')
          .select('article_id')
          .eq('user_id', user.id);

      final readArticleIds = (readArticlesResponse as List)
          .map((ra) => ra['article_id'] as String)
          .toSet();

      // Count unread articles
      int unreadCount = 0;
      for (var article in articlesResponse) {
        if (!readArticleIds.contains(article['id'])) {
          unreadCount++;
        }
      }

      return unreadCount;
    } catch (e) {
      print('Error getting unread article count: $e');
      return 0;
    }
  }

  // Mark article as read
  Future<void> markArticleAsRead(String articleId) async {
    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user == null) return;

      await Supabase.instance.client.from('read_articles').upsert({
        'user_id': user.id,
        'article_id': articleId,
        'read_at': DateTime.now().toIso8601String(),
      });

      print('Article marked as read: $articleId');
    } catch (e) {
      print('Error marking article as read: $e');
    }
  }

  // Check if article is read
  Future<bool> isArticleRead(String articleId) async {
    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user == null) return false;

      final response = await Supabase.instance.client
          .from('read_articles')
          .select('id')
          .eq('user_id', user.id)
          .eq('article_id', articleId)
          .single();

      return response != null;
    } catch (e) {
      // Article not found in read_articles means it's unread
      return false;
    }
  }

  // Get all articles with read status
  Future<List<Map<String, dynamic>>> getArticlesWithReadStatus() async {
    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user == null) return [];

      // Get all articles
      final articlesResponse = await Supabase.instance.client
          .from('articles')
          .select('id, title, topic, created_at, content')
          .order('created_at', ascending: false);

      if (articlesResponse == null) return [];

      // Get read articles for this user
      final readArticlesResponse = await Supabase.instance.client
          .from('read_articles')
          .select('article_id')
          .eq('user_id', user.id);

      final readArticleIds = (readArticlesResponse as List)
          .map((ra) => ra['article_id'] as String)
          .toSet();

      // Add read status to articles
      return (articlesResponse as List).map((article) {
        return <String, dynamic>{
          ...article as Map<String, dynamic>,
          'is_read': readArticleIds.contains(article['id']),
        };
      }).toList();
    } catch (e) {
      print('Error getting articles with read status: $e');
      return [];
    }
  }
}
