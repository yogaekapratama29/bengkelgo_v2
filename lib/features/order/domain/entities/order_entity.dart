import 'package:equatable/equatable.dart';

class OrderEntity extends Equatable {
  final String id;
  final String userId;
  final String? technicianId;
  final String serviceType;
  final String status;
  final double priceEstimation;

  const OrderEntity({
    required this.id,
    required this.userId,
    this.technicianId,
    required this.serviceType,
    required this.status,
    required this.priceEstimation,
  });

  @override
  List<Object?> get props => [id, userId, technicianId, serviceType, status, priceEstimation];
}
