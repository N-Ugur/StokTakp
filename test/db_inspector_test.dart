import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  test('Inspect and test deletion of a user to diagnose why it hangs', () async {
    final client = SupabaseClient(
      'https://tvgbollfctcxxtwywzab.supabase.co',
      'sb_publishable_r6_Y9cwvPPiZ3v7OwAkObQ_LKX88NwK',
    );

    print('--- Database User Deletion Diagnostician ---');
    try {
      final users = await client.from('tbl_kullanici').select('*');
      print('Users in DB:');
      for (var u in users) {
        print('ID: ${u['kullanici_id']}, Ad: ${u['ad_soyad']}, Sicil: ${u['sicil_no']}');
      }

      // Try to find the user that is a device name
      final offendingUser = users.firstWhere(
        (u) => u['ad_soyad'].toString().contains('Dell XPS') || u['sicil_no'].toString().contains('CLK-LPT-002'),
      );

      print('Found offending user: ${offendingUser}');
      final targetId = offendingUser['kullanici_id'];

      print('Attempting to delete foreign key relation tbl_ariza_takip for id $targetId...');
      try {
        await client.from('tbl_ariza_takip').delete().eq('kullanici_id', targetId);
        print('tbl_ariza_takip deleted.');
      } catch (e) {
        print('tbl_ariza_takip delete failed: $e');
      }

      print('Attempting to delete foreign key relation tbl_islem_gecmisi (kullanici_id) for id $targetId...');
      try {
        await client.from('tbl_islem_gecmisi').delete().eq('kullanici_id', targetId);
        print('tbl_islem_gecmisi (kullanici_id) deleted.');
      } catch (e) {
        print('tbl_islem_gecmisi (kullanici_id) delete failed: $e');
      }

      print('Attempting to delete foreign key relation tbl_islem_gecmisi (islem_yapan_id) for id $targetId...');
      try {
        await client.from('tbl_islem_gecmisi').delete().eq('islem_yapan_id', targetId);
        print('tbl_islem_gecmisi (islem_yapan_id) deleted.');
      } catch (e) {
        print('tbl_islem_gecmisi (islem_yapan_id) delete failed: $e');
      }

      print('Attempting to delete foreign key relation tbl_zimmet for id $targetId...');
      try {
        await client.from('tbl_zimmet').delete().eq('kullanici_id', targetId);
        print('tbl_zimmet deleted.');
      } catch (e) {
        print('tbl_zimmet delete failed: $e');
      }

      print('Attempting to delete foreign key relation tbl_bildirim for id $targetId...');
      try {
        await client.from('tbl_bildirim').delete().eq('kullanici_id', targetId);
        print('tbl_bildirim deleted.');
      } catch (e) {
        print('tbl_bildirim delete failed: $e');
      }

      print('Attempting to delete user with ID $targetId from tbl_kullanici...');
      final deleteResult = await client.from('tbl_kullanici').delete().eq('kullanici_id', targetId).select();
      print('User delete successful: $deleteResult');
    } catch (e) {
      print('GENERAL EXCEPTION OCCURRED: $e');
    }
  });
}

