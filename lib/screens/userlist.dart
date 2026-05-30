import 'dart:io';
import 'package:flutter/material.dart';
import 'helper/database_helper.dart';

class UserListScreen extends StatefulWidget {
  const UserListScreen({super.key});

  @override
  State<UserListScreen> createState() => _UserListScreenState();
}

class _UserListScreenState extends State<UserListScreen> {
  List<Map<String, dynamic>> _users = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _refreshUserList();
  }

  Future<void> _refreshUserList() async {
    setState(() => _isLoading = true);
    try {
      // Adding a timeout ensures it won't spin forever if the DB is locked
      final data = await DatabaseHelper().getUsers().timeout(
            const Duration(seconds: 5),
            onTimeout: () => throw Exception("Database Timeout"),
          );

      setState(() {
        _users = data;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint("Database Error: $e");
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text("Error loading users: $e"),
            backgroundColor: Colors.red),
      );
    }
  }

  Future<void> _deleteUser(int id, String name) async {
    await DatabaseHelper().deleteUser(id);
    _refreshUserList();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
          content: Text("Deleted record for $name"),
          backgroundColor: Colors.redAccent),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      appBar: AppBar(
        title: const Text("Registered Identities",
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.indigoAccent),
            onPressed: _refreshUserList,
          )
        ],
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: Colors.indigoAccent))
          : _users.isEmpty
              ? _buildEmptyState()
              : ListView.builder(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                  itemCount: _users.length,
                  itemBuilder: (context, index) {
                    final user = _users[index];
                    return _buildUserCard(user);
                  },
                ),
    );
  }

  Widget _buildUserCard(Map<String, dynamic> user) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: const Color(0xFF1E1E1E),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withOpacity(0.05)),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // --- USER IMAGE SECTION ---
              Container(
                width: 100,
                decoration: BoxDecoration(
                  color: Colors.indigoAccent.withOpacity(0.1),
                ),
                child: user['image_path'] != null &&
                        File(user['image_path'] as String)
                            .existsSync() // Added 'as String'
                    ? Image.file(
                        File(user['image_path'] as String), // Added 'as String'
                        fit: BoxFit.cover,
                      )
                    : const Icon(Icons.person, size: 40, color: Colors.white24),
              ),

              // --- USER INFO SECTION ---
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        (user['name'] as String?) ??
                            'Unknown', // Explicitly cast to String?
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(Icons.calendar_today,
                              size: 12, color: Colors.white38),
                          const SizedBox(width: 6),
                          Text(
                            user['date_registered'].toString().split('T')[0],
                            style: const TextStyle(
                                color: Colors.white38, fontSize: 12),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        "STATUS: VERIFIED",
                        style: TextStyle(
                            color: Colors.greenAccent,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1),
                      ),
                    ],
                  ),
                ),
              ),

              // --- ACTIONS ---
              IconButton(
                icon: const Icon(Icons.delete_outline,
                    color: Colors.redAccent, size: 20),
                onPressed: () => _showDeleteDialog(
                  user['id'] as int, // Explicitly cast to int
                  user['name'] as String, // Explicitly cast to String
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.fingerprint_rounded,
              size: 80, color: Colors.indigoAccent.withOpacity(0.2)),
          const SizedBox(height: 20),
          const Text("No Identities Logged",
              style: TextStyle(color: Colors.white38, fontSize: 16)),
        ],
      ),
    );
  }

// Ensure the ID is int and Name is String
  void _showDeleteDialog(int id, String name) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E1E),
        title:
            const Text("Delete Record", style: TextStyle(color: Colors.white)),
        content: Text("Are you sure you want to remove $name?",
            style: const TextStyle(color: Colors.white70)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("CANCEL")),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _deleteUser(id, name); // id is already int, name is String
            },
            child:
                const Text("DELETE", style: TextStyle(color: Colors.redAccent)),
          ),
        ],
      ),
    );
  }
}
