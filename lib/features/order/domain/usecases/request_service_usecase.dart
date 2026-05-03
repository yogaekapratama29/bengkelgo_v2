import 'package:equatable/equatable.dart';
import '../../../../core/usecases/usecase.dart';
import '../entities/order_entity.dart';
import '../entities/location_entity.dart';
import '../repositories/order_repository.dart';

class RequestServiceUseCase implements UseCase<OrderEntity, RequestServiceParams> {
  final OrderRepository repository;

  RequestServiceUseCase(this.repository);

  @override
  Future<OrderEntity> call(RequestServiceParams params) async {
    return await repository.requestService(params.serviceType, params.userLocation);
  }
}

class RequestServiceParams extends Equatable {
  final String serviceType;
  final LocationEntity userLocation;

  const RequestServiceParams({
    required this.serviceType,
    required this.userLocation,
  });

  @override
  List<Object?> get props => [serviceType, userLocation];
}
