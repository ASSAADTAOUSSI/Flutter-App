// lib/services/api_service.dart

import 'package:http/http.dart' as http;
import 'dart:convert';

class ApiService {

  static const String _baseUrl = 'https://jsonplaceholder.typicode.com';

  Future<List<Map<String, dynamic>>> fetchSampleApiData() async {
    final uri = Uri.parse('$_baseUrl/todos');

    try {
      final response = await http.get(uri);

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        return data.cast<Map<String, dynamic>>();
      } else {
        throw Exception('Erreur de serveur: statut ${response.statusCode}');
      }
    } catch (e) {
      print('Erreur réseau lors de la récupération des données: $e');
      // Nous lançons une nouvelle exception pour la gestion des erreurs dans le Manager
      throw Exception('Impossible de se connecter au serveur.');
    }
  }
}