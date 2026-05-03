import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/shared_widgets.dart';
import '../../../../core/services/supabase_service.dart';
import 'login_page.dart';
import 'profile_page.dart';

class TechnicianDashboard extends StatefulWidget {
  const TechnicianDashboard({super.key});
  @override
  State<TechnicianDashboard> createState() => _TechnicianDashboardState();
}

class _TechnicianDashboardState extends State<TechnicianDashboard> {
  bool _isOnline = false;
  UserProfile? _profile;
  List<Map<String, dynamic>> _orders = [];
  int _todayDone = 0;
  double _todayIncome = 0;

  @override
  void initState() {
    super.initState();
    _loadProfile();
    _listenOrders();
  }

  Future<void> _loadProfile() async {
    final uid = SupabaseService.currentUser?.id;
    if (uid == null) return;
    final p = await SupabaseService.getUserProfile(uid);
    if (mounted) setState(() => _profile = p);
  }

  void _listenOrders() {
    final uid = SupabaseService.currentUser?.id;
    if (uid == null) return;
    // Dengarkan semua order pending (belum punya teknisi) + order yang sudah diterima teknisi ini
    SupabaseService.client
        .from('orders')
        .stream(primaryKey: ['id'])
        .listen((rows) {
      if (!mounted) return;
      // Tampilkan pending orders dan order milik teknisi ini
      final visible = rows.where((r) =>
          r['status'] == 'pending' ||
          r['technician_id'] == uid).toList();

      final done = rows.where((r) =>
          r['technician_id'] == uid && r['status'] == 'done').toList();
      final income = done.fold<double>(
          0.0, (sum, r) => sum + ((r['price'] as num?)?.toDouble() ?? 0));

      setState(() {
        _orders = visible;
        _todayDone = done.length;
        _todayIncome = income;
      });
    });
  }

  Future<void> _toggleOnline() async {
    final uid = SupabaseService.currentUser?.id;
    final newStatus = !_isOnline;
    setState(() => _isOnline = newStatus);

    if (uid != null) {
      // Upsert ke tabel technicians
      await SupabaseService.client.from('technicians').upsert({
        'id': uid,
        'is_online': newStatus,
        'updated_at': DateTime.now().toIso8601String(),
      });
    }
    _showSnack(newStatus ? '🟢 Status: Online — siap menerima order' : '🔴 Status: Offline');
  }

  Future<void> _acceptOrder(Map<String, dynamic> order) async {
    final uid = SupabaseService.currentUser?.id;
    if (uid == null) return;
    try {
      await SupabaseService.updateOrderStatus(
        orderId: order['id'] as String,
        status: 'in_progress',
        technicianId: uid,
      );
      _showSnack('✅ Order ${order['service_type']} diterima!');
    } catch (e) {
      _showSnack('❌ Gagal menerima order');
    }
  }

  Future<void> _completeOrder(Map<String, dynamic> order) async {
    try {
      await SupabaseService.updateOrderStatus(
        orderId: order['id'] as String,
        status: 'done',
      );
      _showSnack('🎉 Order selesai! Pendapatan dicatat.');
    } catch (e) {
      _showSnack('❌ Gagal update status');
    }
  }

  Future<void> _logout() async {
    await SupabaseService.signOut();
    if (mounted) {
      Navigator.pushAndRemoveUntil(context,
          MaterialPageRoute(builder: (_) => const LoginPage()), (_) => false);
    }
  }

  String get _initials {
    final name = _profile?.name ?? '';
    final parts = name.trim().split(' ');
    if (parts.isEmpty || name.isEmpty) return 'T';
    if (parts.length == 1) return parts[0][0].toUpperCase();
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }

  String _formatPrice(double price) {
    if (price >= 1000000) return 'Rp ${(price / 1000000).toStringAsFixed(1)}jt';
    if (price >= 1000) return 'Rp ${(price / 1000).toStringAsFixed(0)}k';
    return 'Rp ${price.toInt()}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgMain,
      body: CustomScrollView(
        slivers: [
          _buildHeader(context),
          SliverPadding(
            padding: const EdgeInsets.all(20),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                const SectionHeader(title: 'Order Masuk 🔥'),
                const SizedBox(height: 14),
                if (_orders.isEmpty)
                  _emptyState()
                else
                  ..._orders.map((o) => _OrderCard(
                    order: o,
                    currentUserId: SupabaseService.currentUser?.id ?? '',
                    onAccept: () => _acceptOrder(o),
                    onComplete: () => _completeOrder(o),
                  )),
                const SizedBox(height: 8),
                const SectionHeader(title: 'Statistik Hari Ini 📊'),
                const SizedBox(height: 14),
                _buildStatCards(),
                const SizedBox(height: 24),
                const SectionHeader(title: 'Peta Area Saya'),
                const SizedBox(height: 14),
                _buildMiniMap(),
                const SizedBox(height: 24),
              ]),
            ),
          ),
        ],
      ),
      floatingActionButton: _isOnline
          ? FloatingActionButton.extended(
              backgroundColor: AppColors.green,
              onPressed: _toggleOnline,
              icon: const Icon(Icons.wifi_off_rounded, color: Colors.white),
              label: const Text('Set Offline',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
            )
          : FloatingActionButton.extended(
              backgroundColor: AppColors.bluePrimary,
              onPressed: _toggleOnline,
              icon: const Icon(Icons.wifi_rounded, color: Colors.white),
              label: const Text('Set Online',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
            ),
    );
  }

  Widget _emptyState() {
    return Container(
      padding: const EdgeInsets.all(32),
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.borderColor),
      ),
      child: Column(
        children: [
          Icon(
            _isOnline ? Icons.search_rounded : Icons.wifi_off_rounded,
            size: 48,
            color: AppColors.textHint,
          ),
          const SizedBox(height: 12),
          Text(
            _isOnline ? 'Menunggu order masuk...' : 'Anda sedang offline',
            style: const TextStyle(color: AppColors.textSecondary, fontSize: 14, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 4),
          Text(
            _isOnline ? 'Order baru akan muncul otomatis' : 'Tekan "Set Online" untuk mulai menerima order',
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.textHint, fontSize: 12),
          ),
        ],
      ),
    );
  }

  SliverAppBar _buildHeader(BuildContext context) {
    return SliverAppBar(
      pinned: true,
      expandedHeight: 220,
      backgroundColor: const Color(0xFF003D2B),
      automaticallyImplyLeading: false,
      actions: [
        IconButton(
          icon: Container(
            width: 36, height: 36,
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: AppColors.greenGradient),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Center(
              child: Text(_initials,
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 14)),
            ),
          ),
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const ProfilePage()),
          ).then((_) => _loadProfile()),
        ),
        IconButton(
          icon: Container(
            width: 36, height: 36,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.logout_rounded, color: Colors.white, size: 18),
          ),
          onPressed: _logout,
        ),
        const SizedBox(width: 8),
      ],
      flexibleSpace: FlexibleSpaceBar(
        background: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF003D2B), Color(0xFF005A3F)],
            ),
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 48, 20, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 50, height: 50,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(colors: AppColors.greenGradient),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: const Icon(Icons.engineering_rounded, color: Colors.white, size: 28),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _profile?.name ?? 'Teknisi',
                              style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800),
                            ),
                            const Text('Teknisi BengkelGo',
                                style: TextStyle(color: Colors.white54, fontSize: 11)),
                          ],
                        ),
                      ),
                      GestureDetector(
                        onTap: _toggleOnline,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                          decoration: BoxDecoration(
                            color: _isOnline ? AppColors.green : Colors.white24,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.circle, size: 7,
                                  color: _isOnline ? Colors.white : Colors.white54),
                              const SizedBox(width: 5),
                              Text(
                                _isOnline ? 'Online' : 'Offline',
                                style: const TextStyle(
                                  color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      _HeaderStatChip(
                        label: 'Hari Ini',
                        value: '$_todayDone trip',
                        icon: Icons.check_circle_rounded,
                      ),
                      const SizedBox(width: 10),
                      _HeaderStatChip(
                        label: 'Pendapatan',
                        value: _formatPrice(_todayIncome),
                        icon: Icons.account_balance_wallet_rounded,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatCards() {
    return Row(
      children: [
        StatChip(value: '$_todayDone', label: 'Trip Selesai',
            icon: Icons.check_circle_rounded, color: AppColors.green),
        const SizedBox(width: 10),
        StatChip(value: _formatPrice(_todayIncome), label: 'Pendapatan',
            icon: Icons.account_balance_wallet_rounded, color: AppColors.bluePrimary),
        const SizedBox(width: 10),
        StatChip(value: _isOnline ? 'Online' : 'Offline', label: 'Status',
            icon: Icons.wifi_rounded,
            color: _isOnline ? AppColors.green : AppColors.textSecondary),
      ],
    );
  }

  Widget _buildMiniMap() {
    return Container(
      height: 160,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1A3060), Color(0xFF0A2040)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.borderColor),
      ),
      child: Stack(
        children: [
          CustomPaint(painter: _MinimapPainter(), size: Size.infinite),
          Positioned(top: 40, left: 80,
              child: _MarkerPin(color: AppColors.green, icon: Icons.engineering_rounded)),
          Positioned(bottom: 40, right: 60,
              child: _MarkerPin(color: AppColors.orange, icon: Icons.person_rounded)),
          const Positioned(
            bottom: 10, left: 0, right: 0,
            child: Center(
              child: Text('Area Kerja: Jakarta Pusat',
                  style: TextStyle(color: Colors.white60, fontSize: 11)),
            ),
          ),
        ],
      ),
    );
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: AppColors.navy,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      duration: const Duration(seconds: 3),
    ));
  }
}

// ─── Order Card ───────────────────────────────────────────────────────────────
class _OrderCard extends StatelessWidget {
  final Map<String, dynamic> order;
  final String currentUserId;
  final VoidCallback onAccept;
  final VoidCallback onComplete;

  const _OrderCard({
    required this.order,
    required this.currentUserId,
    required this.onAccept,
    required this.onComplete,
  });

  @override
  Widget build(BuildContext context) {
    final status = order['status'] as String? ?? 'pending';
    final service = order['service_type'] as String? ?? '-';
    final price = (order['price'] as num?)?.toDouble() ?? 0.0;
    final isMyOrder = order['technician_id'] == currentUserId;
    final isPending = status == 'pending';
    final isInProgress = status == 'in_progress' && isMyOrder;

    Color color = isPending ? AppColors.orange : AppColors.bluePrimary;
    if (isInProgress) color = AppColors.green;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: isInProgress ? AppColors.green.withOpacity(0.3) : AppColors.borderColor),
        boxShadow: [
          BoxShadow(color: color.withOpacity(0.06), blurRadius: 16, offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 52, height: 52,
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(Icons.build_rounded, color: color, size: 26),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(service,
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 3),
                    Text(
                      isPending ? 'Menunggu teknisi' : isInProgress ? 'Sedang dikerjakan' : 'Selesai',
                      style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
              Text(
                'Rp ${(price ~/ 1000)}k',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.green),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              if (isPending)
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: onAccept,
                    icon: const Icon(Icons.check_rounded, size: 18),
                    label: const Text('Terima Order', style: TextStyle(fontWeight: FontWeight.w700)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.green,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      elevation: 0,
                    ),
                  ),
                ),
              if (isInProgress)
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: onComplete,
                    icon: const Icon(Icons.done_all_rounded, size: 18),
                    label: const Text('Tandai Selesai', style: TextStyle(fontWeight: FontWeight.w700)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.bluePrimary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      elevation: 0,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

// ─── Helper Widgets ──────────────────────────────────────────────────────────

class _HeaderStatChip extends StatelessWidget {
  final String label, value;
  final IconData icon;
  const _HeaderStatChip({required this.label, required this.value, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.12),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Icon(icon, color: Colors.white70, size: 18),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(value, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13)),
                Text(label, style: const TextStyle(color: Colors.white54, fontSize: 10)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MarkerPin extends StatelessWidget {
  final Color color;
  final IconData icon;
  const _MarkerPin({required this.color, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 36, height: 36,
      decoration: BoxDecoration(
        color: color, shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 2),
        boxShadow: [BoxShadow(color: color.withOpacity(0.4), blurRadius: 8)],
      ),
      child: Icon(icon, color: Colors.white, size: 18),
    );
  }
}

class _MinimapPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = Colors.white.withOpacity(0.06)..strokeWidth = 1;
    for (double x = 0; x < size.width; x += 30) canvas.drawLine(Offset(x, 0), Offset(x, size.height), p);
    for (double y = 0; y < size.height; y += 30) canvas.drawLine(Offset(0, y), Offset(size.width, y), p);
    final road = Paint()..color = Colors.white.withOpacity(0.1)..strokeWidth = 5..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(0, size.height * 0.5), Offset(size.width, size.height * 0.5), road);
    canvas.drawLine(Offset(size.width * 0.4, 0), Offset(size.width * 0.4, size.height), road);
  }
  @override
  bool shouldRepaint(_) => false;
}
