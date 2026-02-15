import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

class DialogflowClient {
  // On Android emulator, localhost of your PC is 10.0.2.2
  // You can swap this for a real HTTPS URL in production.
  static const String _baseUrl = 'http://10.213.228.35:8080';

  Future<String> send(
      String text, {
        required String userId,
      }) async {
    if (text.trim().isEmpty) {
      return 'Please enter a message.';
    }

    try {
      final uri = Uri.parse('$_baseUrl/ask-bot');

      final resp = await http
          .post(
        uri,
        headers: const {
          HttpHeaders.contentTypeHeader: 'application/json',
        },
        body: jsonEncode({
          'text': text,
          'userId': userId, // 👈 this is what your backend will use
        }),
      )
          .timeout(const Duration(seconds: 15));

      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body) as Map<String, dynamic>;
        final answer = data['answer'] as String?;
        return answer == null || answer.isEmpty
            ? 'No answer from bot.'
            : answer;
      } else {
        return 'Server error (${resp.statusCode}).';
      }
    } on SocketException {
      return 'Cannot reach the server. Check your internet connection.';
    } on FormatException {
      return 'Invalid response from server.';
    } on HttpException catch (e) {
      return 'HTTP error: ${e.message}';
    } on TimeoutException {
      return 'The request timed out. Please try again.';
    } catch (_) {
      return 'Unexpected error occurred.';
    }
  }
}
