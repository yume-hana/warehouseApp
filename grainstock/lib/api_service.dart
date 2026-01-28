import 'dart:convert';
import 'package:http/http.dart' as http;

class ApiService {
  // Use 'http://10.0.2.2/warehouseApp/serverfarmer' for Android Emulator
  // Use 'http://localhost/warehouseApp/serverfarmer' for Windows/Web or iOS Simulator
  static const String baseUrl = 'http://localhost:8080/warehouseApp/serverfarmer';

  static Future<Map<String, dynamic>> signUp({
    required String email,
    required String password,
    required String role,
    String? firstName,
    String? lastName,
    String? farmerCard,
    String? rcNumber,
  }) async {
    final url = Uri.parse('$baseUrl/signup.php');
    
    final Map<String, dynamic> body = {
      'email': email,
      'password': password,
      'role': role,
    };

    if (role == 'FARMER') {
      body['firstName'] = firstName;
      body['lastName'] = lastName;
      body['farmerCard'] = farmerCard;
    } else if (role == 'ADMIN_WAREHOUSE') {
      body['rc_number'] = rcNumber;
    }

    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(body),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        return {'state': 'fail', 'message': 'Server error: ${response.statusCode}'};
      }
    } catch (e) {
      return {'state': 'fail', 'message': 'Connection error: $e'};
    }
  }

  static Future<Map<String, dynamic>> signIn(String email, String password) async {
    final url = Uri.parse('$baseUrl/signin.php');
    
    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'email': email,
          'password': password,
        }),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        return {'state': 'fail', 'message': 'Server error: ${response.statusCode}'};
      }
    } catch (e) {
      return {'state': 'fail', 'message': 'Connection error: $e'};
    }
  }
  static Future<List<String>> getGrainTypes() async {
    final url = Uri.parse('$baseUrl/get_grain_types.php');
    try {
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['state'] == 'success') {
          return List<String>.from(data['data']);
        }
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  static Future<List<Map<String, dynamic>>> searchWarehouses(String grainType, double quantity) async {
    final url = Uri.parse('$baseUrl/search_warehouses.php');
    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'grainType': grainType,
          'quantity': quantity,
        }),
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['state'] == 'success') {
          return List<Map<String, dynamic>>.from(data['data']);
        }
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  static Future<Map<String, dynamic>> createAppointment({
    required String grainType,
    required double quantity,
    required int idFarmer,
    String? idWarehouse,
  }) async {
    final url = Uri.parse('$baseUrl/appointment_insert.php');
    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'grainType': grainType,
          'quantity': quantity,
          'idFarmer': idFarmer,
          if (idWarehouse != null) 'idWarehouse': idWarehouse,
        }),
      );
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        return {'state': 'fail', 'message': 'Server error: ${response.statusCode}'};
      }
    } catch (e) {
      return {'state': 'fail', 'message': 'Connection error: $e'};
    }
  }

  static Future<Map<String, dynamic>> cancelAppointment(int idAppointment) async {
    final url = Uri.parse('$baseUrl/appointment_delete.php');
    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'idAppointment': idAppointment}),
      );
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        return {'state': 'fail', 'message': 'Server error: ${response.statusCode}'};
      }
    } catch (e) {
      return {'state': 'fail', 'message': 'Connection error: $e'};
    }
  }

  static Future<List<Map<String, dynamic>>> getFarmerAppointments(int idFarmer) async {
    final url = Uri.parse('$baseUrl/appointment_select_farmer.php');
    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'idFarmer': idFarmer}),
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['state'] == 'success') {
          return List<Map<String, dynamic>>.from(data['data']);
        }
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  // --- Admin Methods ---

  static Future<List<Map<String, dynamic>>> getAllUsers() async {
    final url = Uri.parse('$baseUrl/getUsers.php'); 
    try {
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['state'] == 'success') {
          return List<Map<String, dynamic>>.from(data['data']);
        }
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  static Future<Map<String, dynamic>> createWarehouse({
    required String name,
    required String location,
    required String capacity,
  }) async {
    final url = Uri.parse('$baseUrl/warehouse_insert.php'); // Assuming this endpoint
    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'name': name,
          'location': location,
          'capacity': capacity,
        }),
      );
      return jsonDecode(response.body);
    } catch (e) {
      return {'state': 'fail', 'message': 'Connection error: $e'};
    }
  }

  static Future<Map<String, dynamic>> approveUser(int idUser) async {
    final url = Uri.parse('$baseUrl/approve.php');
    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'idUser': idUser}),
      );
      return jsonDecode(response.body);
    } catch (e) {
      return {'state': 'fail', 'message': 'Connection error: $e'};
    }
  }

  static Future<Map<String, dynamic>> updateAppointmentStatus(int idAppointment, String status) async {
    final url = Uri.parse('$baseUrl/update_appointment_status.php');
    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'idAppointment': idAppointment,
          'status': status,
        }),
      );
      return jsonDecode(response.body);
    } catch (e) {
      return {'state': 'fail', 'message': 'Connection error: $e'};
    }
  }

  static Future<Map<String, dynamic>> submitReAccessRequest({
    required int idUser,
    required String reason,
    required List<int> fileBytes,
    required String fileName,
  }) async {
    final url = Uri.parse('$baseUrl/submit_re_access.php');
    
    print('=== API Service Debug ===');
    print('URL: $url');
    print('idUser: $idUser');
    print('reason: $reason');
    print('fileName: $fileName');
    print('fileBytes length: ${fileBytes.length}');
    
    try {
      var request = http.MultipartRequest('POST', url);
      request.fields['idUser'] = idUser.toString();
      request.fields['reason'] = reason;
      
      // Add file from bytes (works on both web and mobile)
      print('Adding file from bytes: $fileName');
      request.files.add(http.MultipartFile.fromBytes(
        'justification',
        fileBytes,
        filename: fileName,
      ));

      print('Sending request...');
      var streamedResponse = await request.send();
      print('Response status code: ${streamedResponse.statusCode}');
      
      var response = await http.Response.fromStream(streamedResponse);
      print('Response body: ${response.body}');
      
      if (response.statusCode == 200) {
        try {
          return jsonDecode(response.body);
        } catch (e) {
          print('JSON decode error: $e');
          return {'state': 'fail', 'message': 'Invalid server response: ${response.body}'};
        }
      } else {
        return {'state': 'fail', 'message': 'Server error: ${response.statusCode}'};
      }
    } catch (e, stackTrace) {
      print('Connection error: $e');
      print('Stack trace: $stackTrace');
      return {'state': 'fail', 'message': 'Connection error: $e'};
    }
  }

  // Re-access Management APIs
  static Future<List<Map<String, dynamic>>> getReAccessRequests() async {
    final url = Uri.parse('$baseUrl/get_re_access_requests.php');
    try {
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['state'] == 'success') {
          return List<Map<String, dynamic>>.from(data['data']);
        }
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  static Future<Map<String, dynamic>> updateReAccessStatus(int idRequest, String status) async {
    final url = Uri.parse('$baseUrl/update_re_access_status.php');
    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'idRequest': idRequest,
          'status': status,
        }),
      );
      return jsonDecode(response.body);
    } catch (e) {
      return {'state': 'fail', 'message': 'Connection error: $e'};
    }
  }
}
