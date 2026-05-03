import 'dart:async';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/shared_widgets.dart';
import '../../domain/entities/technician_entity.dart';

class TrackingPage extends StatefulWidget {
  final List<TechnicianEntity> technicians;

  const TrackingPage({super.key, required this.technicians});

  @override
  State<TrackingPage> createState() => _TrackingPageState();
}

class _TrackingPageState extends State<TrackingPage> with TickerProviderStateMixin {
  late AnimationController _pulseCtrl;
  late AnimationController _progressCtrl;
  late Timer _etaTimer;
  int _etaMinutes = 8;
  double _progress = 0.15;
  bool _arrived = false;

  @override
  void initState() {
    super.initState();

    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();

    _progressCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 48),
    )..forward();

    _progressCtrl.addListener(() {
      setState(() => _progress = _progressCtrl.value);
      if (_progressCtrl.value >= 1.0 && !_arrived) {
        setState(() => _arrived = true);
        _showArrivedDialog();
      }
    });

    _etaTimer = Timer.periodic(const Duration(seconds: 6), (_) {
      if (_etaMinutes > 0 && mounted) {
        setState(() => _etaMinutes--);
      }
    });
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    _progressCtrl.dispose();
    _etaTimer.cancel();
    super.dispose();
  }

  void _showArrivedDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72, height: 72,
              decoration: const BoxDecoration(
                gradient: LinearGradient(colors: AppColors.greenGradient),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.check_rounded, color: Colors.white, size: 40),
            ),
            const SizedBox(height: 16),
            const Text(
              'Teknisi Telah Tiba!',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Text(
              '${widget.technicians.first.name} sudah berada di lokasi Anda.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 20),
            GradientButton(
              label: 'Selesai',
              colors: AppColors.greenGradient,
              onPressed: () {
                Navigator.pop(context);
                Navigator.popUntil(context, (r) => r.isFirst);
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tech = widget.technicians.isNotEmpty ? widget.technicians.first : null;

    return Scaffold(
      body: Stack(
        children: [
          // ── Fake Map ──────────────────────────────────────────
          _buildFakeMap(),

          // ── Bottom Sheet ──────────────────────────────────────
          DraggableScrollableSheet(
            initialChildSize: 0.45,
            minChildSize: 0.35,
            maxChildSize: 0.7,
            builder: (_, controller) => Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black12,
                    blurRadius: 24,
                    offset: Offset(0, -4),
                  ),
                ],
              ),
              child: ListView(
                controller: controller,
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
                children: [
                  Center(
                    child: Container(
                      margin: const EdgeInsets.symmetric(vertical: 12),
                      width: 40, height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.borderColor,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  if (tech != null) _buildTechnicianCard(tech),
                  const SizedBox(height: 16),
                  _buildProgressSection(),
                  const SizedBox(height: 16),
                  _buildActionButtons(tech),
                  const SizedBox(height: 16),
                  _buildCancelButton(context),
                ],
              ),
            ),
          ),

          // ── Safe area top ─────────────────────────────────────
          Positioned(
            top: 0, left: 0, right: 0,
            child: Container(
              height: MediaQuery.of(context).padding.top + 56,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.black54, Colors.transparent],
                ),
              ),
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      GestureDetector(
                        onTap: () => Navigator.pop(context),
                        child: Container(
                          width: 38, height: 38,
                          decoration: BoxDecoration(
                            color: Colors.black45,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(Icons.close_rounded, color: Colors.white, size: 20),
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Text(
                        'Tracking Teknisi',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: AppColors.red.withOpacity(0.85),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Row(
                          children: [
                            Icon(Icons.circle, color: Colors.white, size: 8),
                            SizedBox(width: 4),
                            Text(
                              'LIVE',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFakeMap() {
    return Container(
      color: const Color(0xFF1A3060),
      child: CustomPaint(
        painter: _MapPainter(),
        child: Stack(
          children: [
            // Animated pulse ring on user location
            Positioned(
              bottom: MediaQuery.of(context).size.height * 0.35 + 80,
              left: MediaQuery.of(context).size.width * 0.55,
              child: AnimatedBuilder(
                animation: _pulseCtrl,
                builder: (_, __) {
                  final value = _pulseCtrl.value;
                  return Container(
                    width: 60 + value * 30,
                    height: 60 + value * 30,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.bluePrimary.withOpacity(0.15 * (1 - value)),
                    ),
                  );
                },
              ),
            ),
            // User marker
            Positioned(
              bottom: MediaQuery.of(context).size.height * 0.35 + 90,
              left: MediaQuery.of(context).size.width * 0.57,
              child: _buildMapMarker(
                icon: Icons.my_location_rounded,
                color: AppColors.bluePrimary,
                label: 'Anda',
              ),
            ),
            // Technician marker (animated)
            AnimatedPositioned(
              duration: const Duration(seconds: 2),
              curve: Curves.easeInOut,
              bottom: MediaQuery.of(context).size.height * 0.35 + 80 + (_progress * 40),
              left: MediaQuery.of(context).size.width * 0.2 + (_progress * (MediaQuery.of(context).size.width * 0.35)),
              child: _buildMapMarker(
                icon: Icons.build_rounded,
                color: AppColors.green,
                label: 'Teknisi',
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMapMarker({required IconData icon, required Color color, required String label}) {
    return Column(
      children: [
        Container(
          width: 46, height: 46,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 2.5),
            boxShadow: [
              BoxShadow(
                color: color.withOpacity(0.4),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Icon(icon, color: Colors.white, size: 22),
        ),
        Container(
          margin: const EdgeInsets.only(top: 4),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            label,
            style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }

  Widget _buildTechnicianCard(TechnicianEntity tech) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.bgMain,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.borderColor),
      ),
      child: Row(
        children: [
          Container(
            width: 56, height: 56,
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: AppColors.greenGradient),
              borderRadius: BorderRadius.circular(18),
              boxShadow: [
                BoxShadow(
                  color: AppColors.green.withOpacity(0.35),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: const Icon(Icons.person_rounded, color: Colors.white, size: 30),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tech.name,
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    const Icon(Icons.circle, color: AppColors.green, size: 8),
                    const SizedBox(width: 5),
                    const Text(
                      'Sedang menuju Anda',
                      style: TextStyle(color: AppColors.green, fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(Icons.star_rounded, color: Color(0xFFFFD43B), size: 14),
                    const SizedBox(width: 3),
                    Text(
                      '${tech.rating} · ${tech.totalTrips} trip selesai',
                      style: const TextStyle(color: AppColors.textSecondary, fontSize: 11),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.blueAccent,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              children: [
                Text(
                  '$_etaMinutes',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: AppColors.bluePrimary,
                  ),
                ),
                const Text(
                  'menit',
                  style: TextStyle(fontSize: 10, color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProgressSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Text(
              'Status Perjalanan',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
            ),
            const Spacer(),
            Text(
              '${(_progress * 100).toInt()}%',
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.bluePrimary),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: _progress,
            minHeight: 8,
            backgroundColor: AppColors.bgMain,
            valueColor: const AlwaysStoppedAnimation<Color>(AppColors.bluePrimary),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _StepDot(label: 'Diterima', active: true),
            _StepLine(active: _progress > 0.3),
            _StepDot(label: 'Menuju', active: _progress > 0.3),
            _StepLine(active: _progress > 0.7),
            _StepDot(label: 'Tiba', active: _progress >= 1.0),
          ],
        ),
      ],
    );
  }

  Widget _buildActionButtons(TechnicianEntity? tech) {
    return Row(
      children: [
        Expanded(
          child: _ActionBtn(
            icon: Icons.call_rounded,
            label: 'Hubungi',
            color: AppColors.green,
            onTap: () => _showSnack('📞 Menghubungi ${tech?.name ?? 'Teknisi'}...'),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _ActionBtn(
            icon: Icons.chat_bubble_rounded,
            label: 'Chat',
            color: AppColors.bluePrimary,
            onTap: () => _showSnack('💬 Membuka chat...'),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _ActionBtn(
            icon: Icons.share_location_rounded,
            label: 'Bagikan',
            color: AppColors.orange,
            onTap: () => _showSnack('📍 Membagikan lokasi...'),
          ),
        ),
      ],
    );
  }

  Widget _buildCancelButton(BuildContext context) {
    return OutlinedButton(
      onPressed: () => showDialog(
        context: context,
        builder: (_) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text('Batalkan Order?', style: TextStyle(fontWeight: FontWeight.w800)),
          content: const Text('Yakin ingin membatalkan order ini?'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Tidak')),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                Navigator.popUntil(context, (r) => r.isFirst);
              },
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.red),
              child: const Text('Batalkan'),
            ),
          ],
        ),
      ),
      style: OutlinedButton.styleFrom(
        side: const BorderSide(color: AppColors.borderColor),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        padding: const EdgeInsets.symmetric(vertical: 14),
      ),
      child: const Text(
        'Batalkan Order',
        style: TextStyle(color: AppColors.textSecondary, fontWeight: FontWeight.w600),
      ),
    );
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: AppColors.navy,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(seconds: 2),
      ),
    );
  }
}

class _StepDot extends StatelessWidget {
  final String label;
  final bool active;

  const _StepDot({required this.label, required this.active});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 16, height: 16,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: active ? AppColors.bluePrimary : AppColors.borderColor,
            border: Border.all(
              color: active ? AppColors.bluePrimary : AppColors.borderColor,
              width: 2,
            ),
          ),
          child: active
              ? const Icon(Icons.check_rounded, color: Colors.white, size: 10)
              : null,
        ),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(fontSize: 10, color: AppColors.textSecondary)),
      ],
    );
  }
}

class _StepLine extends StatelessWidget {
  final bool active;

  const _StepLine({required this.active});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        height: 2,
        margin: const EdgeInsets.only(bottom: 14),
        color: active ? AppColors.bluePrimary : AppColors.borderColor,
      ),
    );
  }
}

class _ActionBtn extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _ActionBtn({required this.icon, required this.label, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withOpacity(0.2)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 4),
            Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: color)),
          ],
        ),
      ),
    );
  }
}

// ── Fake Map Painter ──────────────────────────────────────────────
class _MapPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = Colors.white.withOpacity(0.05)
      ..strokeWidth = 1;

    // grid
    for (double x = 0; x < size.width; x += 40) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (double y = 0; y < size.height; y += 40) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final roadPaint = Paint()
      ..color = Colors.white.withOpacity(0.12)
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round;

    // horizontal roads
    canvas.drawLine(Offset(0, size.height * 0.35), Offset(size.width, size.height * 0.35), roadPaint);
    canvas.drawLine(Offset(0, size.height * 0.6), Offset(size.width, size.height * 0.6), roadPaint);

    // vertical roads
    canvas.drawLine(Offset(size.width * 0.25, 0), Offset(size.width * 0.25, size.height), roadPaint);
    canvas.drawLine(Offset(size.width * 0.6, 0), Offset(size.width * 0.6, size.height), roadPaint);

    // route line (dashed)
    final routePaint = Paint()
      ..color = const Color(0xFF1A6BFF)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;

    final path = Path()
      ..moveTo(size.width * 0.22, size.height * 0.25)
      ..cubicTo(
        size.width * 0.3, size.height * 0.35,
        size.width * 0.5, size.height * 0.35,
        size.width * 0.6, size.height * 0.3,
      );

    canvas.drawPath(path, routePaint);
  }

  @override
  bool shouldRepaint(_) => false;
}
