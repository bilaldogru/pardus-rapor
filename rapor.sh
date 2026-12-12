#!/usr/bin/env bash
set -o pipefail
betik_dizini=$(cd -- "$(dirname -- "$0")" && pwd) || exit 1

# Ayarlar ortam değişkenlerinden okunur; verilmezse varsayılan kullanılır.
kaynak=${MEMINFO_DOSYASI:-/proc/meminfo}
rapor_dizini=${RAPOR_DIZINI:-"$betik_dizini/raporlar"}
gunluk_dosyasi="$rapor_dizini/rapor.log"
esik=${DUSUK_BELLEK_ESIGI:-20}   # kullanılabilir bellek yüzdesi

# CLI, ileride eklenecek TUI ve GUI aynı iş kurallarını buradan kullanacak.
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
    --rapor|--csv|--kaydet) esik_dogrula || exit 2 ;;
esac
bagimliliklari_denetle cli || exit 1

case "$1" in
    --rapor) olcum_al && rapor_goster ;;
    --csv) csv_goster ;;
    --kaydet) olcum_kaydet ;;
    --gecmis) gecmis_goster ;;
    --cron-ekle|--cron-durum|--cron-kaldir) cron_yonet "$1" ;;
    *)
        hata_bildir "Geçersiz seçenek: $1"
        yardim >&2
        exit 2
        ;;
esac
kod=$?

if (( kod == 0 )); then
    gunluk_yaz BILGI "$1 tamamlandı"
else
    gunluk_yaz HATA "$1 başarısız (çıkış kodu $kod)"
fi
exit "$kod"
