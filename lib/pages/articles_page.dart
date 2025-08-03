import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ArticlesPage extends StatefulWidget {
  const ArticlesPage({super.key});

  @override
  State<ArticlesPage> createState() => _ArticlesPageState();
}

class _ArticlesPageState extends State<ArticlesPage> {
  List<Map<String, dynamic>> articles = [];
  List<Map<String, dynamic>> filteredArticles = [];
  bool isLoading = true;
  String selectedCategory = 'All';
  String searchQuery = '';
  List<String> categories = ['All'];
  Set<String> savedArticleIds = {};

  @override
  void initState() {
    super.initState();
    _loadArticles();
    _loadSavedArticles();
  }

  Future<void> _loadArticles() async {
    try {
      setState(() {
        isLoading = true;
      });

      final response = await Supabase.instance.client
          .from('articles')
          .select(
            'id, title, summary, topic, source, url, created_at, description',
          )
          .order('created_at', ascending: false);

      final List<Map<String, dynamic>> loadedArticles = (response as List)
          .map(
            (article) => {
              'id': article['id'],
              'title': article['title'] ?? 'Untitled Article',
              'summary': article['summary'] ?? 'No summary available',
              'category': article['topic'] ?? 'General',
              'source': article['source'] ?? 'Unknown Source',
              'url': article['url'] ?? '',
              'created_at': article['created_at'],
              'description': article['description'] ?? '',
            },
          )
          .toList();

      // Extract unique categories
      final Set<String> uniqueCategories = {'All'};
      for (var article in loadedArticles) {
        uniqueCategories.add(article['category']);
      }

      setState(() {
        articles = loadedArticles;
        filteredArticles = loadedArticles;
        categories = uniqueCategories.toList();
        isLoading = false;
      });
    } catch (error) {
      print('Error loading articles: $error');
      setState(() {
        isLoading = false;
      });
    }
  }

  void _filterArticles() {
    setState(() {
      filteredArticles = articles.where((article) {
        final matchesCategory =
            selectedCategory == 'All' ||
            article['category'] == selectedCategory;
        final matchesSearch =
            searchQuery.isEmpty ||
            article['title'].toLowerCase().contains(
              searchQuery.toLowerCase(),
            ) ||
            article['summary'].toLowerCase().contains(
              searchQuery.toLowerCase(),
            );
        return matchesCategory && matchesSearch;
      }).toList();
    });
  }

  void _onCategoryChanged(String category) {
    setState(() {
      selectedCategory = category;
    });
    _filterArticles();
  }

  void _onSearchChanged(String query) {
    setState(() {
      searchQuery = query;
    });
    _filterArticles();
  }

  String _getReadTime(String summary) {
    final wordCount = summary.split(' ').length;
    final readTime = (wordCount / 200).ceil(); // Assuming 200 words per minute
    return '$readTime min read';
  }

  void _openArticle(Map<String, dynamic> article) {
    // Show full article content from database
    _showFullArticle(article);
  }

  void _showFullArticle(Map<String, dynamic> article) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ArticleDetailPage(
          article: article,
          isSaved: savedArticleIds.contains(article['id']),
          onSaveToggle: () => _toggleSaveArticle(article),
          onMarkAsRead: () => _markArticleAsRead(article),
        ),
      ),
    );
  }

  Future<void> _markArticleAsRead(Map<String, dynamic> article) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('user_id');

      if (userId != null) {
        // Check if article is already marked as read
        final existingRead = await Supabase.instance.client
            .from('read_articles')
            .select('id')
            .eq('user_id', userId)
            .eq('article_id', article['id']);

        if (existingRead.isEmpty) {
          // Mark as read
          await Supabase.instance.client.from('read_articles').insert({
            'user_id': userId,
            'article_id': article['id'],
            'read_at': DateTime.now().toIso8601String(),
          });
          print('Article marked as read: ${article['title']}');
        }
      }
    } catch (error) {
      // If table doesn't exist or other error, just log it
      print('Error marking article as read: $error');
    }
  }

  Future<void> _loadSavedArticles() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('user_id');

      if (userId != null) {
        final response = await Supabase.instance.client
            .from('saved_articles')
            .select('article_id')
            .eq('user_id', userId);

        final savedIds = (response as List)
            .map((item) => item['article_id'] as String)
            .toSet();

        setState(() {
          savedArticleIds = savedIds;
        });
      }
    } catch (error) {
      print('Error loading saved articles: $error');
    }
  }

  Future<void> _toggleSaveArticle(Map<String, dynamic> article) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('user_id');

      if (userId == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please log in to save articles')),
        );
        return;
      }

      final articleId = article['id'] as String;
      final isCurrentlySaved = savedArticleIds.contains(articleId);

      if (isCurrentlySaved) {
        // Remove from saved articles
        await Supabase.instance.client
            .from('saved_articles')
            .delete()
            .eq('user_id', userId)
            .eq('article_id', articleId);

        setState(() {
          savedArticleIds.remove(articleId);
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Article removed from library')),
        );
      } else {
        // Add to saved articles
        await Supabase.instance.client.from('saved_articles').insert({
          'user_id': userId,
          'article_id': articleId,
          'saved_at': DateTime.now().toIso8601String(),
        });

        setState(() {
          savedArticleIds.add(articleId);
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Article saved to library')),
        );
      }
    } catch (error) {
      print('Error toggling saved article: $error');
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Error saving article')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: const Color(0xFF169DD8),
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'Articles',
          style: TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.w400,
          ),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: _loadArticles,
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 30),
              const Text(
                'Discover the latest articles and insights',
                style: TextStyle(fontSize: 16, color: Color(0xFF666666)),
              ),

              const SizedBox(height: 32),

              // Search Bar
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.shade300),
                ),
                child: Row(
                  children: [
                    Icon(Icons.search, color: Colors.grey.shade600),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        onChanged: _onSearchChanged,
                        decoration: InputDecoration(
                          hintText: 'Search articles...',
                          hintStyle: TextStyle(
                            color: Colors.grey.shade600,
                            fontSize: 16,
                          ),
                          border: InputBorder.none,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // Categories
              const Text(
                'Categories',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                ),
              ),

              const SizedBox(height: 16),

              SizedBox(
                height: 40,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: categories.map((category) {
                    return _buildCategoryChip(
                      category,
                      selectedCategory == category,
                      () => _onCategoryChanged(category),
                    );
                  }).toList(),
                ),
              ),

              const SizedBox(height: 24),

              // Articles Section
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Articles',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.black,
                    ),
                  ),
                  Text(
                    '${filteredArticles.length} articles',
                    style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // Articles List
              isLoading
                  ? const Center(
                      child: Padding(
                        padding: EdgeInsets.all(50.0),
                        child: CircularProgressIndicator(
                          color: Color(0xFF169DD8),
                        ),
                      ),
                    )
                  : filteredArticles.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.all(50.0),
                      child: Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.article_outlined,
                              size: 64,
                              color: Colors.grey.shade400,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              searchQuery.isNotEmpty ||
                                      selectedCategory != 'All'
                                  ? 'No articles found'
                                  : 'No articles available',
                              style: TextStyle(
                                fontSize: 18,
                                color: Colors.grey.shade600,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              searchQuery.isNotEmpty ||
                                      selectedCategory != 'All'
                                  ? 'Try adjusting your search or filters'
                                  : 'Check back later for new content',
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.grey.shade500,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    )
                  : Column(
                      children: filteredArticles.map((article) {
                        return GestureDetector(
                          onTap: () => _openArticle(article),
                          child: _buildArticleCard(
                            title: article['title'],
                            subtitle: article['summary'],
                            category: article['category'],
                            readTime: _getReadTime(article['summary']),
                            source: article['source'],
                            url: article['url'],
                          ),
                        );
                      }).toList(),
                    ),

              const SizedBox(height: 20), // Bottom padding for better scrolling
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCategoryChip(String label, bool isSelected, VoidCallback onTap) {
    return Container(
      margin: const EdgeInsets.only(right: 12),
      child: GestureDetector(
        onTap: onTap,
        child: Chip(
          label: Text(
            label,
            style: TextStyle(
              color: isSelected ? Colors.white : const Color(0xFF169DD8),
              fontWeight: FontWeight.w600,
            ),
          ),
          backgroundColor: isSelected
              ? const Color(0xFF169DD8)
              : Colors.grey.shade100,
          side: BorderSide(
            color: isSelected ? const Color(0xFF169DD8) : Colors.grey.shade300,
          ),
        ),
      ),
    );
  }

  Widget _buildArticleCard({
    required String title,
    required String subtitle,
    required String category,
    required String readTime,
    required String source,
    required String url,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: const Color(0xFF169DD8).withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(
              Icons.article,
              color: Color(0xFF169DD8),
              size: 32,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  category,
                  style: TextStyle(
                    color: const Color(0xFF169DD8),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(
                      Icons.access_time,
                      size: 14,
                      color: Colors.grey.shade500,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      readTime,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade500,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Icon(Icons.source, size: 14, color: Colors.grey.shade500),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        source,
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade500,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Icon(
                      Icons.open_in_new,
                      size: 16,
                      color: const Color(0xFF169DD8),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class ArticleDetailPage extends StatefulWidget {
  final Map<String, dynamic> article;
  final bool isSaved;
  final VoidCallback onSaveToggle;
  final VoidCallback onMarkAsRead;

  const ArticleDetailPage({
    super.key,
    required this.article,
    required this.isSaved,
    required this.onSaveToggle,
    required this.onMarkAsRead,
  });

  @override
  State<ArticleDetailPage> createState() => _ArticleDetailPageState();
}

class _ArticleDetailPageState extends State<ArticleDetailPage> {
  bool hasBeenRead = false;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    // Mark as read when user scrolls to 70% of the content
    if (!hasBeenRead &&
        _scrollController.position.pixels >
            _scrollController.position.maxScrollExtent * 0.7) {
      setState(() {
        hasBeenRead = true;
      });
      widget.onMarkAsRead();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Article',
          style: TextStyle(
            color: Colors.black,
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: Icon(
              widget.isSaved ? Icons.bookmark : Icons.bookmark_border,
              color: widget.isSaved ? const Color(0xFF169DD8) : Colors.grey,
            ),
            onPressed: widget.onSaveToggle,
          ),
        ],
      ),
      body: SingleChildScrollView(
        controller: _scrollController,
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Category
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFF169DD8).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                widget.article['category'] ?? 'General',
                style: const TextStyle(
                  color: Color(0xFF169DD8),
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Title
            Text(
              widget.article['title'] ?? 'Untitled Article',
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.black,
                height: 1.3,
              ),
            ),

            const SizedBox(height: 16),

            // Article metadata
            Row(
              children: [
                Icon(Icons.source, size: 16, color: Colors.grey.shade600),
                const SizedBox(width: 4),
                Text(
                  widget.article['source'] ?? 'Unknown Source',
                  style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
                ),
                const SizedBox(width: 16),
                Icon(Icons.access_time, size: 16, color: Colors.grey.shade600),
                const SizedBox(width: 4),
                Text(
                  _getReadTime(widget.article['description'] ?? ''),
                  style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
                ),
              ],
            ),
            const SizedBox(height: 24),
            // Full content
            Text(
              'Description',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.black,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              widget.article['description'] ?? 'No content available',
              style: TextStyle(
                fontSize: 16,
                color: Colors.black87,
                height: 1.6,
              ),
            ),

            const SizedBox(height: 12),

            // Summary
            if (widget.article['summary'] != null &&
                widget.article['summary'].isNotEmpty) ...[
              Text(
                'Full Article',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                widget.article['summary'],
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.grey.shade700,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 24),
            ],

            const SizedBox(height: 32),

            // External link (if available)
            if (widget.article['url'] != null &&
                widget.article['url'].isNotEmpty) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.grey.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.link,
                          size: 20,
                          color: const Color(0xFF169DD8),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Original Article',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF169DD8),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Read the full article on the original website',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey.shade600,
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () => _launchURL(widget.article['url']),
                        icon: const Icon(Icons.open_in_new, size: 16),
                        label: const Text('Open Original'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF169DD8),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _getReadTime(String content) {
    final wordCount = content.split(' ').length;
    final readTime = (wordCount / 200).ceil(); // Assuming 200 words per minute
    return '$readTime min read';
  }

  Future<void> _launchURL(String url) async {
    try {
      final Uri uri = Uri.parse(url);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        // Handle error
      }
    } catch (e) {
      // Handle error
    }
  }
}
