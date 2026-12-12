#!/usr/bin/env bash
set -eu
gecici=$(mktemp -d)
trap 'rm -rf -- "$gecici"' EXIT
export MEMINFO_DOSYASI="$PWD/tests/ornek.txt"
[[ $(./sistem-bilgi "$MEMINFO_DOSYASI") == $'4194304\t1048576' ]]
[[ $(bash rapor.sh --rapor) == *'75.0%' ]]
[[ $(bash rapor.sh --csv) == *',4194304,1048576' ]]
echo 'Geçti: ham ölçüm, yüzde, CSV'

export MEMINFO_DOSYASI="$gecici/yuzde verisi"
yuzde_bekle() {
    local toplam=$1 uygun=$2 beklenen=$3
    printf 'MemAvailable: %s kB\nMemTotal: %s kB\n' "$uygun" "$toplam" > "$MEMINFO_DOSYASI"
    [[ $(bash rapor.sh --rapor) == *"$beklenen%" ]]
}
yuzde_bekle 2097152 524288 75.0
yuzde_bekle 2097152 1572864 25.0
echo 'Geçti: yüzde hesabı (%75 ve %25)'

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
[[ $(bash rapor.sh --rapor) == *'100.0%' ]]
printf 'MemTotal: 10 kB\n' >> "$MEMINFO_DOSYASI"
hata_bekle --rapor 1
echo 'Geçti: eksik alan, sıfır kullanılabilir bellek, tekrarlı alan'
