import 'package:flutter/material.dart' as flutter;
import 'package:audioplayers/audioplayers.dart';
import 'package:rive/rive.dart';
import '../../signin.dart';
import '../../signup.dart';

class slides extends flutter.StatefulWidget {
  const slides({super.key});

  @override
  flutter.State<slides> createState() => _SlidesState();
}

class _SlidesState extends flutter.State<slides>
    with flutter.TickerProviderStateMixin {
  final flutter.PageController _controller = flutter.PageController();
  final flutter.ValueNotifier<int> _currentPage = flutter.ValueNotifier<int>(0);
  final AudioPlayer _audioPlayer = AudioPlayer();
  bool _hasPlayedSound = false;
  Set<int> _slidesWithAudioPlayed = {};

  // Animation controllers for slide 1
  late flutter.AnimationController _slide1Controller;
  late flutter.Animation<double> _hiAnimation;
  late flutter.Animation<double> _imageAnimation;
  late flutter.Animation<double> _hoopoeAnimation;

  // Animation controller for slide 3
  late flutter.AnimationController _slide3Controller;
  late flutter.Animation<double> _slide3ImageAnimation;
  late flutter.Animation<double> _slide3TextAnimation;
  late flutter.Animation<double> _slide3ButtonsAnimation;

  Artboard? _earthArtboard;
  SimpleAnimation? _globeEntryController;
  SimpleAnimation? _zoomOutController;
  SimpleAnimation? _connectionsController;

  @override
  void initState() {
    super.initState();

    // Initialize slide 1 animations
    _slide1Controller = flutter.AnimationController(
      duration: const Duration(milliseconds: 3000),
      vsync: this,
    );

    _hiAnimation = flutter.Tween<double>(begin: 0.0, end: 1.0).animate(
      flutter.CurvedAnimation(
        parent: _slide1Controller,
        curve: flutter.Interval(0.0, 0.3, curve: flutter.Curves.easeIn),
      ),
    );

    _imageAnimation = flutter.Tween<double>(begin: 0.0, end: 1.0).animate(
      flutter.CurvedAnimation(
        parent: _slide1Controller,
        curve: flutter.Interval(0.3, 0.7, curve: flutter.Curves.easeIn),
      ),
    );

    _hoopoeAnimation = flutter.Tween<double>(begin: 0.0, end: 1.0).animate(
      flutter.CurvedAnimation(
        parent: _slide1Controller,
        curve: flutter.Interval(0.7, 1.0, curve: flutter.Curves.easeIn),
      ),
    );

    // Initialize slide 3 animations
    _slide3Controller = flutter.AnimationController(
      duration: const Duration(milliseconds: 3000),
      vsync: this,
    );

    _slide3ImageAnimation = flutter.Tween<double>(begin: 0.0, end: 1.0).animate(
      flutter.CurvedAnimation(
        parent: _slide3Controller,
        curve: flutter.Interval(0.0, 0.4, curve: flutter.Curves.easeIn),
      ),
    );

    _slide3TextAnimation = flutter.Tween<double>(begin: 0.0, end: 1.0).animate(
      flutter.CurvedAnimation(
        parent: _slide3Controller,
        curve: flutter.Interval(0.4, 0.7, curve: flutter.Curves.easeIn),
      ),
    );

    _slide3ButtonsAnimation = flutter.Tween<double>(begin: 0.0, end: 1.0)
        .animate(
          flutter.CurvedAnimation(
            parent: _slide3Controller,
            curve: flutter.Interval(0.7, 1.0, curve: flutter.Curves.easeIn),
          ),
        );

    // Play the sound effect once when the slides page is shown
    Future.delayed(Duration.zero, () async {
      if (!_hasPlayedSound) {
        _hasPlayedSound = true;
        _audioPlayer.play(AssetSource('mixkit.wav'));
        _slide1Controller.forward();
      }
      // Load the Rive artboard for the second slide and add animation controller
      final file = await RiveFile.asset('assets/earth_connection_map.riv');
      final artboard = file.mainArtboard;
      _globeEntryController = SimpleAnimation('Globe entry');
      _globeEntryController!.isActiveChanged.addListener(() {
        if (!_globeEntryController!.isActive) {
          print('Globe entry finished');
          if (_zoomOutController == null) {
            artboard.removeController(_globeEntryController!);
            _zoomOutController = SimpleAnimation('appearing nodes + zoom out');
            _zoomOutController!.isActiveChanged.addListener(() {
              if (!_zoomOutController!.isActive) {
                print('appearing nodes + zoom out finished');
                if (_connectionsController == null) {
                  artboard.removeController(_zoomOutController!);
                  _connectionsController = SimpleAnimation('Connections');
                  artboard.addController(_connectionsController!);
                  setState(() {});
                  print('Connections started');
                }
              }
            });
            artboard.addController(_zoomOutController!);
            setState(() {});
          }
        }
      });
      artboard.addController(_globeEntryController!);
      setState(() {
        _earthArtboard = artboard;
      });
    });
  }

  @override
  void dispose() {
    _audioPlayer.dispose();
    _slide1Controller.dispose();
    _slide3Controller.dispose();
    super.dispose();
  }

  void _onPageChanged(int index) {
    _currentPage.value = index;

    print('Page changed to: $index');
    print('Slides with audio played: $_slidesWithAudioPlayed');

    // Restart the first slide's animation when navigating to slide 0
    if (index == 0) {
      _slide1Controller.reset();
      _slide1Controller.forward();
    }

    // Start slide 3 animation when navigating to slide 3
    if (index == 2) {
      _slide3Controller.reset();
      _slide3Controller.forward();
    }

    // Play audio for slides 2 and 3 when they are first visited
    if ((index == 1 || index == 2) && !_slidesWithAudioPlayed.contains(index)) {
      _slidesWithAudioPlayed.add(index);
      print('Playing audio for slide: $index');
      _audioPlayer.play(AssetSource('mixkit.wav'));
    } else {
      print(
        'Audio not played for slide: $index (already played or not eligible)',
      );
    }
  }

  flutter.Widget _buildIndicator(int index, int currentPage) {
    return flutter.Container(
      margin: const flutter.EdgeInsets.symmetric(horizontal: 4),
      width: 10,
      height: 10,
      decoration: flutter.BoxDecoration(
        shape: flutter.BoxShape.circle,
        color: currentPage == index
            ? flutter.Colors.blue
            : flutter.Colors.grey[300],
      ),
    );
  }

  @override
  flutter.Widget build(flutter.BuildContext context) {
    return flutter.Scaffold(
      backgroundColor: const flutter.Color(0xFFF7F9FB),
      body: flutter.SafeArea(
        child: flutter.Column(
          children: [
            flutter.Expanded(
              child: flutter.Stack(
                children: [
                  flutter.PageView(
                    controller: _controller,
                    onPageChanged: _onPageChanged,
                    children: [
                      // Slide 1
                      flutter.Padding(
                        padding: const flutter.EdgeInsets.only(
                          bottom: 120,
                          left: 25,
                          right: 25,
                        ),
                        child: flutter.Column(
                          mainAxisAlignment: flutter.MainAxisAlignment.center,
                          crossAxisAlignment: flutter.CrossAxisAlignment.start,
                          children: [
                            flutter.AnimatedBuilder(
                              animation: _hiAnimation,
                              builder: (context, child) {
                                return flutter.Opacity(
                                  opacity: _hiAnimation.value,
                                  child: flutter.Transform.translate(
                                    offset: flutter.Offset(
                                      0,
                                      20 * (1 - _hiAnimation.value),
                                    ),
                                    child: const flutter.Text(
                                      'Hi !',
                                      style: flutter.TextStyle(
                                        fontSize: 28,
                                        fontWeight: flutter.FontWeight.w400,
                                        color: flutter.Colors.blue,
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                            const flutter.SizedBox(height: 24),
                            flutter.AnimatedBuilder(
                              animation: _imageAnimation,
                              builder: (context, child) {
                                return flutter.Opacity(
                                  opacity: _imageAnimation.value,
                                  child: flutter.Transform.scale(
                                    scale: 0.8 + (0.2 * _imageAnimation.value),
                                    child: flutter.Center(
                                      child: flutter.Image.asset(
                                        'assets/s.png',
                                        fit: flutter.BoxFit.contain,
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                            const flutter.SizedBox(height: 32),
                            flutter.AnimatedBuilder(
                              animation: _hoopoeAnimation,
                              builder: (context, child) {
                                return flutter.Opacity(
                                  opacity: _hoopoeAnimation.value,
                                  child: flutter.Transform.translate(
                                    offset: flutter.Offset(
                                      0,
                                      20 * (1 - _hoopoeAnimation.value),
                                    ),
                                    child: flutter.Column(
                                      crossAxisAlignment:
                                          flutter.CrossAxisAlignment.start,
                                      children: const [
                                        flutter.Text(
                                          "I'm",
                                          style: flutter.TextStyle(
                                            fontSize: 28,
                                            fontWeight: flutter.FontWeight.w400,
                                            color: flutter.Colors.blue,
                                          ),
                                        ),
                                        flutter.Text(
                                          'Hoopoe',
                                          style: flutter.TextStyle(
                                            fontSize: 58,
                                            fontWeight: flutter.FontWeight.bold,
                                            color: flutter.Colors.blue,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                      // Slide 2
                      flutter.Padding(
                        padding: const flutter.EdgeInsets.all(24.0),
                        child: flutter.SingleChildScrollView(
                          child: flutter.Column(
                            mainAxisAlignment: flutter.MainAxisAlignment.center,
                            crossAxisAlignment:
                                flutter.CrossAxisAlignment.center,
                            children: [
                              const flutter.SizedBox(height: 8),
                              const flutter.Text(
                                'I find and\nsummarize the\nlatest for you!',
                                textAlign: flutter.TextAlign.center,
                                style: flutter.TextStyle(
                                  fontSize: 28,
                                  fontWeight: flutter.FontWeight.w400,
                                  color: flutter.Colors.blue,
                                ),
                              ),
                              const flutter.SizedBox(height: 0),
                              flutter.SizedBox(
                                width: 550,
                                height: 550,
                                child: _earthArtboard == null
                                    ? const flutter.SizedBox.shrink()
                                    : Rive(
                                        artboard: _earthArtboard!,
                                        fit: flutter.BoxFit.contain,
                                      ),
                              ),
                              const flutter.SizedBox(height: 8),
                            ],
                          ),
                        ),
                      ),
                      // Slide 3
                      flutter.Padding(
                        padding: const flutter.EdgeInsets.only(bottom: 150),
                        child: flutter.SingleChildScrollView(
                          child: flutter.Column(
                            mainAxisAlignment: flutter.MainAxisAlignment.center,
                            crossAxisAlignment:
                                flutter.CrossAxisAlignment.center,
                            children: [
                              flutter.SizedBox(
                                height: 450,
                                child: flutter.AnimatedBuilder(
                                  animation: _slide3ImageAnimation,
                                  builder: (context, child) {
                                    return flutter.Opacity(
                                      opacity: _slide3ImageAnimation.value,
                                      child: flutter.Transform.scale(
                                        scale:
                                            0.8 +
                                            (0.2 * _slide3ImageAnimation.value),
                                        child: flutter.Center(
                                          child: flutter.Image.asset(
                                            'assets/img2.png',
                                            fit: flutter.BoxFit.contain,
                                          ),
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ),
                              const flutter.SizedBox(height: 0),
                              flutter.AnimatedBuilder(
                                animation: _slide3TextAnimation,
                                builder: (context, child) {
                                  return flutter.Opacity(
                                    opacity: _slide3TextAnimation.value,
                                    child: flutter.Transform.translate(
                                      offset: flutter.Offset(
                                        0,
                                        20 * (1 - _slide3TextAnimation.value),
                                      ),
                                      child: const flutter.Text(
                                        "Let's Begin Your Daily \nDiscovery",
                                        textAlign: flutter.TextAlign.center,
                                        style: flutter.TextStyle(
                                          fontSize: 28,
                                          color: flutter.Colors.blue,
                                          fontWeight: flutter.FontWeight.w400,
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                              const flutter.SizedBox(height: 10),
                              flutter.AnimatedBuilder(
                                animation: _slide3ButtonsAnimation,
                                builder: (context, child) {
                                  return flutter.Opacity(
                                    opacity: _slide3ButtonsAnimation.value,
                                    child: flutter.Transform.translate(
                                      offset: flutter.Offset(
                                        0,
                                        30 *
                                            (1 - _slide3ButtonsAnimation.value),
                                      ),
                                      child: flutter.Padding(
                                        padding:
                                            const flutter.EdgeInsets.symmetric(
                                              horizontal: 40,
                                            ),
                                        child: flutter.Column(
                                          mainAxisAlignment:
                                              flutter.MainAxisAlignment.center,
                                          children: [
                                            flutter.Builder(
                                              builder: (context) => flutter.OutlinedButton(
                                                onPressed: () {
                                                  flutter.Navigator.push(
                                                    context,
                                                    flutter.MaterialPageRoute(
                                                      builder: (context) =>
                                                          const SignInPage(),
                                                    ),
                                                  );
                                                },
                                                child: const flutter.Text(
                                                  'sign in',
                                                  style: flutter.TextStyle(
                                                    color: flutter.Color(
                                                      0xFF169DD8,
                                                    ),
                                                    fontWeight:
                                                        flutter.FontWeight.w400,
                                                    fontSize: 18,
                                                  ),
                                                ),
                                                style: flutter.OutlinedButton.styleFrom(
                                                  backgroundColor:
                                                      flutter.Colors.white,
                                                  side:
                                                      const flutter.BorderSide(
                                                        color: flutter.Color(
                                                          0xFF169DD8,
                                                        ),
                                                        width: 1.5,
                                                      ),
                                                  shape: flutter.RoundedRectangleBorder(
                                                    borderRadius: flutter
                                                        .BorderRadius.circular(12),
                                                  ),
                                                  elevation: 0,
                                                  padding:
                                                      const flutter.EdgeInsets.symmetric(
                                                        horizontal: 40,
                                                        vertical: 16,
                                                      ),
                                                ),
                                              ),
                                            ),
                                            const flutter.SizedBox(height: 20),
                                            flutter.Builder(
                                              builder: (context) => flutter.ElevatedButton(
                                                onPressed: () {
                                                  flutter.Navigator.push(
                                                    context,
                                                    flutter.MaterialPageRoute(
                                                      builder: (context) =>
                                                          const SignUpPage(),
                                                    ),
                                                  );
                                                },
                                                child: const flutter.Text(
                                                  'sign up',
                                                  style: flutter.TextStyle(
                                                    color: flutter.Colors.white,
                                                    fontWeight:
                                                        flutter.FontWeight.w400,
                                                    fontSize: 18,
                                                  ),
                                                ),
                                                style: flutter.ElevatedButton.styleFrom(
                                                  backgroundColor:
                                                       flutter.Colors.blue,
                                                  foregroundColor:
                                                      flutter.Colors.white,
                                                  shape: flutter.RoundedRectangleBorder(
                                                    borderRadius: flutter
                                                        .BorderRadius.circular(12),
                                                  ),
                                                  elevation: 0,
                                                  padding:
                                                      const flutter.EdgeInsets.symmetric(
                                                        horizontal: 40,
                                                        vertical: 16,
                                                      ),
                                                ),
                                              ),
                                            ),
                                            const flutter.SizedBox(height: 30),
                                          ],
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  // Navigation bubbles positioned absolutely
                  flutter.Positioned(
                    bottom: 80,
                    left: 0,
                    right: 0,
                    child: flutter.Padding(
                      padding: const flutter.EdgeInsets.symmetric(vertical: 16),
                      child: flutter.ValueListenableBuilder<int>(
                        valueListenable: _currentPage,
                        builder: (context, value, child) {
                          return flutter.Row(
                            mainAxisAlignment: flutter.MainAxisAlignment.center,
                            children: List.generate(
                              3,
                              (index) => _buildIndicator(index, value),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  // Navigation arrows positioned absolutely
                  flutter.Positioned(
                    bottom: 40,
                    left: 0,
                    right: 0,
                    child: flutter.Padding(
                      padding: const flutter.EdgeInsets.symmetric(
                        horizontal: 20,
                      ),
                      child: flutter.Row(
                        mainAxisAlignment:
                            flutter.MainAxisAlignment.spaceBetween,
                        children: [
                          flutter.IconButton(
                            onPressed: _currentPage.value > 0
                                ? () => _controller.previousPage(
                                    duration: const Duration(milliseconds: 300),
                                    curve: flutter.Curves.ease,
                                  )
                                : null,
                            icon: const flutter.Icon(
                              flutter.Icons.arrow_back,
                              color: flutter.Colors.blue,
                              size: 28,
                            ),
                          ),
                          flutter.IconButton(
                            onPressed: _currentPage.value < 2
                                ? () => _controller.nextPage(
                                    duration: const Duration(milliseconds: 300),
                                    curve: flutter.Curves.ease,
                                  )
                                : null,
                            icon: const flutter.Icon(
                              flutter.Icons.arrow_forward,
                              color: flutter.Colors.blue,
                              size: 28,
                            ),
                          ),
                        ],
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
  }
}

class _CategoryIcon extends flutter.StatelessWidget {
  final flutter.IconData icon;
  final String label;
  const _CategoryIcon({required this.icon, required this.label});

  @override
  flutter.Widget build(flutter.BuildContext context) {
    return flutter.Column(
      mainAxisSize: flutter.MainAxisSize.min,
      children: [
        flutter.Container(
          decoration: flutter.BoxDecoration(
            color: flutter.Colors.white,
            borderRadius: flutter.BorderRadius.circular(16),
            boxShadow: [
              flutter.BoxShadow(
                color: flutter.Colors.black12,
                blurRadius: 4,
                offset: flutter.Offset(0, 2),
              ),
            ],
          ),
          padding: const flutter.EdgeInsets.all(12),
          child: flutter.Icon(icon, size: 36, color: flutter.Colors.blue),
        ),
        const flutter.SizedBox(height: 4),
        flutter.Text(
          label,
          style: const flutter.TextStyle(
            fontSize: 12,
            color: flutter.Colors.blue,
          ),
        ),
      ],
    );
  }
}
