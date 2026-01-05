import 'dart:convert';

class Attack {
  final String id;
  final DateTime startTime;
  DateTime? endTime;
  int intensity; // 1-10

  List<String>? symptoms;
  List<String>? triggers;

  Attack({
    required this.id,
    required this.startTime,
    required this.intensity,
    this.endTime,
    this.symptoms,
    this.triggers,
  });

  factory Attack.fromMap(Map<String, Object?> map) {
    return Attack(
      id: map['id'] as String,
      startTime: DateTime.fromMillisecondsSinceEpoch(map['start_time'] as int),
      endTime: map['end_time'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['end_time'] as int)
          : null,
      intensity: map['intensity'] as int,
      symptoms: map['symptoms'] != null && (map['symptoms'] as String).isNotEmpty
          ? List<String>.from(jsonDecode(map['symptoms'] as String))
          : null,
      triggers: map['triggers'] != null && (map['triggers'] as String).isNotEmpty
          ? List<String>.from(jsonDecode(map['triggers'] as String))
          : null,
    );
  }

  Map<String, Object?> toUpdateMap() {
    return {
      'intensity': intensity,
      'end_time': endTime?.millisecondsSinceEpoch,
      'symptoms': symptoms != null ? jsonEncode(symptoms) : null,
      'triggers': triggers != null ? jsonEncode(triggers) : null,
      'updated_at': DateTime.now().millisecondsSinceEpoch,
    };
  }
}
