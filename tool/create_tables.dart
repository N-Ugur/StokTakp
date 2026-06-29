// ignore_for_file: avoid_print
import 'dart:convert';
import 'dart:io';

/// Bu script, Supabase veritabanında tbl_bildirim tablosunu oluşturur.
/// Çalıştırmak için: dart run tool/create_tables.dart
void main() async {
  const projectRef = 'tvgbollfctcxxtwywzab';
  const serviceKey =
      'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InR2Z2JvbGxmY3RjeHh0d3l3emFiIiwicm9sZSI6InNlcnZpY2Vfcm9sZSIsImlhdCI6MTc4MjEyNjk0OSwiZXhwIjoyMDk3NzAyOTQ5fQ.421pijh7oBVZJpQhYd1kxMcQdFgjJk7tuq3m0dQ7UP8';
  const supabaseUrl = 'https://tvgbollfctcxxtwywzab.supabase.co';

  print('=== Supabase Tablo Oluşturma Scripti ===\n');

  // Önce mevcut tabloları kontrol et (REST API üzerinden)
  final client = HttpClient();

  // --- Yöntem 1: Management API (access_token gerektirir, service_role ile olmaz) ---
  // Bu yöntem çalışmayabilir.

  // --- Yöntem 2: PostgREST ile exec_sql RPC ---
  // Önce exec_sql fonksiyonu oluştur
  print('Adım 1: exec_sql fonksiyonu oluşturuluyor...');

  final createFnSql = '''
CREATE OR REPLACE FUNCTION public.exec_sql(sql text)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
AS \$\$
BEGIN
  EXECUTE sql;
END;
\$\$;
''';

  // Supabase db.supabase.co PostgreSQL connection via REST
  // Alternatif: Supabase'in /pg endpoint'i
  final pgUri = Uri.parse(
    'https://tvgbollfctcxxtwywzab.supabase.co/rest/v1/',
  );

  // tbl_bildirim tablosunu oluşturacak SQL
  const createTableSql = '''
CREATE TABLE IF NOT EXISTS tbl_bildirim (
    bildirim_id SERIAL PRIMARY KEY,
    baslik VARCHAR(255) NOT NULL,
    icerik TEXT NOT NULL,
    tarih TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    kullanici_id INT REFERENCES tbl_kullanici(kullanici_id) ON DELETE CASCADE,
    okundu BOOLEAN DEFAULT FALSE,
    gonderen_id INT REFERENCES tbl_kullanici(kullanici_id) ON DELETE SET NULL
);
ALTER TABLE tbl_bildirim DISABLE ROW LEVEL SECURITY;
''';

  // Management API ile dene
  print('Adım 2: Management API ile tablo oluşturuluyor...');
  final mgmtUri = Uri.parse(
    'https://api.supabase.com/v1/projects/$projectRef/database/query',
  );

  try {
    final request = await client.openUrl('POST', mgmtUri);
    request.headers.set('Authorization', 'Bearer $serviceKey');
    request.headers.set('Content-Type', 'application/json');
    final body = jsonEncode({'query': createTableSql});
    request.headers.contentLength = utf8.encode(body).length;
    request.write(body);
    final response = await request.close();
    final responseBody = await response.transform(utf8.decoder).join();
    print('Management API Status: ${response.statusCode}');
    print('Management API Response: $responseBody');

    if (response.statusCode == 200 || response.statusCode == 201) {
      print('\n✅ Tablo başarıyla oluşturuldu!');
    }
  } catch (e) {
    print('Management API Hatası: $e');
  }

  // Supabase REST API ile doğrula
  print('\nAdım 3: Tablo varlığı REST API ile doğrulanıyor...');
  final verifyUri = Uri.parse('$supabaseUrl/rest/v1/tbl_bildirim?limit=0');
  try {
    final request = await client.openUrl('GET', verifyUri);
    request.headers.set('apikey', serviceKey);
    request.headers.set('Authorization', 'Bearer $serviceKey');
    final response = await request.close();
    final responseBody = await response.transform(utf8.decoder).join();
    print('Verify Status: ${response.statusCode}');
    if (response.statusCode == 200) {
      print('✅ tbl_bildirim tablosu MEVCUT ve erişilebilir!');
    } else {
      print('❌ tbl_bildirim tablosu BULUNAMADI: $responseBody');
    }
  } catch (e) {
    print('Doğrulama hatası: $e');
  }

  client.close();
  print('\n=== Script tamamlandı ===');
}
