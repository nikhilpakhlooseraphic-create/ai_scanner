/// One object the AI found in the photo.
class DetectedObject {
  const DetectedObject({
    required this.name,
    required this.category,
    required this.confidence,
    required this.description,
  });

  final String name;
  final String category;

  /// 0.0 – 1.0, how sure the model is.
  final double confidence;
  final String description;

  factory DetectedObject.fromJson(Map<String, dynamic> json) {
    return DetectedObject(
      name: json['name'] as String? ?? 'Unknown',
      category: json['category'] as String? ?? 'other',
      confidence: (json['confidence'] as num?)?.toDouble() ?? 0,
      description: json['description'] as String? ?? '',
    );
  }
}

/// The full answer for one photo: an overall label + every object found.
class ScanResult {
  const ScanResult({
    required this.imageLabel,
    required this.summary,
    required this.objects,
  });

  /// Short overall classification of the image, e.g. "Kitchen counter".
  final String imageLabel;

  /// One or two sentences describing the scene.
  final String summary;

  final List<DetectedObject> objects;

  factory ScanResult.fromJson(Map<String, dynamic> json) {
    final rawObjects = json['objects'] as List<dynamic>? ?? const [];
    return ScanResult(
      imageLabel: json['imageLabel'] as String? ?? 'Unknown',
      summary: json['summary'] as String? ?? '',
      objects: rawObjects
          .map((e) => DetectedObject.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}
