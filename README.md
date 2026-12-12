# Pardus Sistem Raporu

Pardus üzerinde çalışan, C destekli bir bellek raporlama aracıdır. C programı
Linux'un `/proc/meminfo` dosyasından ölçümü toplar; Bash betiği ölçümü işler ve
insan tarafından okunabilir rapor veya CSV çıktısı üretir.

Bu sorumluluk ayrımı bilinçlidir: C yalnızca güvenilir veri toplar, iş kuralları
ve kullanıcı arayüzleri Bash tarafında kalır. İlerleyen aşamalarda CLI,
whiptail ve Zenity kipleri aynı Bash fonksiyonlarını kullanacaktır.

## Kurulum ve çalıştırma

Gereksinimler: Pardus, Bash, GCC, GNU Make ve `awk`.

Pardus terminalinde proje klasörüne gir. Derleyici eksikse önce şu paketleri
kur:

```bash
sudo apt update
sudo apt install build-essential git
```

Ardından projeyi derle ve test et:

```bash
make
make test
bash rapor.sh --rapor
bash rapor.sh --csv
bash rapor.sh --kaydet
bash rapor.sh --gecmis
MEMINFO_DOSYASI=tests/ornek.txt bash rapor.sh --rapor
```

`MEMINFO_DOSYASI`, canlı belleğin sürekli değişmesinden etkilenmeden sabit test
verisi kullanmayı sağlar. Son komutun beklenen çıktısı:

```text
Toplam bellek       4096.0 MiB
Kullanılabilir      1024.0 MiB
Tahmini kullanım    75.0%
```

C programı iki değeri KiB cinsinden üretir. Bash görünür raporda bunları
1024'e bölerek MiB'ye çevirir ve kullanım yüzdesini şu formülle hesaplar:

```text
100 × (toplam - kullanılabilir) / toplam
```

`--csv` çıktısı otomasyonda sayıların hassasiyetini korumak için ham KiB
değerlerini kullanır.

`--kaydet`, başarılı ölçümü `raporlar/bellek-YYYY-AA-GG.csv` dosyasına ekler.
Dosya ilk kez oluşturulurken CSV başlığı yalnızca bir kez yazılır. `--gecmis`,
tüm günlük dosyalardaki kullanılabilir belleği sayısal olarak sıralar ve en
düşük beş ölçümü gösterir. Test veya özel kullanım için kayıt dizini
`RAPOR_DIZINI` ortam değişkeniyle değiştirilebilir.

## Mimari

- `src/sistem.c`: `MemTotal` ve `MemAvailable` alanlarını sıradan bağımsız
  okur, birimi ve tutarlılığı denetler.
- `rapor.sh`: CLI seçeneklerini ortak Bash fonksiyonlarına yönlendirir.
- `lib/rapor-fonksiyonlari.sh`: ölçüm, rapor, CSV kayıt ve geçmiş iş
  kurallarını içerir.
- `tests/test.sh`: sabit veriyi, yüzde hesabını, kayıt/geçmiş akışını ve hatalı
  girişleri sınar.
- `Makefile`: derleme, test ve temizlik komutlarını tek yerde toplar.

## Doğrulama durumu

- Bash sözdizimi Git Bash ile doğrulandı.
- Sabit örneklerde beklenen kullanım oranları `%75` ve `%25` olarak testlere
  eklendi.
- Linux üzerinde `make test`, GitHub Actions Ubuntu çalıştırıcısında geçti.
- Pardus 25.2 üzerinde GCC 14.2 ve GNU Make 4.4.1 ile `make test` geçti; canlı
  `--rapor`, `--csv` ve sabit örnek çıktıları doğrulandı.
- Pardus 25 üzerinde 12 Aralık 2026'da `make clean && make test` 9 test
  grubuyla geçti; gerçek ölçümle `--kaydet` ve `--gecmis` doğrulandı.

## İlk alıştırma

1. tests/ornek.txt içinde MemFree ve MemAvailable değerlerine bak. Kullanılabilir bellek, Linux’un yeni uygulamalara takas yapmadan ayırabileceğini tahmin ettiği miktardır. MemFree yalnız boş alanı gösterir.
2. ./sistem-bilgi tests/ornek.txt çalıştır. İki sayının sırası kaynak dosyadaki satır sırasından bağımsızdır. İlk sütun toplam, ikincisi kullanılabilir KiB değeridir.
3. lib/rapor-fonksiyonlari.sh içindeki olcum_al ve rapor_goster fonksiyonlarını incele. 1024’e bölme MiB dönüşümü yapar. CSV ham değerleri korur.
4. Kendi test dosyanı oluştur ve MEMINFO_DOSYASI ile yolunu ver. Test dosyasını kopyalayarak değiştir. make test özgün örneği kullanır.

Henüz zamanlama, kalıcı günlük veya menü yok. `--csv` yalnızca standart çıktıya
yazar; kalıcı kayıt için `--kaydet` kullanılır. Kaynak dosya hatasında çıkış
kodu 1, geçersiz kullanımda 2 döner.
