/// Uygulama içindeki tüm route (ekran) isimlerini sabit olarak tanımlar.
/// GetX navigasyonunda string route isimleri kullanılır.
abstract class Routes {
  // Kimlik doğrulama
  static const login = '/login';

  // IT Yetkilisi ekranları
  static const itAnasayfa = '/it-anasayfa';
  static const zimmetVer = '/zimmet-ver';
  static const iadeArizaAl = '/iade-ariza-al';
  static const urunEkle = '/urun-ekle';
  static const urunDuzenle = '/urun-duzenle';
  static const depoKategoriYonetim = '/depo-kategori-yonetim';
  static const kullaniciYonetim = '/kullanici-yonetim';
  static const arizaTakip = '/ariza-takip';
  static const islemGecmisi = '/islem-gecmisi';

  // Personel ekranları
  static const personelAnasayfa = '/personel-anasayfa';
}
