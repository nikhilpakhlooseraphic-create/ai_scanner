import 'package:flutter/material.dart';

/// Visual identity (icon + color) for each category the AI can return.
///
/// The keys match `AiVisionService.categories`. If you add a category
/// there, add its style here too (unknown ones fall back to "other").
class CategoryStyle {
  const CategoryStyle(this.label, this.icon, this.color);

  final String label;
  final IconData icon;
  final Color color;

  static const Map<String, CategoryStyle> _styles = {
    'animal': CategoryStyle('Animal', Icons.pets_rounded, Color(0xFFE67E22)),
    'plant': CategoryStyle(
      'Plant',
      Icons.local_florist_rounded,
      Color(0xFF27AE60),
    ),
    'food': CategoryStyle('Food', Icons.restaurant_rounded, Color(0xFFE74C3C)),
    'person': CategoryStyle('Person', Icons.person_rounded, Color(0xFF8E44AD)),
    'vehicle': CategoryStyle(
      'Vehicle',
      Icons.directions_car_rounded,
      Color(0xFF2980B9),
    ),
    'electronics': CategoryStyle(
      'Electronics',
      Icons.devices_rounded,
      Color(0xFF34495E),
    ),
    'furniture': CategoryStyle(
      'Furniture',
      Icons.chair_rounded,
      Color(0xFF8D6E63),
    ),
    'clothing': CategoryStyle(
      'Clothing',
      Icons.checkroom_rounded,
      Color(0xFFD81B60),
    ),
    'tool': CategoryStyle('Tool', Icons.handyman_rounded, Color(0xFF7F8C8D)),
    'building': CategoryStyle(
      'Building',
      Icons.apartment_rounded,
      Color(0xFF5D6D7E),
    ),
    'document': CategoryStyle(
      'Document',
      Icons.description_rounded,
      Color(0xFF16A085),
    ),
    'other': CategoryStyle('Other', Icons.category_rounded, Color(0xFF607D8B)),
  };

  static CategoryStyle of(String category) =>
      _styles[category.toLowerCase()] ?? _styles['other']!;
}
