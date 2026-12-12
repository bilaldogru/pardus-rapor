#!/usr/bin/env bash
set -o pipefail
dizin=$(cd -- "$(dirname -- "$0")" && pwd) || exit 1
kaynak=${MEMINFO_DOSYASI:-/proc/meminfo}

yardim() {
    printf '%s\n' 'Kullanım: ./rapor.sh --rapor | --csv | --yardim'
}

olcum_al() {
    if [[ ! -x "$dizin/sistem-bilgi" ]]; then
        echo 'Önce proje klasöründe make çalıştır.' >&2
        return 1
    fi
    local veri
    veri=$("$dizin/sistem-bilgi" "$kaynak") || return 1
    IFS=$'\t' read -r toplam uygun <<< "$veri"
}

rapor_goster() {
    # Kullanılabilir bellek, boş belleğin yanında geri kazanılabilir alanı da içerir.
    LC_ALL=C awk -v t="$toplam" -v u="$uygun" 'BEGIN {
        printf "Toplam bellek       %.1f MiB\n", t / 1024
        printf "Kullanılabilir      %.1f MiB\n", u / 1024
        printf "Tahmini kullanım    %.1f%%\n", 100 * (t-u) / t
    }'
}

if (( $# != 1 )); then
    yardim >&2
    exit 2
fi
case "$1" in
    --rapor) olcum_al && rapor_goster ;;
    --csv)
        olcum_al || exit 1
        zaman=$(date -Iseconds) || exit 1
        printf 'zaman,toplam_kib,kullanilabilir_kib\n%s,%s,%s\n' "$zaman" "$toplam" "$uygun"
        ;;
    --yardim) yardim ;;
    *) yardim >&2; exit 2 ;;
esac
