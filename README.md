# Pardus Sistem Raporu — ilk gün çalışma örneği

C programı toplam ve kullanılabilir belleği Linux’tan okur. Bash çıktıdaki iki sayıyı rapora dönüştürür. Testte dosya yolunu değiştirerek canlı belleğin dalgalanmasını devreden çıkarabilirsin.

Pardus terminalinde, arşivden çıkardığın bu klasörde çalıştır. Derleyici eksikse önce sudo apt update ve sudo apt install build-essential git komutlarını kullan.

```bash
make
make test
bash rapor.sh --rapor
bash rapor.sh --csv
MEMINFO_DOSYASI=tests/ornek.txt bash rapor.sh --rapor
```

Son komutun beklenen çıktısı

```text
Toplam bellek       4096.0 MiB
Kullanılabilir      1024.0 MiB
Tahmini kullanım    75.0%
```

## İlk alıştırma

1. tests/ornek.txt içinde MemFree ve MemAvailable değerlerine bak. Kullanılabilir bellek, Linux’un yeni uygulamalara takas yapmadan ayırabileceğini tahmin ettiği miktardır. MemFree yalnız boş alanı gösterir.
2. ./sistem-bilgi tests/ornek.txt çalıştır. İki sayının sırası kaynak dosyadaki satır sırasından bağımsızdır. İlk sütun toplam, ikincisi kullanılabilir KiB değeridir.
3. rapor.sh içindeki olcum_al ve rapor_goster fonksiyonlarını incele. 1024’e bölme MiB dönüşümü yapar. CSV ham değerleri korur.
4. Kendi test dosyanı oluştur ve MEMINFO_DOSYASI ile yolunu ver. Test dosyasını kopyalayarak değiştir. make test özgün örneği kullanır.

Henüz geçmiş, zamanlama, kalıcı günlük veya menü yok. --csv yalnızca standart çıktıya yazar. Kaynak dosya hatasında çıkış kodu 1, geçersiz kullanımda 2 döner. İlk doğrulama Debian 13 üzerinde yapıldı. Pardus doğrulamasını ayrıca kaydet.
