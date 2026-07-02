import "package:flutter/material.dart";
import "package:get/get.dart";
import "../controllers/kullanici_controller.dart";
import "../controllers/auth_controller.dart";
import "../theme/app_theme.dart";
import "../widgets/common_widgets.dart";

class KullaniciYonetimScreen extends StatefulWidget {
  const KullaniciYonetimScreen({super.key});

  @override
  State<KullaniciYonetimScreen> createState() => _KullaniciYonetimScreenState();
}

class _KullaniciYonetimScreenState extends State<KullaniciYonetimScreen>
    with SingleTickerProviderStateMixin {
  final KullaniciController controller = Get.put(KullaniciController());
  late AnimationController _animController;
  late Animation<double> _fadeAnim;
  
  bool _isSelectionMode = false;
  final Set<Map<String, dynamic>> _selectedUsers = {};

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _fadeAnim = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _animController, curve: Curves.easeOut));
    _animController.forward();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  void _onSilmeTiklandi(Map<String, dynamic> hedefKullanici) async {
    Get.dialog(
      const Center(
        child: CircularProgressIndicator(color: AppColors.celikelGold),
      ),
      barrierDismissible: false,
    );

    final aktifZimmetler = await controller.aktifZimmetleriSorgula(
      hedefKullanici["kullanici_id"],
    );
    Get.back(); // Loader kapat

    final hasZimmet = aktifZimmetler.isNotEmpty;

    bool isDeleting = false;

    Get.dialog(
      StatefulBuilder(
        builder: (context, setDialogState) {

          return AlertDialog(
            backgroundColor: AppColors.bgCard,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(
                color: hasZimmet
                    ? AppColors.error.withValues(alpha: 0.4)
                    : AppColors.celikelGold.withValues(alpha: 0.2),
                width: 1.5,
              ),
            ),
            title: Row(
              children: [
                Icon(
                  hasZimmet
                      ? Icons.warning_amber_rounded
                      : Icons.person_remove_outlined,
                  color: hasZimmet ? AppColors.error : AppColors.celikelGold,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    hasZimmet ? "Kullanıcı Silinemez!" : "Kullanıcıyı Sil",
                    style: const TextStyle(
                      fontFamily: "Inter",
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w600,
                      fontSize: 17,
                    ),
                  ),
                ),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "${hedefKullanici["ad_soyad"]} (Sicil: ${hedefKullanici["sicil_no"]}) isimli kullanıcıyı sistemden silmek istediğinize emin misiniz?",
                  style: const TextStyle(
                    fontFamily: "Inter",
                    color: AppColors.textSecondary,
                    fontSize: 14,
                  ),
                ),
                if (hasZimmet) ...[
                  const SizedBox(height: 16),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.error.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: AppColors.error.withValues(alpha: 0.25),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          "Kullanıcının Üzerindeki Aktif Cihazlar:",
                          style: TextStyle(
                            fontFamily: "Inter",
                            color: AppColors.error,
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 8),
                        ...aktifZimmetler.map((z) {
                          final cihaz = z["tbl_cihaz"] ?? {};
                          final markaModel =
                              cihaz["marka_model"] ?? "Bilinmeyen Cihaz";
                          final kod = cihaz["cihaz_kodu"] ?? "—";
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.qr_code_2_rounded,
                                  color: AppColors.textSecondary,
                                  size: 14,
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    "$markaModel ($kod)",
                                    style: const TextStyle(
                                      fontFamily: "Inter",
                                      color: AppColors.textPrimary,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                        const SizedBox(height: 8),
                        const Text(
                          "Lütfen kullanıcıyı silmeden önce bu cihazları 'İade / Arıza Al' ekranından depoya iade alın.",
                          style: TextStyle(
                            fontFamily: "Inter",
                            color: AppColors.textSecondary,
                            fontSize: 11,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ] else ...[
                  const SizedBox(height: 12),
                  const Text(
                    "Bu işlem geri alınamaz.",
                    style: TextStyle(
                      fontFamily: "Inter",
                      color: AppColors.textHint,
                      fontSize: 12,
                    ),
                  ),
                ],
              ],
            ),
            actions: isDeleting
                ? [
                    const Padding(
                      padding: EdgeInsets.all(12),
                      child: Center(
                        child: CircularProgressIndicator(color: AppColors.celikelGold),
                      ),
                    )
                  ]
                : [
                    TextButton(
                      onPressed: () => Get.back(),
                      child: Text(
                        hasZimmet ? "Kapat" : "İptal",
                        style: const TextStyle(
                          fontFamily: "Inter",
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                    if (!hasZimmet)
                      TextButton(
                        onPressed: () async {
                          setDialogState(() {
                            isDeleting = true;
                          });
                          try {
                            final res = await controller.kullaniciSil(
                              hedefKullanici["kullanici_id"],
                            );
                            if (Get.isDialogOpen ?? false) {
                              Get.back(); // Pop the confirm dialog
                            }
                            if (res) {
                              Get.snackbar(
                                "Başarılı",
                                "Kullanıcı başarıyla silindi.",
                                backgroundColor: AppColors.success,
                                colorText: Colors.white,
                              );
                            }
                          } catch (e) {
                            setDialogState(() {
                              isDeleting = false;
                            });
                            Get.snackbar(
                              "Hata",
                              "Kullanıcı silinirken hata oluştu: $e",
                              backgroundColor: AppColors.error,
                              colorText: Colors.white,
                            );
                          }
                        },
                        child: const Text(
                          "Sil",
                          style: TextStyle(
                            fontFamily: "Inter",
                            color: AppColors.error,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                  ],
          );
        },
      ),
    );
  }

  void _topluSilOnayi() async {
    if (_selectedUsers.isEmpty) return;

    // Yükleme göster
    Get.dialog(
      const Center(
        child: CircularProgressIndicator(color: AppColors.celikelGold),
      ),
      barrierDismissible: false,
    );

    final list = _selectedUsers.toList();
    // Paralel olarak zimmets kontrolü yap
    final results = await Future.wait(
      list.map((u) => controller.aktifZimmetleriSorgula(u["kullanici_id"])),
    );

    if (Get.isDialogOpen ?? false) {
      Get.back(); // Loader kapat
    }

    final List<Map<String, dynamic>> usersWithZimmets = [];
    final List<Map<String, dynamic>> eligibleUsers = [];

    for (int i = 0; i < list.length; i++) {
      final user = list[i];
      final zimmets = results[i];
      if (zimmets.isNotEmpty) {
        usersWithZimmets.add({
          "user": user,
          "zimmets": zimmets,
        });
      } else {
        eligibleUsers.add(user);
      }
    }

    final hasZimmets = usersWithZimmets.isNotEmpty;
    final hasEligible = eligibleUsers.isNotEmpty;

    bool isDeleting = false;

    Get.dialog(
      StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            backgroundColor: AppColors.bgCard,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(
                color: hasZimmets
                    ? AppColors.error.withValues(alpha: 0.4)
                    : AppColors.celikelGold.withValues(alpha: 0.2),
                width: 1.5,
              ),
            ),
            title: Row(
              children: [
                Icon(
                  hasZimmets ? Icons.warning_amber_rounded : Icons.person_remove_outlined,
                  color: hasZimmets ? AppColors.error : AppColors.celikelGold,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    hasEligible 
                        ? "Seçilenleri Sil" 
                        : "Kullanıcılar Silinemez!",
                    style: const TextStyle(
                      fontFamily: "Inter",
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w600,
                      fontSize: 17,
                    ),
                  ),
                ),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (hasZimmets) ...[
                    Text(
                      "Aşağıdaki ${usersWithZimmets.length} kullanıcının üzerinde aktif zimmet bulunmaktadır. Bu kullanıcılar silinemez. Lütfen önce üzerlerindeki cihazları depoya iade alın:",
                      style: const TextStyle(
                        fontFamily: "Inter",
                        color: AppColors.error,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.error.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AppColors.error.withValues(alpha: 0.2),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: usersWithZimmets.map((item) {
                          final user = item["user"];
                          final List<dynamic> zimmets = item["zimmets"];
                          final cihazlarStr = zimmets.map((z) {
                            final cihaz = z["tbl_cihaz"] ?? {};
                            return "${cihaz["marka_model"] ?? "Cihaz"} (${cihaz["cihaz_kodu"] ?? "—"})";
                          }).join(", ");
                          
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Text(
                              "• ${user["ad_soyad"]} (${user["sicil_no"]}):\n  [Zimmetler: $cihazlarStr]",
                              style: const TextStyle(
                                fontFamily: "Inter",
                                color: AppColors.textPrimary,
                                fontSize: 12,
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  if (hasEligible) ...[
                    Text(
                      "Geriye kalan ${eligibleUsers.length} adet uygun kullanıcıyı sistemden silmek istediğinize emin misiniz?",
                      style: const TextStyle(
                        fontFamily: "Inter",
                        color: AppColors.textPrimary,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      eligibleUsers.map((u) => u["ad_soyad"]).join(", "),
                      style: const TextStyle(
                        fontFamily: "Inter",
                        color: AppColors.textHint,
                        fontSize: 12,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      "Bu işlem geri alınamaz.",
                      style: TextStyle(
                        fontFamily: "Inter",
                        color: AppColors.textHint,
                        fontSize: 12,
                      ),
                    ),
                  ] else ...[
                    const Text(
                      "Seçilen tüm kullanıcıların üzerinde aktif cihaz bulunduğu için silinebilecek uygun kullanıcı kalmamıştır.",
                      style: TextStyle(
                        fontFamily: "Inter",
                        color: AppColors.textSecondary,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            actions: isDeleting
                ? [
                    const Padding(
                      padding: EdgeInsets.all(12),
                      child: Center(
                        child: CircularProgressIndicator(color: AppColors.celikelGold),
                      ),
                    )
                  ]
                : [
                    TextButton(
                      onPressed: () => Get.back(),
                      child: Text(
                        hasEligible ? "İptal" : "Kapat",
                        style: const TextStyle(
                          fontFamily: "Inter",
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                    if (hasEligible)
                      TextButton(
                        onPressed: () async {
                          setDialogState(() {
                            isDeleting = true;
                          });
                          try {
                            int deletedCount = 0;
                            for (var user in eligibleUsers) {
                              await controller.kullaniciSil(user["kullanici_id"]);
                              deletedCount++;
                            }
                            
                            if (Get.isDialogOpen ?? false) {
                              Get.back(); // Pop the dialog
                            }
                            
                            setState(() {
                              _isSelectionMode = false;
                              _selectedUsers.clear();
                            });
                            
                            Get.snackbar(
                              "Başarılı",
                              "$deletedCount kullanıcı başarıyla silindi.",
                              backgroundColor: AppColors.success,
                              colorText: Colors.white,
                            );
                          } catch (e) {
                            setDialogState(() {
                              isDeleting = false;
                            });
                            Get.snackbar(
                              "Hata",
                              "Toplu silme işleminde hata: $e",
                              backgroundColor: AppColors.error,
                              colorText: Colors.white,
                            );
                          }
                        },
                        child: const Text(
                          "Sil",
                          style: TextStyle(
                            fontFamily: "Inter",
                            color: AppColors.error,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                  ],
          );
        },
      ),
    );
  }

  void _yeniKullaniciEklePanel() {
    Get.bottomSheet(
      _YeniKullaniciFormPanel(
        roller: controller.rollerListesi,
        mevcutKullanicilar: controller.kullanicilarListesi,
        onKullaniciEklendi: () {
          Get.back();
          controller.fetchKullanicilar();
        },
      ),
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
    );
  }

  void _kullaniciDuzenlePanel(Map<String, dynamic> user) {
    Get.bottomSheet(
      _KullaniciDuzenleFormPanel(
        user: user,
        roller: controller.rollerListesi,
        onKullaniciGuncellendi: () {
          Get.back();
          controller.fetchKullanicilar();
        },
      ),
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgDark,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        title: Text(
          _isSelectionMode 
              ? "${_selectedUsers.length} Seçildi"
              : "Kullanıcı Yönetimi",
          style: const TextStyle(
            fontFamily: "Inter",
            color: AppColors.textPrimary,
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
        leading: _isSelectionMode
            ? IconButton(
                icon: const Icon(
                  Icons.close_rounded,
                  color: AppColors.error,
                  size: 24,
                ),
                onPressed: () {
                  setState(() {
                    _isSelectionMode = false;
                    _selectedUsers.clear();
                  });
                },
              )
            : IconButton(
                icon: const Icon(
                  Icons.arrow_back_ios_new_rounded,
                  color: AppColors.celikelGold,
                  size: 20,
                ),
                onPressed: () => Get.back(),
              ),
        actions: _isSelectionMode
            ? [
                IconButton(
                  tooltip: "Seçimleri Yönet",
                  icon: const Icon(
                    Icons.select_all_rounded,
                    color: AppColors.celikelGold,
                  ),
                  onPressed: () {
                    final currentUserId = Get.find<AuthController>().kullanici.value?["kullanici_id"];
                    final listWithoutMe = controller.kullanicilarListesi.where((u) => u["kullanici_id"] != currentUserId).toList();
                    setState(() {
                      if (_selectedUsers.length == listWithoutMe.length) {
                        _selectedUsers.clear();
                      } else {
                        _selectedUsers.clear();
                        _selectedUsers.addAll(listWithoutMe);
                      }
                    });
                  },
                ),
                IconButton(
                  tooltip: "Seçilenleri Sil",
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    color: AppColors.error,
                  ),
                  onPressed: _selectedUsers.isEmpty ? null : _topluSilOnayi,
                ),
              ]
            : [
                IconButton(
                  tooltip: "Çoklu Seçim",
                  icon: const Icon(
                    Icons.playlist_add_check_rounded,
                    color: AppColors.celikelGold,
                  ),
                  onPressed: () {
                    setState(() {
                      _isSelectionMode = true;
                    });
                  },
                ),
                IconButton(
                  tooltip: "Excel Olarak İndir",
                  icon: const Icon(
                    Icons.file_download_rounded,
                    color: Colors.blueAccent,
                  ),
                  onPressed: () => controller.kullanicilariExcelIndir(),
                ),
                IconButton(
                  tooltip: "Excel'den Toplu Ekle",
                  icon: const Icon(
                    Icons.upload_file_rounded,
                    color: AppColors.celikelGold,
                  ),
                  onPressed: () => controller.topluKullaniciEkleExcel(),
                ),
                IconButton(
                  icon: const Icon(
                    Icons.refresh_rounded,
                    color: AppColors.celikelGold,
                  ),
                  onPressed: () => controller.fetchKullanicilar(),
                ),
              ],
      ),
      body: Stack(
        children: [
          const Positioned.fill(child: AnimatedParticleBackground()),
          Obx(() {
            if (controller.isLoading.value) {
              return const Center(
                child: CircularProgressIndicator(color: AppColors.celikelGold),
              );
            }
            if (controller.kullanicilarListesi.isEmpty) {
              return const Center(
                child: Text(
                  "Kayıtlı kullanıcı bulunamadı.",
                  style: TextStyle(
                    fontFamily: "Inter",
                    color: AppColors.textSecondary,
                  ),
                ),
              );
            }
            return SafeArea(
              child: FadeTransition(
                opacity: _fadeAnim,
                child: ListView.builder(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 90),
                  itemCount: controller.kullanicilarListesi.length,
                  itemBuilder: (context, index) {
                    final user = controller.kullanicilarListesi[index];
                    final currentUserId = Get.find<AuthController>()
                        .kullanici
                        .value?["kullanici_id"];
                    final isMe = user["kullanici_id"] == currentUserId;
                    final rolAdi = user["tbl_rol"] != null
                        ? user["tbl_rol"]["rol_adi"]
                        : (user["rol_id"] == 1
                              ? "IT Yetkilisi"
                              : "Normal Personel");

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Container(
                        decoration: BoxDecoration(
                          color: AppColors.bgCard,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: isMe
                                ? AppColors.celikelGold.withValues(alpha: 0.35)
                                : AppColors.celikelGold.withValues(alpha: 0.1),
                            width: 1,
                          ),
                        ),
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          onTap: () {
                            if (_isSelectionMode) {
                              if (isMe) return;
                              setState(() {
                                final contains = _selectedUsers.any((u) => u["kullanici_id"] == user["kullanici_id"]);
                                if (contains) {
                                  _selectedUsers.removeWhere((u) => u["kullanici_id"] == user["kullanici_id"]);
                                } else {
                                  _selectedUsers.add(user);
                                }
                              });
                            }
                          },
                          onLongPress: () {
                            if (!_isSelectionMode && !isMe) {
                              setState(() {
                                _isSelectionMode = true;
                                _selectedUsers.add(user);
                              });
                            }
                          },
                          leading: _isSelectionMode
                              ? Checkbox(
                                  activeColor: AppColors.celikelGold,
                                  checkColor: AppColors.celikelDarkest,
                                  side: const BorderSide(color: AppColors.textHint),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                                  value: _selectedUsers.any((u) => u["kullanici_id"] == user["kullanici_id"]),
                                  onChanged: isMe
                                      ? null
                                      : (bool? val) {
                                          setState(() {
                                            if (val == true) {
                                              _selectedUsers.add(user);
                                            } else {
                                              _selectedUsers.removeWhere((u) => u["kullanici_id"] == user["kullanici_id"]);
                                            }
                                          });
                                        },
                                )
                              : CircleAvatar(
                                  backgroundColor: isMe
                                      ? AppColors.celikelGold.withValues(alpha: 0.2)
                                      : AppColors.celikelDark,
                                  child: Icon(
                                    user["rol_id"] == 1
                                        ? Icons.admin_panel_settings_outlined
                                        : Icons.person_outline_rounded,
                                    color: isMe
                                        ? AppColors.celikelGold
                                        : AppColors.textPrimary,
                                  ),
                                ),
                          title: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  user["ad_soyad"],
                                  style: const TextStyle(
                                    fontFamily: "Inter",
                                    color: AppColors.textPrimary,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              if (isMe)
                                Container(
                                  margin: const EdgeInsets.only(left: 8),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.celikelGold.withValues(
                                      alpha: 0.15,
                                    ),
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(
                                      color: AppColors.celikelGold.withValues(
                                        alpha: 0.3,
                                      ),
                                    ),
                                  ),
                                  child: const Text(
                                    "SİZ",
                                    style: TextStyle(
                                      fontFamily: "Inter",
                                      color: AppColors.celikelGold,
                                      fontSize: 9,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 4),
                              Text(
                                "Sicil No: ${user["sicil_no"]}",
                                style: const TextStyle(
                                  fontFamily: "Inter",
                                  color: AppColors.textSecondary,
                                  fontSize: 12,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                "Rol: $rolAdi",
                                style: TextStyle(
                                  fontFamily: "Inter",
                                  color: user["rol_id"] == 1
                                      ? AppColors.celikelGoldLight
                                      : AppColors.textHint,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                          trailing: _isSelectionMode
                              ? null
                              : Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      icon: const Icon(
                                        Icons.edit_outlined,
                                        color: AppColors.celikelGold,
                                      ),
                                      onPressed: () => _kullaniciDuzenlePanel(user),
                                      tooltip: "Kullanıcıyı Düzenle",
                                    ),
                                    if (!isMe)
                                      IconButton(
                                        icon: const Icon(
                                          Icons.delete_outline_rounded,
                                          color: AppColors.error,
                                        ),
                                        onPressed: () => _onSilmeTiklandi(user),
                                        tooltip: "Kullanıcıyı Sil",
                                      ),
                                  ],
                                ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            );
          }),
        ],
      ),
      floatingActionButton: _isSelectionMode
          ? null
          : FloatingActionButton(
              backgroundColor: AppColors.celikelGold,
              foregroundColor: AppColors.celikelDarkest,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              elevation: 6,
              onPressed: _yeniKullaniciEklePanel,
              child: const Icon(Icons.add_rounded, size: 28),
            ),
    );
  }
}

class _YeniKullaniciFormPanel extends StatefulWidget {
  final List<Map<String, dynamic>> roller;
  final List<Map<String, dynamic>> mevcutKullanicilar;
  final VoidCallback onKullaniciEklendi;

  const _YeniKullaniciFormPanel({
    required this.roller,
    required this.mevcutKullanicilar,
    required this.onKullaniciEklendi,
  });

  @override
  State<_YeniKullaniciFormPanel> createState() =>
      _YeniKullaniciFormPanelState();
}

class _YeniKullaniciFormPanelState extends State<_YeniKullaniciFormPanel> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _adSoyadController = TextEditingController();
  final TextEditingController _sicilController = TextEditingController();
  final TextEditingController _sifreController = TextEditingController();

  Map<String, dynamic>? _secilenRol;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    if (widget.roller.isNotEmpty) {
      final normalPersonel = widget.roller.firstWhere(
        (rol) => rol["rol_id"] == 2,
        orElse: () => widget.roller.first,
      );
      _secilenRol = normalPersonel;
    }
  }

  @override
  void dispose() {
    _adSoyadController.dispose();
    _sicilController.dispose();
    _sifreController.dispose();
    super.dispose();
  }

  void _kaydet() async {
    if (_formKey.currentState!.validate()) {
      if (_secilenRol == null) {
        Get.snackbar(
          "Hata",
          "Lütfen bir rol seçin.",
          backgroundColor: AppColors.error,
        );
        return;
      }

      final sicil = _sicilController.text.trim();

      final sicilVarMi = widget.mevcutKullanicilar.any(
        (u) =>
            u["sicil_no"].toString().trim().toLowerCase() ==
            sicil.toLowerCase(),
      );

      if (sicilVarMi) {
        Get.snackbar(
          "Hata",
          "Bu sicil numarasına sahip bir kullanıcı zaten kayıtlı.",
          backgroundColor: AppColors.error,
        );
        return;
      }

      setState(() => _isSubmitting = true);

      final adSoyad = _adSoyadController.text.trim();
      final sifre = _sifreController.text.trim();

      final success = await Get.find<KullaniciController>().kullaniciEkle(
        adSoyad,
        sicil,
        sifre,
        _secilenRol!["rol_id"],
      );
      setState(() => _isSubmitting = false);
      if (success) {
        widget.onKullaniciEklendi();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.bgDark,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(24),
          topRight: Radius.circular(24),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black54,
            blurRadius: 20,
            offset: Offset(0, -5),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 48,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.textHint.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                "Yeni Kullanıcı Hesabı Ekle",
                style: TextStyle(
                  fontFamily: "Inter",
                  color: AppColors.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 24),
              CustomTextField(
                controller: _adSoyadController,
                label: "Ad Soyad",
                hint: "Örn: Ahmet Yılmaz",
                prefixIcon: Icons.person_outline_rounded,
                textInputAction: TextInputAction.next,
                validator: (value) {
                  if (value == null || value.trim().isEmpty)
                    return "Lütfen ad soyad bilgisini girin";
                  return null;
                },
              ),
              const SizedBox(height: 20),
              CustomTextField(
                controller: _sicilController,
                label: "Sicil Numarası",
                hint: "Örn: 10423",
                prefixIcon: Icons.badge_outlined,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.next,
                validator: (value) {
                  if (value == null || value.trim().isEmpty)
                    return "Lütfen sicil numarasını girin";
                  return null;
                },
              ),
              const SizedBox(height: 20),
              CustomTextField(
                controller: _sifreController,
                label: "Şifre",
                hint: "Hesap giriş şifresi",
                prefixIcon: Icons.lock_outline_rounded,
                isPassword: true,
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => _kaydet(),
                validator: (value) {
                  if (value == null || value.trim().isEmpty)
                    return "Lütfen şifre girin";
                  if (value.trim().length < 4)
                    return "Şifre en az 4 karakter olmalıdır";
                  return null;
                },
              ),
              const SizedBox(height: 20),
              const Text(
                "Hesap Rolü Yetkilendirmesi",
                style: TextStyle(
                  fontFamily: "Inter",
                  color: AppColors.textSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.0,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                height: 56,
                decoration: BoxDecoration(
                  color: AppColors.bgInput,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFF1E4A5E), width: 1),
                ),
                alignment: Alignment.center,
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<Map<String, dynamic>>(
                    value: _secilenRol,
                    isExpanded: true,
                    dropdownColor: AppColors.bgCard,
                    icon: const Padding(
                      padding: EdgeInsets.only(right: 16),
                      child: Icon(
                        Icons.keyboard_arrow_down_rounded,
                        color: AppColors.textHint,
                      ),
                    ),
                    items: widget.roller.map((rol) {
                      return DropdownMenuItem<Map<String, dynamic>>(
                        value: rol,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Text(
                            rol["rol_adi"],
                            style: const TextStyle(
                              fontFamily: "Inter",
                              color: AppColors.textPrimary,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                    onChanged: (value) {
                      setState(() => _secilenRol = value);
                    },
                  ),
                ),
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  onPressed: _isSubmitting ? null : _kaydet,
                  style: ElevatedButton.styleFrom(
                    padding: EdgeInsets.zero,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Ink(
                    decoration: BoxDecoration(
                      gradient: AppColors.buttonGradient,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Container(
                      alignment: Alignment.center,
                      child: _isSubmitting
                          ? const SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(
                                color: AppColors.celikelDarkest,
                                strokeWidth: 3,
                              ),
                            )
                          : const Text(
                              "KULLANICIYI KAYDET",
                              style: TextStyle(
                                fontFamily: "Inter",
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: AppColors.celikelDarkest,
                                letterSpacing: 1.2,
                              ),
                            ),
                    ),
                  ),
                ),
              ),
              SizedBox(height: bottomPadding),
            ],
          ),
        ),
      ),
    );
  }
}

class _KullaniciDuzenleFormPanel extends StatefulWidget {
  final Map<String, dynamic> user;
  final List<Map<String, dynamic>> roller;
  final VoidCallback onKullaniciGuncellendi;

  const _KullaniciDuzenleFormPanel({
    required this.user,
    required this.roller,
    required this.onKullaniciGuncellendi,
  });

  @override
  State<_KullaniciDuzenleFormPanel> createState() =>
      _KullaniciDuzenleFormPanelState();
}

class _KullaniciDuzenleFormPanelState
    extends State<_KullaniciDuzenleFormPanel> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _adSoyadController;
  late TextEditingController _sicilController;
  late TextEditingController _sifreController;

  Map<String, dynamic>? _secilenRol;
  bool _isSubmitting = false;
  late bool _isMe;

  @override
  void initState() {
    super.initState();
    _adSoyadController = TextEditingController(text: widget.user["ad_soyad"]);
    _sicilController = TextEditingController(
      text: widget.user["sicil_no"]?.toString(),
    );
    _sifreController = TextEditingController();

    _isMe =
        widget.user["kullanici_id"] ==
        Get.find<AuthController>().kullanici.value?["kullanici_id"];

    if (widget.roller.isNotEmpty) {
      _secilenRol = widget.roller.firstWhere(
        (rol) => rol["rol_id"] == widget.user["rol_id"],
        orElse: () => widget.roller.first,
      );
    }
  }

  @override
  void dispose() {
    _adSoyadController.dispose();
    _sicilController.dispose();
    _sifreController.dispose();
    super.dispose();
  }

  void _kaydet() async {
    if (_formKey.currentState!.validate()) {
      if (_secilenRol == null) {
        Get.snackbar(
          "Hata",
          "Lütfen bir rol seçin.",
          backgroundColor: AppColors.error,
        );
        return;
      }

      setState(() => _isSubmitting = true);

      final adSoyad = _adSoyadController.text.trim();
      final sicil = _sicilController.text.trim();
      final sifre = _sifreController.text.trim();

      final success = await Get.find<KullaniciController>().kullaniciGuncelle(
        widget.user["kullanici_id"],
        adSoyad,
        sicil,
        sifre.isNotEmpty ? sifre : null,
        _secilenRol!["rol_id"],
      );

      setState(() => _isSubmitting = false);
      if (success) {
        widget.onKullaniciGuncellendi();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.bgDark,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(24),
          topRight: Radius.circular(24),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black54,
            blurRadius: 20,
            offset: Offset(0, -5),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 48,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.textHint.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                "Kullanıcı Hesabını Düzenle",
                style: TextStyle(
                  fontFamily: "Inter",
                  color: AppColors.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 24),
              CustomTextField(
                controller: _adSoyadController,
                label: "Ad Soyad",
                hint: "Örn: Ahmet Yılmaz",
                prefixIcon: Icons.person_outline_rounded,
                textInputAction: TextInputAction.next,
                validator: (value) {
                  if (value == null || value.trim().isEmpty)
                    return "Lütfen ad soyad bilgisini girin";
                  return null;
                },
              ),
              const SizedBox(height: 20),
              CustomTextField(
                controller: _sicilController,
                label: "Sicil Numarası",
                hint: "Örn: 10423",
                prefixIcon: Icons.badge_outlined,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.next,
                validator: (value) {
                  if (value == null || value.trim().isEmpty)
                    return "Lütfen sicil numarasını girin";
                  return null;
                },
              ),
              const SizedBox(height: 20),
              CustomTextField(
                controller: _sifreController,
                label: "Yeni Şifre (İsteğe Bağlı)",
                hint: "Boş bırakılırsa şifre değişmez",
                prefixIcon: Icons.lock_outline_rounded,
                isPassword: true,
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => _kaydet(),
                validator: (value) {
                  if (value != null &&
                      value.isNotEmpty &&
                      value.trim().length < 4) {
                    return "Şifre en az 4 karakter olmalıdır";
                  }
                  return null;
                },
              ),
              const SizedBox(height: 20),
              if (_isMe) ...[
                const Text(
                  "Kendi rolünüzü (IT Yetkilisi) değiştiremezsiniz.",
                  style: TextStyle(
                    fontFamily: "Inter",
                    color: AppColors.textHint,
                    fontSize: 12,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ] else ...[
                const Text(
                  "Hesap Rolü Yetkilendirmesi",
                  style: TextStyle(
                    fontFamily: "Inter",
                    color: AppColors.textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1.0,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  height: 56,
                  decoration: BoxDecoration(
                    color: AppColors.bgInput,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: const Color(0xFF1E4A5E),
                      width: 1,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<Map<String, dynamic>>(
                      value: _secilenRol,
                      isExpanded: true,
                      dropdownColor: AppColors.bgCard,
                      icon: const Padding(
                        padding: EdgeInsets.only(right: 16),
                        child: Icon(
                          Icons.keyboard_arrow_down_rounded,
                          color: AppColors.textHint,
                        ),
                      ),
                      items: widget.roller.map((rol) {
                        return DropdownMenuItem<Map<String, dynamic>>(
                          value: rol,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Text(
                              rol["rol_adi"],
                              style: const TextStyle(
                                fontFamily: "Inter",
                                color: AppColors.textPrimary,
                                fontSize: 14,
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                      onChanged: (value) {
                        setState(() => _secilenRol = value);
                      },
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  onPressed: _isSubmitting ? null : _kaydet,
                  style: ElevatedButton.styleFrom(
                    padding: EdgeInsets.zero,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Ink(
                    decoration: BoxDecoration(
                      gradient: AppColors.buttonGradient,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Container(
                      alignment: Alignment.center,
                      child: _isSubmitting
                          ? const SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(
                                color: AppColors.celikelDarkest,
                                strokeWidth: 3,
                              ),
                            )
                          : const Text(
                              "KULLANICIYI GÜNCELLE",
                              style: TextStyle(
                                fontFamily: "Inter",
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: AppColors.celikelDarkest,
                                letterSpacing: 1.2,
                              ),
                            ),
                    ),
                  ),
                ),
              ),
              SizedBox(height: bottomPadding),
            ],
          ),
        ),
      ),
    );
  }
}
