import 'package:flutter/material.dart';
import './signup.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import './homepage.dart';
import './topic_selection.dart';

class SignInPage extends StatefulWidget {
  const SignInPage({Key? key}) : super(key: key);

  @override
  State<SignInPage> createState() => _SignInPageState();
}

class _SignInPageState extends State<SignInPage> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF17B5FF), Color(0xFFF7F9FB)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Center(
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const SizedBox(height: 40),
                  const Text(
                    'WELCOME!!',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 32),
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Color(0xFFF7F9FB),
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.08),
                          blurRadius: 16,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        TextField(
                          controller: _emailController,
                          decoration: InputDecoration(
                            prefixIcon: const Icon(
                              Icons.email_outlined,
                              color: Color(0xFF17B5FF),
                            ),
                            hintText: 'Email',
                            filled: true,
                            fillColor: Colors.white,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide.none,
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        TextField(
                          controller: _passwordController,
                          obscureText: true,
                          decoration: InputDecoration(
                            prefixIcon: const Icon(
                              Icons.vpn_key_outlined,
                              color: Color(0xFF17B5FF),
                            ),
                            hintText: 'Password',
                            filled: true,
                            fillColor: Colors.white,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide.none,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: () {},
                            child: const Text(
                              'Forgot Password?',
                              style: TextStyle(color: Color(0xFF17B5FF)),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: () async {
                              final email = _emailController.text.trim();
                              final password = _passwordController.text.trim();

                              // Check network connectivity first
                              try {
                                final connectivityResult = await Connectivity()
                                    .checkConnectivity();
                                if (connectivityResult ==
                                    ConnectivityResult.none) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'No internet connection. Please check your network and try again.',
                                      ),
                                      backgroundColor: Colors.red,
                                      duration: Duration(seconds: 4),
                                    ),
                                  );
                                  return;
                                }
                              } catch (e) {
                                print('Error checking connectivity: $e');
                                // Continue with sign in attempt even if connectivity check fails
                              }

                              try {
                                // Show loading indicator
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Signing in...'),
                                    duration: Duration(seconds: 2),
                                  ),
                                );

                                print(
                                  'Attempting to sign in with email: $email',
                                );

                                final response = await Supabase
                                    .instance
                                    .client
                                    .auth
                                    .signInWithPassword(
                                      email: email,
                                      password: password,
                                    )
                                    .timeout(
                                      const Duration(seconds: 30),
                                    ); // Increased timeout for real devices

                                print(
                                  'Sign in response received: ${response.user?.email}',
                                );

                                if (response.user != null) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('Sign in successful!'),
                                    ),
                                  );

                                  // Save session data
                                  final prefs =
                                      await SharedPreferences.getInstance();
                                  await prefs.setString(
                                    'user_id',
                                    response.user!.id,
                                  );
                                  await prefs.setString(
                                    'user_email',
                                    response.user!.email ?? '',
                                  );
                                  await prefs.setBool('is_logged_in', true);

                                  final user =
                                      Supabase.instance.client.auth.currentUser;

                                  // Use faster navigation with better error handling
                                  try {
                                    print(
                                      'Checking user topics for user: ${user!.id}',
                                    );
                                    final topicsResponse = await Supabase
                                        .instance
                                        .client
                                        .from('user_topics')
                                        .select('id')
                                        .eq('user_id', user.id)
                                        .limit(1)
                                        .timeout(
                                          const Duration(seconds: 20),
                                        ); // Increased timeout

                                    print('Topics response: $topicsResponse');

                                    if (topicsResponse == null ||
                                        (topicsResponse as List).isEmpty) {
                                      print(
                                        'No topics found, navigating to topic selection',
                                      );
                                      Navigator.pushReplacement(
                                        context,
                                        MaterialPageRoute(
                                          builder: (context) =>
                                              const TopicSelectionPage(),
                                        ),
                                      );
                                    } else {
                                      print('Topics found, navigating to home');
                                      Navigator.pushReplacement(
                                        context,
                                        MaterialPageRoute(
                                          builder: (context) => const Home(),
                                        ),
                                      );
                                    }
                                  } catch (e) {
                                    print(
                                      'Error checking topics after sign in: $e',
                                    );
                                    // If there's an error checking topics, go to topic selection
                                    Navigator.pushReplacement(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) =>
                                            const TopicSelectionPage(),
                                      ),
                                    );
                                  }
                                } else {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('Sign in failed'),
                                    ),
                                  );
                                }
                              } catch (e) {
                                print('Sign in error: $e');
                                String errorMessage =
                                    'Network error. Please check your internet connection.';

                                if (e.toString().contains(
                                      'Failed host lookup',
                                    ) ||
                                    e.toString().contains('SocketException') ||
                                    e.toString().contains(
                                      'Network is unreachable',
                                    )) {
                                  errorMessage =
                                      'No internet connection. Please check your network and try again.';
                                } else if (e.toString().contains('timeout') ||
                                    e.toString().contains(
                                      'Connection timed out',
                                    )) {
                                  errorMessage =
                                      'Connection timeout. Please check your internet and try again.';
                                } else if (e.toString().contains(
                                      'Invalid login credentials',
                                    ) ||
                                    e.toString().contains(
                                      'Invalid email or password',
                                    )) {
                                  errorMessage =
                                      'Invalid email or password. Please check your credentials.';
                                } else if (e.toString().contains(
                                  'Too many requests',
                                )) {
                                  errorMessage =
                                      'Too many login attempts. Please wait a moment and try again.';
                                } else if (e.toString().contains(
                                  'Email not confirmed',
                                )) {
                                  errorMessage =
                                      'Please verify your email address before signing in.';
                                }

                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(errorMessage),
                                    backgroundColor: Colors.red,
                                    duration: const Duration(seconds: 4),
                                  ),
                                );
                              }
                            },
                            style: ElevatedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              backgroundColor: const Color(0xFF17B5FF),
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              elevation: 8,
                              shadowColor: const Color(0x3317B5FF),
                            ),
                            child: const Text(
                              'Login',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Text("Don't have an Account? "),
                            GestureDetector(
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => const SignUpPage(),
                                  ),
                                );
                              },
                              child: const Text(
                                'Register',
                                style: TextStyle(
                                  color: Color(0xFF17B5FF),
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
