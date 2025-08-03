import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

class LibraryPage extends StatefulWidget {
  const LibraryPage({super.key});

  @override
  State<LibraryPage> createState() => _LibraryPageState();
}

class _LibraryPageState extends State<LibraryPage>
    with AutomaticKeepAliveClientMixin {
  List<Map<String, dynamic>> savedArticles = [];
  List<Map<String, dynamic>> readArticles = [];
  bool isLoading = true;
  int totalSaved = 0;
  int totalRead = 0;
  int selectedTabIndex = 0; // 0 = Saved Articles, 1 = Read Articles

  @override
  bool get wantKeepAlive => false;

  // Method to force refresh data
  void refreshData() {
    if (mounted && !isLoading) {
      _loadAllData();
    }
  }

  @override
  void initState() {
    super.initState();
    _loadAllData();
    _testReadArticlesTable();
  }

  Future<void> _testReadArticlesTable() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('user_id');

      if (userId != null) {
        // Test if we can access the read_articles table
        final testResponse = await Supabase.instance.client
            .from('read_articles')
            .select('count')
            .eq('user_id', userId);

        print(
          'Read articles table test successful. Current count: ${testResponse.length}',
        );
      }
    } catch (error) {
      print('Read articles table test failed: $error');
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Refresh data when the page becomes visible
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        // Only refresh if we're not already loading
        if (!isLoading) {
          _loadAllData();
        }
      }
    });
  }

  @override
  void didUpdateWidget(LibraryPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Refresh when widget is updated
    if (mounted && !isLoading) {
      _loadAllData();
    }
  }

  Future<void> _loadAllData() async {
    print('LibraryPage: Loading all data...');
    try {
      setState(() {
        isLoading = true;
      });

      await Future.wait([_loadSavedArticles(), _loadReadArticles()]);

      setState(() {
        isLoading = false;
      });
      print('LibraryPage: Data loading completed');
    } catch (error) {
      print('Error loading all data: $error');
      setState(() {
        isLoading = false;
      });
    }
  }

  Future<void> _loadSavedArticles() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('user_id');

      print('Loading saved articles for user: $userId');

      if (userId != null) {
        // Get saved articles with article details
        final response = await Supabase.instance.client
            .from('saved_articles')
            .select('''
              article_id,
              saved_at,
              articles!inner(
                id,
                title,
                summary,
                topic,
                source,
                url,
                created_at,
                description
              )
            ''')
            .eq('user_id', userId)
            .order('saved_at', ascending: false);

        print('Raw response from saved_articles: $response');

        final List<Map<String, dynamic>> loadedArticles = (response as List)
            .map((item) {
              final article = item['articles'] as Map<String, dynamic>;
              return {
                'id': article['id'],
                'title': article['title'] ?? 'Untitled Article',
                'summary': article['summary'] ?? 'No summary available',
                'category': article['topic'] ?? 'General',
                'source': article['source'] ?? 'Unknown Source',
                'url': article['url'] ?? '',
                'created_at': article['created_at'],
                'description': article['description'] ?? '',
                'saved_at': item['saved_at'],
              };
            })
            .toList();

        print('Loaded ${loadedArticles.length} saved articles');

        setState(() {
          savedArticles = loadedArticles;
          totalSaved = loadedArticles.length;
        });
      } else {
        print('No user ID found in SharedPreferences');
      }
    } catch (error) {
      print('Error loading saved articles: $error');
    }
  }

  Future<void> _loadReadArticles() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('user_id');

      print('Loading read articles for user: $userId');

      if (userId != null) {
        // Get read articles with article details
        final response = await Supabase.instance.client
            .from('read_articles')
            .select('''
              article_id,
              read_at,
              articles!inner(
                id,
                title,
                summary,
                topic,
                source,
                url,
                created_at,
                description
              )
            ''')
            .eq('user_id', userId)
            .order('read_at', ascending: false);

        print('Raw response from read_articles: $response');

        final List<Map<String, dynamic>> loadedArticles = (response as List)
            .map((item) {
              final article = item['articles'] as Map<String, dynamic>;
              return {
                'id': article['id'],
                'title': article['title'] ?? 'Untitled Article',
                'summary': article['summary'] ?? 'No summary available',
                'category': article['topic'] ?? 'General',
                'source': article['source'] ?? 'Unknown Source',
                'url': article['url'] ?? '',
                'created_at': article['created_at'],
                'description': article['description'] ?? '',
                'read_at': item['read_at'],
              };
            })
            .toList();

        print('Loaded ${loadedArticles.length} read articles');

        setState(() {
          readArticles = loadedArticles;
          totalRead = loadedArticles.length;
        });
        print('Updated read count: $totalRead articles');
      } else {
        print('No user ID found in SharedPreferences');
      }
    } catch (error) {
      print('Error loading read articles: $error');
      // If table doesn't exist yet, set empty list
      setState(() {
        readArticles = [];
        totalRead = 0;
      });
    }
  }

  void _onTabChanged(int index) {
    setState(() {
      selectedTabIndex = index;
    });

    // If switching to Read tab, refresh the data to ensure it's up to date
    if (index == 1) {
      print('Switched to Read tab, refreshing data...');
      _loadReadArticles();
    }
  }

  void _openArticle(Map<String, dynamic> article) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ArticleDetailPage(
          article: article,
          isSaved: savedArticles.any((a) => a['id'] == article['id']),
          onSaveToggle: () => _removeFromLibrary(article),
          onMarkAsRead: () => _markArticleAsRead(article),
        ),
      ),
    ).then((_) {
      // Refresh saved articles in case the save status changed
      _loadSavedArticles();
    });
  }

  Future<void> _markArticleAsRead(Map<String, dynamic> article) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('user_id');

      if (userId != null) {
        print(
          'Marking article as read: ${article['title']} (ID: ${article['id']})',
        );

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
          print('Article successfully marked as read: ${article['title']}');

          // Refresh read articles count immediately
          await _loadReadArticles();
          print('Read articles count refreshed. Total read: $totalRead');
        } else {
          print('Article already marked as read: ${article['title']}');
        }
      }
    } catch (error) {
      // If table doesn't exist or other error, just log it
      print('Error marking article as read: $error');
    }
  }

  Future<void> _removeFromLibrary(Map<String, dynamic> article) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('user_id');

      if (userId != null) {
        await Supabase.instance.client
            .from('saved_articles')
            .delete()
            .eq('user_id', userId)
            .eq('article_id', article['id']);

        setState(() {
          savedArticles.removeWhere((a) => a['id'] == article['id']);
          totalSaved = savedArticles.length;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Article removed from library')),
        );
      }
    } catch (error) {
      print('Error removing article: $error');
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Error removing article')));
    }
  }

  String _getReadTime(String content) {
    final wordCount = content.split(' ').length;
    final readTime = (wordCount / 200).ceil();
    return '$readTime min read';
  }

  @override
  Widget build(BuildContext context) {
    super.build(context); // Required for AutomaticKeepAliveClientMixin

    return Scaffold(
      backgroundColor: Colors.white,
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 60),

            // Header
            const Text(
              'Library',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: Color(0xFF169DD8),
              ),
            ),

            const SizedBox(height: 8),

            const Text(
              'Your saved articles and collections',
              style: TextStyle(fontSize: 16, color: Color(0xFF666666)),
            ),

            const SizedBox(height: 32),

            // Stats Cards
            Row(
              children: [
                Expanded(
                  child: _buildStatCard(
                    'Saved',
                    totalSaved.toString(),
                    Icons.bookmark,
                    const Color(0xFF169DD8),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildStatCard(
                    'Read',
                    totalRead.toString(),
                    Icons.visibility,
                    Colors.green,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 32),

            // Tabs
            Row(
              children: [
                Expanded(
                  child: _buildTab(
                    'Saved',
                    selectedTabIndex == 0,
                    () => _onTabChanged(0),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _buildTab(
                    'Read',
                    selectedTabIndex == 1,
                    () => _onTabChanged(1),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 24),

            // Content based on selected tab
            Expanded(
              child: RefreshIndicator(
                onRefresh: _loadAllData,
                child: isLoading
                    ? const Center(
                        child: CircularProgressIndicator(
                          color: Color(0xFF169DD8),
                        ),
                      )
                    : selectedTabIndex == 0
                    ? _buildSavedArticlesContent()
                    : _buildReadArticlesContent(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSavedArticlesContent() {
    if (savedArticles.isEmpty) {
      return ListView(
        children: [
          SizedBox(height: MediaQuery.of(context).size.height * 0.3),
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.bookmark_border,
                  size: 64,
                  color: Colors.grey.shade400,
                ),
                const SizedBox(height: 16),
                Text(
                  'No saved articles yet',
                  style: TextStyle(
                    fontSize: 18,
                    color: Colors.grey.shade600,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Save articles from the Articles tab to see them here',
                  style: TextStyle(fontSize: 14, color: Colors.grey.shade500),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ],
      );
    }

    return ListView.builder(
      itemCount: savedArticles.length,
      itemBuilder: (context, index) {
        final article = savedArticles[index];
        return GestureDetector(
          onTap: () => _openArticle(article),
          child: _buildSavedArticleCard(article),
        );
      },
    );
  }

  Widget _buildReadArticlesContent() {
    if (readArticles.isEmpty) {
      return ListView(
        children: [
          SizedBox(height: MediaQuery.of(context).size.height * 0.3),
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.visibility_off,
                  size: 64,
                  color: Colors.grey.shade400,
                ),
                const SizedBox(height: 16),
                Text(
                  'No read articles yet',
                  style: TextStyle(
                    fontSize: 18,
                    color: Colors.grey.shade600,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Read articles from the Articles tab to see them here',
                  style: TextStyle(fontSize: 14, color: Colors.grey.shade500),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ],
      );
    }

    return ListView.builder(
      itemCount: readArticles.length,
      itemBuilder: (context, index) {
        final article = readArticles[index];
        return GestureDetector(
          onTap: () => _openArticle(article),
          child: _buildReadArticleCard(article),
        );
      },
    );
  }

  Widget _buildStatCard(
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          Text(
            title,
            style: TextStyle(
              fontSize: 12,
              color: color.withValues(alpha: 0.8),
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTab(String title, bool isSelected, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF169DD8) : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? const Color(0xFF169DD8) : Colors.grey.shade300,
          ),
        ),
        child: Text(
          title,
          style: TextStyle(
            color: isSelected ? Colors.white : Colors.grey.shade600,
            fontWeight: FontWeight.w600,
            fontSize: 13,
          ),
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );
  }

  Widget _buildSavedArticleCard(Map<String, dynamic> article) {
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
                  article['category'],
                  style: TextStyle(
                    color: const Color(0xFF169DD8),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  article['title'],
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
                  article['summary'],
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
                      _getReadTime(article['description']),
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
                        article['source'],
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade500,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Icon(
                      Icons.bookmark,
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

  Widget _buildReadArticleCard(Map<String, dynamic> article) {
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
              color: Colors.green.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(Icons.visibility, color: Colors.green, size: 32),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  article['category'],
                  style: TextStyle(
                    color: Colors.green,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  article['title'],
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
                  article['summary'],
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
                      _getReadTime(article['description']),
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
                        article['source'],
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade500,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Icon(Icons.visibility, size: 16, color: Colors.green),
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
    final readTime = (wordCount / 200).ceil();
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
