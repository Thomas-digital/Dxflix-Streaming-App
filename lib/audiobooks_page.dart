import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'audio_detail_page.dart';
import 'user_data.dart';
import 'login_page.dart';

class AudiobooksPage extends StatefulWidget {
  const AudiobooksPage({super.key});

  @override
  State<AudiobooksPage> createState() => _AudiobooksPageState();
}

class _AudiobooksPageState extends State<AudiobooksPage> {
  List<dynamic> _allAudiobooks = []; // Stores everything from server
  List<dynamic> _filteredAudiobooks = []; // Stores search results
  bool _isLoading = true;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _fetchAudiobooks();
    // Listen to typing to filter instantly
    _searchController.addListener(_filterBooks);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // Filter the list based on search text
  void _filterBooks() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      _filteredAudiobooks = _allAudiobooks.where((book) {
        final title = (book['title'] ?? "").toLowerCase();
        final author = (book['author'] ?? "").toLowerCase();
        return title.contains(query) || author.contains(query);
      }).toList();
    });
  }

  Future<void> _fetchAudiobooks() async {
    final url = Uri.parse("https://dxflix.com/get_audiobooks.php");

    try {
      final response = await http.get(url);

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);

        if (mounted) {
          setState(() {
            _allAudiobooks = data;
            _filteredAudiobooks = data; // Show all initially
            _isLoading = false;
          });
        }
      } else {
        throw Exception("Failed to load audiobooks");
      }
    } catch (e) {
      debugPrint("Error fetching audiobooks: $e");
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _checkLoginAndProceed(VoidCallback onSuccess) async {
    final userData = await UserData.getUser();
    bool isGuest = userData['name'] == "Guest" || userData['name'] == null;

    if (isGuest) {
      if (mounted) {
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            backgroundColor: Colors.grey[900],
            title: const Text(
              "Sign In Required",
              style: TextStyle(color: Colors.white),
            ),
            content: const Text(
              "You must be signed in to listen.",
              style: TextStyle(color: Colors.grey),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text(
                  "Cancel",
                  style: TextStyle(color: Colors.white),
                ),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.purple),
                onPressed: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const LoginPage()),
                  );
                },
                child: const Text(
                  "Sign In",
                  style: TextStyle(color: Colors.white),
                ),
              ),
            ],
          ),
        );
      }
    } else {
      onSuccess();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text("Audiobooks", style: TextStyle(color: Colors.white)),
        backgroundColor: Colors.transparent,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Column(
        children: [
          // --- 1. SEARCH BAR ---
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              controller: _searchController,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: "Search titles or authors...",
                hintStyle: TextStyle(color: Colors.grey[600]),
                prefixIcon: Icon(Icons.search, color: Colors.grey[600]),
                filled: true,
                fillColor: Colors.grey[900],
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(30),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(
                  vertical: 0,
                  horizontal: 20,
                ),
              ),
            ),
          ),

          // --- 2. THE LIST ---
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(color: Colors.purple),
                  )
                : _filteredAudiobooks.isEmpty
                ? Center(
                    child: Text(
                      _allAudiobooks.isEmpty
                          ? "No audiobooks found."
                          : "No matches found.",
                      style: const TextStyle(color: Colors.grey),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: _filteredAudiobooks.length,
                    itemBuilder: (context, index) {
                      final book = _filteredAudiobooks[index];
                      return _buildAudiobookCard(book);
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildAudiobookCard(Map<String, dynamic> book) {
    return GestureDetector(
      onTap: () {
        _checkLoginAndProceed(() {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => AudioDetailPage(book: book),
            ),
          );
        });
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.grey[900],
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            // Cover Image
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                image: DecorationImage(
                  image: NetworkImage(
                    book['image'] ?? "https://via.placeholder.com/150",
                  ),
                  fit: BoxFit.cover,
                ),
              ),
            ),
            const SizedBox(width: 16),

            // Text Info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    book['title'] ?? "Unknown Title",
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 5),
                  Text(
                    book['author'] ?? "Unknown Author",
                    style: const TextStyle(color: Colors.grey, fontSize: 14),
                  ),
                  const SizedBox(height: 5),
                  const Row(
                    children: [
                      Icon(Icons.headphones, color: Colors.purple, size: 14),
                      SizedBox(width: 5),
                      Text(
                        "Listen Now",
                        style: TextStyle(color: Colors.purple, fontSize: 12),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Play Icon
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                // Fixed: Deprecated opacity
                color: Colors.purple.withValues(alpha: 0.2),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.play_arrow, color: Colors.purple),
            ),
          ],
        ),
      ),
    );
  }
}
