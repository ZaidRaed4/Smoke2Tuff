import 'package:flutter/painting.dart';

enum PackFace { front, back, left, right, top, bottom }

enum PackSize {
  kingSize('King size', 55, 88, 22),
  hundreds('100s', 55, 97, 22),
  slim('Slim', 45, 97, 17),
  compact('Compact', 55, 80, 22);

  const PackSize(this.label, this.widthMm, this.heightMm, this.depthMm);

  final String label;
  final double widthMm;
  final double heightMm;
  final double depthMm;

  ({double width, double height}) faceMm(PackFace face) => switch (face) {
    PackFace.front || PackFace.back => (width: widthMm, height: heightMm),
    PackFace.left || PackFace.right => (width: depthMm, height: heightMm),
    PackFace.top || PackFace.bottom => (width: widthMm, height: depthMm),
  };
}

class PackPalette {
  const PackPalette({required this.base, required this.accent});

  final Color base;
  final Color accent;
}

class Pack {
  const Pack({
    required this.id,
    required this.brand,
    required this.size,
    required this.addedAt,
    required this.palette,
    this.variant,
    this.country,
    this.year,
    this.notes,
    this.tags = const [],
    this.faceImages = const {},
    this.favoritedAt,
  });

  final String id;
  final String brand;
  final String? variant;
  final String? country;
  final int? year;
  final String? notes;
  final List<String> tags;
  final PackSize size;
  final DateTime addedAt;
  final PackPalette palette;

  final Map<PackFace, String> faceImages;

  final DateTime? favoritedAt;

  bool get isFavorite => favoritedAt != null;

  Pack withFavoritedAt(DateTime? time) => Pack(
    id: id,
    brand: brand,
    size: size,
    addedAt: addedAt,
    palette: palette,
    variant: variant,
    country: country,
    year: year,
    notes: notes,
    tags: tags,
    faceImages: faceImages,
    favoritedAt: time,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'brand': brand,
    'variant': variant,
    'country': country,
    'year': year,
    'notes': notes,
    'tags': tags,
    'size': size.name,
    'addedAt': addedAt.toIso8601String(),
    'palette': [palette.base.toARGB32(), palette.accent.toARGB32()],
    'faces': {for (final e in faceImages.entries) e.key.name: e.value},
    'favoritedAt': favoritedAt?.toIso8601String(),
  };

  factory Pack.fromJson(Map<String, Object?> json) {
    final palette = (json['palette'] as List).cast<int>();
    final faces = (json['faces'] as Map? ?? const {}).cast<String, String>();
    return Pack(
      id: json['id'] as String,
      brand: json['brand'] as String,
      variant: json['variant'] as String?,
      country: json['country'] as String?,
      year: json['year'] as int?,
      notes: json['notes'] as String?,
      tags: (json['tags'] as List? ?? const []).cast<String>(),
      size: PackSize.values.byName(json['size'] as String),
      addedAt: DateTime.parse(json['addedAt'] as String),
      palette: PackPalette(base: Color(palette[0]), accent: Color(palette[1])),
      faceImages: {
        for (final e in faces.entries) PackFace.values.byName(e.key): e.value,
      },
      favoritedAt: DateTime.tryParse(json['favoritedAt'] as String? ?? ''),
    );
  }
}
