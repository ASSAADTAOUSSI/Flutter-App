import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import '../models/user.dart';

class AuthService extends ChangeNotifier {
  static final AuthService _instance = AuthService._internal();
  factory AuthService() => _instance;
  AuthService._internal();

  Database? _database;
  User? _currentUser;

  User? get currentUser => _currentUser;
  bool get isAuthenticated => _currentUser != null;

  // Initialiser la base de données
  Future<void> initDatabase() async {
    if (_database != null) return;

    final databasesPath = await getDatabasesPath();
    final path = join(databasesPath, 'revision_planner.db');

    _database = await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        // Créer la table des utilisateurs
        await db.execute('''
          CREATE TABLE users (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            username TEXT NOT NULL UNIQUE,
            email TEXT NOT NULL UNIQUE,
            password_hash TEXT NOT NULL,
            created_at TEXT NOT NULL
          )
        ''');
      },
    );
  }

  // Hash un mot de passe avec SHA-256
  String _hashPassword(String password) {
    final bytes = utf8.encode(password);
    final digest = sha256.convert(bytes);
    return digest.toString();
  }

  // Vérifier si un utilisateur existe déjà
  Future<bool> userExists(String username, String email) async {
    await initDatabase();
    final result = await _database!.query(
      'users',
      where: 'username = ? OR email = ?',
      whereArgs: [username, email],
    );
    return result.isNotEmpty;
  }

  // Inscription d'un nouvel utilisateur
  Future<User?> register(String username, String email, String password) async {
    await initDatabase();

    // Vérifier si l'utilisateur existe déjà
    if (await userExists(username, email)) {
      throw Exception('Un utilisateur avec ce nom ou cet email existe déjà');
    }

    // Valider les données
    if (username.isEmpty || email.isEmpty || password.isEmpty) {
      throw Exception('Tous les champs sont requis');
    }

    if (password.length < 6) {
      throw Exception('Le mot de passe doit contenir au moins 6 caractères');
    }

    // Hash du mot de passe
    final passwordHash = _hashPassword(password);

    // Insérer l'utilisateur dans la base de données
    final id = await _database!.insert(
      'users',
      {
        'username': username,
        'email': email,
        'password_hash': passwordHash,
        'created_at': DateTime.now().toIso8601String(),
      },
    );

    // Récupérer l'utilisateur créé
    final result = await _database!.query(
      'users',
      where: 'id = ?',
      whereArgs: [id],
    );

    if (result.isEmpty) {
      throw Exception('Erreur lors de la création de l\'utilisateur');
    }

    _currentUser = User.fromMap(result.first);
    notifyListeners();
    return _currentUser;
  }

  // Connexion d'un utilisateur
  Future<User?> login(String usernameOrEmail, String password) async {
    await initDatabase();

    // Hash du mot de passe
    final passwordHash = _hashPassword(password);

    // Chercher l'utilisateur par username ou email
    final result = await _database!.query(
      'users',
      where: '(username = ? OR email = ?) AND password_hash = ?',
      whereArgs: [usernameOrEmail, usernameOrEmail, passwordHash],
    );

    if (result.isEmpty) {
      throw Exception('Nom d\'utilisateur/email ou mot de passe incorrect');
    }

    _currentUser = User.fromMap(result.first);
    notifyListeners();
    return _currentUser;
  }

  // Déconnexion
  Future<void> logout() async {
    _currentUser = null;
    notifyListeners();
  }

  // Fermer la base de données
  Future<void> closeDatabase() async {
    if (_database != null) {
      await _database!.close();
      _database = null;
    }
  }
}

