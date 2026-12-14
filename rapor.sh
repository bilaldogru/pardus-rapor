#!/usr/bin/env bash
set -o pipefail
betik_dizini=$(cd -- "$(dirname -- "$0")" && pwd) || exit 1

# Ayarlar ortam değişkenlerinden okunur; verilmezse varsayılan kullanılır.
kaynak=${MEMINFO_DOSYASI:-/proc/meminfo}
rapor_dizini=${RAPOR_DIZINI:-"$betik_dizini/raporlar"}
gunluk_dosyasi="$rapor_dizini/rapor.log"
esik=${DUSUK_BELLEK_ESIGI:-20}   # kullanılabilir bellek yüzdesi

# CLI ve menüler aynı iş kurallarını çağırır.
# shellcheck source=lib/rapor-fonksiyonlari.sh
source "$betik_dizini/lib/rapor-fonksiyonlari.sh" || exit 1
# shellcheck source=lib/cron-fonksiyonlari.sh
source "$betik_dizini/lib/cron-fonksiyonlari.sh" || exit 1

if (( $# != 1 )); then
    yardim >&2
    exit 2
fi
case "$1" in
    --yardim) yardim; exit 0 ;;
    --gui)
        bagimliliklari_denetle gui || exit 1
        source "$betik_dizini/lib/gui-fonksiyonlari.sh" || exit 1
        gui_ac
        exit $?
        ;;
    --tui)
        bagimliliklari_denetle tui || exit 1
        if [[ ! -t 0 || ! -t 2 ]]; then
            hata_bildir 'Terminal menüsünü etkileşimli bir uçbirimde aç.'
            exit 1
        fi
        source "$betik_dizini/lib/tui-fonksiyonlari.sh" || exit 1
        tui_ac
        exit $?
        ;;
esac
bagimliliklari_denetle cli || exit 1

rapor_islemi "$1"
