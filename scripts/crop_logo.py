import os
from PIL import Image

def main():
    src_path = r"C:\Users\NECATİ UĞUR\.gemini\antigravity-ide\brain\0a42bf78-7581-4ecb-b060-abe27ae41a19\media__1782820578910.png"
    dest_path = r"c:\StokTkp\assets\images\celikel_logo.jpg"
    
    if not os.path.exists(src_path):
        print(f"Source file not found: {src_path}")
        return
        
    img = Image.open(src_path)
    width, height = img.size
    print(f"Original size: {width}x{height}")
    
    # Görsel sınırlarını (siyah çizgileri) otomatik olarak algılayıp kırpalım veya oranlayalım.
    # Görselin üst-sol-alt kısımlarında yer alan tablo sınır çizgilerini temizlemek için:
    # Sol sınır yaklaşık %10, üst sınır %18, alt sınır %82 oranlarındadır.
    # Sağ tarafta sınır yoktur, bu yüzden sağ sınır %85 civarında tutulabilir.
    
    left = int(width * 0.12)
    top = int(height * 0.23)
    right = int(width * 0.79)
    bottom = int(height * 0.79)
    
    print(f"Cropping box: l={left}, t={top}, r={right}, b={bottom}")
    cropped_img = img.crop((left, top, right, bottom))
    
    # Arka planı tamamen beyaz yapmak için (gerekirse):
    # Eğer görsel RGBA ise RGB'ye dönüştürelim
    if cropped_img.mode in ('RGBA', 'LA'):
        background = Image.new('RGBA', cropped_img.size, (255, 255, 255))
        alpha_composite = Image.alpha_composite(background, cropped_img)
        final_img = alpha_composite.convert('RGB')
    else:
        final_img = cropped_img.convert('RGB')
        
    # Hedef dizini oluştur
    os.makedirs(os.path.dirname(dest_path), exist_ok=True)
    
    # Kaydet
    final_img.save(dest_path, "JPEG", quality=95)
    print(f"SUCCESS: Cropped logo saved to {dest_path}")

if __name__ == "__main__":
    main()
