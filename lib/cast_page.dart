import 'package:flutter/material.dart';
import 'package:cast/cast.dart';

class CastPage extends StatefulWidget {
  const CastPage({super.key});

  @override
  State<CastPage> createState() => _CastPageState();
}

class _CastPageState extends State<CastPage> {
  List<CastDevice> _devices = [];
  bool _isSearching = true;

  @override
  void initState() {
    super.initState();
    _startSearch();
  }

  Future<void> _startSearch() async {
    setState(() {
      _devices = [];
      _isSearching = true;
    });

    try {
      final discoveryService = CastDiscoveryService();

      // FIX: We use 'await' because search() returns a List, not a Stream.
      final List<CastDevice> devices = await discoveryService.search();

      if (mounted) {
        setState(() {
          _devices = devices;
          _isSearching = false;
        });
      }
    } catch (e) {
      debugPrint("Error searching: $e");
      if (mounted) setState(() => _isSearching = false);
    }
  }

  void _connectToDevice(CastDevice device) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text("Connecting to ${device.name}...")));
    // Connection logic placeholder
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text(
          "Select Device",
          style: TextStyle(color: Colors.white),
        ),
        backgroundColor: Colors.transparent,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          if (_isSearching)
            const Center(
              child: Padding(
                padding: EdgeInsets.only(right: 16.0),
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    color: Colors.red,
                    strokeWidth: 2,
                  ),
                ),
              ),
            ),
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: _startSearch, // Allow manual refresh
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            color: Colors.grey[900],
            width: double.infinity,
            child: const Text(
              "Ensure Phone and TV are on the same Wi-Fi.",
              style: TextStyle(color: Colors.grey),
            ),
          ),
          Expanded(
            child: _devices.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.cast_connected,
                          size: 80,
                          color: Colors.grey[800],
                        ),
                        const SizedBox(height: 20),
                        Text(
                          _isSearching ? "Searching..." : "No devices found",
                          style: const TextStyle(color: Colors.grey),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    itemCount: _devices.length,
                    itemBuilder: (context, index) {
                      final device = _devices[index];
                      return Container(
                        margin: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.grey[900],
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.grey[800]!),
                        ),
                        child: ListTile(
                          leading: const Icon(Icons.tv, color: Colors.white),
                          title: Text(
                            device.name,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          subtitle: Text(
                            "${device.host}:${device.port}",
                            style: const TextStyle(
                              color: Colors.grey,
                              fontSize: 12,
                            ),
                          ),
                          onTap: () => _connectToDevice(device),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
