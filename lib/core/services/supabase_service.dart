import 'package:supabase_flutter/supabase_flutter.dart';

/// Enum untuk role pengguna BengkelGo
enum UserRole { pengguna, teknisi, bengkel, unknown }

/// Model profil user dari Supabase
class UserProfile {
  final String id;
  final String email;
  final String name;
  final UserRole role;
  final String? avatarUrl;
  final String? phone;
  final bool isActive;

  const UserProfile({
    required this.id,
    required this.email,
    required this.name,
    required this.role,
    this.avatarUrl,
    this.phone,
    this.isActive = true,
  });

  factory UserProfile.fromMap(Map<String, dynamic> map) {
    UserRole parseRole(String? r) {
      switch (r) {
        case 'teknisi':
          return UserRole.teknisi;
        case 'bengkel':
          return UserRole.bengkel;
        case 'pengguna':
          return UserRole.pengguna;
        default:
          return UserRole.unknown;
      }
    }

    return UserProfile(
      id: map['id'] as String,
      email: map['email'] as String? ?? '',
      name: map['name'] as String? ?? 'Pengguna',
      role: parseRole(map['role'] as String?),
      avatarUrl: map['avatar_url'] as String?,
      phone: map['phone'] as String?,
      isActive: map['is_active'] as bool? ?? true,
    );
  }
}

/// Service utama untuk Supabase — Auth + Realtime
class SupabaseService {
  // ─── Ganti dengan URL & Anon Key Supabase project Anda ───────────────
  static const String _supabaseUrl = 'https://nvajkeoaatjbgxxnzvin.supabase.co';
  static const String _supabaseAnonKey = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Im52YWprZW9hYXRqYmd4eG56dmluIiwicm9sZSI6ImFub24iLCJpYXQiOjE3Nzc0NTUyNjUsImV4cCI6MjA5MzAzMTI2NX0.TE8zjXBiuJJhu86psUtJUdrmjV7l84Kzvi8DFxhOGPc';
  // ─────────────────────────────────────────────────────────────────────

  static SupabaseClient get client => Supabase.instance.client;

  /// Inisialisasi Supabase — panggil sekali di main()
  static Future<void> initialize() async {
    await Supabase.initialize(
      url: _supabaseUrl,
      anonKey: _supabaseAnonKey,
    );
  }

  // ─── AUTH ─────────────────────────────────────────────────────────────

  /// Login dengan email + password
  static Future<AuthResponse> signInWithEmail({
    required String email,
    required String password,
  }) async {
    return await client.auth.signInWithPassword(
      email: email,
      password: password,
    );
  }

  /// Daftar akun baru
  static Future<AuthResponse> signUpWithEmail({
    required String email,
    required String password,
    required String name,
    required UserRole role,
  }) async {
    final response = await client.auth.signUp(
      email: email,
      password: password,
      data: {
        'name': name,
        'role': role.name,
      },
    );

    // Buat profil di tabel `profiles`
    if (response.user != null) {
      await client.from('profiles').insert({
        'id': response.user!.id,
        'email': email,
        'name': name,
        'role': role.name,
        'is_active': true,
      });
    }

    return response;
  }

  /// Logout
  static Future<void> signOut() async {
    await client.auth.signOut();
  }

  /// User yang sedang login (nullable)
  static User? get currentUser => client.auth.currentUser;

  /// Stream perubahan sesi auth
  static Stream<AuthState> get authStateChanges =>
      client.auth.onAuthStateChange;

  // ─── PROFILE ──────────────────────────────────────────────────────────

  /// Ambil profil user dari tabel `profiles` berdasarkan user id
  static Future<UserProfile?> getUserProfile(String userId) async {
    final data = await client
        .from('profiles')
        .select()
        .eq('id', userId)
        .maybeSingle();

    if (data == null) return null;
    return UserProfile.fromMap(data);
  }

  /// Update profil user
  static Future<void> updateProfile({
    required String userId,
    String? name,
    String? phone,
    String? avatarUrl,
  }) async {
    final updates = <String, dynamic>{};
    if (name != null) updates['name'] = name;
    if (phone != null) updates['phone'] = phone;
    if (avatarUrl != null) updates['avatar_url'] = avatarUrl;
    updates['updated_at'] = DateTime.now().toIso8601String();

    await client.from('profiles').update(updates).eq('id', userId);
  }

  // ─── REALTIME ─────────────────────────────────────────────────────────

  /// Stream realtime untuk tabel `orders`
  /// Otomatis menerima INSERT, UPDATE, DELETE secara live
  static Stream<List<Map<String, dynamic>>> ordersStream({String? userId}) {
    if (userId != null) {
      return client
          .from('orders')
          .stream(primaryKey: ['id']).eq('user_id', userId);
    }

    return client.from('orders').stream(primaryKey: ['id']);
  }

  /// Stream realtime untuk order teknisi tertentu
  static Stream<List<Map<String, dynamic>>> technicianOrdersStream(
      String technicianId) {
    return client
        .from('orders')
        .stream(primaryKey: ['id']).eq('technician_id', technicianId);
  }

  /// Stream realtime untuk order bengkel tertentu
  static Stream<List<Map<String, dynamic>>> bengkelOrdersStream(
      String bengkelId) {
    return client
        .from('orders')
        .stream(primaryKey: ['id']).eq('bengkel_id', bengkelId);
  }

  /// Stream realtime untuk status teknisi
  static Stream<List<Map<String, dynamic>>> techniciansStream() {
    return client
        .from('technicians')
        .stream(primaryKey: ['id']).order('name');
  }

  // ─── ORDERS CRUD ──────────────────────────────────────────────────────

  /// Buat order baru
  static Future<Map<String, dynamic>> createOrder({
    required String userId,
    required String serviceType,
    required double latitude,
    required double longitude,
    required double price,
    String? notes,
  }) async {
    final result = await client
        .from('orders')
        .insert({
          'user_id': userId,
          'service_type': serviceType,
          'latitude': latitude,
          'longitude': longitude,
          'price': price,
          'notes': notes,
          'status': 'pending',
          'created_at': DateTime.now().toIso8601String(),
        })
        .select()
        .single();

    return result;
  }

  /// Update status order
  static Future<void> updateOrderStatus({
    required String orderId,
    required String status,
    String? technicianId,
  }) async {
    final updates = <String, dynamic>{
      'status': status,
      'updated_at': DateTime.now().toIso8601String(),
    };
    if (technicianId != null) updates['technician_id'] = technicianId;

    await client.from('orders').update(updates).eq('id', orderId);
  }
}
