import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/usecases/request_service_usecase.dart';
import '../../domain/usecases/find_technicians_usecase.dart';
import 'order_event.dart';
import 'order_state.dart';

class OrderBloc extends Bloc<OrderEvent, OrderState> {
  final RequestServiceUseCase requestServiceUseCase;
  final FindTechniciansUseCase findTechniciansUseCase;

  OrderBloc({
    required this.requestServiceUseCase,
    required this.findTechniciansUseCase,
  }) : super(OrderInitial()) {
    on<CreateOrderEvent>(_onCreateOrder);
    on<FindTechniciansEvent>(_onFindTechnicians);
    on<ResetOrderEvent>(_onReset);
  }

  Future<void> _onCreateOrder(
    CreateOrderEvent event,
    Emitter<OrderState> emit,
  ) async {
    emit(OrderLoading());
    try {
      final order = await requestServiceUseCase(
        RequestServiceParams(
          serviceType: event.serviceType,
          userLocation: event.userLocation,
        ),
      );
      emit(OrderCreated(order: order));

      // auto-find technicians after order created
      await Future.delayed(const Duration(milliseconds: 500));
      final technicians = await findTechniciansUseCase(
        FindTechniciansParams(userLocation: event.userLocation),
      );
      emit(TechniciansFound(technicians: technicians));
    } catch (e) {
      emit(OrderError(message: e.toString()));
    }
  }

  Future<void> _onFindTechnicians(
    FindTechniciansEvent event,
    Emitter<OrderState> emit,
  ) async {
    emit(OrderLoading());
    try {
      final technicians = await findTechniciansUseCase(
        FindTechniciansParams(userLocation: event.userLocation),
      );
      emit(TechniciansFound(technicians: technicians));
    } catch (e) {
      emit(OrderError(message: e.toString()));
    }
  }

  void _onReset(ResetOrderEvent event, Emitter<OrderState> emit) {
    emit(OrderInitial());
  }
}
