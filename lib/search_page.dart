import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'video_detail_page.dart'; // Import this so we can open the movie

class SearchPage extends StatefulWidget {
  const SearchPage({super.key});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  // We store the full list here
  List<dynamic> _allMovies = [];
  // We store the filtered results here
  List<dynamic> _searchResults = [];
  bool _isLoading = true;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadAllMovies();
  }

  // 1. FETCH ALL MOVIES FROM DATABASE
  Future<void> _loadAllMovies() async {
    final url = Uri.parse("https://dxflix.com/get_movies.php");
    try {
      final response = await http.get(url);
      if (response.statusCode == 200) {
        setState(() {
          _allMovies = json.decode(response.body);
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint("Error loading movies for search: $e");
      setState(() {
        _isLoading = false;
      });
    }
  }

  // 2. FILTER THE LIST AS YOU TYPE
  void _runSearch(String query) {
    if (query.isEmpty) {
      setState(() => _searchResults = []);
      return;
    }

    setState(() {
      _searchResults = _allMovies.where((movie) {
        final title = movie['title'].toString().toLowerCase();
        final searchLower = query.toLowerCase();
        return title.contains(searchLower);
      }).toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.grey[900],
        iconTheme: const IconThemeData(color: Colors.white),
        title: TextField(
          controller: _searchController,
          autofocus: true, // Keyboard pops up automatically
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(
            hintText: "Search title...",
            hintStyle: TextStyle(color: Colors.grey),
            border: InputBorder.none,
          ),
          onChanged: _runSearch,
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Colors.red))
          : _searchResults.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.search, size: 80, color: Colors.grey[800]),
                      const SizedBox(height: 20),
                      Text(
                        _searchController.text.isEmpty 
                            ? "Search for your favorite movies" 
                            : "No movies found", 
                        style: const TextStyle(color: Colors.grey),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  itemCount: _searchResults.length,
                  itemBuilder: (context, index) {
                    final movie = _searchResults[index];
                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      leading: Container(
                        width: 50,
                        height: 80,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(5),
                          image: DecorationImage(
                            image: NetworkImage(movie['image'] ?? ""),
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                      title: Text(
                        movie['title'], 
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)
                      ),
                      subtitle: Text(
                        movie['year'] ?? "2025", 
                        style: const TextStyle(color: Colors.grey)
                      ),
                      onTap: () {
                        // Open the Video Player Page
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => VideoDetailPage(movie: movie),
                          ),
                        );
                      },
                    );
                  },
                ),
    );
  }
}