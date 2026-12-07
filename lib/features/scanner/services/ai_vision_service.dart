import 'dart:convert';
import 'dart:typed_data';

import 'package:firebase_ai/firebase_ai.dart';
import 'package:firebase_core/firebase_core.dart';

import '../../../core/config/ai_config.dart';
import '../models/scan_result.dart';

/// A friendly error the UI can show directly to the user.
class ScanException implements Exception {
  const ScanException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Sends an image to Gemini (via Firebase AI Logic) and returns a
/// typed [ScanResult].
///
/// This is the ONLY class that talks to the AI. Screens call
/// `classifyImage()` and never touch Firebase directly.
class AiVisionService {
  AiVisionService() : _model = _createModel();

  final GenerativeModel _model;

  /// The categories we allow. Using a fixed list (enum) makes results
  /// consistent: the model can't invent "Fruit", "fruits", "FRUIT", etc.
  static const List<String> categories = [
    'animal',
    'plant',
    'food',
    'person',
    'vehicle',
    'electronics',
    'furniture',
    'clothing',
    'tool',
    'building',
    'document',
    'other',
  ];

  static GenerativeModel _createModel() {
    // Structured output: we describe the exact JSON shape we want.
    // Gemini is then forced to reply in that shape, so parsing is reliable.
    final schema = Schema.object(
      properties: {
        'imageLabel': Schema.string(
          description: 'A short 1-4 word label for the whole image.',
        ),
        'summary': Schema.string(
          description: 'One or two sentences describing the scene.',
        ),
        'objects': Schema.array(
          maxItems: AiConfig.maxObjects,
          items: Schema.object(
            properties: {
              'name': Schema.string(description: 'Common name of the object.'),
              'category': Schema.enumString(enumValues: categories),
              'confidence': Schema.number(
                description: 'Confidence from 0.0 to 1.0.',
                minimum: 0,
                maximum: 1,
              ),
              'description': Schema.string(
                description: 'One short, useful fact about the object.',
              ),
            },
          ),
        ),
      },
      propertyOrdering: ['imageLabel', 'summary', 'objects'],
    );

    // `googleAI()` uses the Gemini Developer API backend (has a free tier).
    // `useLimitedUseAppCheckTokens` adds replay protection via App Check.
    return FirebaseAI.googleAI(
      useLimitedUseAppCheckTokens: true,
    ).generativeModel(
      model: AiConfig.visionModel,
      systemInstruction: Content.system(
        'You are an image recognition assistant inside a mobile scanner app. '
        'Identify the main objects in the photo, most prominent first. '
        'Only list things that are clearly visible. '
        'If the image is blurry or empty, return an empty objects list and '
        'say so in the summary.',
      ),
      generationConfig: GenerationConfig(
        temperature: AiConfig.temperature,
        responseMimeType: 'application/json',
        responseSchema: schema,
      ),
    );
  }

  /// Classifies the image and detects objects in it.
  ///
  /// [imageBytes] are the raw bytes of a JPEG photo (e.g. from the camera).
  Future<ScanResult> classifyImage(
    Uint8List imageBytes, {
    String mimeType = 'image/jpeg',
  }) async {
    // A "multimodal" prompt: text + image in the same message.
    final prompt = Content.multi([
      TextPart('Classify this image and list the objects you see.'),
      InlineDataPart(mimeType, imageBytes),
    ]);

    try {
      final response = await _model.generateContent([prompt]);
      final text = response.text;

      if (text == null || text.isEmpty) {
        throw const ScanException(
          'The AI returned no answer. Try a clearer photo.',
        );
      }

      final json = jsonDecode(text) as Map<String, dynamic>;
      return ScanResult.fromJson(json);
    } on ScanException {
      rethrow;
    } on QuotaExceeded {
      throw const ScanException('Too many requests. Please wait a moment.');
    } on ServiceApiNotEnabled {
      throw const ScanException(
        'Firebase AI Logic is not enabled for this project yet.',
      );
    } on FirebaseAIException catch (e) {
      throw ScanException('AI service error: ${e.message}');
    } on FormatException {
      throw const ScanException('Could not read the AI response.');
    } on FirebaseException catch (e) {
      // Errors from other Firebase services, e.g. App Check rejecting the
      // device ("App attestation failed") before the AI is even called.
      if (e.plugin == 'firebase_app_check') {
        throw const ScanException(
          'This device could not be verified (App Check). '
          'In debug builds, register the debug token in the Firebase console.',
        );
      }
      throw ScanException('Firebase error: ${e.message}');
    } catch (e) {
      // Last safety net (e.g. no internet) so the UI always gets a message.
      throw ScanException('Something went wrong: $e');
    }
  }
}
