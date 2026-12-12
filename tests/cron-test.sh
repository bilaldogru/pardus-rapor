#!/usr/bin/env bash
set -eu

gecici=$(mktemp -d)
trap 'rm -rf -- "$gecici"' EXIT
export RAPOR_DIZINI="$gecici/raporlar"
export SAHTE_CRONTAB="$gecici/crontab"
export SAHTE_YAZMALAR="$gecici/yazmalar"
unset RAPOR_CRON_DAKIKA DUSUK_BELLEK_ESIGI

crontab() {
    if [[ $1 == -l ]]; then
        if [[ ${SAHTE_OKUMA_HATASI:-} == 1 ]]; then
            echo 'Permission denied' >&2
            return 1
        fi
        if [[ ! -e $SAHTE_CRONTAB ]]; then
            echo 'no crontab for test' >&2
            return 1
        fi
        cat -- "$SAHTE_CRONTAB"
    else
        cp -- "$1" "$SAHTE_CRONTAB" && printf 'yazıldı\n' >> "$SAHTE_YAZMALAR"
    fi
}
export -f crontab

[[ $(bash rapor.sh --cron-durum) == 'Zamanlanmış rapor görevi yok.' ]]
bash rapor.sh --cron-kaldir >/dev/null
[[ ! -e $SAHTE_CRONTAB ]]
bash rapor.sh --cron-ekle >/dev/null
[[ $(bash rapor.sh --cron-durum) == '0 * * * * /bin/bash -- '* ]]

printf '%s\n' 'SHELL=/bin/sh' '# kullanıcı yorumu' '' \
    '5 8 * * * /usr/bin/true' '# açıklama # pardus-rapor:yonetilen' \
    > "$gecici/ozgun"
cp -- "$gecici/ozgun" "$SAHTE_CRONTAB"
RAPOR_CRON_DAKIKA=1 bash rapor.sh --cron-ekle >/dev/null
cp -- "$SAHTE_CRONTAB" "$gecici/ilk-kayit"
RAPOR_CRON_DAKIKA=1 bash rapor.sh --cron-ekle >/dev/null
cmp -- "$gecici/ilk-kayit" "$SAHTE_CRONTAB"
[[ $(wc -l < "$SAHTE_YAZMALAR") -eq 2 ]]
[[ $(bash rapor.sh --cron-durum) == '*/1 * * * * /bin/bash -- '*"$PWD/rapor.sh"*' --kaydet >/dev/null # pardus-rapor:yonetilen' ]]

kod=0
SAHTE_OKUMA_HATASI=1 bash rapor.sh --cron-ekle > "$gecici/out" 2> "$gecici/err" || kod=$?
[[ $kod == 1 && ! -s "$gecici/out" ]]
grep -q 'Crontab okunamadı' "$gecici/err"

for deger in 0 61 abc '1 * * * *'; do
    kod=0
    RAPOR_CRON_DAKIKA=$deger bash rapor.sh --cron-ekle > "$gecici/out" 2> "$gecici/err" || kod=$?
    [[ $kod == 2 && ! -s "$gecici/out" && -s "$gecici/err" ]]
done
cmp -- "$gecici/ilk-kayit" "$SAHTE_CRONTAB"
[[ $(wc -l < "$SAHTE_YAZMALAR") -eq 2 ]]

DUSUK_BELLEK_ESIGI=abc bash rapor.sh --cron-kaldir >/dev/null
cmp -- "$gecici/ozgun" "$SAHTE_CRONTAB"
[[ $(DUSUK_BELLEK_ESIGI=abc bash rapor.sh --cron-durum) == 'Zamanlanmış rapor görevi yok.' ]]
echo 'Geçti: cron ekleme, durum, tekrar kontrolü, hata akışı ve güvenli kaldırma'
