import 'package:flutter/material.dart';
import 'helper/database_helper.dart';

class ManageContactsScreen extends StatefulWidget {
  const ManageContactsScreen({super.key});

  @override
  State<ManageContactsScreen> createState() => _ManageContactsScreenState();
}

class _ManageContactsScreenState extends State<ManageContactsScreen> {
  final DatabaseHelper _dbHelper = DatabaseHelper();
  List<Map<String, dynamic>> _contacts = [];

  @override
  void initState() {
    super.initState();
    _refreshContacts();
  }

  void _refreshContacts() async {
    final data = await _dbHelper.getContacts();
    setState(() => _contacts = data);
  }

  void _showForm(int? id) async {
    final nameController = TextEditingController();
    final emailController = TextEditingController();
    final phoneController = TextEditingController();

    if (id != null) {
      final existing = _contacts.firstWhere((c) => c['id'] == id);

      nameController.text = existing['name'] as String;
      emailController.text = existing['email'] as String;
      phoneController.text = existing['phone'] as String;
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => Padding(
        padding: EdgeInsets.only(
          top: 20,
          left: 20,
          right: 20,
          bottom: MediaQuery.of(context).viewInsets.bottom + 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(id == null ? "Add Contact" : "Edit Contact",
                style:
                    const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            TextField(
                controller: nameController,
                decoration: const InputDecoration(labelText: "Name")),
            TextField(
                controller: emailController,
                decoration: const InputDecoration(labelText: "Email"),
                keyboardType: TextInputType.emailAddress),
            TextField(
                controller: phoneController,
                decoration: const InputDecoration(labelText: "Phone"),
                keyboardType: TextInputType.phone),
            const SizedBox(height: 20),
            ElevatedButton(
              style:
                  ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
              onPressed: () async {
                if (id == null) {
                  await _dbHelper.insertContact(nameController.text,
                      emailController.text, phoneController.text);
                } else {
                  await _dbHelper.updateContact(id, nameController.text,
                      emailController.text, phoneController.text);
                }
                _refreshContacts();
                Navigator.pop(context);
              },
              child: Text(id == null ? "Save Contact" : "Update Contact",
                  style: const TextStyle(color: Colors.white)),
            )
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
          title: const Text("Manage SOS Contacts"),
          backgroundColor: Colors.redAccent),
      body: _contacts.isEmpty
          ? const Center(child: Text("No emergency contacts found."))
          : ListView.builder(
              itemCount: _contacts.length,
              itemBuilder: (context, index) => Card(
                margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                child: ListTile(
                  title: Text(_contacts[index]['name'] as String,
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text(
                      "${_contacts[index]['phone']}\n${_contacts[index]['email']}"),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // 1. Cast for Edit Button
                      IconButton(
                        icon: const Icon(Icons.edit, color: Colors.blue),
                        onPressed: () =>
                            _showForm(_contacts[index]['id'] as int),
                      ),
                      // 2. Cast for Delete Button
                      IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        onPressed: () async {
                          await _dbHelper
                              .deleteContact(_contacts[index]['id'] as int);
                          _refreshContacts();
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.redAccent,
        onPressed: () => _showForm(null),
        child: const Icon(Icons.add),
      ),
    );
  }
}
