import '../../domain/repositories/order_repository.dart';
import '../../domain/entities/order_entity.dart';
import '../../domain/entities/technician_entity.dart';
import '../../domain/entities/location_entity.dart';
import '../datasources/mock_api_service.dart';
import '../models/order_model.dart';

class OrderRepositoryImpl implements OrderRepository {
  final MockApiService mockApiService;

  OrderRepositoryImpl(this.mockApiService);

  @override
  Future<OrderEntity> requestService(
    String serviceType,
    LocationEntity userLocation,
  ) async {
    final response = await mockApiService.requestService(
      serviceType,
      userLocation.latitude,
      userLocation.longitude,
    );
    return OrderModel.fromJson(response);
  }

  @override
  Future<List<TechnicianEntity>> findNearestTechnicians(
    LocationEntity userLocation,
  ) async {
    final response = await mockApiService.getNearestTechnicians(
      userLocation.latitude,
      userLocation.longitude,
    );

    return response
        .map((data) => TechnicianEntity(
              id: data['id'],
              name: data['name'],
              status: data['status'],
              rating: (data['rating'] as num).toDouble(),
              totalTrips: data['total_trips'] ?? 0,
              location: LocationEntity(
                latitude: data['latitude'],
                longitude: data['longitude'],
              ),
            ))
        .toList();
  }
}
