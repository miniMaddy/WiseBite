import 'dart:io';
import 'package:image/image.dart' as img;
import 'dart:convert';

class ImageProcessor {
  /// Compress and downscale image to reduce file size by 60-80%
  /// Returns base64 encoded string of compressed image
  static Future<String> compressImage(String imagePath) async {
    try {
      final file = File(imagePath);
      
      // Read image
      final bytes = await file.readAsBytes();
      img.Image? image = img.decodeImage(bytes);
      
      if (image == null) {
        throw Exception('Failed to decode image');
      }

      // Get original dimensions
      final originalWidth = image.width;
      final originalHeight = image.height;

      // Calculate new dimensions (reduce by ~50%)
      final newWidth = (originalWidth * 0.6).toInt();
      final newHeight = (originalHeight * 0.6).toInt();

      // Resize image
      final resized = img.copyResize(
        image,
        width: newWidth,
        height: newHeight,
        interpolation: img.Interpolation.average,
      );

      // Encode as JPEG with quality 75 for further compression
      final compressed = img.encodeJpg(resized, quality: 75);

      // Convert to base64
      final base64String = base64Encode(compressed);

      // Calculate compression ratio
      final originalSize = bytes.length;
      final compressedSize = compressed.length;
      final ratio = ((1 - (compressedSize / originalSize)) * 100).toStringAsFixed(1);

      print('Image compression: $originalSize bytes -> $compressedSize bytes ($ratio% reduction)');

      return base64String;
    } catch (e) {
      print('Error compressing image: $e');
      rethrow;
    }
  }

  /// Get image dimensions
  static Future<Map<String, int>> getImageDimensions(String imagePath) async {
    try {
      final file = File(imagePath);
      final bytes = await file.readAsBytes();
      final image = img.decodeImage(bytes);

      if (image == null) {
        throw Exception('Failed to decode image');
      }

      return {
        'width': image.width,
        'height': image.height,
      };
    } catch (e) {
      print('Error getting image dimensions: $e');
      rethrow;
    }
  }

  /// Validate image file
  static Future<bool> isValidImage(String imagePath) async {
    try {
      final file = File(imagePath);
      if (!await file.exists()) {
        return false;
      }

      final bytes = await file.readAsBytes();
      final image = img.decodeImage(bytes);

      return image != null;
    } catch (e) {
      print('Error validating image: $e');
      return false;
    }
  }
}
