import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'core/theme/app_theme.dart';
import 'core/services/supabase_service.dart';
import 'features/order/data/datasources/mock_api_service.dart';
import 'features/order/data/repositories/order_repository_impl.dart';
import 'features/order/domain/usecases/find_technicians_usecase.dart';
import 'features/order/domain/usecases/request_service_usecase.dart';
import 'features/order/presentation/bloc/order_bloc.dart';
import 'features/order/presentation/pages/login_page.dart';
import 'features/order/presentation/pages/home_page.dart';
import 'features/order/presentation/pages/technician_dashboard.dart';
import 'features/order/presentation/pages/bengkel_dashboard.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ),
  );

  // Inisialisasi Supabase
  await SupabaseService.initialize();

  final mockApiService = MockApiService();
  final orderRepository = OrderRepositoryImpl(mockApiService);
  final requestServiceUseCase = RequestServiceUseCase(orderRepository);
  final findTechniciansUseCase = FindTechniciansUseCase(orderRepository);

  runApp(MyApp(
    requestServiceUseCase: requestServiceUseCase,
    findTechniciansUseCase: findTechniciansUseCase,
  ));
}

class MyApp extends StatelessWidget {
  final RequestServiceUseCase requestServiceUseCase;
  final FindTechniciansUseCase findTechniciansUseCase;

  const MyApp({
    super.key,
    required this.requestServiceUseCase,
    required this.findTechniciansUseCase,
  });

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) => OrderBloc(
            requestServiceUseCase: requestServiceUseCase,
            findTechniciansUseCase: findTechniciansUseCase,
          ),
        ),
      ],
      child: MaterialApp(
        title: 'BengkelGo',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        home: const AuthGate(),
      ),
    );
  }
}

/// AuthGate — cek apakah user sudah login atau belum,
/// dan arahkan ke dashboard yang sesuai dengan role mereka.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AuthState>(
      stream: SupabaseService.authStateChanges,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const _SplashScreen();
        }

        final session = SupabaseService.client.auth.currentSession;

        if (session == null) {
          return const LoginPage();
        }

        return _RoleRouter(userId: session.user.id);
      },
    );
  }
}

class _RoleRouter extends StatelessWidget {
  final String userId;
  const _RoleRouter({required this.userId});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<UserProfile?>(
      future: SupabaseService.getUserProfile(userId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const _SplashScreen();
        }

        final profile = snapshot.data;

        if (profile == null) {
          SupabaseService.signOut();
          return const LoginPage();
        }

        switch (profile.role) {
          case UserRole.teknisi:
            return const TechnicianDashboard();
          case UserRole.bengkel:
            return const BengkelDashboard();
          case UserRole.pengguna:
          default:
            return const HomePage();
        }
      },
    );
  }
}

class _SplashScreen extends StatelessWidget {
  const _SplashScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.navy,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: AppColors.blueGradient,
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.bluePrimary.withOpacity(0.5),
                    blurRadius: 24,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: const Icon(
                Icons.build_circle_rounded,
                color: Colors.white,
                size: 44,
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'BengkelGo',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w800,
                color: Colors.white,
                letterSpacing: -0.8,
                fontFamily: 'Poppins',
              ),
            ),
            const SizedBox(height: 32),
            const SizedBox(
              width: 28,
              height: 28,
              child: CircularProgressIndicator(
                color: AppColors.bluePrimary,
                strokeWidth: 2.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
