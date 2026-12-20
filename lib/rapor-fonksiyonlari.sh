#!/usr/bin/env bash

yardim() {
    printf '%s\n' \
        'Kullanım: ./rapor.sh --rapor | --csv | --kaydet | --gecmis | --tui | --gui | --yardim' \
        'Zamanlama: --cron-ekle | --cron-durum | --cron-kaldir'
}

gunluk_yaz() {
    local seviye=$1 mesaj=$2 zaman_damgasi
    zaman_damgasi=$(date -Iseconds 2>/dev/null) || zaman_damgasi='tarih-alinamadi'
    local satir="$zaman_damgasi [$seviye] $mesaj"
    if mkdir -p -- "$rapor_dizini"; then
        if [[ $seviye == HATA ]]; then
            # Yalnızca bu bloğun hata akışını günlüğe ekle.
            { printf '%s\n' "$satir" >&2; } 2>> "$gunluk_dosyasi" && return 0
        else
            printf '%s\n' "$satir" >> "$gunluk_dosyasi" && return 0
        fi
    fi 2>/dev/null
    # Günlük yazılamasa da asıl işlem sürsün; uyarı yalnızca bir kez gösterilir.
    if [[ -z ${gunluk_uyarisi_verildi:-} ]]; then
        printf 'Uyarı: günlük yazılamadı: %s\n' "$gunluk_dosyasi" >&2
        gunluk_uyarisi_verildi=1
    fi
    return 1
}

hata_bildir() {
    # Hata hem kullanıcıya (stderr) gösterilir hem de günlüğe eklenir.
    printf '%s\n' "$1" >&2
    gunluk_yaz HATA "$1"
}

esik_dogrula() {
    # Yalnızca 1-3 basamaklı tam sayı kabul edilir; ardından 0-100 aralığı denetlenir.
    if [[ ! $esik =~ ^[0-9]{1,3}$ ]] || (( 10#$esik > 100 )); then
        hata_bildir "Geçersiz DUSUK_BELLEK_ESIGI: '$esik' (0-100 arası tam sayı olmalı)"
        return 1
    fi
    esik=$((10#$esik))   # 007 gibi baştaki sıfırları temizle
}

bagimliliklari_denetle() {
    # Kip: cli, tui veya gui. CLI grafik oturum gerektirmez.
    local kip=${1:-cli} program eksik=0
    local -a programlar=(awk sort date mkdir)
    case "$kip" in
        cli) ;;
        tui) programlar+=(whiptail) ;;
        gui) programlar+=(zenity) ;;
        *) hata_bildir "Bilinmeyen kip: $kip"; return 1 ;;
    esac

    for program in "${programlar[@]}"; do
        if ! command -v -- "$program" > /dev/null 2>&1; then
            hata_bildir "Eksik program: $program ($kip kipi için gerekli)"
            eksik=1
        fi
    done
    if [[ $kip == gui && -z ${DISPLAY:-}${WAYLAND_DISPLAY:-} ]]; then
        hata_bildir 'Grafik oturum bulunamadı; CLI kipini kullan.'
        eksik=1
    fi
    return "$eksik"
}

olcum_al() {
    if [[ ! -f "$betik_dizini/sistem-bilgi" ]]; then
        hata_bildir 'Önce proje klasöründe make çalıştır.'
        return 1
    elif [[ ! -x "$betik_dizini/sistem-bilgi" ]]; then
        hata_bildir 'sistem-bilgi programını çalıştırma yetkiniz yok.'
        return 1
    fi
    local veri
    if ! veri=$("$betik_dizini/sistem-bilgi" "$@" "$kaynak" 2>&1); then
        hata_bildir "Ölçüm alınamadı: $veri"
        return 1
    fi
    IFS=$'\t' read -r toplam uygun bos onbellek <<< "$veri"
}

dusuk_bellek_mi() {
    # Kullanılabilir oran eşiğin altındaysa 0 (doğru), değilse 1 döner.
    LC_ALL=C awk -v t="$toplam" -v u="$uygun" -v e="$esik" \
        'BEGIN { exit !(100 * u / t < e) }'
}

rapor_goster() {
    # Kullanılabilir bellek, boş belleğin yanında geri kazanılabilir alanı da içerir.
    LC_ALL=C awk -v t="$toplam" -v u="$uygun" -v b="$bos" -v c="$onbellek" 'BEGIN {
        printf "Toplam bellek       %.1f MiB\n", t / 1024
        printf "Kullanılabilir      %.1f MiB\n", u / 1024
        if (b != "-") printf "Boş bellek          %.1f MiB\n", b / 1024
        if (c != "-") printf "Önbellek            %.1f MiB\n", c / 1024
        yuzde = 100 * (t-u) / t
        # Her bölme 5 yüzde puanı gösterir. En yakın bölmeye yuvarla.
        dolu = int(yuzde / 5 + 0.5)
        printf "Tahmini kullanım    %.1f%%  ", yuzde
        for (i = 1; i <= 20; i++)
            printf "%s", (i <= dolu ? "█" : "░")
        printf "\n"
    }'
    if dusuk_bellek_mi; then
        printf 'Bellek durumu       DÜŞÜK (kullanılabilir < %%%s)\n' "$esik"
    else
        printf 'Bellek durumu       Normal (eşik %%%s)\n' "$esik"
    fi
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

csv_dosyaya_ekle() (
    local hedef=$1
    # Alt kabuk kapanınca dosya tanıtıcısı ve kilit birlikte bırakılır.
    exec 9>> "$hedef" || return 1
    flock -x 9 || return 1
    if [[ ! -s "$hedef" ]]; then
        csv_baslik_yaz >&9 || return 1
    fi
    csv_satiri_yaz >&9
)

olcum_kaydet() {
    # Hatalı ölçüm, dizin veya dosya oluşturmadan önce elenir.
    olcum_al || return 1
    zaman=$(date -Iseconds) || return 1
    if ! command -v flock >/dev/null 2>&1; then
        hata_bildir 'Eksik program: flock (ölçüm kaydı için gerekli).'
        return 1
    fi

    local tarih=${zaman%%T*}
    local hedef="$rapor_dizini/bellek-$tarih.csv"
    local neden
    if ! neden=$(LC_ALL=C mkdir -p -- "$rapor_dizini" 2>&1); then
        if [[ $neden == *'Permission denied' ]]; then
            hata_bildir "Rapor dizinini oluşturma yetkiniz yok: $rapor_dizini"
        else
            hata_bildir "Rapor dizini oluşturulamadı: $rapor_dizini"
        fi
        return 1
    fi
    if [[ ! -x $rapor_dizini || ( ! -e $hedef && ! -w $rapor_dizini ) ]]; then
        hata_bildir "Rapor dizinine yazma yetkiniz yok: $rapor_dizini"
        return 1
    elif [[ -e $hedef && ! -w $hedef ]]; then
        hata_bildir "Ölçüm dosyasına yazma yetkiniz yok: $hedef"
        return 1
    fi
    if ! csv_dosyaya_ekle "$hedef"; then
        hata_bildir "Ölçüm dosyasına yazılamadı: $hedef"
        return 1
    fi
    printf 'Kaydedildi: %s\n' "$hedef"
    gunluk_yaz BILGI "Ölçüm kaydedildi: $hedef"
    if dusuk_bellek_mi; then
        gunluk_yaz UYARI "Düşük bellek: $uygun / $toplam KiB (eşik %$esik)"
    fi
}

gecmis_goster() {
    local -a dosyalar
    local dosya
    if [[ -d $rapor_dizini && ( ! -r $rapor_dizini || ! -x $rapor_dizini ) ]]; then
        hata_bildir "Rapor dizinini okuma yetkiniz yok: $rapor_dizini"
        return 1
    fi
    shopt -s nullglob
    dosyalar=("$rapor_dizini"/*.csv)
    shopt -u nullglob

    if (( ${#dosyalar[@]} == 0 )); then
        hata_bildir 'Henüz kayıt yok.'
        return 1
    fi

    for dosya in "${dosyalar[@]}"; do
        if [[ ! -r $dosya ]]; then
            hata_bildir "Geçmiş dosyasını okuma yetkiniz yok: $dosya"
            return 1
        fi
    done
    local sonuc
    if ! sonuc=$(
        LC_ALL=C awk -F, \
            'FNR > 1 && $2 ~ /^[0-9]+$/ && $3 ~ /^[0-9]+$/ { print }' \
            "${dosyalar[@]}" |
        LC_ALL=C sort -t, -k3,3n -k1,1 |
        awk 'NR <= 5'
    ); then
        hata_bildir 'Ölçüm geçmişi okunamadı veya sıralanamadı.'
        return 1
    fi
    if [[ -z "$sonuc" ]]; then
        hata_bildir 'Henüz kayıt yok.'
        return 1
    fi

    csv_baslik_yaz
    printf '%s\n' "$sonuc"
}

rapor_islemi() {
    local secenek=$1 kod=0
    case "$secenek" in
        --rapor|--csv|--kaydet) esik_dogrula || return 2 ;;
    esac
    case "$secenek" in
        --rapor) olcum_al --ayrintili && rapor_goster || kod=$? ;;
        --csv) csv_goster || kod=$? ;;
        --kaydet) olcum_kaydet || kod=$? ;;
        --gecmis) gecmis_goster || kod=$? ;;
        --cron-ekle|--cron-durum|--cron-kaldir) cron_yonet "$secenek" || kod=$? ;;
        *)
            hata_bildir "Geçersiz seçenek: $secenek"
            yardim >&2
            return 2
            ;;
    esac
    if (( kod == 0 )); then
        gunluk_yaz BILGI "$secenek tamamlandı"
    else
        gunluk_yaz HATA "$secenek başarısız (çıkış kodu $kod)"
    fi
    return "$kod"
}
