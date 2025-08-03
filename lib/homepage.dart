import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import './signin.dart';
import './widgets/bottom_nav_bar.dart';
import './pages/articles_page.dart';
import './pages/library_page.dart';
import './pages/account_page.dart';
import './topic_selection.dart';
import './services/article_service.dart';

class Home extends StatefulWidget {
  const Home({super.key});

  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  int _selectedIndex = 0;
  int _currentSlideIndex = 0;
  List<String> userTopics = [];
  bool isLoadingTopics = true;
  List<Map<String, dynamic>> latestArticles = [];
  bool isLoadingArticles = true;
  int unreadArticleCount = 0;

  @override
  void initState() {
    super.initState();
    // Load all data in parallel for faster startup
    _loadAllData();
  }

  Future<void> _loadAllData() async {
    try {
      // Load all data in parallel
      await Future.wait([
        _loadUserTopics(),
        _loadLatestArticles(),
        _loadUnreadArticleCount(),
      ]);
    } catch (error) {
      print('Error loading initial data: $error');
    }
  }

  Future<void> _loadUserTopics() async {
    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user != null) {
        final response = await Supabase.instance.client
            .from('user_topics')
            .select('topic_name')
            .eq('user_id', user.id)
            .timeout(const Duration(seconds: 10)); // Add timeout

        if (mounted) {
          setState(() {
            userTopics = (response as List)
                .map((topic) => topic['topic_name'] as String)
                .toList();
            isLoadingTopics = false;
          });

          // Check if user has no topics and redirect to topic selection
          if ((response as List).isEmpty) {
            print('User has no topics, redirecting to topic selection...');
            Navigator.of(context).pushReplacement(
              MaterialPageRoute(
                builder: (context) => const TopicSelectionPage(),
              ),
            );
          }
        }
      } else {
        if (mounted) {
          setState(() {
            isLoadingTopics = false;
          });
        }
      }
    } catch (error) {
      print('Error loading user topics: $error');
      if (mounted) {
        setState(() {
          isLoadingTopics = false;
        });

        // If there's an error checking topics, redirect to topic selection
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (context) => const TopicSelectionPage()),
        );
      }
    }
  }

  Future<void> _loadLatestArticles() async {
    try {
      final response = await Supabase.instance.client
          .from('articles')
          .select('id, title, topic, created_at')
          .order('created_at', ascending: false)
          .limit(5);

      if (mounted) {
        setState(() {
          latestArticles = (response as List)
              .map(
                (article) => {
                  'id': article['id'],
                  'title': article['title'] ?? 'Untitled Article',
                  'category': article['topic'] ?? 'General',
                  'created_at': article['created_at'],
                },
              )
              .toList();
          isLoadingArticles = false;
        });
      }
    } catch (error) {
      print('Error loading latest articles: $error');
      if (mounted) {
        setState(() {
          isLoadingArticles = false;
        });
      }
    }
  }

  Future<void> _loadUnreadArticleCount() async {
    try {
      final count = await ArticleService().getUnreadArticleCount();
      if (mounted) {
        setState(() {
          unreadArticleCount = count;
        });
      }
    } catch (e) {
      print('Error loading unread article count: $e');
    }
  }

  final List<Map<String, dynamic>> slides = [
    {
      'title': 'Welcome to Hoopoe',
      'subtitle': 'Your smart digest for curated content',
      'description':
          'Discover personalized articles and insights tailored just for you.',
      'color': Color(0xFF169DD8),
      'icon': Icons.article,
      'background': 'assets/bg1.jpg',
    },
    {
      'title': 'Stay Updated',
      'subtitle': 'Never miss what matters',
      'description': 'Get the latest news and trends in your favorite topics.',
      'color': Color(0xFF4CAF50),
      'icon': Icons.trending_up,
      'background': 'assets/bg2.jpg',
    },
    {
      'title': 'Smart Curation',
      'subtitle': 'AI-powered recommendations',
      'description':
          'Our intelligent system learns your preferences and suggests relevant content.',
      'color': Color(0xFFFF9800),
      'icon': Icons.psychology,
      'background': 'assets/bg3.jpg',
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: IndexedStack(
        index: _selectedIndex,
        children: [
          _buildHomeContent(),
          const ArticlesPage(),
          LibraryPage(key: ValueKey('library_page')),
          const AccountPage(),
        ],
      ),
      bottomNavigationBar: BottomNavBar(
        currentIndex: _selectedIndex,
        onTap: (index) {
          setState(() {
            _selectedIndex = index;
          });
          // Force refresh when navigating to Library tab
          if (index == 2) {
            // Force rebuild of LibraryPage to refresh data
            Future.delayed(const Duration(milliseconds: 100), () {
              if (mounted) {
                setState(() {});
              }
            });
          }
          // Refresh unread count when navigating to Articles tab
          if (index == 1) {
            _loadUnreadArticleCount();
          }
        },
        articleCount: unreadArticleCount,
      ),
    );
  }

  Widget _buildHomeContent() {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Scrollable Slides Section with Logo Overlay
          SizedBox(
            height: 300,
            child: Stack(
              children: [
                // Slides
                PageView.builder(
                  onPageChanged: (index) {
                    setState(() {
                      _currentSlideIndex = index;
                    });
                  },
                  itemCount: slides.length,
                  itemBuilder: (context, index) {
                    final slide = slides[index];
                    return Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.1),
                            blurRadius: 10,
                            offset: const Offset(0, 5),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        child: Stack(
                          children: [
                            // Background Image
                            Positioned.fill(
                              child: Image.asset(
                                slide['background'],
                                fit: BoxFit.cover,
                              ),
                            ),
                            // Gradient Overlay
                            Positioned.fill(
                              child: Container(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [
                                      Colors.black.withValues(alpha: 0.6),
                                      Colors.black.withValues(alpha: 0.3),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            // Content
                            Padding(
                              padding: const EdgeInsets.all(20),
                              child: Row(
                                children: [
                                  Expanded(
                                    flex: 2,
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Text(
                                          slide['title'],
                                          style: const TextStyle(
                                            fontSize: 24,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.white,
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          slide['subtitle'],
                                          style: TextStyle(
                                            fontSize: 16,
                                            color: Colors.white.withValues(
                                              alpha: 0.9,
                                            ),
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                        const SizedBox(height: 12),
                                        Text(
                                          slide['description'],
                                          style: TextStyle(
                                            fontSize: 14,
                                            color: Colors.white.withValues(
                                              alpha: 0.8,
                                            ),
                                          ),
                                          maxLines: 3,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ],
                                    ),
                                  ),
                                  Expanded(
                                    flex: 1,
                                    child: Icon(
                                      slide['icon'],
                                      size: 80,
                                      color: Colors.white.withValues(
                                        alpha: 0.9,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
                // Logo Overlay (Positioned on top of slides)
                Positioned(
                  top: 20,
                  left: 20,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Logo
                      Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          color: Colors.transparent,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Image.asset("assets/hoopoe lg.png"),
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        'Hoopoe',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                          shadows: [
                            Shadow(
                              offset: Offset(0, 1),
                              blurRadius: 3,
                              color: Colors.black54,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                // Slide Indicators Overlay (Positioned at bottom of slides)
                Positioned(
                  bottom: 20,
                  left: 0,
                  right: 0,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: slides.asMap().entries.map((entry) {
                      return Container(
                        width: 12,
                        height: 12,
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: _currentSlideIndex == entry.key
                              ? Colors.white
                              : Colors.white.withValues(alpha: 0.5),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.2),
                              blurRadius: 4,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 32),

          // Topics Section
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: const Text(
              'Topics',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.black,
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Topics Horizontal List
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: SizedBox(
              height: 80,
              child: isLoadingTopics
                  ? const Center(
                      child: CircularProgressIndicator(
                        color: Color(0xFF169DD8),
                      ),
                    )
                  : userTopics.isEmpty
                  ? const Center(
                      child: Text(
                        'No topics selected yet',
                        style: TextStyle(color: Colors.grey, fontSize: 14),
                      ),
                    )
                  : ListView.builder(
                      scrollDirection: Axis.horizontal,
                      itemCount: userTopics.length,
                      itemBuilder: (context, index) {
                        return Container(
                          margin: const EdgeInsets.only(right: 16),
                          child: Column(
                            children: [
                              Container(
                                width: 50,
                                height: 50,
                                decoration: BoxDecoration(
                                  color: Colors.grey.shade100,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: Colors.grey.shade300,
                                    width: 1,
                                  ),
                                ),
                                child: Center(
                                  child: Text(
                                    userTopics[index][0].toUpperCase(),
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF169DD8),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                userTopics[index],
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
          ),

          const SizedBox(height: 32),

          // What's New Section
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: const Text(
              "What's new",
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.black,
              ),
            ),
          ),

          const SizedBox(height: 16),

          // What's New Horizontal List
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: SizedBox(
              height: 120,
              child: isLoadingArticles
                  ? const Center(
                      child: CircularProgressIndicator(
                        color: Color(0xFF169DD8),
                      ),
                    )
                  : latestArticles.isEmpty
                  ? const Center(
                      child: Text(
                        'No articles available',
                        style: TextStyle(color: Colors.grey, fontSize: 14),
                      ),
                    )
                  : ListView.builder(
                      scrollDirection: Axis.horizontal,
                      itemCount: latestArticles.length,
                      itemBuilder: (context, index) {
                        final article = latestArticles[index];
                        return Container(
                          width: 120,
                          margin: const EdgeInsets.only(right: 16),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: Colors.grey.shade300,
                              width: 1,
                            ),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                article['category'] ?? 'General',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF169DD8),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                article['title'] ?? 'Untitled Article',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
