import 'package:equatable/equatable.dart';
import '../../domain/entities/location_entity.dart';

abstract class OrderEvent extends Equatable {
  const OrderEvent();

  @override
  List<Object> get props => [];
}

class CreateOrderEvent extends OrderEvent {
  final String serviceType;
  final LocationEntity userLocation;

  const CreateOrderEvent({
    required this.serviceType,
    required this.userLocation,
  });

  @override
  List<Object> get props => [serviceType, userLocation];
}

class FindTechniciansEvent extends OrderEvent {
  final LocationEntity userLocation;

  const FindTechniciansEvent({required this.userLocation});

  @override
  List<Object> get props => [userLocation];
}

class ResetOrderEvent extends OrderEvent {
  const ResetOrderEvent();
}
