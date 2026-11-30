enum TrackingType { weightAndReps, repsOnly, duration, cardio }

class Exercise {
  const Exercise({
    required this.id,
    required this.name,
    required this.category,
    required this.target,
    required this.secondaryMuscles,
    required this.equipment,
    required this.difficulty,
    required this.type,
    required this.description,
    required this.instructions,
    this.trackingType,
  });
// agregue nuevas condiciones para cada campo con lo que nos paso Dorx 
  final String id;
  final String name;
  final String category;
  final String target;
  final List<String> secondaryMuscles;
  final String equipment;
  final String difficulty;
  final String type;
  final String description;
  final List<String> instructions;
  final TrackingType? trackingType;

  TrackingType get effectiveTrackingType {
    if (trackingType != null) return trackingType!;

    final n = name.toLowerCase();
    final cat = category.toLowerCase();
    final eq = equipment.toLowerCase();
    final t = type.toLowerCase();

    if (cat.contains('cardio') ||
        t.contains('cardio') ||
        n.contains('correr') ||
        n.contains('caminadora') ||
        n.contains('trotar') ||
        n.contains('bicicleta') ||
        n.contains('elíptica') ||
        n.contains('eliptica') ||
        n.contains('cuerda') ||
        n.contains('running') ||
        n.contains('cycling') ||
        n.contains('treadmill') ||
        n.contains('jump rope')) {
      return TrackingType.cardio;
    }

    if (t.contains('isom') ||
        t.contains('tiempo') ||
        t.contains('estiramiento') ||
        t.contains('stretch') ||
        cat.contains('estiramiento') ||
        n.contains('plancha') ||
        n.contains('plank') ||
        n.contains('wall sit') ||
        n.contains('aguante') ||
        n.contains('hold')) {
      return TrackingType.duration;
    }

    if (eq.contains('peso corporal') ||
        eq.contains('body weight') ||
        eq.contains('bodyweight') ||
        eq.contains('ninguno') ||
        eq.contains('sin equipo') ||
        eq.contains('none')) {
      return TrackingType.repsOnly;
    }

    return TrackingType.weightAndReps;
  }
}