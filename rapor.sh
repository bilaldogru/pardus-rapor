#!/usr/bin/env bash
set -o pipefail
betik_dizini=$(cd -- "$(dirname -- "$0")" && pwd) || exit 1
kaynak=${MEMINFO_DOSYASI:-/proc/meminfo}
rapor_dizini=${RAPOR_DIZINI:-"$betik_dizini/raporlar"}

# CLI, ileride eklenecek TUI ve GUI aynı iş kurallarını buradan kullanacak.
# shellcheck source=lib/rapor-fonksiyonlari.sh
source "$betik_dizini/lib/rapor-fonksiyonlari.sh" || exit 1

if (( $# != 1 )); then
    yardim >&2
    exit 2
fi
case "$1" in
    --rapor) olcum_al && rapor_goster ;;
    --csv) csv_goster ;;
    --kaydet) olcum_kaydet ;;
    --gecmis) gecmis_goster ;;
    --yardim) yardim ;;
    *) yardim >&2; exit 2 ;;
esac
