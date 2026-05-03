import 'dart:math';

class MockApiService {
  final _random = Random();

  Future<Map<String, dynamic>> requestService(
    String serviceType,
    double lat,
    double lng,
  ) async {
    await Future.delayed(const Duration(milliseconds: 1500));

    final prices = {
      'Towing': 150000.0,
      'Jump Start': 100000.0,
      'Flat Tire': 80000.0,
      'Bahan Bakar': 75000.0,
    };

    return {
      'id': 'ORD-${_random.nextInt(9000) + 1000}',
      'user_id': 'USR-001',
      'technician_id': null,
      'service_type': serviceType,
      'status': 'pending',
      'price_estimation': prices[serviceType] ?? 100000.0,
    };
  }

  Future<List<Map<String, dynamic>>> getNearestTechnicians(
    double lat,
    double lng,
  ) async {
    await Future.delayed(const Duration(milliseconds: 1200));

    return [
      {
        'id': 'TECH-001',
        'name': 'Budi Santoso',
        'status': 'online',
        'latitude': lat + 0.008,
        'longitude': lng + 0.010,
        'rating': 4.9,
        'total_trips': 312,
      },
      {
        'id': 'TECH-002',
        'name': 'Anto Wijaya',
        'status': 'online',
        'latitude': lat - 0.005,
        'longitude': lng + 0.015,
        'rating': 4.7,
        'total_trips': 189,
      },
      {
        'id': 'TECH-003',
        'name': 'Rudi Hartono',
        'status': 'online',
        'latitude': lat + 0.012,
        'longitude': lng - 0.008,
        'rating': 4.8,
        'total_trips': 241,
      },
    ];
  }

  Future<List<Map<String, dynamic>>> getMockOrders() async {
    await Future.delayed(const Duration(milliseconds: 800));
    return [
      {
        'id': 'ORD-4821',
        'customer': 'Ahmad Rizky',
        'service_type': 'Towing',
        'status': 'pending',
        'price': 150000.0,
        'created_at': '5 menit lalu',
        'distance': '2.3 km',
      },
      {
        'id': 'ORD-4820',
        'customer': 'Siti Rahayu',
        'service_type': 'Jump Start',
        'status': 'in_progress',
        'price': 100000.0,
        'created_at': '12 menit lalu',
        'distance': '1.1 km',
      },
      {
        'id': 'ORD-4819',
        'customer': 'Reza Firmansyah',
        'service_type': 'Flat Tire',
        'status': 'done',
        'price': 80000.0,
        'created_at': '25 menit lalu',
        'distance': '3.0 km',
      },
      {
        'id': 'ORD-4818',
        'customer': 'Dewi Lestari',
        'service_type': 'Bahan Bakar',
        'status': 'done',
        'price': 75000.0,
        'created_at': '1 jam lalu',
        'distance': '0.8 km',
      },
    ];
  }
}
