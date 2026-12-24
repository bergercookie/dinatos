/// A GIF plus instructions/muscles/equipment for one exercise, from
/// whichever provider the backend has active (see
/// docs/architecture/backend.md's "Exercise tutorials") -- `source` says which,
/// but the shape is otherwise identical either way.
class ExerciseTutorial {
  const ExerciseTutorial({
    required this.source,
    required this.gifUrls,
    required this.instructions,
    this.equipment,
    required this.primaryMuscles,
    required this.secondaryMuscles,
    this.instructionsMarkdown,
  });

  factory ExerciseTutorial.fromJson(Map<String, dynamic> json) => ExerciseTutorial(
    source: json['source'] as String,
    gifUrls: (json['gif_urls'] as List<dynamic>).cast<String>(),
    instructions: (json['instructions'] as List<dynamic>).cast<String>(),
    equipment: json['equipment'] as String?,
    primaryMuscles: (json['primary_muscles'] as List<dynamic>).cast<String>(),
    secondaryMuscles: (json['secondary_muscles'] as List<dynamic>).cast<String>(),
    instructionsMarkdown: json['instructions_markdown'] as String?,
  );

  final String source;
  final List<String> gifUrls;
  final List<String> instructions;
  final String? equipment;
  final List<String> primaryMuscles;
  final List<String> secondaryMuscles;

  /// The owner's own steps, in Markdown, for a custom exercise. When set, they
  /// are shown instead of [instructions].
  final String? instructionsMarkdown;
}
