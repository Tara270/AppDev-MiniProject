import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

// Represents a single medicine entry with its dosing schedule.
class Medicine {
  final String id;
  final String name;
  final String dose; // Using 'dose' for consistency
  final List<TimeOfDay> dosingTimes;
  final String notes;

  Medicine({
    required this.id,
    required this.name,
    required this.dose,
    required this.dosingTimes,
    this.notes = '',
  });

  // Helper to convert TimeOfDay to a consistent string for Firestore storage
  static String timeOfDayToString(TimeOfDay time) {
    return '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
  }
}