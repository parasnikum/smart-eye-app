import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  static Database? _database;

  factory DatabaseHelper() => _instance;
  DatabaseHelper._internal();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    String path = join(await getDatabasesPath(), 'user_records.db');
    return await openDatabase(
      path,
      version: 2, // Upgraded version to 2
      onCreate: (db, version) async {
        // Table for your existing users
        await db.execute(
          'CREATE TABLE users(id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT, image_path TEXT, date_registered TEXT)',
        );
        // NEW: Table for Emergency Contacts
        await db.execute(
          'CREATE TABLE contacts(id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT, email TEXT, phone TEXT)',
        );
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          // If the user already has the app, add the contacts table without deleting users
          await db.execute(
            'CREATE TABLE contacts(id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT, email TEXT, phone TEXT)',
          );
        }
      },
    );
  }

  // --- EXISTING USER METHODS ---
  Future<String?> getLastRegisteredUser() async {
    Database db = await database;
    List<Map<String, dynamic>> results =
        await db.query('users', orderBy: 'id DESC', limit: 1);
    return results.isNotEmpty ? results.first['name'] as String? : null;
  }

  Future<int> insertUser(String name, String imagePath) async {
    Database db = await database;
    return await db.insert('users', {
      'name': name,
      'image_path': imagePath,
      'date_registered': DateTime.now().toIso8601String(),
    });
  }

  Future<List<Map<String, dynamic>>> getUsers() async {
    Database db = await database;
    return await db.query('users', orderBy: 'id DESC');
  }

  // --- NEW EMERGENCY CONTACT METHODS ---
  Future<int> insertContact(String name, String email, String phone) async {
    Database db = await database;
    return await db.insert('contacts', {
      'name': name,
      'email': email,
      'phone': phone,
    });
  }

  Future<List<Map<String, dynamic>>> getContacts() async {
    Database db = await database;
    return await db.query('contacts', orderBy: 'id ASC');
  }

  Future<int> updateContact(
      int id, String name, String email, String phone) async {
    Database db = await database;
    return await db.update(
      'contacts',
      {'name': name, 'email': email, 'phone': phone},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> deleteContact(int id) async {
    Database db = await database;
    return await db.delete('contacts', where: 'id = ?', whereArgs: [id]);
  }

  Future<int> deleteUser(int id) async {
    Database db = await database;
    return await db.delete(
      'users',
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}
