import '../entities/order_entity.dart';
import '../entities/technician_entity.dart';
import '../entities/location_entity.dart';

abstract class OrderRepository {
  Future<OrderEntity> requestService(String serviceType, LocationEntity userLocation);
  Future<List<TechnicianEntity>> findNearestTechnicians(LocationEntity userLocation);
}
