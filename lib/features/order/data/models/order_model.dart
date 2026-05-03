import '../../domain/entities/order_entity.dart';

class OrderModel extends OrderEntity {
  const OrderModel({
    required super.id,
    required super.userId,
    super.technicianId,
    required super.serviceType,
    required super.status,
    required super.priceEstimation,
  });

  factory OrderModel.fromJson(Map<String, dynamic> json) {
    return OrderModel(
      id: json['id'],
      userId: json['user_id'],
      technicianId: json['technician_id'],
      serviceType: json['service_type'],
      status: json['status'],
      priceEstimation: (json['price_estimation'] as num).toDouble(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'user_id': userId,
        'technician_id': technicianId,
        'service_type': serviceType,
        'status': status,
        'price_estimation': priceEstimation,
      };
}
