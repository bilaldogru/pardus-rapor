#!/usr/bin/env bash
set -eu
set -o pipefail

gecici=$(mktemp -d)
trap 'rm -rf -- "$gecici"' EXIT
export RAPOR_DIZINI="$gecici/raporlar"
export MEMINFO_DOSYASI="$PWD/tests/ornek.txt"
export DUSUK_BELLEK_ESIGI=20
beklenen=$(bash rapor.sh --rapor)
betik_dizini=$PWD
kaynak=$MEMINFO_DOSYASI
rapor_dizini=$RAPOR_DIZINI
gunluk_dosyasi="$rapor_dizini/rapor.log"
esik=$DUSUK_BELLEK_ESIGI
source lib/rapor-fonksiyonlari.sh
source lib/tui-fonksiyonlari.sh

# Menü seçimleri bir dosyada tutulur; komut alt kabukta çağrılsa da ilerler.
whiptail() {
    local arg secim sira
    for arg in "$@"; do
        case "$arg" in
            --menu)
                sira=$(< "$gecici/sira")
                printf '%s\n' "$((sira + 1))" > "$gecici/sira"
                secim=$(sed -n "${sira}p" "$gecici/secimler")
                case "$secim" in
                    ESC) return 255 ;;
                    IPTAL) return 1 ;;
                    '') return 99 ;;
                    *) printf '%s\n' "$secim" >&3; return 0 ;;
                esac
                ;;
            --yesno)
                printf 'onay\n' >> "$gecici/sorular"
                return "$onay_kodu"
                ;;
            --msgbox)
                while [[ $1 != --msgbox ]]; do shift; done
                printf '%s\n' "$2" >> "$gecici/mesajlar"
                return 0
                ;;
        esac
    done
    return 99
}
cron_yonet() { printf '%s\n' "$1" >> "$gecici/cron-cagrilari"; }

onay_kodu=1
printf '%s\n' 1 > "$gecici/sira"
printf '%s\n' rapor kaydet gecmis cron ekle kaldir ESC IPTAL > "$gecici/secimler"
tui_ac
[[ $(head -n "$(wc -l <<< "$beklenen")" "$gecici/mesajlar") == "$beklenen" ]]
grep -q '^Kaydedildi:' "$gecici/mesajlar"
grep -q ',4194304,1048576$' "$gecici/mesajlar"
[[ $(< "$gecici/sira") == 9 ]]
[[ $(wc -l < "$gecici/sorular") -eq 2 && ! -e "$gecici/cron-cagrilari" ]]
echo 'Geçti: CLI ve menü raporu eşit, Esc ve iptal cron görevini değiştirmiyor'

onay_kodu=0
: > "$gecici/sorular"
printf '%s\n' 1 > "$gecici/sira"
printf '%s\n' cron durum ekle kaldir geri cikis > "$gecici/secimler"
tui_ac
[[ $(< "$gecici/sira") == 7 ]]
[[ $(wc -l < "$gecici/sorular") -eq 2 ]]
[[ $(< "$gecici/cron-cagrilari") == $'--cron-durum\n--cron-ekle\n--cron-kaldir' ]]
echo 'Geçti: cron durumu ve onaylanan görev değişiklikleri bir kez çağrılıyor'
