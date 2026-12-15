# Pardus Sistem Raporu

Pardus üzerinde çalışan, C destekli bir bellek raporlama aracıdır. C programı
Linux'un `/proc/meminfo` dosyasından ölçümü toplar; Bash betiği ölçümü işler ve
insan tarafından okunabilir rapor veya CSV çıktısı üretir.

Bu sorumluluk ayrımı bilinçlidir: C yalnızca güvenilir veri toplar, iş kuralları
ve kullanıcı arayüzleri Bash tarafında kalır. CLI, whiptail ve Zenity
seçilen işlemi aynı `rapor_islemi` fonksiyonuna iletir.

## Kurulum ve çalıştırma

Gereksinimler: Pardus, Bash, GCC, GNU Make ve `awk`. CSV kaydı için
`util-linux` paketindeki `flock` kullanılır.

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
Bellek durumu       Normal (eşik %20)
```

C programı iki değeri KiB cinsinden üretir. Bash görünür raporda bunları
1024'e bölerek MiB'ye çevirir ve kullanım yüzdesini şu formülle hesaplar:

```text
100 × (toplam - kullanılabilir) / toplam
```

`--csv` çıktısı otomasyonda sayıların hassasiyetini korumak için ham KiB
değerlerini kullanır.

`--kaydet`, başarılı ölçümü `raporlar/bellek-YYYY-AA-GG.csv` dosyasına ekler.
CSV başlığı yalnızca bir kez yazılır. Elle başlatılan kayıt ile cron kaydı
çakışırsa dosya kilidi yazımları sıraya alır. `--gecmis`,
tüm günlük dosyalardaki kullanılabilir belleği sayısal olarak sıralar ve en
düşük beş ölçümü gösterir.

## Ayarlar

Ayarlar ortam değişkenleriyle verilir; verilmezse varsayılan kullanılır.

| Değişken | Varsayılan | Anlamı |
|---|---|---|
| `MEMINFO_DOSYASI` | `/proc/meminfo` | Ölçüm kaynağı (test için sabit dosya) |
| `RAPOR_DIZINI` | `raporlar/` | CSV kayıtları ve günlük dosyasının dizini |
| `DUSUK_BELLEK_ESIGI` | `20` | Kullanılabilir bellek yüzdesi bu değerin altındaysa durum `DÜŞÜK` olur |

Eşik düzenli ifadeyle (`^[0-9]{1,3}$`) ve ardından 0–100 aralığıyla
denetlenir. `abc`, `101`, `-5` veya `12.5` gibi değerlerde ölçüm komutları
hatayı günlüğe yazmayı dener ve çıkış kodu 2 ile durur. Yardım, geçmişi
listeleme ve cron yönetimi bu ayardan bağımsız çalışır.

```bash
DUSUK_BELLEK_ESIGI=30 bash rapor.sh --rapor
```

## Günlük ve bağımlılık denetimi

Her işlem ve hata `RAPOR_DIZINI/rapor.log` dosyasına tarihle eklenir:

```text
2026-12-13T00:12:28+03:00 [BILGI] --kaydet tamamlandı
2026-12-13T00:12:30+03:00 [HATA] Eksik program: sort (cli kipi için gerekli)
```

Seviyeler `BILGI`, `UYARI` (kayıtta düşük bellek) ve `HATA`'dır. Günlük
yazılamazsa asıl işlem sürer ve stderr'e bir kez uyarı verilir.

Araç başlarken gerekli programları bir Bash dizisi ve `for` döngüsüyle denetler.
CLI kipi `awk`, `sort`, `date` ve `mkdir` kullanır. Grafik oturum gerektirmez.
TUI kipi ayrıca `whiptail` gerektirir. CLI ve cron komutları menü paketi
olmadan kullanılabilir.

## Terminal menüsü

Pardus'ta gerekirse `sudo apt install whiptail` ile menü paketini kur.
Etkileşimli bir uçbirimde `bash rapor.sh --tui` komutunu çalıştır.
Ok tuşlarıyla seç, Enter ile aç. Zamanlama alt menüsünde Esc veya Geri ana
menüye döner. Ana menüde Esc veya Çıkış programı kapatır. Görev ekleme ve
kaldırma onay ister.

CLI ve menüyü aynı ölçümle karşılaştırmak için `MEMINFO_DOSYASI=tests/ornek.txt`
ayarıyla başlat. Bellek raporunda beklenen kullanım oranı %75,0'dır.

## Grafik menü

Pardus masaüstünde gerekirse `sudo apt install zenity` ile Zenity'yi kur.
Proje klasöründe `bash rapor.sh --gui` çalıştır. Bir satır seçip **Aç**
düğmesine bas. Ölçümü kaydetmek, görev eklemek ve kaldırmak için onay
gerekir. **Hayır** menüye döner. **Çıkış** menüyü kapatır.

Üç kipte aynı ölçümü karşılaştırmak için derlemeden sonra şunları çalıştır.
İki menüde de **Bellek raporu** seçeneğini aç.

```bash
MEMINFO_DOSYASI=tests/ornek.txt bash rapor.sh --rapor
MEMINFO_DOSYASI=tests/ornek.txt bash rapor.sh --tui
MEMINFO_DOSYASI=tests/ornek.txt bash rapor.sh --gui
```

## Mimari

Zamanlama işlemleri `lib/cron-fonksiyonlari.sh` dosyasındadır. Kullanıcının
crontab tablosunda yalnız `# pardus-rapor:yonetilen` ile işaretlenen etkin
görevler yönetilir.

- `src/sistem.c`: `MemTotal` ve `MemAvailable` alanlarını sıradan bağımsız
  okur, birimi ve tutarlılığı denetler.
- `rapor.sh`: CLI seçeneklerini ortak Bash fonksiyonlarına yönlendirir.
- `lib/rapor-fonksiyonlari.sh`: ölçüm, rapor, CSV kayıt, geçmiş, eşik
  denetimi, bağımlılık denetimi ve günlük iş kurallarını içerir.
- `tests/test.sh`: sabit veriyi, yüzde hesabını, kayıt/geçmiş akışını, eşik
  ayarını, günlüğü ve hatalı girişleri (eksik program, yazılamayan dizin dahil)
  sınar.
- `Makefile`: derleme, test ve temizlik komutlarını tek yerde toplar.

## Ödev gereksinimleri

| No | Gereksinim | Durum ve kod |
|---|---|---|
| 1 | Üç kip | [CLI](rapor.sh#L21), [whiptail](lib/tui-fonksiyonlari.sh#L3) ve [Zenity](lib/gui-fonksiyonlari.sh#L3) aynı [işlem fonksiyonunu](lib/rapor-fonksiyonlari.sh#L178) kullanır. |
| 2 | Cron zamanlaması | Görev ekleme, durum ve kaldırma çalışır. [Cron yönetimi](lib/cron-fonksiyonlari.sh#L27) |
| 3 | Günlük | İşlem ve hatalar zaman damgasıyla yazılır. [Günlük işlevi](lib/rapor-fonksiyonlari.sh#L9) |
| 4 | En az üç fonksiyon | [Yardım](lib/rapor-fonksiyonlari.sh#L3), [ölçüm alma](lib/rapor-fonksiyonlari.sh#L65), [rapor gösterme](lib/rapor-fonksiyonlari.sh#L84) |
| 5 | Koşul ve döngü | Bağımlılık denetiminde `case`, `for` ve `if` kullanılır. [Bağımlılık denetimi](lib/rapor-fonksiyonlari.sh#L41) |
| 6 | Bash dizisi | Kipin ihtiyaç duyduğu komutlar bir dizide tutulur. [Program listesi](lib/rapor-fonksiyonlari.sh#L44) |
| 7 | Üç komutlu pipe | En düşük beş ölçüm `awk \| sort \| awk` ile seçilir. [Geçmiş sıralaması](lib/rapor-fonksiyonlari.sh#L159) |
| 8 | Düzenli ifade | Bellek eşiğinin biçimi düzenli ifadeyle denetlenir. [Eşik denetimi](lib/rapor-fonksiyonlari.sh#L32) |
| 9 | Ayarlar | Ölçüm kaynağı, kayıt dizini ve eşik ortam değişkenlerinden okunur. [Ayarların okunması](rapor.sh#L6) |
| 10 | Hata kontrolü | Hatalar uçbirime ve günlüğe yazılır, işlem çıkış kodu korunur. [Hata bildirimi](lib/rapor-fonksiyonlari.sh#L26), [çıkış kodu](lib/rapor-fonksiyonlari.sh#L178) |

## Doğrulama durumu

- Bash sözdizimi Git Bash ile doğrulandı.
- Sabit örneklerde beklenen kullanım oranları `%75` ve `%25` olarak testlere
  eklendi.
- Linux üzerinde `make test`, GitHub Actions Ubuntu çalıştırıcısında geçti.
- Pardus 25.2 üzerinde GCC 14.2 ve GNU Make 4.4.1 ile `make test` geçti; canlı
  `--rapor`, `--csv` ve sabit örnek çıktıları doğrulandı.
- Pardus 25 üzerinde 12 Aralık 2026'da `make clean && make test` 9 test
  grubuyla geçti; gerçek ölçümle `--kaydet` ve `--gecmis` doğrulandı.
- Pardus 25.2 üzerinde `make clean && make test` ile eşzamanlı CSV yazımı,
  geçersiz eşikte yardım ve cron yönetimi doğrulandı. Cron yönetim testleri
  gerçek kullanıcı tablosu yerine geçici bir test tablosu kullanır.
- 14 Aralık 2026'da Pardus 25.2 üzerinde `make test` geçti. Gerçek whiptail
  menüsü ve CLI aynı sabit örnekte %75 kullanım gösterdi. Hayır ile cron
  ekleme iptal edildi ve Esc ile menülerden çıkıldı.
- Aynı oturumda gerçek cron servisi bir dakikalık zamanlamayla CSV ölçümü ve
  günlük kaydı üretti. İkinci eklemede tek görev kaldı. Deneme görevi
  kaldırıldı ve crontab başlangıç durumuna döndü.
- Debian 13 üzerinde `make CC=tcc test` ile 23 test grubu geçti.
  `tests/gui-test.sh` Zenity ve crontab komutlarını taklit ederek rapor
  eşitliğini, iptal ve onay akışlarını ve hata iletilerini denetler.
  Bu test sırasında grafik pencere açılmaz.
- 16 Aralık 2026'da Pardus 25 üzerinde `0b6aa01` sürümü Git paketinden
  (`git bundle`) boş bir klasöre klonlandı. GCC 14.2.0 ile
  `make clean && make && make test` çalıştırıldı ve 23 test grubu geçti.
  CLI, whiptail ve Zenity 4.1.90 aynı örnekte 4096 MiB toplam bellek,
  1024 MiB kullanılabilir bellek ve %75 kullanım gösterdi.
- Zenity'de ölçüm kaydı, görev ekleme ve kaldırma onayları Esc ile
  iptal edildi. CSV oluşmadı ve öncesiyle karşılaştırılan `crontab -l`
  çıktısı değişmedi. Kayıt onaylandığında CSV'ye başlık ve tek ölçüm
  yazıldı. Aynı ölçüm **Geçmişi göster** penceresinde görüntülendi.

## İlk alıştırma

1. tests/ornek.txt içinde MemFree ve MemAvailable değerlerine bak. Kullanılabilir bellek, Linux’un yeni uygulamalara takas yapmadan ayırabileceğini tahmin ettiği miktardır. MemFree yalnız boş alanı gösterir.
2. ./sistem-bilgi tests/ornek.txt çalıştır. İki sayının sırası kaynak dosyadaki satır sırasından bağımsızdır. İlk sütun toplam, ikincisi kullanılabilir KiB değeridir.
3. lib/rapor-fonksiyonlari.sh içindeki olcum_al ve rapor_goster fonksiyonlarını incele. 1024’e bölme MiB dönüşümü yapar. CSV ham değerleri korur.
4. Kendi test dosyanı oluştur ve MEMINFO_DOSYASI ile yolunu ver. Test dosyasını kopyalayarak değiştir. make test özgün örneği kullanır.

`--csv` yalnızca standart çıktıya
yazar; kalıcı kayıt için `--kaydet` kullanılır. Kaynak dosya hatasında veya eksik
programda çıkış kodu 1, geçersiz kullanımda ya da geçersiz ayarda 2 döner.

## Cron ile zamanlama

Pardus'ta `cron` paketi ve çalışan `cron` servisi gerekir. Komutları kendi
kullanıcınla çalıştır:

```bash
bash rapor.sh --cron-ekle
bash rapor.sh --cron-durum
bash rapor.sh --cron-kaldir
```

Görev varsayılan olarak saat başında `--kaydet` çalıştırır. `RAPOR_CRON_DAKIKA`
ile 1–60 arasında bir dakika adımı seçilebilir. Örneğin bir dakikalık doğrulama
için `RAPOR_CRON_DAKIKA=1 bash rapor.sh --cron-ekle` kullan. Ölçüm ve günlük
dosyalarını `raporlar/` altında kontrol ettikten sonra deneme görevini kaldır.
Cron, mutlak proje yolunu ve `rapor.sh` varsayılan ayarlarını kullanır. Terminale
özel ortam değişkenleri cron oturumuna taşınmaz.
