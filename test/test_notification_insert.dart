import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  test('Test tbl_bildirim insertion', () async {
    final client = SupabaseClient(
      'https://tvgbollfctcxxtwywzab.supabase.co',
      'sb_publishable_r6_Y9cwvPPiZ3v7OwAkObQ_LKX88NwK', // publishable key from main.dart
    );

    try {
      print('Attempting to insert dummy notification...');
      final response = await client.from('tbl_bildirim').insert({
        'baslik': 'Sistem Bakımı',
        'icerik': 'Test notification from Dart test',
        'okundu': false,
      }).select();
      print('Insert success: $response');
    } catch (e) {
      print('Insert failed: $e');
    }
  });
}
