#!/usr/bin/env bash
set -eu
gecici=$(mktemp -d)
trap 'rm -rf -- "$gecici"' EXIT
export RAPOR_DIZINI="$gecici/raporlar"
export MEMINFO_DOSYASI="$PWD/tests/ornek.txt"
[[ $(./sistem-bilgi "$MEMINFO_DOSYASI") == $'4194304\t1048576' ]]
[[ $(bash rapor.sh --rapor) == *'kullanım    75.0%'* ]]
[[ $(bash rapor.sh --csv) == *',4194304,1048576' ]]
echo 'Geçti: ham ölçüm, yüzde, CSV'

[[ $(./sistem-bilgi --ayrintili "$MEMINFO_DOSYASI") == $'4194304\t1048576\t100000\t524288' ]]
rapor=$(bash rapor.sh --rapor)
[[ $rapor == *'Boş bellek'*'97.7 MiB'*'Önbellek'*'512.0 MiB'* ]]
echo 'Geçti: ayrıntılı ölçüm ve geriye uyumlu CSV'

export MEMINFO_DOSYASI="$gecici/yuzde verisi"
yuzde_bekle() {
    local toplam=$1 uygun=$2 beklenen=$3 cubuk=$4 rapor
    printf 'MemAvailable: %s kB\nMemTotal: %s kB\n' "$uygun" "$toplam" > "$MEMINFO_DOSYASI"
    rapor=$(bash rapor.sh --rapor)
    grep -Fxq "Tahmini kullanım    $beklenen%  $cubuk" <<< "$rapor"
}
yuzde_bekle 2097152 524288 75.0 '███████████████░░░░░'
yuzde_bekle 2097152 1572864 25.0 '█████░░░░░░░░░░░░░░░'
yuzde_bekle 1000 1000 0.0 '░░░░░░░░░░░░░░░░░░░░'
yuzde_bekle 1000 0 100.0 '████████████████████'
yuzde_bekle 1000 976 2.4 '░░░░░░░░░░░░░░░░░░░░'
yuzde_bekle 1000 975 2.5 '█░░░░░░░░░░░░░░░░░░░'
echo 'Geçti: kullanım yüzdesi, bellek çubuğu ve yuvarlama sınırları'

export MEMINFO_DOSYASI="$PWD/tests/ornek.txt"
export RAPOR_DIZINI="$gecici/raporlar"
bash rapor.sh --kaydet > "$gecici/kaydet-1"
bash rapor.sh --kaydet > "$gecici/kaydet-2"
kayit_dosyalari=("$RAPOR_DIZINI"/*.csv)
[[ ${#kayit_dosyalari[@]} == 1 ]]
kayit_dosyasi=${kayit_dosyalari[0]}
[[ $(grep -c '^zaman,' "$kayit_dosyasi") == 1 ]]
[[ $(wc -l < "$kayit_dosyasi") == 3 ]]
echo 'Geçti: tarihli kayıt ve tek CSV başlığı'

# İlk kayıt sırasında ikinci yazarı başlat. İki ölçüm de korunmalı.
(
    source lib/rapor-fonksiyonlari.sh
    zaman='2026-12-13T00:00:00+03:00'
    toplam=100
    uygun=25
    hedef="$gecici/eszamanli.csv"
    (
        csv_baslik_yaz() {
            : > "$gecici/baslik-basladi"
            sleep 0.3
            printf '%s\n' 'zaman,toplam_kib,kullanilabilir_kib'
        }
        csv_dosyaya_ekle "$hedef"
    ) &
    ilk_yazar=$!
    for (( deneme=0; deneme<100; deneme++ )); do
        [[ -e "$gecici/baslik-basladi" ]] && break
        sleep 0.01
    done
    [[ -e "$gecici/baslik-basladi" ]]
    uygun=60 csv_dosyaya_ekle "$hedef"
    wait "$ilk_yazar"
    [[ $(< "$hedef") == $'zaman,toplam_kib,kullanilabilir_kib\n2026-12-13T00:00:00+03:00,100,25\n2026-12-13T00:00:00+03:00,100,60' ]]
)
echo 'Geçti: eşzamanlı kayıtlarda başlık ve iki ölçüm korunuyor'

export MEMINFO_DOSYASI="$gecici/gecersiz olcum"
printf 'MemTotal: 10 kB\n' > "$MEMINFO_DOSYASI"
onceki_satir_sayisi=$(wc -l < "$kayit_dosyasi")
kod=0
bash rapor.sh --kaydet > "$gecici/out" 2> "$gecici/err" || kod=$?
[[ $kod == 1 && ! -s "$gecici/out" && -s "$gecici/err" ]]
[[ $(wc -l < "$kayit_dosyasi") == "$onceki_satir_sayisi" ]]
echo 'Geçti: hatalı ölçüm geçmişe eklenmiyor'

export RAPOR_DIZINI="$gecici/gecmis"
mkdir -p -- "$RAPOR_DIZINI"
printf '%s\n' \
    'zaman,toplam_kib,kullanilabilir_kib' \
    '2026-12-13T00:01:00+03:00,1000,100' \
    '2026-12-13T00:02:00+03:00,1000,20' \
    '2026-12-13T00:03:00+03:00,1000,300' \
    > "$RAPOR_DIZINI/bellek-2026-12-13.csv"
printf '%s\n' \
    'zaman,toplam_kib,kullanilabilir_kib' \
    '2026-12-14T00:01:00+03:00,1000,4' \
    '2026-12-14T00:02:00+03:00,1000,20' \
    '2026-12-14T00:03:00+03:00,1000,50' \
    > "$RAPOR_DIZINI/bellek-2026-12-14.csv"
gecmis=$(bash rapor.sh --gecmis)
beklenen=$'zaman,toplam_kib,kullanilabilir_kib\n2026-12-14T00:01:00+03:00,1000,4\n2026-12-13T00:02:00+03:00,1000,20\n2026-12-14T00:02:00+03:00,1000,20\n2026-12-14T00:03:00+03:00,1000,50\n2026-12-13T00:01:00+03:00,1000,100'
[[ $gecmis == "$beklenen" ]]
echo 'Geçti: en düşük beş ölçüm sayısal sıralanıyor'

# Sıralayıcı çıktı üretse bile hata kodu döndürürse kısmi rapor gösterilmemeli.
(
    sort() { command sort "$@"; return 7; }
    export -f sort
    kod=0
    bash rapor.sh --gecmis > "$gecici/out" 2> "$gecici/err" || kod=$?
    [[ $kod == 1 && ! -s "$gecici/out" ]]
    grep -q 'Ölçüm geçmişi okunamadı veya sıralanamadı' "$gecici/err"
)
echo 'Geçti: sıralama hatasında kısmi geçmiş gösterilmiyor'

export RAPOR_DIZINI="$gecici/az-gecmis"
mkdir -p -- "$RAPOR_DIZINI"
printf '%s\n' \
    'zaman,toplam_kib,kullanilabilir_kib' \
    '2026-12-13T00:01:00+03:00,1000,25' \
    > "$RAPOR_DIZINI/bellek-2026-12-13.csv"
[[ $(bash rapor.sh --gecmis | wc -l) == 2 ]]
export RAPOR_DIZINI="$gecici/bos-gecmis"
kod=0
bash rapor.sh --gecmis > "$gecici/out" 2> "$gecici/err" || kod=$?
[[ $kod == 1 && ! -s "$gecici/out" && -s "$gecici/err" ]]
echo 'Geçti: beşten az ve boş geçmiş'

export MEMINFO_DOSYASI="$gecici/test verisi"
hata_bekle() {
    local kod=0
    bash rapor.sh "$1" >"$gecici/out" 2>"$gecici/err" || kod=$?
    [[ $kod == "$2" && ! -s "$gecici/out" && -s "$gecici/err" ]]
}
hata_bekle --bilinmeyen 2
hata_bekle --rapor 1
echo 'Geçti: hatalı seçenek, bulunamayan dosya'
for deger in '5 MB' '-1 kB' '11 kB' 'abc kB'; do
    printf 'MemTotal: 10 kB\nMemAvailable: %s\n' "$deger" > "$MEMINFO_DOSYASI"
    hata_bekle --rapor 1
done
echo 'Geçti: yanlış birim, negatif, toplamı aşan ve sayısal olmayan değer'
printf 'MemTotal: 10 kB\n' > "$MEMINFO_DOSYASI"
hata_bekle --rapor 1
printf 'MemAvailable: 0 kB\n' >> "$MEMINFO_DOSYASI"
[[ $(bash rapor.sh --rapor) == *'kullanım    100.0%'* ]]
printf 'MemTotal: 10 kB\n' >> "$MEMINFO_DOSYASI"
hata_bekle --rapor 1
echo 'Geçti: eksik alan, sıfır kullanılabilir bellek, tekrarlı alan'

printf 'MemTotal: 10 kB\nMemAvailable: 5 kB\n' > "$MEMINFO_DOSYASI"
[[ $(./sistem-bilgi --ayrintili "$MEMINFO_DOSYASI") == $'10\t5\t-\t-' ]]
printf 'Cached: 0 kB\n' >> "$MEMINFO_DOSYASI"
[[ $(./sistem-bilgi --ayrintili "$MEMINFO_DOSYASI") == $'10\t5\t-\t0' ]]
printf 'Cached: 1 kB\n' >> "$MEMINFO_DOSYASI"
hata_bekle --rapor 1
echo 'Geçti: eksik, sıfır ve tekrarlanan önbellek alanları'

# Root dosya izinlerini aşabildiğinden bu kontrolleri normal kullanıcıyla yap.
if (( EUID != 0 )); then
    export RAPOR_DIZINI="$gecici/izin"
    cp tests/ornek.txt "$MEMINFO_DOSYASI"
    chmod 000 "$MEMINFO_DOSYASI"
    hata_bekle --rapor 1
    grep -q 'okuma yetkiniz yok' "$gecici/err"
    grep -q 'okuma yetkiniz yok' "$RAPOR_DIZINI/rapor.log"
    chmod 600 "$MEMINFO_DOSYASI"
    chmod 500 "$RAPOR_DIZINI"
    hata_bekle --kaydet 1
    grep -q 'yazma yetkiniz yok' "$gecici/err"
    RAPOR_DIZINI="$RAPOR_DIZINI/alt" hata_bekle --kaydet 1
    grep -q 'oluşturma yetkiniz yok' "$gecici/err"
    chmod 700 "$RAPOR_DIZINI"
    bash rapor.sh --kaydet >/dev/null
    chmod 000 "$RAPOR_DIZINI"/*.csv
    hata_bekle --gecmis 1
    grep -q 'okuma yetkiniz yok' "$gecici/err"
    hata_bekle --kaydet 1
    grep -q 'yazma yetkiniz yok' "$gecici/err"
    echo 'Geçti: kaynak, dizin ve CSV erişim izinleri'
fi

export MEMINFO_DOSYASI="$PWD/tests/ornek.txt"
export RAPOR_DIZINI="$gecici/esik"
[[ $(DUSUK_BELLEK_ESIGI=30 bash rapor.sh --rapor) == *'DÜŞÜK'* ]]
[[ $(DUSUK_BELLEK_ESIGI=20 bash rapor.sh --rapor) == *'Normal (eşik %20)'* ]]
[[ $(DUSUK_BELLEK_ESIGI=007 bash rapor.sh --rapor) == *'Normal (eşik %7)'* ]]
[[ $(DUSUK_BELLEK_ESIGI=100 bash rapor.sh --rapor) == *'DÜŞÜK'* ]]
for deger in abc 101 -5 12.5 1000 ' 50' '5 0'; do
    kod=0
    DUSUK_BELLEK_ESIGI=$deger bash rapor.sh --rapor > "$gecici/out" 2> "$gecici/err" || kod=$?
    [[ $kod == 2 && ! -s "$gecici/out" && -s "$gecici/err" ]]
done
echo 'Geçti: eşik ayarı ve 0-100 denetimi'

[[ $(DUSUK_BELLEK_ESIGI=abc bash rapor.sh --yardim) == 'Kullanım:'* ]]
echo 'Geçti: geçersiz eşikte yardım kullanılabiliyor'

export RAPOR_DIZINI="$gecici/gunluk"
gunluk="$RAPOR_DIZINI/rapor.log"
: > "$gecici/akis-out"; : > "$gecici/akis-err"
bash rapor.sh --kaydet >> "$gecici/akis-out" 2>> "$gecici/akis-err"
[[ -s "$gecici/akis-out" && ! -s "$gecici/akis-err" ]]
grep -Eq '^[0-9]{4}-[0-9]{2}-[0-9]{2}T[^ ]+ \[BILGI\] --kaydet tamamlandı$' "$gunluk"
kod=0
MEMINFO_DOSYASI="$gecici/yok" bash rapor.sh --rapor >> "$gecici/akis-out" 2>> "$gecici/akis-err" || kod=$?
[[ $kod == 1 && $(wc -l < "$gecici/akis-out") == 1 && -s "$gecici/akis-err" ]]
grep -q '\[HATA\] --rapor başarısız (çıkış kodu 1)$' "$gunluk"
kod=0
DUSUK_BELLEK_ESIGI=abc bash rapor.sh --rapor > "$gecici/out" 2> "$gecici/err" || kod=$?
[[ $kod == 2 && ! -s "$gecici/out" ]]
[[ $(wc -l < "$gecici/err") == 1 ]]
grep -q "^Geçersiz DUSUK_BELLEK_ESIGI: 'abc'" "$gecici/err"
[[ $(grep -Ec '^[0-9-]+T[^ ]+ \[HATA\] Geçersiz DUSUK_BELLEK_ESIGI:' "$gunluk") == 1 ]]
[[ $(tail -n 1 "$gunluk") == *"[HATA] $(< "$gecici/err")" ]]
grep -q '\[BILGI\] --kaydet tamamlandı$' "$gunluk"
grep -q '\[HATA\] --rapor başarısız (çıkış kodu 1)$' "$gunluk"
echo 'Geçti: tarihli günlük, ayrı başarı ve hata akışları'

printf 'dizin değil\n' > "$gecici/dosya"
export RAPOR_DIZINI="$gecici/dosya/raporlar"
kod=0
bash rapor.sh --kaydet > "$gecici/out" 2> "$gecici/err" || kod=$?
[[ $kod == 1 && ! -s "$gecici/out" ]]
grep -q 'günlük yazılamadı' "$gecici/err"
[[ $(bash rapor.sh --rapor 2> "$gecici/err") == *'kullanım    75.0%'* ]]
grep -q 'günlük yazılamadı' "$gecici/err"
echo 'Geçti: yazılamayan dizin'

export RAPOR_DIZINI="$gecici/gunluk-engelli"
mkdir -p -- "$RAPOR_DIZINI/rapor.log"
[[ $(bash rapor.sh --rapor 2> "$gecici/err") == *'kullanım    75.0%'* ]]
[[ $(< "$gecici/err") == "Uyarı: günlük yazılamadı: $RAPOR_DIZINI/rapor.log" ]]
kod=0
DUSUK_BELLEK_ESIGI=abc bash rapor.sh --rapor > "$gecici/out" 2> "$gecici/err" || kod=$?
[[ $kod == 2 && ! -s "$gecici/out" && $(wc -l < "$gecici/err") == 2 ]]
grep -q "^Geçersiz DUSUK_BELLEK_ESIGI: 'abc'" "$gecici/err"
grep -Fxq "Uyarı: günlük yazılamadı: $RAPOR_DIZINI/rapor.log" "$gecici/err"
echo 'Geçti: günlük dosyası açılamadığında yalnız araç uyarıyor'

export RAPOR_DIZINI="$gecici/eksik"
mkdir -p -- "$gecici/bin"
for program in dirname date mkdir awk; do
    ln -s -- "$(command -v "$program")" "$gecici/bin/$program"
done
kod=0
PATH="$gecici/bin" "$BASH" rapor.sh --rapor > "$gecici/out" 2> "$gecici/err" || kod=$?
[[ $kod == 1 && ! -s "$gecici/out" ]]
grep -q 'Eksik program: sort' "$gecici/err"
grep -q '\[HATA\] Eksik program: sort' "$RAPOR_DIZINI/rapor.log"
echo 'Geçti: eksik program denetimi'
