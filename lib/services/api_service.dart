import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/location_model.dart';

class ApiService {
  // Ganti dengan URL MockAPI milik kelas jika berbeda.
  static const String _baseUrl =
      'https://69089e042d902d0651b114ba.mockapi.io/api/v1/locations';

  Future<List<LocationModel>> getLocations() async {
    final response = await http.get(Uri.parse(_baseUrl));

    if (response.statusCode != 200) {
      throw Exception(
        'Gagal mengambil data kuliner (code ${response.statusCode}).',
      );
    }

    final List<dynamic> jsonList = json.decode(response.body) as List<dynamic>;
    return jsonList
        .map((json) => LocationModel.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  Future<bool> addLocation(LocationModel model) async {
    final response = await http.post(
      Uri.parse(_baseUrl),
      headers: {'Content-Type': 'application/json'},
      body: json.encode(model.toJson()),
    );

    return response.statusCode == 201;
  }
}
