import 'package:equatable/equatable.dart';
import 'location_entity.dart';

class TechnicianEntity extends Equatable {
  final String id;
  final String name;
  final String status;
  final LocationEntity? location;
  final double rating;
  final int totalTrips;

  const TechnicianEntity({
    required this.id,
    required this.name,
    required this.status,
    this.location,
    this.rating = 4.8,
    this.totalTrips = 0,
  });

  @override
  List<Object?> get props => [id, name, status, location, rating, totalTrips];
}
