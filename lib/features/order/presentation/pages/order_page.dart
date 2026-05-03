import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/shared_widgets.dart';
import '../../../../core/services/supabase_service.dart';
import '../../domain/entities/location_entity.dart';
import '../bloc/order_bloc.dart';
import '../bloc/order_event.dart';
import '../bloc/order_state.dart';
import 'tracking_page.dart';

class OrderPage extends StatefulWidget {
  final String serviceType;
  final LocationEntity userLocation;
  final IconData serviceIcon;
  final Color serviceColor;
  final Color serviceBgColor;
  final double priceEstimation;
  final bool isSOS;

  const OrderPage({
    super.key,
    required this.serviceType,
    required this.userLocation,
    this.serviceIcon = Icons.build_rounded,
    this.serviceColor = AppColors.bluePrimary,
    this.serviceBgColor = AppColors.blueAccent,
    this.priceEstimation = 100000,
    this.isSOS = false,
  });

  @override
  State<OrderPage> createState() => _OrderPageState();
}

class _OrderPageState extends State<OrderPage> {
  String _selectedPayment = 'Transfer';
  String _notes = '';
  bool _savingToSupabase = false;

  /// Simpan order ke Supabase lalu jalankan BLoC untuk cari teknisi
  Future<void> _placeOrder(BuildContext context) async {
    setState(() => _savingToSupabase = true);
    try {
      final uid = SupabaseService.currentUser?.id;
      if (uid != null) {
        await SupabaseService.createOrder(
          userId: uid,
          serviceType: widget.serviceType,
          latitude: widget.userLocation.latitude,
          longitude: widget.userLocation.longitude,
          price: widget.priceEstimation,
          notes: _notes.isNotEmpty ? _notes : null,
        );
      }
    } catch (_) {
      // Lanjut ke tracking meskipun gagal simpan (mock flow tetap berjalan)
    } finally {
      if (mounted) setState(() => _savingToSupabase = false);
    }

    if (mounted) {
      context.read<OrderBloc>().add(
            CreateOrderEvent(
              serviceType: widget.serviceType,
              userLocation: widget.userLocation,
            ),
          );
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<OrderBloc, OrderState>(
      listener: (context, state) {
        if (state is TechniciansFound) {
          Navigator.pushReplacement(
            context,
            PageRouteBuilder(
              pageBuilder: (_, __, ___) =>
                  TrackingPage(technicians: state.technicians),
              transitionsBuilder: (_, anim, __, child) => SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0.0, 1.0),
                  end: Offset.zero,
                ).animate(
                    CurvedAnimation(parent: anim, curve: Curves.easeOutCubic)),
                child: child,
              ),
            ),
          );
        } else if (state is OrderError) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Gagal: ${state.message}'),
              backgroundColor: AppColors.red,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
          );
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.bgMain,
        appBar: GradientAppBar(
          title: widget.isSOS ? '🚨 SOS Darurat' : 'Konfirmasi Order',
          colors: widget.isSOS ? [AppColors.red, const Color(0xFFFF6B6B)] : AppColors.navyGradient,
        ),
        body: BlocBuilder<OrderBloc, OrderState>(
          builder: (context, state) {
            final isLoading = state is OrderLoading || _savingToSupabase;
            return SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  _buildHero(),
                  const SizedBox(height: 20),
                  _buildDetailCard(),
                  const SizedBox(height: 16),
                  _buildNotesField(),
                  const SizedBox(height: 16),
                  _buildPaymentCard(),
                  const SizedBox(height: 28),
                  GradientButton(
                    label: widget.isSOS
                        ? 'Panggil Bantuan Sekarang!'
                        : 'Cari Teknisi Terdekat',
                    icon: widget.isSOS
                        ? Icons.sos_rounded
                        : Icons.search_rounded,
                    isLoading: isLoading,
                    colors: widget.isSOS
                        ? [AppColors.red, const Color(0xFFFF6B6B)]
                        : AppColors.blueGradient,
                    onPressed: () => _placeOrder(context),
                  ),
                  const SizedBox(height: 12),
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text(
                      'Batalkan',
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildHero() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.borderColor),
        boxShadow: [
          BoxShadow(
            color: widget.serviceColor.withOpacity(0.08),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            width: 88, height: 88,
            decoration: BoxDecoration(
              color: widget.serviceBgColor,
              borderRadius: BorderRadius.circular(28),
              border: Border.all(
                  color: widget.serviceColor.withOpacity(0.2), width: 2),
            ),
            child: Icon(widget.serviceIcon, color: widget.serviceColor, size: 46),
          ),
          const SizedBox(height: 14),
          Text(
            widget.serviceType,
            style: const TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary),
          ),
          const SizedBox(height: 4),
          Text(
            widget.isSOS
                ? 'Bantuan darurat segera dikirim!'
                : 'Layanan darurat kendaraan',
            style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailCard() {
    final rows = [
      {
        'icon': Icons.location_on_rounded,
        'iconColor': AppColors.red,
        'label': 'Lokasi Anda',
        'value': 'Jakarta Pusat, DKI Jakarta',
      },
      {
        'icon': Icons.schedule_rounded,
        'iconColor': AppColors.orange,
        'label': 'Estimasi Tiba',
        'value': widget.isSOS ? '5–8 menit (prioritas)' : '8–12 menit',
      },
      {
        'icon': Icons.attach_money_rounded,
        'iconColor': AppColors.green,
        'label': 'Estimasi Harga',
        'value': widget.isSOS
            ? 'Gratis — darurat!'
            : 'Rp ${_formatPrice(widget.priceEstimation)}',
        'highlight': true,
      },
      {
        'icon': Icons.star_rounded,
        'iconColor': const Color(0xFFFFD43B),
        'label': 'Rating Area',
        'value': '4.9 · Teknisi tersedia',
      },
    ];

    return GlassCard(
      child: Column(
        children: List.generate(rows.length, (i) {
          final row = rows[i];
          final isLast = i == rows.length - 1;
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Row(
                  children: [
                    Container(
                      width: 40, height: 40,
                      decoration: BoxDecoration(
                        color: (row['iconColor'] as Color).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(row['icon'] as IconData,
                          color: row['iconColor'] as Color, size: 20),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            row['label'] as String,
                            style: const TextStyle(
                                fontSize: 11, color: AppColors.textSecondary),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            row['value'] as String,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: (row['highlight'] == true)
                                  ? AppColors.green
                                  : AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (!isLast) const AppDivider(),
            ],
          );
        }),
      ),
    );
  }

  Widget _buildNotesField() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.notes_rounded, color: AppColors.textSecondary, size: 18),
              SizedBox(width: 8),
              Text('Catatan untuk Teknisi',
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary)),
            ],
          ),
          const SizedBox(height: 10),
          TextField(
            maxLines: 2,
            onChanged: (v) => _notes = v,
            style: const TextStyle(fontSize: 13, color: AppColors.textPrimary),
            decoration: InputDecoration(
              hintText: 'Contoh: Ban depan kiri bocor, kendaraan di pinggir jalan...',
              hintStyle: TextStyle(
                  color: AppColors.textHint.withOpacity(0.7), fontSize: 12),
              filled: true,
              fillColor: AppColors.bgMain,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentCard() {
    final options = [
      {'label': 'Transfer', 'icon': Icons.credit_card_rounded},
      {'label': 'Tunai', 'icon': Icons.money_rounded},
      {'label': 'GoPay', 'icon': Icons.phone_android_rounded},
    ];

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Metode Pembayaran',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
          const SizedBox(height: 14),
          Row(
            children: options.map((opt) {
              final label = opt['label'] as String;
              final selected = _selectedPayment == label;
              return Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _selectedPayment = label),
                  child: Container(
                    margin: EdgeInsets.only(right: label == 'GoPay' ? 0 : 10),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: selected ? AppColors.blueAccent : AppColors.bgMain,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: selected
                            ? AppColors.bluePrimary
                            : AppColors.borderColor,
                        width: selected ? 1.5 : 1,
                      ),
                    ),
                    child: Column(
                      children: [
                        Icon(opt['icon'] as IconData,
                            color: selected
                                ? AppColors.bluePrimary
                                : AppColors.textSecondary,
                            size: 22),
                        const SizedBox(height: 4),
                        Text(
                          label,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: selected
                                ? AppColors.bluePrimary
                                : AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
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
