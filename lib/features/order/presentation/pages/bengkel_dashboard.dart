import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/shared_widgets.dart';
import '../../../../core/services/supabase_service.dart';
import 'login_page.dart';
import 'profile_page.dart';

class BengkelDashboard extends StatefulWidget {
  const BengkelDashboard({super.key});
  @override
  State<BengkelDashboard> createState() => _BengkelDashboardState();
}

class _BengkelDashboardState extends State<BengkelDashboard>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  UserProfile? _profile;
  List<Map<String, dynamic>> _orders = [];
  List<Map<String, dynamic>> _technicians = [];
  bool _isOpen = true;

  // Statistik dihitung dari data real
  int get _pendingCount => _orders.where((o) => o['status'] == 'pending').length;
  int get _doneCount => _orders.where((o) => o['status'] == 'done').length;
  int get _inProgressCount => _orders.where((o) => o['status'] == 'in_progress').length;
  double get _totalIncome => _orders
      .where((o) => o['status'] == 'done')
      .fold(0.0, (sum, o) => sum + ((o['price'] as num?)?.toDouble() ?? 0));

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadProfile();
    _listenOrders();
    _listenTechnicians();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    final uid = SupabaseService.currentUser?.id;
    if (uid == null) return;
    final p = await SupabaseService.getUserProfile(uid);
    if (mounted) setState(() => _profile = p);
  }

  void _listenOrders() {
    // Bengkel dapat melihat semua order (pending dan yang sudah diassign bengkelnya)
    SupabaseService.client
        .from('orders')
        .stream(primaryKey: ['id'])
        .order('created_at', ascending: false)
        .listen((rows) {
      if (mounted) setState(() => _orders = rows);
    });
  }

  void _listenTechnicians() {
    SupabaseService.techniciansStream().listen((rows) {
      if (mounted) setState(() => _technicians = rows);
    });
  }

  Future<void> _assignOrder(String orderId) async {
    final uid = SupabaseService.currentUser?.id;
    if (uid == null) return;
    try {
      await SupabaseService.client.from('orders').update({
        'bengkel_id': uid,
        'status': 'in_progress',
        'updated_at': DateTime.now().toIso8601String(),
      }).eq('id', orderId);
      _showSnack('✅ Order diterima bengkel');
    } catch (_) {
      _showSnack('❌ Gagal menerima order');
    }
  }

  Future<void> _completeOrder(String orderId) async {
    try {
      await SupabaseService.updateOrderStatus(orderId: orderId, status: 'done');
      _showSnack('🎉 Order selesai!');
    } catch (_) {
      _showSnack('❌ Gagal update status');
    }
  }

  Future<void> _cancelOrder(String orderId) async {
    try {
      await SupabaseService.updateOrderStatus(orderId: orderId, status: 'cancelled');
      _showSnack('Order dibatalkan');
    } catch (_) {
      _showSnack('❌ Gagal membatalkan order');
    }
  }

  Future<void> _logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Keluar Akun', style: TextStyle(fontWeight: FontWeight.w800)),
        content: const Text('Yakin ingin keluar dari akun bengkel?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.red),
            child: const Text('Keluar', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await SupabaseService.signOut();
      if (mounted) {
        Navigator.pushAndRemoveUntil(context,
            MaterialPageRoute(builder: (_) => const LoginPage()), (_) => false);
      }
    }
  }

  String _formatPrice(double price) {
    if (price >= 1000000) return 'Rp ${(price / 1000000).toStringAsFixed(1)}jt';
    if (price >= 1000) return 'Rp ${(price / 1000).toStringAsFixed(0)}k';
    return 'Rp ${price.toInt()}';
  }

  String get _initials {
    final name = _profile?.name ?? '';
    final parts = name.trim().split(' ');
    if (parts.isEmpty || name.isEmpty) return 'B';
    if (parts.length == 1) return parts[0][0].toUpperCase();
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }

  // ─── Build ─────────────────────────────────────────────────────────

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
                _buildStatCards(),
                const SizedBox(height: 20),
                _buildEarningsCard(),
                const SizedBox(height: 24),
                _buildTabSection(),
                const SizedBox(height: 24),
                const SectionHeader(title: 'Peta Bengkel & Teknisi'),
                const SizedBox(height: 14),
                _buildMiniMap(),
                const SizedBox(height: 32),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  // ─── Header ────────────────────────────────────────────────────────

  SliverAppBar _buildHeader(BuildContext context) {
    return SliverAppBar(
      pinned: true,
      expandedHeight: 190,
      backgroundColor: const Color(0xFF3B1070),
      automaticallyImplyLeading: false,
      actions: [
        // Notif
        IconButton(
          icon: Container(
            width: 36, height: 36,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Stack(
              children: [
                const Center(
                  child: Icon(Icons.notifications_rounded, color: Colors.white, size: 20),
                ),
                if (_pendingCount > 0)
                  Positioned(
                    top: 4, right: 4,
                    child: Container(
                      width: 8, height: 8,
                      decoration: const BoxDecoration(color: AppColors.red, shape: BoxShape.circle),
                    ),
                  ),
              ],
            ),
          ),
          onPressed: () => _tabController.animateTo(0),
        ),
        // Avatar / Profil
        IconButton(
          icon: Container(
            width: 36, height: 36,
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: AppColors.purpleGradient),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Center(
              child: Text(_initials,
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13)),
            ),
          ),
          onPressed: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const ProfilePage()))
              .then((_) => _loadProfile()),
        ),
        // Logout
        IconButton(
          icon: Container(
            width: 36, height: 36,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.12),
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
              colors: [Color(0xFF3B1070), Color(0xFF5A1BA0)],
            ),
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 56, 20, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 50, height: 50,
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: const Icon(Icons.store_rounded, color: Colors.white, size: 28),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Dashboard Bengkel',
                                style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
                            Text(
                              _profile?.name ?? 'Bengkel BengkelGo',
                              style: const TextStyle(color: Colors.white60, fontSize: 12),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  GestureDetector(
                    onTap: () => setState(() => _isOpen = !_isOpen),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.circle,
                              color: _isOpen ? AppColors.green : AppColors.red,
                              size: 8),
                          const SizedBox(width: 6),
                          Text(
                            _isOpen ? 'Buka · Ketuk untuk tutup' : 'Tutup · Ketuk untuk buka',
                            style: const TextStyle(color: Colors.white70, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ─── Stat Cards ─────────────────────────────────────────────────────

  Widget _buildStatCards() {
    return Row(
      children: [
        StatChip(
          value: '$_pendingCount',
          label: 'Pending',
          icon: Icons.pending_rounded,
          color: AppColors.orange,
        ),
        const SizedBox(width: 10),
        StatChip(
          value: '$_doneCount',
          label: 'Selesai',
          icon: Icons.check_circle_rounded,
          color: AppColors.green,
        ),
        const SizedBox(width: 10),
        StatChip(
          value: _formatPrice(_totalIncome),
          label: 'Pendapatan',
          icon: Icons.account_balance_wallet_rounded,
          color: AppColors.purple,
        ),
      ],
    );
  }

  // ─── Earnings Card ──────────────────────────────────────────────────

  Widget _buildEarningsCard() {
    // Hitung per jenis layanan
    final Map<String, double> byService = {};
    for (final o in _orders.where((o) => o['status'] == 'done')) {
      final svc = o['service_type'] as String? ?? 'Lainnya';
      byService[svc] = (byService[svc] ?? 0) + ((o['price'] as num?)?.toDouble() ?? 0);
    }

    // Ambil 3 teratas
    final sorted = byService.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final top3 = sorted.take(3).toList();

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF3B1070), Color(0xFF5A1BA0)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppColors.purple.withOpacity(0.3),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Total Pendapatan Hari Ini',
              style: TextStyle(color: Colors.white60, fontSize: 13)),
          const SizedBox(height: 6),
          Text(
            _formatPrice(_totalIncome),
            style: const TextStyle(
                color: Colors.white, fontSize: 28, fontWeight: FontWeight.w800),
          ),
          if (top3.isNotEmpty) ...[
            const SizedBox(height: 16),
            Row(
              children: top3.map((e) {
                return Padding(
                  padding: const EdgeInsets.only(right: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.build_rounded, color: Colors.white54, size: 16),
                      const SizedBox(height: 4),
                      Text(_formatPrice(e.value),
                          style: const TextStyle(
                              color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13)),
                      Text(e.key,
                          style: const TextStyle(color: Colors.white38, fontSize: 10)),
                    ],
                  ),
                );
              }).toList(),
            ),
          ],
          if (_orders.isEmpty) ...[
            const SizedBox(height: 12),
            const Text('Belum ada order hari ini',
                style: TextStyle(color: Colors.white38, fontSize: 12)),
          ],
        ],
      ),
    );
  }

  // ─── Tab Section ────────────────────────────────────────────────────

  Widget _buildTabSection() {
    return Column(
      children: [
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.borderColor),
          ),
          child: TabBar(
            controller: _tabController,
            indicator: BoxDecoration(
              gradient: const LinearGradient(colors: AppColors.purpleGradient),
              borderRadius: BorderRadius.circular(12),
            ),
            indicatorSize: TabBarIndicatorSize.tab,
            labelColor: Colors.white,
            unselectedLabelColor: AppColors.textSecondary,
            labelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
            dividerColor: Colors.transparent,
            tabs: [
              Tab(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text('Order'),
                    if (_pendingCount > 0) ...[
                      const SizedBox(width: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                        decoration: BoxDecoration(
                          color: AppColors.orange,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '$_pendingCount',
                          style: const TextStyle(fontSize: 10, color: Colors.white, fontWeight: FontWeight.w800),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const Tab(text: 'Teknisi'),
              const Tab(text: 'Laporan'),
            ],
          ),
        ),
        const SizedBox(height: 16),
        // Tab content — tidak pakai TabBarView agar bisa scroll bersama
        AnimatedBuilder(
          animation: _tabController,
          builder: (_, __) {
            switch (_tabController.index) {
              case 1:
                return _buildTechniciansTab();
              case 2:
                return _buildReportTab();
              default:
                return _buildOrdersTab();
            }
          },
        ),
      ],
    );
  }

  // ─── Tab: Orders ────────────────────────────────────────────────────

  Widget _buildOrdersTab() {
    if (_orders.isEmpty) {
      return _emptyCard('Belum ada order masuk', Icons.receipt_long_rounded);
    }
    return Column(
      children: _orders.map((order) => _OrderRow(
        order: order,
        onAccept: () => _assignOrder(order['id'] as String),
        onComplete: () => _completeOrder(order['id'] as String),
        onCancel: () => _cancelOrder(order['id'] as String),
        formatPrice: _formatPrice,
      )).toList(),
    );
  }

  // ─── Tab: Teknisi ───────────────────────────────────────────────────

  Widget _buildTechniciansTab() {
    if (_technicians.isEmpty) {
      return _emptyCard('Belum ada data teknisi', Icons.engineering_rounded);
    }
    return Column(
      children: _technicians.map((tech) {
        final isOnline = tech['is_online'] == true;
        final name = tech['name'] as String? ?? '-';
        final rating = (tech['rating'] as num?)?.toDouble() ?? 5.0;
        final trips = tech['total_trips'] as int? ?? 0;
        final statusColor =
            isOnline ? AppColors.green : AppColors.textHint;
        final statusLabel = isOnline ? 'Online' : 'Offline';

        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.borderColor),
          ),
          child: Row(
            children: [
              Container(
                width: 44, height: 44,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: isOnline
                        ? AppColors.greenGradient
                        : [AppColors.textHint, AppColors.textHint],
                  ),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(Icons.engineering_rounded, color: Colors.white, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name,
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        const Icon(Icons.star_rounded, color: Color(0xFFFFD43B), size: 12),
                        const SizedBox(width: 3),
                        Text('$rating · $trips trip',
                            style: const TextStyle(
                                color: AppColors.textSecondary, fontSize: 11)),
                      ],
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
                child: Text(statusLabel,
                    style: TextStyle(
                        fontSize: 11, fontWeight: FontWeight.w700, color: statusColor)),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  // ─── Tab: Laporan ───────────────────────────────────────────────────

  Widget _buildReportTab() {
    final items = [
      {'label': 'Total Order', 'value': '${_orders.length}', 'icon': Icons.receipt_rounded, 'color': AppColors.bluePrimary},
      {'label': 'Selesai', 'value': '$_doneCount', 'icon': Icons.check_circle_rounded, 'color': AppColors.green},
      {'label': 'Berjalan', 'value': '$_inProgressCount', 'icon': Icons.timelapse_rounded, 'color': AppColors.orange},
      {'label': 'Pending', 'value': '$_pendingCount', 'icon': Icons.pending_rounded, 'color': AppColors.purple},
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        childAspectRatio: 1.6,
      ),
      itemCount: items.length,
      itemBuilder: (_, i) {
        final item = items[i];
        final color = item['color'] as Color;
        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.borderColor),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Icon(item['icon'] as IconData, color: color, size: 22),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item['value'] as String,
                      style: TextStyle(
                          fontSize: 22, fontWeight: FontWeight.w800, color: color)),
                  Text(item['label'] as String,
                      style: const TextStyle(
                          fontSize: 11, color: AppColors.textSecondary)),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  // ─── Mini Map ────────────────────────────────────────────────────────

  Widget _buildMiniMap() {
    return Container(
      height: 180,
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
          CustomPaint(painter: _MapGridPainter(), size: Size.infinite),
          Positioned(
              top: 60, left: 120,
              child: _MapPin(color: AppColors.purple, icon: Icons.store_rounded)),
          Positioned(
              top: 30, left: 60,
              child: _MapPin(color: AppColors.green, icon: Icons.engineering_rounded, small: true)),
          Positioned(
              top: 80, right: 80,
              child: _MapPin(color: AppColors.green, icon: Icons.engineering_rounded, small: true)),
          Positioned(
              bottom: 40, left: 180,
              child: _MapPin(color: AppColors.orange, icon: Icons.build_rounded, small: true)),
          const Positioned(
            bottom: 10, left: 0, right: 0,
            child: Center(
              child: Text('Area Operasional: Jakarta Pusat',
                  style: TextStyle(color: Colors.white60, fontSize: 11)),
            ),
          ),
        ],
      ),
    );
  }

  // ─── Helpers ─────────────────────────────────────────────────────────

  Widget _emptyCard(String label, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderColor),
      ),
      child: Column(
        children: [
          Icon(icon, color: AppColors.textHint, size: 40),
          const SizedBox(height: 10),
          Text(label,
              style: const TextStyle(
                  color: AppColors.textSecondary, fontSize: 13)),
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

// ─── Order Row ────────────────────────────────────────────────────────────────

class _OrderRow extends StatelessWidget {
  final Map<String, dynamic> order;
  final VoidCallback onAccept;
  final VoidCallback onComplete;
  final VoidCallback onCancel;
  final String Function(double) formatPrice;

  const _OrderRow({
    required this.order,
    required this.onAccept,
    required this.onComplete,
    required this.onCancel,
    required this.formatPrice,
  });

  @override
  Widget build(BuildContext context) {
    final status = order['status'] as String? ?? 'pending';
    final service = order['service_type'] as String? ?? '-';
    final price = (order['price'] as num?)?.toDouble() ?? 0.0;
    final orderId = (order['id'] as String?)?.substring(0, 8).toUpperCase() ?? '-';

    Color statusColor;
    String statusLabel;
    IconData statusIcon;
    switch (status) {
      case 'done':
        statusColor = AppColors.green;
        statusLabel = 'Selesai';
        statusIcon = Icons.check_circle_rounded;
        break;
      case 'in_progress':
        statusColor = AppColors.bluePrimary;
        statusLabel = 'Berjalan';
        statusIcon = Icons.timelapse_rounded;
        break;
      case 'cancelled':
        statusColor = AppColors.red;
        statusLabel = 'Batal';
        statusIcon = Icons.cancel_rounded;
        break;
      default:
        statusColor = AppColors.orange;
        statusLabel = 'Pending';
        statusIcon = Icons.pending_rounded;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: status == 'pending'
              ? AppColors.orange.withOpacity(0.3)
              : AppColors.borderColor,
        ),
        boxShadow: [
          BoxShadow(
            color: statusColor.withOpacity(0.05),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 44, height: 44,
                decoration: BoxDecoration(
                  color: statusColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(statusIcon, color: statusColor, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(service,
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                    const SizedBox(height: 2),
                    Text(
                      '#$orderId',
                      style: const TextStyle(color: AppColors.textHint, fontSize: 11),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: statusColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(statusLabel,
                        style: TextStyle(
                            fontSize: 11, fontWeight: FontWeight.w700, color: statusColor)),
                  ),
                  const SizedBox(height: 4),
                  Text(formatPrice(price),
                      style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                          color: AppColors.green)),
                ],
              ),
            ],
          ),
          // Action buttons — hanya tampil jika belum selesai/batal
          if (status == 'pending' || status == 'in_progress') ...[
            const SizedBox(height: 12),
            Row(
              children: [
                // Batalkan
                Expanded(
                  child: OutlinedButton(
                    onPressed: onCancel,
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: AppColors.borderColor),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                      padding: const EdgeInsets.symmetric(vertical: 9),
                    ),
                    child: const Text('Batalkan',
                        style: TextStyle(
                            color: AppColors.textSecondary,
                            fontWeight: FontWeight.w600,
                            fontSize: 12)),
                  ),
                ),
                const SizedBox(width: 8),
                // Terima / Selesaikan
                Expanded(
                  flex: 2,
                  child: ElevatedButton.icon(
                    onPressed: status == 'pending' ? onAccept : onComplete,
                    icon: Icon(
                      status == 'pending'
                          ? Icons.check_rounded
                          : Icons.done_all_rounded,
                      size: 16,
                    ),
                    label: Text(
                      status == 'pending' ? 'Terima Order' : 'Tandai Selesai',
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor:
                          status == 'pending' ? AppColors.green : AppColors.bluePrimary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 9),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                      elevation: 0,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

// ─── Helpers ──────────────────────────────────────────────────────────────────

class _MapPin extends StatelessWidget {
  final Color color;
  final IconData icon;
  final bool small;
  const _MapPin({required this.color, required this.icon, this.small = false});

  @override
  Widget build(BuildContext context) {
    final size = small ? 30.0 : 40.0;
    return Container(
      width: size, height: size,
      decoration: BoxDecoration(
        color: color, shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 2),
        boxShadow: [BoxShadow(color: color.withOpacity(0.4), blurRadius: 8)],
      ),
      child: Icon(icon, color: Colors.white, size: small ? 15 : 20),
    );
  }
}

class _MapGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final grid = Paint()..color = Colors.white.withOpacity(0.05)..strokeWidth = 1;
    for (double x = 0; x < size.width; x += 30) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), grid);
    }
    for (double y = 0; y < size.height; y += 30) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }
    final road = Paint()
      ..color = Colors.white.withOpacity(0.1)
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
        Offset(0, size.height * 0.5), Offset(size.width, size.height * 0.5), road);
    canvas.drawLine(
        Offset(size.width * 0.45, 0), Offset(size.width * 0.45, size.height), road);
  }

  @override
  bool shouldRepaint(_) => false;
}
