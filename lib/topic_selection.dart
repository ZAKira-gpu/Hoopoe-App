import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import './homepage.dart';

class TopicSelectionPage extends StatefulWidget {
  const TopicSelectionPage({Key? key}) : super(key: key);

  @override
  State<TopicSelectionPage> createState() => _TopicSelectionPageState();
}

class _TopicSelectionPageState extends State<TopicSelectionPage> {
  final List<_TopicItem> topics = [
    _TopicItem('Business', Icons.business_center),
    _TopicItem('Design', Icons.palette),
    _TopicItem('Health', Icons.favorite),
    _TopicItem('Technology', Icons.memory),
    _TopicItem('Innovation', Icons.lightbulb),
    _TopicItem('Lifestyle', Icons.style),
    _TopicItem('Science', Icons.science),
    _TopicItem('Finance', Icons.attach_money),
    _TopicItem('Nature', Icons.park),
    _TopicItem('Other', Icons.add),
  ];
  final Set<String> selectedTopics = {};
  String? customTopic;
  bool isLoading = false;

  Future<void> _saveTopics() async {
    setState(() => isLoading = true);
    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user == null) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('User not signed in!')));
        return;
      }

      // Remove previous topics
      await Supabase.instance.client
          .from('user_topics')
          .delete()
          .eq('user_id', user.id);

      // Insert new topics
      final inserts = selectedTopics
          .map((topic) => {'user_id': user.id, 'topic_name': topic})
          .toList();

      await Supabase.instance.client.from('user_topics').insert(inserts);

      // Save session data to indicate user has completed topic selection
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('has_topics', true);

      // If we get here, it means the insert was successful
      if (mounted) {
        Navigator.pushReplacement(
          context,
          PageRouteBuilder(
            pageBuilder: (context, animation, secondaryAnimation) =>
                const Home(),
            transitionDuration: const Duration(milliseconds: 300),
            transitionsBuilder:
                (context, animation, secondaryAnimation, child) {
                  return FadeTransition(opacity: animation, child: child);
                },
          ),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error:  [38;5;9m${error.toString()} [0m')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  void _skip() {
    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) => const Home(),
        transitionDuration: const Duration(milliseconds: 300),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(opacity: animation, child: child);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final primaryColor = const Color(0xFF169DD8);
    final secondaryColor = const Color(0xFF76BDE9);
    final bgColor = const Color(0xFFF4F8FC);
    return Scaffold(
      backgroundColor: bgColor,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 16),
              Text(
                "Tell us what you’re into",
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: primaryColor,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                "Choose the fields you'd like to receive daily updates about",
                style: TextStyle(fontSize: 16, color: Colors.black87),
              ),
              const SizedBox(height: 32),
              Expanded(
                child: GridView.count(
                  crossAxisCount: 3,
                  mainAxisSpacing: 24,
                  crossAxisSpacing: 8,
                  childAspectRatio: 0.85,
                  physics: const NeverScrollableScrollPhysics(),
                  children: List.generate(topics.length, (i) {
                    final topic = topics[i];
                    final isOther = topic.name == 'Other';
                    final isSelected = isOther
                        ? customTopic != null
                        : selectedTopics.contains(topic.name);
                    final displayName = isOther && customTopic != null
                        ? customTopic!
                        : topic.name;
                    return GestureDetector(
                      onTap: () async {
                        if (isSelected) {
                          setState(() {
                            if (isOther && customTopic != null) {
                              selectedTopics.remove(customTopic);
                              customTopic = null;
                            } else {
                              selectedTopics.remove(topic.name);
                            }
                          });
                        } else {
                          if (isOther) {
                            final result = await showDialog<String>(
                              context: context,
                              builder: (context) {
                                String input = '';
                                final primaryColor = Color(0xFF169DD8);
                                final secondaryColor = Color(0xFF76BDE9);
                                return Dialog(
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(18),
                                  ),
                                  elevation: 8,
                                  backgroundColor: Colors.white,
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 24,
                                      vertical: 20,
                                    ),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Enter your topic',
                                          style: TextStyle(
                                            fontSize: 20,
                                            fontWeight: FontWeight.bold,
                                            color: primaryColor,
                                          ),
                                        ),
                                        const SizedBox(height: 18),
                                        TextField(
                                          autofocus: true,
                                          onChanged: (value) => input = value,
                                          decoration: InputDecoration(
                                            hintText: 'Type your topic',
                                            enabledBorder: OutlineInputBorder(
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                              borderSide: BorderSide(
                                                color: secondaryColor,
                                                width: 1.5,
                                              ),
                                            ),
                                            focusedBorder: OutlineInputBorder(
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                              borderSide: BorderSide(
                                                color: primaryColor,
                                                width: 2,
                                              ),
                                            ),
                                            contentPadding:
                                                const EdgeInsets.symmetric(
                                                  horizontal: 16,
                                                  vertical: 14,
                                                ),
                                          ),
                                        ),
                                        const SizedBox(height: 24),
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.end,
                                          children: [
                                            TextButton(
                                              onPressed: () =>
                                                  Navigator.pop(context),
                                              child: Text(
                                                'Cancel',
                                                style: TextStyle(
                                                  color: secondaryColor,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            ElevatedButton(
                                              onPressed: () => Navigator.pop(
                                                context,
                                                input.trim(),
                                              ),
                                              style: ElevatedButton.styleFrom(
                                                backgroundColor: primaryColor,
                                                foregroundColor: Colors.white,
                                                shape: RoundedRectangleBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(10),
                                                ),
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 22,
                                                      vertical: 12,
                                                    ),
                                                elevation: 2,
                                              ),
                                              child: const Text(
                                                'Add',
                                                style: TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 16,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            );
                            if (result != null && result.isNotEmpty) {
                              if (topics.any((t) => t.name == result) ||
                                  selectedTopics.contains(result)) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'This topic is already selected.',
                                    ),
                                    duration: Duration(seconds: 2),
                                  ),
                                );
                              } else {
                                setState(() {
                                  customTopic = result;
                                  selectedTopics.add(result);
                                });
                              }
                            }
                          } else {
                            setState(() {
                              selectedTopics.add(topic.name);
                            });
                          }
                        }
                      },
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 64,
                            height: 64,
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? primaryColor
                                  : Colors.grey.shade200,
                              shape: BoxShape.circle,
                              boxShadow: [
                                if (isSelected)
                                  BoxShadow(
                                    color: primaryColor.withOpacity(0.18),
                                    blurRadius: 8,
                                    offset: const Offset(0, 4),
                                  ),
                              ],
                            ),
                            child: Icon(
                              topic.icon,
                              color: isSelected ? Colors.white : secondaryColor,
                              size: 32,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            displayName,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: isSelected ? primaryColor : secondaryColor,
                              fontWeight: FontWeight.w600,
                              fontSize: 15,
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: selectedTopics.isEmpty || isLoading
                      ? null
                      : _saveTopics,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    elevation: 8,
                    shadowColor: primaryColor.withOpacity(0.2),
                  ),
                  child: isLoading
                      ? const SizedBox(
                          height: 22,
                          width: 22,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2.5,
                          ),
                        )
                      : const Text(
                          'Continue',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}

class _TopicItem {
  final String name;
  final IconData icon;
  const _TopicItem(this.name, this.icon);
}
