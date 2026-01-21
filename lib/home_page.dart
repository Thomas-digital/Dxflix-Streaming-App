import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:carousel_slider/carousel_slider.dart';
import 'video_detail_page.dart';
import 'audiobooks_page.dart';
import 'search_page.dart';
import 'cast_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  List<dynamic> _movies = [];
  List<dynamic> _trending = [];
  List<dynamic> _newReleases = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchMovies();
  }

  Future<void> _fetchMovies() async {
    final url = Uri.parse("https://dxflix.com/get_movies.php");

    try {
      final response = await http.get(url);

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);

        if (mounted) {
          setState(() {
            _movies = data;
            // Random Shuffle for Trending
            _trending = List.from(data)..shuffle();
            if (_trending.length > 5) _trending = _trending.sublist(0, 5);
            // Reverse for New Releases
            _newReleases = List.from(data.reversed);
            _isLoading = false;
          });
        }
      } else {
        throw Exception("Failed to load");
      }
    } catch (e) {
      debugPrint("Error fetching movies: $e");
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  ImageProvider _getSafeImage(String? url) {
    if (url != null && url.isNotEmpty && url.startsWith('http')) {
      return NetworkImage(url);
    }
    return const NetworkImage(
      "https://via.placeholder.com/300x450?text=No+Image",
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,

      // REMOVED: extendBodyBehindAppBar (Sliver handles this better now)
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Colors.red))
          : CustomScrollView(
              // <--- NEW SCROLL VIEW
              slivers: [
                // 1. ANIMATED APP BAR (Hides on Scroll)
                SliverAppBar(
                  backgroundColor: Colors.black.withValues(
                    alpha: 0.8,
                  ), // Slightly transparent
                  floating: true, // Appears as soon as you scroll up
                  snap: true, // Snaps into view
                  pinned: false, // Scrolls away when going down
                  elevation: 0,
                  title: const Text(
                    "DXFLIX",
                    style: TextStyle(
                      color: Colors.red,
                      fontWeight: FontWeight.bold,
                      fontSize: 24,
                    ),
                  ),
                  actions: [
                    IconButton(
                      icon: const Icon(Icons.cast, color: Colors.white),
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const CastPage(),
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(
                        Icons.search,
                        color: Colors.white,
                        size: 28,
                      ),
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const SearchPage()),
                        );
                      },
                    ),
                    const SizedBox(width: 10),
                  ],
                ),

                // 2. THE CONTENT BODY
                SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 20), // Top spacing
                      // --- HERO CAROUSEL ---
                      if (_movies.isNotEmpty)
                        CarouselSlider(
                          options: CarouselOptions(
                            height: 400.0,
                            autoPlay: true,
                            enlargeCenterPage: true,
                            aspectRatio: 16 / 9,
                            viewportFraction: 0.8,
                          ),
                          items: _movies.map((movie) {
                            return GestureDetector(
                              onTap: () => _openMovie(movie),
                              child: Container(
                                width: MediaQuery.of(context).size.width,
                                margin: const EdgeInsets.symmetric(
                                  horizontal: 5.0,
                                ),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(10),
                                  image: DecorationImage(
                                    image: _getSafeImage(movie['image']),
                                    fit: BoxFit.cover,
                                  ),
                                ),
                                child: Container(
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(10),
                                    gradient: LinearGradient(
                                      colors: [
                                        Colors.black.withValues(alpha: 0.8),
                                        Colors.transparent,
                                      ],
                                      begin: Alignment.bottomCenter,
                                      end: Alignment.topCenter,
                                    ),
                                  ),
                                  alignment: Alignment.bottomCenter,
                                  padding: const EdgeInsets.all(10),
                                  child: Text(
                                    movie['title'],
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),

                      const SizedBox(height: 20),

                      // --- TRENDING SECTION ---
                      _buildSectionTitle("Trending Now"),
                      _buildHorizontalList(_trending),

                      const SizedBox(height: 20),

                      // --- NEW RELEASES SECTION ---
                      _buildSectionTitle("New Releases"),
                      _buildHorizontalList(_newReleases),

                      const SizedBox(height: 30),

                      // --- AUDIOBOOKS BANNER ---
                      _buildAudiobookBanner(),

                      const SizedBox(height: 40),
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  // --- WIDGET HELPERS ---

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: Text(
        title,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 18,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildHorizontalList(List movies) {
    return SizedBox(
      height: 200,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: movies.length,
        itemBuilder: (context, index) {
          final movie = movies[index];
          return GestureDetector(
            onTap: () => _openMovie(movie),
            child: Container(
              width: 120,
              margin: const EdgeInsets.only(left: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    height: 150,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      image: DecorationImage(
                        image: _getSafeImage(movie['image']),
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    movie['title'],
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.grey, fontSize: 12),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildAudiobookBanner() {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const AudiobooksPage()),
        );
      },
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16),
        padding: const EdgeInsets.all(16),
        height: 100,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          gradient: const LinearGradient(colors: [Colors.purple, Colors.blue]),
          boxShadow: [
            BoxShadow(
              color: Colors.blue.withValues(alpha: 0.4),
              blurRadius: 10,
            ),
          ],
        ),
        child: const Row(
          children: [
            SizedBox(width: 10),
            Icon(Icons.headphones, color: Colors.white, size: 40),
            SizedBox(width: 15),
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Tired of watching?",
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                Text(
                  "Switch to Audio Mode >",
                  style: TextStyle(color: Colors.white70),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _openMovie(Map<String, dynamic> movie) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => VideoDetailPage(movie: movie)),
    );
  }
}
