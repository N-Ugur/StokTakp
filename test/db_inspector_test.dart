import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  test('Check other potential notification table names', () async {
    final client = SupabaseClient(
      'https://tvgbollfctcxxtwywzab.supabase.co',
      'sb_publishable_r6_Y9cwvPPiZ3v7OwAkObQ_LKX88NwK',
    );

    final names = ['tbl_mesaj', 'tbl_mesajlar', 'tbl_duyurular', 'tbl_bildirimler', 'tbl_destek', 'tbl_ticket', 'tbl_talep'];
    for (var name in names) {
      try {
        final res = await client.from(name).select('*').limit(1);
        print('$name MEVCUT! Örnek: $res');
      } catch (e) {
        print('$name yok: $e');
      }
    }
  });
}
