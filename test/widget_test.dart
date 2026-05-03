// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter_test/flutter_test.dart';
import 'package:bengkelgo/main.dart';
import 'package:bengkelgo/features/order/data/datasources/mock_api_service.dart';
import 'package:bengkelgo/features/order/data/repositories/order_repository_impl.dart';
import 'package:bengkelgo/features/order/domain/usecases/find_technicians_usecase.dart';
import 'package:bengkelgo/features/order/domain/usecases/request_service_usecase.dart';

void main() {
  testWidgets('App smoke test', (WidgetTester tester) async {
    final mockApiService = MockApiService();
    final orderRepository = OrderRepositoryImpl(mockApiService);
    final requestServiceUseCase = RequestServiceUseCase(orderRepository);
    final findTechniciansUseCase = FindTechniciansUseCase(orderRepository);

    // Build our app and trigger a frame.
    await tester.pumpWidget(MyApp(
      requestServiceUseCase: requestServiceUseCase,
      findTechniciansUseCase: findTechniciansUseCase,
    ));

    // Verify the app loads without crashing.
    expect(find.byType(MyApp), findsOneWidget);
  });
}
