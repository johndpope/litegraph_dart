// ComfyUI slot types - defines the data types that flow between nodes.
// Each slot type has a specific color for visual identification.
import 'package:flutter/material.dart';

/// The type of data that flows through a slot connection.
enum ComfySlotType {
  /// Accepts any type - universal connector
  any('*', Color(0xFF666666)),

  /// Machine learning model (UNet, etc.)
  model('MODEL', Color(0xFFB39DDB)),

  /// CLIP text encoder model
  clip('CLIP', Color(0xFFFFD54F)),

  /// VAE encoder/decoder model
  vae('VAE', Color(0xFFFF8A80)),

  /// Text conditioning (positive/negative prompts)
  conditioning('CONDITIONING', Color(0xFFFFAB40)),

  /// Latent image representation
  latent('LATENT', Color(0xFFFF80AB)),

  /// RGB image data
  image('IMAGE', Color(0xFF64B5F6)),

  /// Binary mask
  mask('MASK', Color(0xFFFFFFFF)),

  /// Integer value
  int_('INT', Color(0xFF81C784)),

  /// Floating point value
  float_('FLOAT', Color(0xFF81C784)),

  /// Text string
  string('STRING', Color(0xFF4FC3F7)),

  /// Boolean true/false
  boolean('BOOLEAN', Color(0xFFA5D6A7)),

  /// Control net model
  controlNet('CONTROL_NET', Color(0xFF26A69A)),

  /// LoRA model
  lora('LORA', Color(0xFFFFCA28)),

  /// Upscale model
  upscaleModel('UPSCALE_MODEL', Color(0xFFEF5350)),

  /// CLIP vision model
  clipVision('CLIP_VISION', Color(0xFFAB47BC)),

  /// Sampler name
  sampler('SAMPLER', Color(0xFF66BB6A)),

  /// Scheduler name
  scheduler('SCHEDULER', Color(0xFF42A5F5)),

  /// Noise
  noise('NOISE', Color(0xFF8D6E63));

  const ComfySlotType(this.typeName, this.color);

  /// The string name used in ComfyUI API
  final String typeName;

  /// The color used to render this slot type
  final Color color;

  /// Parse a type name from string
  static ComfySlotType fromTypeName(String name) {
    return ComfySlotType.values.firstWhere(
      (t) => t.typeName == name,
      orElse: () => ComfySlotType.any,
    );
  }

  /// Check if this type can connect to another type
  bool canConnectTo(ComfySlotType other) {
    if (this == ComfySlotType.any || other == ComfySlotType.any) {
      return true;
    }
    return this == other;
  }
}

/// Category colors for ComfyUI nodes
class ComfyCategoryColors {
  ComfyCategoryColors._();

  static const Color loaders = Color(0xFF4E6F4E);
  static const Color sampling = Color(0xFF7D5A3C);
  static const Color conditioning = Color(0xFF8B5A8B);
  static const Color latent = Color(0xFF5A5A8B);
  static const Color image = Color(0xFF5A8B8B);
  static const Color mask = Color(0xFF8B8B5A);
  static const Color advanced = Color(0xFF8B5A5A);
  static const Color defaultColor = Color(0xFF666666);

  static Color forCategory(String? category) {
    if (category == null) return defaultColor;

    final lowerCategory = category.toLowerCase();
    if (lowerCategory.contains('loader')) return loaders;
    if (lowerCategory.contains('sampl')) return sampling;
    if (lowerCategory.contains('conditioning')) return conditioning;
    if (lowerCategory.contains('latent')) return latent;
    if (lowerCategory.contains('image')) return image;
    if (lowerCategory.contains('mask')) return mask;
    if (lowerCategory.contains('advanced')) return advanced;

    return defaultColor;
  }
}
