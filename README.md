# Pardus Sistem Raporu

**Kullanılabilir bellek ne zaman en düşük seviyedeydi?** Pardus Sistem Raporu
anlık bellek kullanımını gösterir, ölçümleri günlük CSV dosyalarına kaydeder
ve kullanılabilir belleğin en düşük olduğu beş kaydı listeler.
Ölçümleri elle veya cron ile düzenli olarak alabilirsin.

C programı Linux'un `/proc/meminfo` dosyasından ölçüm alır. Bash kullanım
oranını hesaplar ve kayıtları yönetir. Komut satırı (CLI), whiptail (TUI)
ve Zenity (GUI) işlemleri aynı `rapor_islemi` fonksiyonuna iletir.

## Kurulum ve çalıştırma

Pardus'ta üç arayüzü ve zamanlamayı birlikte kullanmak için gereken
paketleri kur. Yalnızca komut satırında çalışacaksan `whiptail` ve
`zenity` paketlerini, zamanlama kullanmayacaksan `cron` paketini atlayabilirsin.

```bash
sudo apt update
sudo apt install build-essential git bash mawk coreutils util-linux whiptail zenity cron
```

Depoya erişimi olan bir hesapla projeyi indir. Mevcut bir kopyada
çalışıyorsan doğrudan proje klasörüne gir.

```bash
git clone https://github.com/bilaldogru/pardus-rapor.git
cd pardus-rapor
```

GCC ile derle, testleri çalıştır ve ilk ölçümü kaydet. `--csv` çıktıyı
uçbirime yazar. `--kaydet` ölçümü dosyaya ekler.

```bash
make
make test
bash rapor.sh --rapor
bash rapor.sh --csv
bash rapor.sh --kaydet
bash rapor.sh --gecmis
MEMINFO_DOSYASI=tests/ornek.txt bash rapor.sh --rapor
```

Son komut, `MEMINFO_DOSYASI` ile sabit örneği okur. Toplam bellek 4096 MiB,
kullanılabilir bellek 1024 MiB. Kalan 3072 MiB toplamın %75'idir.

CLI, whiptail ve Zenity raporlarında çubuğun her bölmesi 5 yüzde puanını
temsil eder. %75 kullanımda 20 bölmenin 15'i doludur. Çubuk en yakın
bölmeye yuvarlanır. Sayısal yüzde bir ondalık basamakla gösterilir.
CSV kayıtlarında çubuk yer almaz.

![Pardus komut satırında örnek ölçüm ve yüzde 75 kullanım](docs/ekranlar/cli.png)

C programı iki değeri KiB cinsinden üretir. Bash görünür raporda bunları
1024'e bölerek MiB'ye çevirir ve kullanım yüzdesini şu formülle hesaplar:

```text
100 × (toplam - kullanılabilir) / toplam
```

`./sistem-bilgi tests/ornek.txt` komutuyla C programının ürettiği iki
değeri görebilirsin. İlk sütun toplam, ikinci sütun kullanılabilir bellektir.
`MemFree` yalnızca boş belleği gösterir. Hesapta kullanılan `MemAvailable`,
Linux'un geri kazanabileceğini tahmin ettiği belleği de hesaba katar.
CSV dosyasında ham KiB değerleri korunur.

`--kaydet`, başarılı ölçümü `raporlar/bellek-YYYY-AA-GG.csv` dosyasına ekler.
CSV başlığı yalnızca bir kez yazılır. Elle başlatılan kayıt ile cron kaydı
çakışırsa dosya kilidi yazımları sıraya alır. `--gecmis`,
tüm günlük dosyalardaki kullanılabilir belleği sayısal olarak sıralar ve en
düşük beş ölçümü gösterir.

## Cron ile zamanlama

Pardus'ta `cron` paketi ve çalışan `cron` servisi gerekir. Önce
`bash rapor.sh --cron-durum` ile mevcut görevi kontrol et. Aşağıdaki
komutları ihtiyacına göre ayrı ayrı çalıştır. Son komut görevi kaldırır.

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

## Ayarlar

Ayarlar ortam değişkenleriyle verilir; verilmezse varsayılan kullanılır.

| Değişken | Varsayılan | Anlamı |
|---|---|---|
| `MEMINFO_DOSYASI` | `/proc/meminfo` | Ölçüm kaynağı (test için sabit dosya) |
| `RAPOR_DIZINI` | `raporlar/` | CSV kayıtları ve günlük dosyasının dizini |
| `DUSUK_BELLEK_ESIGI` | `20` | Kullanılabilir bellek yüzdesi bu değerin altındaysa durum `DÜŞÜK` olur |
| `RAPOR_CRON_DAKIKA` | `60` | Görev eklenirken kullanılan dakika adımı (1–60). Varsayılan ayarda görev her saat başında çalışır. |

Eşik düzenli ifadeyle (`^[0-9]{1,3}$`) ve ardından 0–100 aralığıyla
denetlenir. `abc`, `101`, `-5` veya `12.5` gibi değerlerde ölçüm komutları
hatayı günlüğe yazmayı dener ve çıkış kodu 2 ile durur. Yardım, geçmişi
listeleme ve cron yönetimi bu ayardan bağımsız çalışır.

```bash
MEMINFO_DOSYASI=tests/ornek.txt DUSUK_BELLEK_ESIGI=30 bash rapor.sh --rapor
```

Örnekte belleğin %25'i kullanılabilir. Eşiği %20'den %30'a çıkarınca
aynı ölçüm için durum `Normal`den `DÜŞÜK`e değişir.

## Günlük ve bağımlılık denetimi

Her işlem ve hata `RAPOR_DIZINI/rapor.log` dosyasına tarihle eklenir:

```text
2026-12-13T00:12:28+03:00 [BILGI] --kaydet tamamlandı
2026-12-13T00:12:30+03:00 [HATA] Eksik program: sort (cli kipi için gerekli)
```

`gunluk_yaz` bilgi ve düşük bellek uyarılarını `>>` ile dosyaya ekler.
`HATA` satırlarında `>&2` tarihli mesajı hata akışına gönderir. `2>>`
yalnızca bu bloğun hata akışını aynı dosyanın sonuna ekler. Böylece
`hata_bildir` tarafından kullanıcıya gösterilen mesaj görünür kalır.
Günlük yazılamazsa asıl işlemin çıkış kodu korunur ve bir uyarı verilir.

Komut satırında standart çıktıyı ve hata mesajlarını ayrı dosyalarda da
biriktirebilirsin. Aşağıdaki komutta `>>` raporu, `2>>` hata akışını
ilgili dosyanın sonuna ekler. Uygulamanın tarihli günlüğü ayrıca tutulur.

```bash
mkdir -p raporlar
bash rapor.sh --rapor >> raporlar/olcum.txt 2>> raporlar/hatalar.log
```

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

![Whiptail menüsünde Bellek raporu seçili](docs/ekranlar/whiptail-menu.png)

## Grafik menü

Pardus masaüstünde gerekirse `sudo apt install zenity` ile Zenity'yi kur.
Proje klasöründe `bash rapor.sh --gui` çalıştır. Bir satır seçip **Aç**
düğmesine bas. Ölçümü kaydetmek, görev eklemek ve kaldırmak için onay
gerekir. **Hayır** menüye döner. **Çıkış** menüyü kapatır.

| İşlem seçimi | Sabit örneğin sonucu |
|---|---|
| ![Zenity işlem menüsü](docs/ekranlar/zenity-menu.png) | ![Zenity bellek raporunda yüzde 75 kullanım](docs/ekranlar/zenity.png) |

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

Aşağıdaki bağlantılar kaynak kodda ilgili satırı açar. Son sütunda tek başına
verilen satır numaraları [lib/rapor-fonksiyonlari.sh](lib/rapor-fonksiyonlari.sh) dosyasına aittir.

| No | Özellik | Uygulama | Dosya ve satır |
|---|---|---|---|
| 1 | Üç kip | CLI, TUI ve GUI aynı işlemi çağırır. | [rapor.sh:21](rapor.sh#L21), [lib/tui-fonksiyonlari.sh:5](lib/tui-fonksiyonlari.sh#L5), [lib/gui-fonksiyonlari.sh:30](lib/gui-fonksiyonlari.sh#L30), [187](lib/rapor-fonksiyonlari.sh#L187) |
| 2 | Cron | Görev ekleme, durum sorgulama ve kaldırma | [lib/cron-fonksiyonlari.sh:27](lib/cron-fonksiyonlari.sh#L27) |
| 3 | Günlük | Tarihli hatalar `2>>` ile, bilgi ve uyarılar `>>` ile aynı günlüğe eklenir. | [16](lib/rapor-fonksiyonlari.sh#L16), [18](lib/rapor-fonksiyonlari.sh#L18), [29](lib/rapor-fonksiyonlari.sh#L29) |
| 4 | Fonksiyonlar | Yardım, ölçüm alma ve rapor gösterme | [3](lib/rapor-fonksiyonlari.sh#L3), [68](lib/rapor-fonksiyonlari.sh#L68), [87](lib/rapor-fonksiyonlari.sh#L87) |
| 5 | Koşul ve döngü | Bağımlılık denetiminde `case`, `for` ve `if` | [44](lib/rapor-fonksiyonlari.sh#L44) |
| 6 | Bash dizisi | Gerekli programların listesi | [47](lib/rapor-fonksiyonlari.sh#L47) |
| 7 | Üç komutlu boru hattı | `awk` kayıtları süzer, `sort` sıralar, ikinci `awk` ilk beş kaydı seçer. | [169–173](lib/rapor-fonksiyonlari.sh#L169-L173) |
| 8 | Düzenli ifade | `awk` ikinci ve üçüncü sütunun yalnızca rakamlardan oluştuğunu `^[0-9]+$` ile denetler. | [170](lib/rapor-fonksiyonlari.sh#L170) |
| 9 | Ayarlar | Ölçüm kaynağı, dizin, eşik ve cron adımı ortamdan okunur. | [rapor.sh:6](rapor.sh#L6), [lib/cron-fonksiyonlari.sh:7](lib/cron-fonksiyonlari.sh#L7) |
| 10 | Hata kontrolü | Geçersiz eşik, eksik program, yazılamayan dosya ve çıkış kodları | [35](lib/rapor-fonksiyonlari.sh#L35), [44](lib/rapor-fonksiyonlari.sh#L44), [133](lib/rapor-fonksiyonlari.sh#L133), [187](lib/rapor-fonksiyonlari.sh#L187) |

## Doğrulama durumu

- 18 Aralık 2026'da Pardus'ta `make test` ile 23 test grubu geçti.
  Bellek çubuğu için boş ve tam dolu durumlar ile %2,4 ve %2,5 arasındaki
  yuvarlama sınırı test edildi. Sabit örnekte CLI, whiptail ve Zenity
  ekranlarında %75 kullanım ve 15 dolu bölme görüldü.

- 16 Aralık 2026'da Pardus üzerinde günlük yönlendirmesi güncellendikten
  sonra `make test` ile 23 test grubu geçti. Geçersiz eşik denemesinde
  çıkış kodu 2 oldu. Önceki `BILGI` ve `UYARI` satırları korundu ve
  günlüğe bir `HATA` satırı eklendi.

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
