import 'dart:convert';

class JwtPayloadReader {
  static Map<String, dynamic>? decode(String token) {
    try {
      final parts = token.split('.');
      if (parts.length != 3) return null;

      final payloadSegment = base64Url.normalize(parts[1]);
      final decodedBytes = base64Url.decode(payloadSegment);
      final decodedString = utf8.decode(decodedBytes);
      return jsonDecode(decodedString) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }
}