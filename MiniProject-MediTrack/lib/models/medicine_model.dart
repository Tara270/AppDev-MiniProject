class Medicine {
  final String id;
  final String name;
  final String dosage;
  final String time; // Example: "08:00 AM"
  final String description;
  final bool isTaken;

  Medicine({
    required this.id,
    required this.name,
    required this.dosage,
    required this.time,
    required this.description,
    this.isTaken = false,
  });

  // Convert Medicine to Map (for Firebase / local DB)
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'dosage': dosage,
      'time': time,
      'description': description,
      'isTaken': isTaken,
    };
  }

  // Create Medicine from Map (for reading from DB)
  factory Medicine.fromMap(Map<String, dynamic> map) {
    return Medicine(
      id: map['id'],
      name: map['name'],
      dosage: map['dosage'],
      time: map['time'],
      description: map['description'],
      isTaken: map['isTaken'] ?? false,
    );
  }
}
