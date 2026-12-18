import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:http/http.dart' as http;

import 'local_database.dart';

import '../config/api_config.dart';
import '../models/user.dart';
import '../models/book.dart';
import '../models/loan.dart';

class ApiException implements Exception {
  final String message;
  final int statusCode;
  final Map<String, dynamic>? errors;

  ApiException({required this.message, required this.statusCode, this.errors});

  @override
  String toString() => message;
}

class ApiService {
  static const String tokenKey = 'auth_token';

  String get baseUrl => ApiConfig.baseUrl;

  // ==========================================
  // TOKEN MANAGEMENT
  // ==========================================

  Future<void> saveToken(String token) async {
    final old=await LocalDatabase.instance.getSession();
    await LocalDatabase.instance.saveSession(token, old?['user_json'] as String?);
  }

  Future<String?> getToken() async {
    final session=await LocalDatabase.instance.getSession();
    return session?['token'] as String?;
  }

  Future<void> removeToken() async {
    await LocalDatabase.instance.clearSession();
  }

  // ==========================================
  // HTTP HEADERS
  // ==========================================

  Future<Map<String, String>> getHeaders({bool authenticated = false}) async {
    final headers = <String, String>{'Accept': 'application/json'};

    if (authenticated) {
      final token = await getToken();

      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }
    }

    return headers;
  }

  // ==========================================
  // RESPONSE HANDLER
  // ==========================================

  dynamic handleResponse(http.Response response) {
    dynamic body;

    try {
      body = jsonDecode(utf8.decode(response.bodyBytes));
    } catch (_) {
      body = null;
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return body;
    }

    String message = 'Terjadi kesalahan pada server.';
    Map<String, dynamic>? errors;

    if (body is Map<String, dynamic>) {
      message = body['message']?.toString() ?? message;

      if (body['errors'] is Map) {
        errors = Map<String, dynamic>.from(body['errors']);
      }
    }

    switch (response.statusCode) {
      case 401:
        message = 'Sesi berakhir atau belum login.';
        break;

      case 403:
        message = body is Map<String, dynamic>
            ? body['message']?.toString() ?? 'Anda tidak memiliki akses.'
            : 'Anda tidak memiliki akses.';
        break;

      case 404:
        message = body is Map<String, dynamic>
            ? body['message']?.toString() ?? 'Data tidak ditemukan.'
            : 'Data tidak ditemukan.';
        break;

      case 409:
        message = body is Map<String, dynamic>
            ? body['message']?.toString() ?? 'Terjadi konflik data.'
            : 'Terjadi konflik data.';
        break;

      case 422:
        if (errors != null && errors.isNotEmpty) {
          final firstError = errors.values.first;

          if (firstError is List && firstError.isNotEmpty) {
            message = firstError.first.toString();
          }
        }
        break;
    }

    throw ApiException(
      message: message,
      statusCode: response.statusCode,
      errors: errors,
    );
  }

  // ==========================================
  // AUTHENTICATION
  // ==========================================

  Future<User> login({required String email, required String password}) async {
    final response = await http.post(
      Uri.parse('$baseUrl/login'),
      headers: await getHeaders(),
      body: {'email': email, 'password': password},
    );

    final data = handleResponse(response);

    final user=User.fromJson(data['user']);
    await LocalDatabase.instance.saveSession(data['token'],jsonEncode(user.toMap()));
    return user;
  }

  Future<User> register({
    required String name,
    required String email,
    required String password,
    required String passwordConfirmation,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/register'),
      headers: await getHeaders(),
      body: {
        'name': name,
        'email': email,
        'password': password,
        'password_confirmation': passwordConfirmation,
      },
    );

    final data = handleResponse(response);

    final user=User.fromJson(data['user']);
    await LocalDatabase.instance.saveSession(data['token'],jsonEncode(user.toMap()));
    return user;
  }

  Future<void> logout() async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/logout'),
        headers: await getHeaders(authenticated: true),
      );

      handleResponse(response);
    } finally {
      await removeToken();
    }
  }

  // ==========================================
  // BOOK MANAGEMENT
  // ==========================================

  // Get all books
  Future<List<Book>> getBooks() async {
    final response = await http.get(
      Uri.parse('$baseUrl/books'),
      headers: await getHeaders(),
    );

    final data = handleResponse(response);

    final books=(data['data'] as List).map((item) => Book.fromJson(Map<String,dynamic>.from(item))).toList();
    await LocalDatabase.instance.cacheBooks(books.map((b)=>b.toMap()).toList());
    await LocalDatabase.instance.setSetting('last_sync',DateTime.now().toIso8601String());
    return books;
  }

  // Get book detail
  Future<Book> getBookDetail(int id) async {
    final response = await http.get(
      Uri.parse('$baseUrl/books/$id'),
      headers: await getHeaders(),
    );

    final data = handleResponse(response);

    return Book.fromJson(data['data']);
  }

  // Create book
  Future<Book> createBook({
    required String judul,
    required String penulis,
    required String penerbit,
    required int tahunTerbit,
    required int stok,
    PlatformFile? cover,
  }) async {
    final request = http.MultipartRequest('POST', Uri.parse('$baseUrl/books'));

    request.headers.addAll(await getHeaders(authenticated: true));

    request.fields.addAll({
      'judul': judul,
      'penulis': penulis,
      'penerbit': penerbit,
      'tahun_terbit': tahunTerbit.toString(),
      'stok': stok.toString(),
    });

    if (cover != null) {
      final fileSize = await cover.length();

      if (fileSize == null) {
        throw ApiException(
          message: 'Ukuran file tidak dapat dibaca.',
          statusCode: 422,
        );
      }

      if (fileSize > 2 * 1024 * 1024) {
        throw ApiException(
          message: 'Ukuran cover maksimal 2 MB.',
          statusCode: 422,
        );
      }

      final fileBytes = await cover.readAsBytes();

      request.files.add(
        http.MultipartFile.fromBytes('cover', fileBytes, filename: cover.name),
      );
    }

    final streamedResponse = await request.send();

    final response = await http.Response.fromStream(streamedResponse);

    final data = handleResponse(response);

    return Book.fromJson(data['data']);
  }

  // Update book
  Future<Book> updateBook({
    required int id,
    String? judul,
    String? penulis,
    String? penerbit,
    int? tahunTerbit,
    int? stok,
    PlatformFile? cover,
  }) async {
    final request = http.MultipartRequest(
      'POST',
      Uri.parse('$baseUrl/books/$id'),
    );

    request.headers.addAll(await getHeaders(authenticated: true));

    request.fields['_method'] = 'PATCH';

    if (judul != null) {
      request.fields['judul'] = judul;
    }

    if (penulis != null) {
      request.fields['penulis'] = penulis;
    }

    if (penerbit != null) {
      request.fields['penerbit'] = penerbit;
    }

    if (tahunTerbit != null) {
      request.fields['tahun_terbit'] = tahunTerbit.toString();
    }

    if (stok != null) {
      request.fields['stok'] = stok.toString();
    }

    if (cover != null) {
      final fileSize = await cover.length();

      if (fileSize == null) {
        throw ApiException(
          message: 'Ukuran file tidak dapat dibaca.',
          statusCode: 422,
        );
      }

      if (fileSize > 2 * 1024 * 1024) {
        throw ApiException(
          message: 'Ukuran cover maksimal 2 MB.',
          statusCode: 422,
        );
      }

      final fileBytes = await cover.readAsBytes();

      request.files.add(
        http.MultipartFile.fromBytes('cover', fileBytes, filename: cover.name),
      );
    }

    final streamedResponse = await request.send();

    final response = await http.Response.fromStream(streamedResponse);

    final data = handleResponse(response);

    return Book.fromJson(data['data']);
  }

  // Delete book
  Future<void> deleteBook(int id) async {
    final response = await http.delete(
      Uri.parse('$baseUrl/books/$id'),
      headers: await getHeaders(authenticated: true),
    );

    handleResponse(response);
  }

  // Get cover URL
  String getCoverUrl(int id) {
    return '$baseUrl/books/$id/cover';
  }

  // ==========================================
  // LOAN MANAGEMENT
  // ==========================================

  // Get all loans belonging to logged-in user
  Future<List<Loan>> getLoans() async {
    final response = await http.get(
      Uri.parse('$baseUrl/loans'),
      headers: await getHeaders(authenticated: true),
    );

    final data = handleResponse(response);

    final loans=(data['data'] as List).map((item) => Loan.fromJson(Map<String,dynamic>.from(item))).toList();
    await LocalDatabase.instance.cacheLoans(loans.map((l)=>l.toMap()).toList());
    await LocalDatabase.instance.setSetting('last_sync',DateTime.now().toIso8601String());
    return loans;
  }

  // Get loan detail
  Future<Loan> getLoanDetail(int id) async {
    final response = await http.get(
      Uri.parse('$baseUrl/loans/$id'),
      headers: await getHeaders(authenticated: true),
    );

    final data = handleResponse(response);

    return Loan.fromJson(data['data']);
  }

  // Create loan
  Future<Loan> createLoan({
    required int bookId,
    required String tanggalPinjam,
    String? tanggalKembali,
    String status = 'Dipinjam',
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/loans'),
      headers: await getHeaders(authenticated: true),
      body: {
        'book_id': bookId.toString(),
        'tanggal_pinjam': tanggalPinjam,
        if (tanggalKembali != null) 'tanggal_kembali': tanggalKembali,
        'status': status,
      },
    );

    final data = handleResponse(response);

    return Loan.fromJson(data['data']);
  }

  // Update loan
  Future<Loan> updateLoan({
    required int id,
    String? tanggalPinjam,
    String? tanggalKembali,
    String? status,
  }) async {
    final response = await http.put(
      Uri.parse('$baseUrl/loans/$id'),
      headers: await getHeaders(authenticated: true),
      body: {
        if (tanggalPinjam != null) 'tanggal_pinjam': tanggalPinjam,
        if (tanggalKembali != null) 'tanggal_kembali': tanggalKembali,
        if (status != null) 'status': status,
      },
    );

    final data = handleResponse(response);

    return Loan.fromJson(data['data']);
  }

  // Delete loan
  Future<void> deleteLoan(int id) async {
    final response = await http.delete(
      Uri.parse('$baseUrl/loans/$id'),
      headers: await getHeaders(authenticated: true),
    );

    handleResponse(response);
  }
}
