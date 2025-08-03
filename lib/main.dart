import 'package:flutter/material.dart';
import 'dart:async';

import 'package:hoopoe/get%20started%20pages/slides.dart';
import 'package:lottie/lottie.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import './homepage.dart';
import './topic_selection.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: '',
    anonKey:
        '',
  );

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Hoopoe',
      home: const SplashScreen(),
    );
  }
}

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    );
    _animation = CurvedAnimation(parent: _controller, curve: Curves.easeIn);
    _controller.forward();

    // Start automatic navigation after 4 seconds
    Future.delayed(const Duration(seconds: 4), () {
      if (mounted) {
        _checkSessionAndNavigate();
      }
    });
  }

  Future<void> _checkSessionAndNavigate() async {
    print('Starting session check and navigation...');

    try {
      // Check if user is already signed in with Supabase
      final user = Supabase.instance.client.auth.currentUser;
      print('Current user: ${user?.email ?? 'No user'}');

      if (user != null) {
        // User is signed in, check if they have topics
        try {
          print('Checking user topics...');
          final topicsResponse = await Supabase.instance.client
              .from('user_topics')
              .select('id')
              .eq('user_id', user.id)
              .limit(1) // Only need to check if any exist
              .timeout(const Duration(seconds: 10)); // Add timeout

          print('Topics response: $topicsResponse');

          if (topicsResponse != null && (topicsResponse as List).isNotEmpty) {
            // User has topics, go to home page
            print('User has topics, navigating to home...');
            _navigateToHome();
          } else {
            // User doesn't have topics, go to topic selection
            print('User has no topics, navigating to topic selection...');
            _navigateToTopicSelection();
          }
        } catch (e) {
          print('Error checking topics: $e');
          // If there's an error checking topics, go to topic selection
          print('Error occurred, navigating to topic selection...');
          _navigateToTopicSelection();
        }
      } else {
        // No user session, go to slides
        print('No user session, navigating to slides...');
        _navigateToSlides();
      }
    } catch (e) {
      print('Error in session check: $e');
      // If there's any error, go to slides
      print('Error occurred, navigating to slides...');
      _navigateToSlides();
    }
  }

  void _navigateToHome() {
    print('Attempting to navigate to Home...');
    if (!mounted) {
      print('Cannot navigate: widget not mounted');
      return;
    }
    print('Navigating to Home...');
    Navigator.of(
      context,
    ).pushReplacement(MaterialPageRoute(builder: (context) => const Home()));
  }

  void _navigateToTopicSelection() {
    print('Attempting to navigate to TopicSelection...');
    if (!mounted) {
      print('Cannot navigate: widget not mounted');
      return;
    }
    print('Navigating to TopicSelection...');
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (context) => const TopicSelectionPage()),
    );
  }

  void _navigateToSlides() {
    print('Attempting to navigate to Slides...');
    if (!mounted) {
      print('Cannot navigate: widget not mounted');
      return;
    }
    print('Navigating to Slides...');
    Navigator.of(
      context,
    ).pushReplacement(MaterialPageRoute(builder: (context) => slides()));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xFFF7F9FB),
      body: FadeTransition(
        opacity: _animation,
        child: Column(
          children: [
            const Spacer(flex: 1),
            Center(
              child: Lottie.asset(
                'assets/hoopoe log.json',
                height: 200,
                width: 200,
                fit: BoxFit.contain,
              ),
            ),
            const Spacer(flex: 2),
            // Removed SwipeButton - navigation happens automatically after 4 seconds
            const Spacer(flex: 2),
          ],
        ),
      ),
    );
  }
}
