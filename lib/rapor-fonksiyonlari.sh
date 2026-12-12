#!/usr/bin/env bash

yardim() {
    printf '%s\n' \
        'Kullanım: ./rapor.sh --rapor | --csv | --kaydet | --gecmis | --yardim'
}

olcum_al() {
    if [[ ! -x "$betik_dizini/sistem-bilgi" ]]; then
        echo 'Önce proje klasöründe make çalıştır.' >&2
        return 1
    fi
    local veri
    veri=$("$betik_dizini/sistem-bilgi" "$kaynak") || return 1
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

csv_baslik_yaz() {
    printf '%s\n' 'zaman,toplam_kib,kullanilabilir_kib'
}

csv_satiri_yaz() {
    printf '%s,%s,%s\n' "$zaman" "$toplam" "$uygun"
}

csv_goster() {
    olcum_al || return 1
    zaman=$(date -Iseconds) || return 1
    csv_baslik_yaz
    csv_satiri_yaz
}

olcum_kaydet() {
    # Hatalı ölçüm, dizin veya dosya oluşturmadan önce elenir.
    olcum_al || return 1
    zaman=$(date -Iseconds) || return 1

    local tarih=${zaman%%T*}
    local hedef="$rapor_dizini/bellek-$tarih.csv"
    mkdir -p -- "$rapor_dizini" || return 1
    if [[ ! -e "$hedef" ]]; then
        csv_baslik_yaz > "$hedef" || return 1
    fi
    csv_satiri_yaz >> "$hedef" || return 1
    printf 'Kaydedildi: %s\n' "$hedef"
}

gecmis_goster() {
    local -a dosyalar
    shopt -s nullglob
    dosyalar=("$rapor_dizini"/*.csv)
    shopt -u nullglob

    if (( ${#dosyalar[@]} == 0 )); then
        echo 'Henüz kayıt yok.' >&2
        return 1
    fi

    local sonuc
    sonuc=$(
        LC_ALL=C awk -F, \
            'FNR > 1 && $2 ~ /^[0-9]+$/ && $3 ~ /^[0-9]+$/ { print }' \
            "${dosyalar[@]}" |
        LC_ALL=C sort -t, -k3,3n -k1,1 |
        head -n 5
    )
    if [[ -z "$sonuc" ]]; then
        echo 'Henüz kayıt yok.' >&2
        return 1
    fi

    csv_baslik_yaz
    printf '%s\n' "$sonuc"
}
