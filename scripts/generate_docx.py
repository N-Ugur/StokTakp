import argparse
import sys
import os
import docx
from docx import Document
from docx.shared import Inches, Pt, RGBColor
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.oxml import OxmlElement, parse_xml
from docx.oxml.ns import nsdecls, qn

def set_cell_background(cell, fill_hex):
    shading_xml = f'<w:shd {nsdecls("w")} w:fill="{fill_hex}"/>'
    cell._tc.get_or_add_tcPr().append(parse_xml(shading_xml))

def set_cell_vertical_alignment(cell, align="center"):
    tcPr = cell._tc.get_or_add_tcPr()
    vAlign = OxmlElement('w:vAlign')
    vAlign.set(qn('w:val'), align)
    tcPr.append(vAlign)

def set_cell_borders(cell, top=None, bottom=None, left=None, right=None):
    tcPr = cell._tc.get_or_add_tcPr()
    tcBorders = OxmlElement('w:tcBorders')
    
    borders = {'top': top, 'bottom': bottom, 'left': left, 'right': right}
    for border_name, border_val in borders.items():
        border = OxmlElement(f'w:{border_name}')
        if border_val:
            border.set(qn('w:val'), border_val.get('val', 'single'))
            border.set(qn('w:sz'), str(border_val.get('sz', 4)))
            border.set(qn('w:space'), '0')
            border.set(qn('w:color'), border_val.get('color', '000000'))
        else:
            border.set(qn('w:val'), 'none')
        tcBorders.append(border)
    tcPr.append(tcBorders)

def add_header_table(doc, base_64_logo_path, title_text):
    # A4 genişliği = 8.27 inç. 0.5 inç sol/sağ marj ile kullanılabilir genişlik = 7.27 inç.
    # Sütun genişliklerini tam 7.27 inç olacak şekilde ayarlıyoruz:
    # 1.5 inç (Logo) + 3.47 inç (Başlık) + 1.2 inç (Meta Etiket) + 1.1 inç (Meta Değer) = 7.27 inç.
    col_widths = [Inches(1.5), Inches(3.47), Inches(1.2), Inches(1.1)]
    table = doc.add_table(rows=3, cols=4)
    table.style = 'Table Grid'
    table.alignment = docx.enum.table.WD_TABLE_ALIGNMENT.CENTER
    
    # Hücre genişliklerini ve yüksekliklerini ayarla
    for row in table.rows:
        row.height = Pt(20)
        for i, w in enumerate(col_widths):
            row.cells[i].width = w
            
    # Birleştirmeler (Merge)
    cell_logo = table.cell(0, 0).merge(table.cell(1, 0)).merge(table.cell(2, 0))
    cell_title = table.cell(0, 1).merge(table.cell(1, 1)).merge(table.cell(2, 1))
    
    # Logo hücresi dolumu
    set_cell_vertical_alignment(cell_logo, "center")
    p_logo = cell_logo.paragraphs[0]
    p_logo.alignment = WD_ALIGN_PARAGRAPH.CENTER
    if base_64_logo_path and os.path.exists(base_64_logo_path):
        run_logo = p_logo.add_run()
        run_logo.add_picture(base_64_logo_path, width=Inches(1.4))
    else:
        run_logo = p_logo.add_run("CELIKEL")
        run_logo.font.name = 'Arial'
        run_logo.font.bold = True
        run_logo.font.size = Pt(12)
        
    # Başlık hücresi dolumu
    set_cell_vertical_alignment(cell_title, "center")
    p_title = cell_title.paragraphs[0]
    p_title.alignment = WD_ALIGN_PARAGRAPH.CENTER
    run_title = p_title.add_run(title_text)
    run_title.font.name = 'Arial'
    run_title.font.bold = True
    run_title.font.size = Pt(13)
    
    # Meta veri hücreleri dolumu
    meta_data = [
        (0, "Doküman No", "10.001-F20"),
        (1, "Yayın/Rev. Tarihi", "02.11.2021"),
        (2, "Revizyon No", "C")
    ]
    
    for row_idx, label, val in meta_data:
        cell_lbl = table.cell(row_idx, 2)
        cell_val = table.cell(row_idx, 3)
        
        set_cell_vertical_alignment(cell_lbl, "center")
        set_cell_vertical_alignment(cell_val, "center")
        
        p_lbl = cell_lbl.paragraphs[0]
        p_lbl.paragraph_format.space_before = Pt(0)
        p_lbl.paragraph_format.space_after = Pt(0)
        p_lbl.alignment = WD_ALIGN_PARAGRAPH.LEFT
        r_lbl = p_lbl.add_run(label)
        r_lbl.font.name = 'Arial'
        r_lbl.font.size = Pt(8.5)
        r_lbl.font.bold = True
        
        p_val = cell_val.paragraphs[0]
        p_val.paragraph_format.space_before = Pt(0)
        p_val.paragraph_format.space_after = Pt(0)
        p_val.alignment = WD_ALIGN_PARAGRAPH.CENTER
        r_val = p_val.add_run(val)
        r_val.font.name = 'Arial'
        r_val.font.size = Pt(8.5)
        
    return table

def main():
    parser = argparse.ArgumentParser(description="Çelikel Envanter Tutanak Oluşturucu")
    parser.add_argument("--output", required=True, help="Oluşturulacak dosyanın yolu (.docx)")
    parser.add_argument("--mode", required=True, choices=["zimmet", "iade"], help="İşlem modu")
    parser.add_argument("--personel-ad", required=True, help="Personel Ad Soyad")
    parser.add_argument("--personel-sicil", required=True, help="Personel Sicil Numarası")
    parser.add_argument("--personel-departman", default="", help="Personel Departmanı")
    parser.add_argument("--personel-gorev", default="", help="Personel Görevi")
    parser.add_argument("--it-ad", required=True, help="IT Yetkilisi Adı")
    parser.add_argument("--cihaz-kodu", required=True, help="Cihaz Kod / Barkod")
    parser.add_argument("--marka-model", required=True, help="Cihaz Marka/Model")
    parser.add_argument("--kategori-adi", required=True, help="Kategori Adı")
    parser.add_argument("--adet", type=int, default=1, help="Adet")
    parser.add_argument("--not", dest="note", default="", help="Not/Açıklama")
    parser.add_argument("--logo-path", default="", help="Şirket logosu görsel yolu")
    parser.add_argument("--islem-turu", default="saglam_iade", help="İade işlem türü")
    
    args = parser.parse_args()

    doc = Document()
    
    # Sayfa boyutu ve marj ayarları (Dar marj: 0.5 inç)
    section = doc.sections[0]
    section.page_width = Inches(8.27)
    section.page_height = Inches(11.69)
    section.top_margin = Inches(0.5)
    section.bottom_margin = Inches(0.5)
    section.left_margin = Inches(0.5)
    section.right_margin = Inches(0.5)
    
    # ─── BİRİNCİ SAYFA BAŞLANGICI ───
    title = "TESLİM VE ZİMMET FORMU" if args.mode == "zimmet" else "TESLİM VE ZİMMET FORMU (İADE)"
    add_header_table(doc, args.logo_path, title)
    
    # Spacing
    p = doc.add_paragraph()
    p.paragraph_format.space_before = Pt(8)
    p.paragraph_format.space_after = Pt(2)
    
    # Section 1: TESLİM ALAN / İADE EDEN
    p_sec1 = doc.add_paragraph()
    p_sec1.paragraph_format.space_before = Pt(4)
    p_sec1.paragraph_format.space_after = Pt(4)
    r_sec1 = p_sec1.add_run("TESLİM ALAN:" if args.mode == "zimmet" else "İADE EDEN (TESLİM EDEN PERSONEL):")
    r_sec1.font.name = 'Arial'
    r_sec1.font.bold = True
    r_sec1.font.size = Pt(10)
    r_sec1.font.underline = True
    
    # Personel Tablosu (3 satır, 2 sütun)
    # Genişlikler: 2.0 inç ve 5.27 inç (Toplam 7.27 inç)
    p_table = doc.add_table(rows=3, cols=2)
    p_table.style = 'Table Grid'
    p_table.alignment = docx.enum.table.WD_TABLE_ALIGNMENT.CENTER
    p_col_widths = [Inches(2.0), Inches(5.27)]
    
    for row in p_table.rows:
        row.height = Pt(18)
        for i, w in enumerate(p_col_widths):
            row.cells[i].width = w
            
    p_labels = ["ADI SOYADI", "ÇALIŞTIĞI DEPARTMAN", "GÖREVİ"]
    dept = args.personel_departman if args.personel_departman else "........................................................................................"
    job = args.personel_gorev if args.personel_gorev else "........................................................................................"
    p_values = [args.personel_ad, dept, job]
    
    for idx, (label, val) in enumerate(zip(p_labels, p_values)):
        c_lbl = p_table.cell(idx, 0)
        c_val = p_table.cell(idx, 1)
        
        set_cell_vertical_alignment(c_lbl, "center")
        set_cell_vertical_alignment(c_val, "center")
        
        pl = c_lbl.paragraphs[0]
        pl.paragraph_format.space_before = Pt(0)
        pl.paragraph_format.space_after = Pt(0)
        rl = pl.add_run(label)
        rl.font.name = 'Arial'
        rl.font.bold = True
        rl.font.size = Pt(9.5)
        
        pv = c_val.paragraphs[0]
        pv.paragraph_format.space_before = Pt(0)
        pv.paragraph_format.space_after = Pt(0)
        rv = pv.add_run(val)
        rv.font.name = 'Arial'
        rv.font.size = Pt(9.5)
        if idx == 0:
            rv.font.bold = True

    # Spacing
    p = doc.add_paragraph()
    p.paragraph_format.space_before = Pt(4)
    p.paragraph_format.space_after = Pt(2)
    
    # Section 2: TESLİM EDEN / İADE ALAN
    p_sec2 = doc.add_paragraph()
    p_sec2.paragraph_format.space_before = Pt(4)
    p_sec2.paragraph_format.space_after = Pt(4)
    r_sec2 = p_sec2.add_run("TESLİM EDEN:" if args.mode == "zimmet" else "İADE ALAN (TESLİM ALAN IT YETKİLİSİ):")
    r_sec2.font.name = 'Arial'
    r_sec2.font.bold = True
    r_sec2.font.size = Pt(10)
    r_sec2.font.underline = True
    
    # IT Tablosu (1 satır, 2 sütun)
    it_table = doc.add_table(rows=1, cols=2)
    it_table.style = 'Table Grid'
    it_table.alignment = docx.enum.table.WD_TABLE_ALIGNMENT.CENTER
    it_table.rows[0].height = Pt(18)
    for i, w in enumerate(p_col_widths):
        it_table.rows[0].cells[i].width = w
        
    c_it_lbl = it_table.cell(0, 0)
    c_it_val = it_table.cell(0, 1)
    
    set_cell_vertical_alignment(c_it_lbl, "center")
    set_cell_vertical_alignment(c_it_val, "center")
    
    p_itl = c_it_lbl.paragraphs[0]
    p_itl.paragraph_format.space_before = Pt(0)
    p_itl.paragraph_format.space_after = Pt(0)
    ritl = p_itl.add_run("Adı Soyadı /Ünvanı")
    ritl.font.name = 'Arial'
    ritl.font.bold = True
    ritl.font.size = Pt(9.5)
    
    p_itv = c_it_val.paragraphs[0]
    p_itv.paragraph_format.space_before = Pt(0)
    p_itv.paragraph_format.space_after = Pt(0)
    ritv = p_itv.add_run(f"{args.it_ad} (IT Yetkilisi)")
    ritv.font.name = 'Arial'
    ritv.font.size = Pt(9.5)
    ritv.font.bold = True

    # Spacing
    p = doc.add_paragraph()
    p.paragraph_format.space_before = Pt(4)
    p.paragraph_format.space_after = Pt(2)
    
    # Section 3: TESLİM EDİLEN MALZEMELER
    p_sec3 = doc.add_paragraph()
    p_sec3.paragraph_format.space_before = Pt(4)
    p_sec3.paragraph_format.space_after = Pt(4)
    r_sec3 = p_sec3.add_run("TESLİM EDİLEN & ZİMMET EDİLEN MALZEME:" if args.mode == "zimmet" else "İADE ALINAN MALZEME:")
    r_sec3.font.name = 'Arial'
    r_sec3.font.bold = True
    r_sec3.font.size = Pt(10)
    r_sec3.font.underline = True
    
    # Malzeme Listesi Tablosu (15 satır, 7 sütun)
    # Genişlikler:
    # 0.5 (No) + 1.5 (Zimmet Adı) + 2.1 (Marka/Model) + 1.1 (Seri/Plaka No) + 1.1 (Demirbaş Kodu) + 0.5 (Miktar) + 0.47 (Açıklama) = 7.27 inç.
    m_col_widths = [Inches(0.5), Inches(1.5), Inches(2.1), Inches(1.1), Inches(1.1), Inches(0.5), Inches(0.47)]
    m_table = doc.add_table(rows=15, cols=7)
    m_table.style = 'Table Grid'
    m_table.alignment = docx.enum.table.WD_TABLE_ALIGNMENT.CENTER
    
    # Genişlik ve yükseklikleri ata
    for idx, r in enumerate(m_table.rows):
        r.height = Pt(16)
        for i, w in enumerate(m_col_widths):
            r.cells[i].width = w
            
    # Başlık Satırı (Index 0)
    m_headers = ["SIRA NO", "ZİMMET ADI", "MARKA/MODEL", "SERİ/PLAKA NO", "DEMİRBAŞ KODU", "MİKTAR", "AÇIKLAMA"]
    for i, h_text in enumerate(m_headers):
        cell = m_table.cell(0, i)
        set_cell_background(cell, "F2F2F2")
        set_cell_vertical_alignment(cell, "center")
        hp = cell.paragraphs[0]
        hp.alignment = WD_ALIGN_PARAGRAPH.CENTER
        hp.paragraph_format.space_before = Pt(0)
        hp.paragraph_format.space_after = Pt(0)
        hrun = hp.add_run(h_text)
        hrun.font.name = 'Arial'
        hrun.font.bold = True
        hrun.font.size = Pt(8.5)
        
    # Veri Satırı (Index 1)
    # Zimmet adı: Kategori, Marka/Model: Marka/Model, Seri/Plaka No: -, Demirbaş Kodu: Cihaz Kodu, Miktar: adet, Açıklama: not veya iade durumu
    desc = args.note
    if args.mode == "iade":
        iade_durumu = "Sağlam İade" if args.islem_turu == "saglam_iade" else "Arızalı İade"
        desc = f"{iade_durumu} • {args.note}" if args.note else iade_durumu
        
    m_data = [
        "1",
        args.kategori_adi,
        args.marka_model,
        "—",
        args.cihaz_kodu,
        str(args.adet),
        desc
    ]
    
    for i, val in enumerate(m_data):
        cell = m_table.cell(1, i)
        set_cell_vertical_alignment(cell, "center")
        p_cell = cell.paragraphs[0]
        p_cell.paragraph_format.space_before = Pt(0)
        p_cell.paragraph_format.space_after = Pt(0)
        if i in [0, 3, 4, 5]:
            p_cell.alignment = WD_ALIGN_PARAGRAPH.CENTER
        else:
            p_cell.alignment = WD_ALIGN_PARAGRAPH.LEFT
            
        c_run = p_cell.add_run(val)
        c_run.font.name = 'Arial'
        c_run.font.size = Pt(8.5)
        
    # Boş Satırlar (Index 2'den 14'e kadar)
    for row_idx in range(2, 15):
        cell_no = m_table.cell(row_idx, 0)
        set_cell_vertical_alignment(cell_no, "center")
        p_no = cell_no.paragraphs[0]
        p_no.alignment = WD_ALIGN_PARAGRAPH.CENTER
        p_no.paragraph_format.space_before = Pt(0)
        p_no.paragraph_format.space_after = Pt(0)
        r_no = p_no.add_run(str(row_idx))
        r_no.font.name = 'Arial'
        r_no.font.size = Pt(8.5)
        
        # Diğer hücreleri dikey ortala ve boş bırak
        for col_idx in range(1, 7):
            cell_other = m_table.cell(row_idx, col_idx)
            set_cell_vertical_alignment(cell_other, "center")

    # Spacing
    p = doc.add_paragraph()
    p.paragraph_format.space_before = Pt(6)
    p.paragraph_format.space_after = Pt(4)
    
    # Taahhüt Beyanı
    p_taah = doc.add_paragraph()
    p_taah.paragraph_format.space_before = Pt(4)
    p_taah.paragraph_format.space_after = Pt(4)
    p_taah.alignment = WD_ALIGN_PARAGRAPH.LEFT
    r_taah = p_taah.add_run(
        "Yukarıda bilgileri bulunan personel, işyerinde aşağıda belirtilen şartlara muhakkak surette riayet ederek "
        "çalışacağına dair işbu talimat ve tutanak hiçbir baskı ve zorlama yapılmadan kendi iradesiyle kabul etmiş olup "
        "imzalamıştır."
    )
    r_taah.font.name = 'Arial'
    r_taah.font.size = Pt(9)
    
    # İmza Blokları Tablosu (1 satır, 2 sütun, kenarlıksız)
    sig_table = doc.add_table(rows=1, cols=2)
    sig_table.alignment = docx.enum.table.WD_TABLE_ALIGNMENT.CENTER
    sig_widths = [Inches(3.6), Inches(3.67)]
    sig_table.rows[0].height = Pt(60)
    
    for i, w in enumerate(sig_widths):
        sig_table.rows[0].cells[i].width = w
        set_cell_borders(sig_table.rows[0].cells[i]) # Tüm sınırları kaldır
        
    c_sig_l = sig_table.cell(0, 0)
    c_sig_r = sig_table.cell(0, 1)
    
    # Sol imza bloğu (Teslim Eden)
    p_sig_l = c_sig_l.paragraphs[0]
    p_sig_l.paragraph_format.space_before = Pt(0)
    p_sig_l.paragraph_format.space_after = Pt(2)
    r_l1 = p_sig_l.add_run("Teslim Eden / Unvanı\n" if args.mode == "zimmet" else "Teslim Eden (Personel)\n")
    r_l1.font.name = 'Arial'
    r_l1.font.bold = True
    r_l1.font.size = Pt(9)
    
    r_l2 = p_sig_l.add_run(f"Adı Soyadı: {args.it_ad if args.mode == 'zimmet' else args.personel_ad}\nTarih / İmza:")
    r_l2.font.name = 'Arial'
    r_l2.font.size = Pt(9)
    
    # Sağ imza bloğu (Teslim Alan)
    p_sig_r = c_sig_r.paragraphs[0]
    p_sig_r.paragraph_format.space_before = Pt(0)
    p_sig_r.paragraph_format.space_after = Pt(2)
    r_r1 = p_sig_r.add_run("Teslim Alan (Personel)\n" if args.mode == "zimmet" else "Teslim Alan (IT Yetkilisi)\n")
    r_r1.font.name = 'Arial'
    r_r1.font.bold = True
    r_r1.font.size = Pt(9)
    
    r_r2 = p_sig_r.add_run(f"Adı Soyadı: {args.personel_ad if args.mode == 'zimmet' else args.it_ad}\nTarih / İmza:")
    r_r2.font.name = 'Arial'
    r_r2.font.size = Pt(9)
    
    # Sayfa 1 Footer
    # Header/Footer alanını kullanmak yerine sayfa sonuna tablo şeklinde ekliyoruz
    p_space = doc.add_paragraph()
    p_space.paragraph_format.space_before = Pt(20)
    
    f_table = doc.add_table(rows=1, cols=2)
    f_table.alignment = docx.enum.table.WD_TABLE_ALIGNMENT.CENTER
    for cell in f_table.rows[0].cells:
        set_cell_borders(cell) # Kenarlıkları kaldır
        
    f_table.cell(0, 0).width = Inches(3.6)
    f_table.cell(0, 1).width = Inches(3.67)
    
    pf_l = f_table.cell(0, 0).paragraphs[0]
    pf_l.alignment = WD_ALIGN_PARAGRAPH.LEFT
    rf_l = pf_l.add_run("10.001-F20__C_02.11.2021")
    rf_l.font.name = 'Arial'
    rf_l.font.size = Pt(8.5)
    
    pf_r = f_table.cell(0, 1).paragraphs[0]
    pf_r.alignment = WD_ALIGN_PARAGRAPH.RIGHT
    rf_r = pf_r.add_run("1")
    rf_r.font.name = 'Arial'
    rf_r.font.size = Pt(8.5)
    rf_r.font.bold = True
    
    # ─── İKİNCİ SAYFA BAŞLANGICI ───
    doc.add_page_break()
    
    # Header Table
    add_header_table(doc, args.logo_path, "TESLİM VE ZİMMET FORMU")
    
    # Spacing
    p = doc.add_paragraph()
    p.paragraph_format.space_before = Pt(20)
    p.paragraph_format.space_after = Pt(2)
    
    # Madde 1, 2, 3 kontrolü
    kat_low = args.kategori_adi.lower()
    is_heater = "ısıtıcı" in kat_low or "isici" in kat_low or "soba" in kat_low
    is_measuring = "ölçü" in kat_low or "kontrol" in kat_low or "kumpas" in kat_low or "mikrometre" in kat_low
    is_it = not is_heater and not is_measuring
    
    maddeler = [
        (
            1, 
            "MADDE 1 - ISITICI ZİMMET: ",
            "Tablo Marka-Model Cinsi- Özellikleri, Seri numara ve Miktarı yazılı ısıtıcı cihazları çalışır vaziyette, "
            "sağlam ve eksiksiz teslim aldım. Görevden ayrılma, görev değişimi vs. durumlarda aynı malzemeyi İnsan "
            "Kaynakları Müdürlüğü'ne iade etmeyi; oluşacak arıza, hasar durumlarında müdahalede bulunmadan İnsan "
            "Kaynakları Müdürlüğü'ne teslim ederek bilgi vermeyi, arızalı ve/veya kullanılamaz hale geldiğinde İnsan "
            "Kaynakları Müdürlüğü'ne teslim etmeyi, sensörlerin devre dışı bırakılmayacağını ve devre dışı kaldığında "
            "ilgili birimlere bildireceğimi, kullanıcı kaynaklı hurda-kullanılamaz hale gelmesi durumunda tutanakla "
            "bildirmeyi taahhüt ederim.",
            is_heater
        ),
        (
            2,
            "MADDE 2 - IT ZİMMET: ",
            "Tabloda yazılı olan malzemelerin (telefon, bilgisayar, vb) kullanımıyla ilgili çalıştığım süre boyunca "
            "firma içinde ve dışında sorumluluğunun bana ait olduğunu kabul ederim.\n"
            "Yukarıda yazılı olan malzemelerin tamamını sağlam olarak teslim aldım. Teslim almış olduğum malzemeleri "
            "kullanacağımı ve kullanım esnasında zarar görmesine engel olacağımı kabul ederim.",
            is_it
        ),
        (
            3,
            "MADDE 3 - ÖLÇÜ VE KONTROL ALETLERİ ZİMMET: ",
            "Tabloda markası, seri numarası ve türü yazılı olan aletleri ( kumpas, mikrometre, komparatör, vb) "
            "çalışır vaziyette, eksiksiz, kalibrasyon tarihleri güncel ve kullanılabilir halde teslim aldım. Kullanımıyla "
            "ilgili; ÇELİKEL TARIM MAKİNELERİ şirketinde çalıştığım süre boyunca firma içinde ve dışında zarar "
            "görmesine engel olmayı, bu konudaki sorumluluğun bana ait olduğunu kabul ederim. Alet kırık, bozuk, hatalı, "
            "kalibrasyon süresi geçmiş ise teslim aldığım birime kusurunu bildirip teslim edeceğimi taahhüt ederim.",
            is_measuring
        )
    ]
    
    for idx, title, text, is_checked in maddeler:
        # Madde Tablosu (1 satır, 2 sütun)
        # Sütun 1: Checkbox (0.35 inç), Sütun 2: Metin (6.92 inç)
        m_tab = doc.add_table(rows=1, cols=2)
        m_tab.alignment = docx.enum.table.WD_TABLE_ALIGNMENT.CENTER
        m_tab.rows[0].height = Pt(36)
        
        c_chk = m_tab.cell(0, 0)
        c_txt = m_tab.cell(0, 1)
        
        c_chk.width = Inches(0.35)
        c_txt.width = Inches(6.92)
        
        # Checkbox Hücre Sınırları ve İçeriği
        set_cell_vertical_alignment(c_chk, "center")
        set_cell_borders(c_chk, 
            top={"val": "single", "sz": 12, "color": "000000"},
            bottom={"val": "single", "sz": 12, "color": "000000"},
            left={"val": "single", "sz": 12, "color": "000000"},
            right={"val": "single", "sz": 12, "color": "000000"}
        )
        
        p_chk = c_chk.paragraphs[0]
        p_chk.alignment = WD_ALIGN_PARAGRAPH.CENTER
        p_chk.paragraph_format.space_before = Pt(0)
        p_chk.paragraph_format.space_after = Pt(0)
        if is_checked:
            r_chk = p_chk.add_run("X")
            r_chk.font.name = 'Arial'
            r_chk.font.bold = True
            r_chk.font.size = Pt(12)
            
        # Metin Hücresi Sınırları ve İçeriği (Kenarlıksız)
        set_cell_borders(c_txt)
        set_cell_vertical_alignment(c_txt, "top")
        p_txt = c_txt.paragraphs[0]
        p_txt.alignment = WD_ALIGN_PARAGRAPH.LEFT
        p_txt.paragraph_format.space_before = Pt(0)
        p_txt.paragraph_format.space_after = Pt(0)
        
        # Başlık ve Açıklamayı aynı paragrafa farklı stillerle ekle
        r_title = p_txt.add_run(title)
        r_title.font.name = 'Arial'
        r_title.font.bold = True
        r_title.font.size = Pt(10)
        
        r_body = p_txt.add_run(text)
        r_body.font.name = 'Arial'
        r_body.font.size = Pt(9.5)
        
        # Maddeler arası dikey boşluk
        p_space = doc.add_paragraph()
        p_space.paragraph_format.space_before = Pt(12)
        p_space.paragraph_format.space_after = Pt(0)

    # Sayfa 2 Footer
    p_space2 = doc.add_paragraph()
    p_space2.paragraph_format.space_before = Pt(120)
    
    f_table2 = doc.add_table(rows=1, cols=2)
    f_table2.alignment = docx.enum.table.WD_TABLE_ALIGNMENT.CENTER
    for cell in f_table2.rows[0].cells:
        set_cell_borders(cell) # Kenarlıkları kaldır
        
    f_table2.cell(0, 0).width = Inches(3.6)
    f_table2.cell(0, 1).width = Inches(3.67)
    
    pf2_l = f_table2.cell(0, 0).paragraphs[0]
    pf2_l.alignment = WD_ALIGN_PARAGRAPH.LEFT
    rf2_l = pf2_l.add_run("10.001-F20__C_02.11.2021")
    rf2_l.font.name = 'Arial'
    rf2_l.font.size = Pt(8.5)
    
    pf2_r = f_table2.cell(0, 1).paragraphs[0]
    pf2_r.alignment = WD_ALIGN_PARAGRAPH.RIGHT
    rf2_r = pf2_r.add_run("2")
    rf2_r.font.name = 'Arial'
    rf2_r.font.size = Pt(8.5)
    rf2_r.font.bold = True

    # Kaydet
    doc.save(args.output)
    print(f"SUCCESS: {args.output}")

if __name__ == "__main__":
    main()
