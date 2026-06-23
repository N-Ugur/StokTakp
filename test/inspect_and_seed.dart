import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  test('Seed mock categories and devices', () async {
    final client = SupabaseClient(
      'https://tvgbollfctcxxtwywzab.supabase.co',
      'sb_publishable_r6_Y9cwvPPiZ3v7OwAkObQ_LKX88NwK',
    );

    print('--- SEEDING SYSTEM DATABASE ---');

    // 1. Ensure categories exist
    final categoriesToSeed = [
      {'kategori_adi': 'Bilgisayar', 'tur': 'Donanım'},
      {'kategori_adi': 'Monitör', 'tur': 'Donanım'},
      {'kategori_adi': 'Aksesuar', 'tur': 'Donanım'},
    ];

    final Map<String, int> categoryIds = {};

    for (var cat in categoriesToSeed) {
      try {
        final existing = await client
            .from('tbl_kategori')
            .select('kategori_id')
            .eq('kategori_adi', cat['kategori_adi']!)
            .maybeSingle();

        if (existing == null) {
          final inserted = await client.from('tbl_kategori').insert(cat).select().single();
          print('Seeded Category: ${inserted['kategori_adi']} (ID: ${inserted['kategori_id']})');
          categoryIds[cat['kategori_adi']!] = inserted['kategori_id'] as int;
        } else {
          print('Category already exists: ${cat['kategori_adi']} (ID: ${existing['kategori_id']})');
          categoryIds[cat['kategori_adi']!] = existing['kategori_id'] as int;
        }
      } catch (e) {
        print('Error seeding category ${cat['kategori_adi']}: $e');
      }
    }

    // 2. Ensure default depot exists (Normal depot has depo_id = 1)
    final depoId = 1; // From our inspection, depo_id: 1 is 'Normal'

    // 3. Seed mock devices
    final mockDevices = [
      {
        'cihaz_kodu': 'CNV-LPT-001',
        'marka_model': 'MacBook Pro M3 16"',
        'durum': 'Normal',
        'kategori_id': categoryIds['Bilgisayar'],
        'bulundugu_depo_id': depoId,
      },
      {
        'cihaz_kodu': 'CNV-LPT-002',
        'marka_model': 'Dell XPS 15 9530',
        'durum': 'Normal',
        'kategori_id': categoryIds['Bilgisayar'],
        'bulundugu_depo_id': depoId,
      },
      {
        'cihaz_kodu': 'CNV-MON-001',
        'marka_model': 'Asus ProArt 27" 4K',
        'durum': 'Normal',
        'kategori_id': categoryIds['Monitör'],
        'bulundugu_depo_id': depoId,
      },
      {
        'cihaz_kodu': 'CNV-KEY-001',
        'marka_model': 'Logitech MX Keys S',
        'durum': 'Normal',
        'kategori_id': categoryIds['Aksesuar'],
        'bulundugu_depo_id': depoId,
      },
    ];

    print('\nSeeding devices into tbl_cihaz...');
    for (var device in mockDevices) {
      if (device['kategori_id'] == null) {
        print('Skipping device ${device['cihaz_kodu']} due to missing category_id');
        continue;
      }
      try {
        final existing = await client
            .from('tbl_cihaz')
            .select('cihaz_id')
            .eq('cihaz_kodu', device['cihaz_kodu']!)
            .maybeSingle();

        if (existing == null) {
          final inserted = await client.from('tbl_cihaz').insert(device).select().single();
          print('Successfully seeded device: ${inserted['cihaz_kodu']} - ${inserted['marka_model']}');
        } else {
          print('Device already exists: ${device['cihaz_kodu']}');
        }
      } catch (e) {
        print('Error seeding device ${device['cihaz_kodu']}: $e');
      }
    }

    print('\n--- SEEDING COMPLETED SUCCESSFULLY ---');
  });
}
