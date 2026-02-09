import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:uuid/uuid.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class HmacService {
  static final HmacService _instance = HmacService._internal();

  factory HmacService() {
    return _instance;
  }

  HmacService._internal();

  static HmacService get instance => _instance;

  static const String _deviceIdKey = 'wisebite_device_id';
  static const String _deviceSecretKey = 'wisebite_device_secret';
  static const _secureStorage = FlutterSecureStorage();

  /// Get or create device ID
  Future<String> getDeviceId() async {
    String? deviceId = await _secureStorage.read(key: _deviceIdKey);
    
    if (deviceId == null) {
      deviceId = const Uuid().v4();
      await _secureStorage.write(key: _deviceIdKey, value: deviceId);
    }
    
    return deviceId;
  }

  /// Get or create device secret (base64 encoded random bytes)
  Future<String> getDeviceSecret() async {
    String? secret = await _secureStorage.read(key: _deviceSecretKey);
    
    if (secret == null) {
      // Generate 32 random bytes and encode as base64
      final random = _generateRandomBytes(32);
      secret = base64Encode(random);
      await _secureStorage.write(key: _deviceSecretKey, value: secret);
    }
    
    return secret;
  }

  /// Generate random bytes
  List<int> _generateRandomBytes(int length) {
    final random = DateTime.now().millisecondsSinceEpoch;
    final List<int> bytes = [];
    for (int i = 0; i < length; i++) {
      bytes.add((random + i) % 256);
    }
    return bytes;
  }

  /// Sign a request with HMAC-SHA256
  /// Returns: "device_id:timestamp:signature"
  Future<String> signRequest({
    required String method,
    required String path,
    required String body,
  }) async {
    final deviceId = await getDeviceId();
    final deviceSecret = await getDeviceSecret();
    final timestamp = DateTime.now().millisecondsSinceEpoch.toString();

    // Create signature: HMAC-SHA256(secret, method|path|body|timestamp)
    final messageToSign = '$method|$path|$body|$timestamp';
    final signature = _hmacSha256(messageToSign, deviceSecret);

    return '$deviceId:$timestamp:$signature';
  }

  /// HMAC-SHA256 signature
  String _hmacSha256(String message, String secret) {
    final key = utf8.encode(secret);
    final bytes = utf8.encode(message);
    final hmacSha256 = Hmac(sha256, key);
    final digest = hmacSha256.convert(bytes);
    return base64Encode(digest.bytes);
  }

  /// Get device registration payload
  Future<Map<String, String>> getRegistrationPayload() async {
    final deviceId = await getDeviceId();
    final deviceSecret = await getDeviceSecret();

    return {
      'device_id': deviceId,
      'device_secret': deviceSecret,
    };
  }

  /// Clear stored credentials (for logout/reset)
  Future<void> clearCredentials() async {
    await _secureStorage.delete(key: _deviceIdKey);
    await _secureStorage.delete(key: _deviceSecretKey);
  }
}
