#!/usr/bin/env bash
set -euo pipefail

gecici=$(mktemp -d)
trap 'rm -rf -- "$gecici"' EXIT
export gecici DISPLAY=:99 RAPOR_DIZINI="$gecici/raporlar"
export SAHTE_TABLO="$gecici/tablo" SAHTE_CAGRILAR="$gecici/cagrilar"
export MEMINFO_DOSYASI="$PWD/tests/ornek.txt" DUSUK_BELLEK_ESIGI=20
unset WAYLAND_DISPLAY RAPOR_CRON_DAKIKA

# Pencereler yerine standart girdiden seçim ve onay oku.
zenity() {
    local cevap arg
    case "$1" in
        --list) read -r cevap || return 1; printf '%s\n' "$cevap" ;;
        --question) read -r cevap && [[ $cevap == evet ]] ;;
        --info|--error)
            for arg in "$@"; do
                if [[ $arg == --text=* ]]; then
                    printf '%s\n' "${arg#--text=}" >> "$gecici/$1"
                    return 0
                fi
            done
            return 99 ;;
        *) return 99 ;;
    esac
}
crontab() {
    echo "$1" >> "$SAHTE_CAGRILAR"
    if [[ $1 == -l ]]; then
        cat "$SAHTE_TABLO"
    else
        cp -- "$1" "$SAHTE_TABLO"
    fi
}
export -f zenity crontab

if DISPLAY='' bash rapor.sh --gui </dev/null 2>"$gecici/hata"; then exit 1; fi
grep -q 'Grafik oturum bulunamadı' "$gecici/hata"
printf '%s\n' kaydet hayir cron-ekle hayir cron-kaldir hayir | bash rapor.sh --gui
[[ ! -e $SAHTE_CAGRILAR && ! -e $gecici/--info ]]
if compgen -G "$RAPOR_DIZINI/*.csv" >/dev/null; then exit 1; fi
echo 'Geçti: grafik oturum denetlendi, iptalde CSV ve cron değişmedi'

bash rapor.sh --rapor > "$gecici/beklenen"
echo rapor | bash rapor.sh --gui
cmp "$gecici/beklenen" "$gecici/--info"
: > "$SAHTE_TABLO"
printf '%s\n' kaydet evet gecmis cron-ekle evet cron-durum cron-kaldir evet | bash rapor.sh --gui
grep -q '^Kaydedildi:' "$gecici/--info"
grep -q ',4194304,1048576$' "$gecici/--info"
grep -q 'pardus-rapor:yonetilen' "$gecici/--info"
[[ ! -s $SAHTE_TABLO && ! -e $gecici/--error ]]
echo 'Geçti: CLI ve Zenity raporları eşit, kayıt, geçmiş ve zamanlama çalışıyor'

echo rapor | DUSUK_BELLEK_ESIGI=abc bash rapor.sh --gui
grep -q 'DUSUK_BELLEK_ESIGI' "$gecici/--error"
echo 'Geçti: geçersiz eşik hata penceresine yönlendirildi'
