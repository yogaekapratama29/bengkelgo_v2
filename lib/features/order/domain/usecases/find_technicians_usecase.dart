import 'package:equatable/equatable.dart';
import '../../../../core/usecases/usecase.dart';
import '../entities/technician_entity.dart';
import '../entities/location_entity.dart';
import '../repositories/order_repository.dart';

class FindTechniciansUseCase implements UseCase<List<TechnicianEntity>, FindTechniciansParams> {
  final OrderRepository repository;

  FindTechniciansUseCase(this.repository);

  @override
  Future<List<TechnicianEntity>> call(FindTechniciansParams params) async {
    return await repository.findNearestTechnicians(params.userLocation);
  }
}

class FindTechniciansParams extends Equatable {
  final LocationEntity userLocation;

  const FindTechniciansParams({required this.userLocation});

  @override
  List<Object?> get props => [userLocation];
}
