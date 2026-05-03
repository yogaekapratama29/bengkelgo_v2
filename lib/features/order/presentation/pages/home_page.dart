import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/shared_widgets.dart';
import '../../../../core/services/supabase_service.dart';
import '../../domain/entities/location_entity.dart';
import '../../domain/entities/service_entity.dart';
import 'order_page.dart';
import 'profile_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  // Data user dari Supabase
  UserProfile? _profile;
  bool _loadingProfile = true;

  // Order history dari Supabase (realtime)
  List<Map<String, dynamic>> _orders = [];

  static const _userLocation = LocationEntity(
    latitude: -6.200000,
    longitude: 106.816666,
  );

  static final List<ServiceEntity> _services = [
    ServiceEntity(
      name: 'Towing',
      description: 'Tarik kendaraan Anda',
      icon: Icons.local_shipping_rounded,
      color: AppColors.orange,
      bgColor: AppColors.orangeBg,
      basePrice: 150000,
    ),
    ServiceEntity(
      name: 'Jump Start',
      description: 'Aki soak? Kami bantu',
      icon: Icons.battery_charging_full_rounded,
      color: AppColors.bluePrimary,
      bgColor: AppColors.blueAccent,
      basePrice: 100000,
    ),
    ServiceEntity(
      name: 'Flat Tire',
      description: 'Ganti ban bocor',
      icon: Icons.tire_repair_rounded,
      color: AppColors.red,
      bgColor: AppColors.redBg,
      basePrice: 80000,
    ),
    ServiceEntity(
      name: 'Bahan Bakar',
      description: 'Kehabisan bensin',
      icon: Icons.local_gas_station_rounded,
      color: AppColors.green,
      bgColor: AppColors.greenBg,
      basePrice: 75000,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _loadProfile();
    _listenOrders();
  }

  Future<void> _loadProfile() async {
    final uid = SupabaseService.currentUser?.id;
    if (uid == null) return;
    final profile = await SupabaseService.getUserProfile(uid);
    if (mounted) setState(() { _profile = profile; _loadingProfile = false; });
  }

  void _listenOrders() {
    final uid = SupabaseService.currentUser?.id;
    if (uid == null) return;
    SupabaseService.ordersStream(userId: uid).listen((rows) {
      if (mounted) setState(() => _orders = rows);
    });
  }

  // Inisial nama untuk avatar
  String get _initials {
    final name = _profile?.name ?? '';
    final parts = name.trim().split(' ');
    if (parts.isEmpty || name.isEmpty) return '?';
    if (parts.length == 1) return parts[0][0].toUpperCase();
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgMain,
      body: CustomScrollView(
        slivers: [
          _buildSliverHeader(context),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSOSBanner(),
                  const SizedBox(height: 24),
                  const SectionHeader(title: 'Layanan Darurat 🚨'),
                  const SizedBox(height: 14),
                  _buildServicesGrid(context),
                  const SizedBox(height: 24),
                  SectionHeader(
                    title: 'Riwayat Order',
                    action: _orders.isNotEmpty ? 'Lihat Semua' : null,
                  ),
                  const SizedBox(height: 14),
                  _buildHistoryList(),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  SliverAppBar _buildSliverHeader(BuildContext context) {
    return SliverAppBar(
      expandedHeight: 180,
      pinned: true,
      backgroundColor: AppColors.navy,
      automaticallyImplyLeading: false,
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 16),
          child: GestureDetector(
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ProfilePage()),
            ).then((_) => _loadProfile()),
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: AppColors.blueGradient),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(
                child: _loadingProfile
                    ? const SizedBox(
                        width: 18, height: 18,
                        child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2,
                        ),
                      )
                    : Text(
                        _initials,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                      ),
              ),
            ),
          ),
        ),
      ],
      flexibleSpace: FlexibleSpaceBar(
        background: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: AppColors.navyGradient,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                const Text(
                  'Selamat datang 👋',
                  style: TextStyle(color: Colors.white60, fontSize: 13),
                ),
                Text(
                  _loadingProfile
                      ? 'Memuat...'
                      : (_profile?.name ?? 'Pengguna'),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.white.withOpacity(0.15)),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.location_on_rounded, color: AppColors.blueLight, size: 16),
                      SizedBox(width: 8),
                      Text(
                        'Jakarta Pusat, DKI Jakarta',
                        style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w500),
                      ),
                      Spacer(),
                      Icon(Icons.keyboard_arrow_down_rounded, color: Colors.white54, size: 16),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSOSBanner() {
    return GestureDetector(
      onTap: _handleSOS,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF0A1628), Color(0xFF1A3A7A)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          children: [
            Container(
              width: 52, height: 52,
              decoration: BoxDecoration(
                color: AppColors.orange.withOpacity(0.2),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Icon(Icons.flash_on_rounded, color: AppColors.orange, size: 28),
            ),
            const SizedBox(width: 14),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Respons dalam 8 Menit!',
                    style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w700),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Teknisi terdekat siap membantu Anda',
                    style: TextStyle(color: Colors.white54, fontSize: 12),
                  ),
                ],
              ),
            ),
            GestureDetector(
              onTap: _handleSOS,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.orange,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'SOS',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13, letterSpacing: 1),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _handleSOS() {
    // SOS → langsung buka halaman Towing sebagai default darurat
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => OrderPage(
          serviceType: 'SOS Darurat',
          userLocation: _userLocation,
          serviceIcon: Icons.sos_rounded,
          serviceColor: AppColors.red,
          serviceBgColor: AppColors.redBg,
          priceEstimation: 0,
          isSOS: true,
        ),
      ),
    );
  }

  Widget _buildServicesGrid(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 14,
        mainAxisSpacing: 14,
        childAspectRatio: 1.1,
      ),
      itemCount: _services.length,
      itemBuilder: (context, index) {
        final service = _services[index];
        return _ServiceCard(
          service: service,
          onTap: () => Navigator.push(
            context,
            PageRouteBuilder(
              pageBuilder: (_, __, ___) => OrderPage(
                serviceType: service.name,
                userLocation: _userLocation,
                serviceIcon: service.icon,
                serviceColor: service.color,
                serviceBgColor: service.bgColor,
                priceEstimation: service.basePrice,
              ),
              transitionsBuilder: (_, anim, __, child) => FadeTransition(opacity: anim, child: child),
            ),
          ),
        );
      },
    );
  }

  Widget _buildHistoryList() {
    if (_orders.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(28),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.borderColor),
        ),
        child: const Column(
          children: [
            Icon(Icons.receipt_long_rounded, color: AppColors.textHint, size: 40),
            SizedBox(height: 10),
            Text('Belum ada riwayat order', style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
          ],
        ),
      );
    }

    return Column(
      children: _orders.take(5).map((item) {
        final status = item['status'] as String? ?? 'pending';
        final service = item['service_type'] as String? ?? '-';
        final price = (item['price'] as num?)?.toDouble() ?? 0.0;
        final createdAt = item['created_at'] as String? ?? '';
        final date = createdAt.isNotEmpty ? createdAt.substring(0, 10) : '-';

        Color statusColor;
        String statusLabel;
        switch (status) {
          case 'done':
            statusColor = AppColors.green;
            statusLabel = 'Selesai';
            break;
          case 'in_progress':
            statusColor = AppColors.bluePrimary;
            statusLabel = 'Berjalan';
            break;
          case 'cancelled':
            statusColor = AppColors.red;
            statusLabel = 'Dibatalkan';
            break;
          default:
            statusColor = AppColors.orange;
            statusLabel = 'Menunggu';
        }

        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.borderColor),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 10,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 44, height: 44,
                decoration: BoxDecoration(
                  color: statusColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(Icons.build_rounded, color: statusColor, size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      service,
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$date · Rp ${_formatPrice(price)}',
                      style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: statusColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  statusLabel,
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  String _formatPrice(double price) {
    final str = price.toInt().toString();
    final result = StringBuffer();
    for (int i = 0; i < str.length; i++) {
      if ((str.length - i) % 3 == 0 && i != 0) result.write('.');
      result.write(str[i]);
    }
    return result.toString();
  }
}

// ─── Service Card ──────────────────────────────────────────────────────────────

class _ServiceCard extends StatefulWidget {
  final ServiceEntity service;
  final VoidCallback onTap;
  const _ServiceCard({required this.service, required this.onTap});

  @override
  State<_ServiceCard> createState() => _ServiceCardState();
}

class _ServiceCardState extends State<_ServiceCard> with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 100));
    _scale = Tween<double>(begin: 1.0, end: 0.96).animate(_ctrl);
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final s = widget.service;
    return GestureDetector(
      onTapDown: (_) => _ctrl.forward(),
      onTapUp: (_) { _ctrl.reverse(); widget.onTap(); },
      onTapCancel: () => _ctrl.reverse(),
      child: ScaleTransition(
        scale: _scale,
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.borderColor),
            boxShadow: [
              BoxShadow(
                color: s.color.withOpacity(0.08),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 54, height: 54,
                  decoration: BoxDecoration(color: s.bgColor, borderRadius: BorderRadius.circular(16)),
                  child: Icon(s.icon, color: s.color, size: 28),
                ),
                const SizedBox(height: 8),
                Text(s.name, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700), textAlign: TextAlign.center),
                const SizedBox(height: 2),
                Text(
                  s.description,
                  style: const TextStyle(fontSize: 10, color: AppColors.textSecondary),
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: s.color.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'Rp ${(s.basePrice ~/ 1000)}k',
                    style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: s.color),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
