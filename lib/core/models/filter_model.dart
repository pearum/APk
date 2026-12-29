import 'package:equatable/equatable.dart';

enum FilterCategory {
  basic,
  cinematic,
  vintage,
  mood,
  noir,
  color,
  aesthetic,
  retro,
}

class FilterModel extends Equatable {
  final String id;
  final String name;
  final String thumbnailAsset;
  final FilterCategory category;
  final Map<String, double> parameters;
  final bool isCustom;

  const FilterModel({
    required this.id,
    required this.name,
    required this.thumbnailAsset,
    required this.category,
    this.parameters = const {},
    this.isCustom = false,
  });

  FilterModel copyWith({
    String? id,
    String? name,
    String? thumbnailAsset,
    FilterCategory? category,
    Map<String, double>? parameters,
    bool? isCustom,
  }) {
    return FilterModel(
      id: id ?? this.id,
      name: name ?? this.name,
      thumbnailAsset: thumbnailAsset ?? this.thumbnailAsset,
      category: category ?? this.category,
      parameters: parameters ?? this.parameters,
      isCustom: isCustom ?? this.isCustom,
    );
  }

  Map<String, double> get ffmpegFilters {
    final filters = <String, double>{};
    for (final entry in parameters.entries) {
      filters[entry.key] = entry.value;
    }
    return filters;
  }

  static List<FilterModel> getPresetFilters() => [
    const FilterModel(
      id: 'none',
      name: 'None',
      thumbnailAsset: 'assets/images/filter_none.png',
      category: FilterCategory.basic,
      parameters: {},
    ),
    const FilterModel(
      id: 'vivid',
      name: 'Vivid',
      thumbnailAsset: 'assets/images/filter_vivid.png',
      category: FilterCategory.basic,
      parameters: {'saturation': 1.5, 'contrast': 1.2, 'brightness': 0.05},
    ),
    const FilterModel(
      id: 'cinematic',
      name: 'Cinematic',
      thumbnailAsset: 'assets/images/filter_cinematic.png',
      category: FilterCategory.cinematic,
      parameters: {
        'contrast': 1.3,
        'saturation': 0.8,
        'temperature': -0.1,
        'highlights': -0.2,
        'shadows': 0.1,
      },
    ),
    const FilterModel(
      id: 'vintage',
      name: 'Vintage',
      thumbnailAsset: 'assets/images/filter_vintage.png',
      category: FilterCategory.vintage,
      parameters: {
        'contrast': 1.2,
        'saturation': 0.6,
        'temperature': 0.3,
        'sepia': 0.4,
      },
    ),
    const FilterModel(
      id: 'moody',
      name: 'Moody',
      thumbnailAsset: 'assets/images/filter_moody.png',
      category: FilterCategory.mood,
      parameters: {
        'contrast': 1.5,
        'saturation': 0.4,
        'brightness': -0.1,
        'temperature': -0.2,
      },
    ),
    const FilterModel(
      id: 'noir',
      name: 'B&W Noir',
      thumbnailAsset: 'assets/images/filter_noir.png',
      category: FilterCategory.noir,
      parameters: {'saturation': -1.0, 'contrast': 1.4, 'brightness': 0.02},
    ),
    const FilterModel(
      id: 'warm',
      name: 'Warm',
      thumbnailAsset: 'assets/images/filter_warm.png',
      category: FilterCategory.color,
      parameters: {'temperature': 0.4, 'tint': 0.2, 'saturation': 1.1},
    ),
    const FilterModel(
      id: 'cool',
      name: 'Cool',
      thumbnailAsset: 'assets/images/filter_cool.png',
      category: FilterCategory.color,
      parameters: {'temperature': -0.3, 'tint': -0.2, 'saturation': 0.9},
    ),
    const FilterModel(
      id: 'neon',
      name: 'Neon',
      thumbnailAsset: 'assets/images/filter_neon.png',
      category: FilterCategory.aesthetic,
      parameters: {'saturation': 2.0, 'contrast': 1.4, 'brightness': 0.1},
    ),
    const FilterModel(
      id: 'dramatic',
      name: 'Dramatic',
      thumbnailAsset: 'assets/images/filter_dramatic.png',
      category: FilterCategory.cinematic,
      parameters: {
        'contrast': 1.8,
        'saturation': 0.7,
        'brightness': -0.05,
        'highlights': -0.3,
        'shadows': 0.3,
      },
    ),
  ];

  @override
  List<Object?> get props => [id, name];
}
