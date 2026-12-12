#!/usr/bin/env bash

# Yalnız bu işaretle biten etkin satırlar araca aittir.
cron_isareti=' # pardus-rapor:yonetilen'

cron_satiri_uret() {
    local dakika=${RAPOR_CRON_DAKIKA:-60} zamanlama yol="$betik_dizini/rapor.sh"
    if [[ ! $dakika =~ ^[0-9]{1,2}$ ]] || (( 10#$dakika < 1 || 10#$dakika > 60 )); then
        hata_bildir 'RAPOR_CRON_DAKIKA 1 ile 60 arasında bir tam sayı olmalı.'
        return 2
    fi
    # Cron, kabuk tırnaklarının içindeki yüzde işaretini de özel yorumlar.
    if [[ $yol == *%* || $yol == *$'\n'* || $yol == *$'\r'* ]]; then
        hata_bildir 'Cron için proje yolu yüzde işareti veya satır sonu içeremez.'
        return 1
    fi
    dakika=$((10#$dakika))
    zamanlama="*/$dakika"
    if (( dakika == 60 )); then
        zamanlama=0
    fi
    # Tek tırnaklı kabuk argümanında bir tırnağı '\'' dizisiyle temsil et.
    yol=${yol//\'/\'\\\'\'}
    printf "%s * * * * /bin/bash -- '%s' --kaydet >/dev/null%s\n" "$zamanlama" "$yol" "$cron_isareti"
}

cron_yonet() (
    local islem=$1 satir='' gecici hata kod=0
    if ! command -v crontab >/dev/null 2>&1; then
        hata_bildir 'Eksik program: crontab (cron paketi gerekli).'
        return 1
    fi
    if [[ $islem == --cron-ekle ]]; then
        satir=$(cron_satiri_uret) || return $?
    fi

    gecici=$(mktemp -d) || return 1
    trap 'rm -f -- "$gecici/mevcut" "$gecici/hata" "$gecici/yeni"; rmdir -- "$gecici"' EXIT
    LC_ALL=C crontab -l > "$gecici/mevcut" 2> "$gecici/hata" || kod=$?
    hata=$(< "$gecici/hata")
    if (( kod != 0 )); then
        if [[ $kod == 1 && $hata == 'no crontab for '?* ]]; then
            : > "$gecici/mevcut" || return 1
        else
            hata_bildir "Crontab okunamadı: $hata"
            return 1
        fi
    fi

    local satir_tanimi='!/^[[:space:]]*#/ && length($0) >= length(isaret) && substr($0, length($0) - length(isaret) + 1) == isaret'
    if [[ $islem == --cron-durum ]]; then
        local gorevler
        gorevler=$(awk -v isaret="$cron_isareti" "$satir_tanimi" "$gecici/mevcut") || return 1
        printf '%s\n' "${gorevler:-Zamanlanmış rapor görevi yok.}"
        return 0
    fi

    awk -v isaret="$cron_isareti" "!($satir_tanimi)" "$gecici/mevcut" > "$gecici/yeni" || return 1
    if [[ $islem == --cron-ekle ]]; then
        printf '%s\n' "$satir" >> "$gecici/yeni" || return 1
    fi
    if cmp -s -- "$gecici/mevcut" "$gecici/yeni"; then
        printf '%s\n' 'Cron görevi zaten istenen durumda.'
        return 0
    fi
    if ! crontab "$gecici/yeni"; then
        hata_bildir 'Crontab güncellenemedi.'
        return 1
    fi
    case "$islem" in
        --cron-ekle) printf '%s\n' 'Rapor görevi zamanlandı.' ;;
        --cron-kaldir) printf '%s\n' 'Rapor görevi kaldırıldı.' ;;
    esac
)
