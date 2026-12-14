#!/usr/bin/env bash

gui_ac() {
    local secim soru sonuc kod
    while true; do
        # Gizli sütun işlem adını taşır, kullanıcı Türkçe açıklamayı görür.
        secim=$(zenity --list --title='Pardus Sistem Raporu' --width=440 --height=380 \
            --ok-label='Aç' --cancel-label='Çıkış' --hide-column=1 --print-column=1 \
            --column='Kod' --column='İşlem' \
            rapor 'Bellek raporu' kaydet 'Ölçümü kaydet' gecmis 'Geçmişi göster' \
            cron-durum 'Zamanlanmış görevi göster' cron-ekle 'Görev ekle' \
            cron-kaldir 'Görevi kaldır') || {
            kod=$?
            (( kod == 1 )) && return 0
            return "$kod"
        }

        case "$secim" in
            rapor|gecmis|cron-durum) soru='' ;;
            kaydet) soru='Yeni ölçüm CSV dosyasına kaydedilsin mi?' ;;
            cron-ekle) soru='Zamanlanmış rapor görevi eklensin mi?' ;;
            cron-kaldir) soru='Zamanlanmış rapor görevi kaldırılsın mı?' ;;
            *) continue ;;
        esac
        if [[ -n $soru ]]; then
            zenity --question --default-cancel --title='İşlem onayı' \
                --text="$soru" --ok-label='Evet' --cancel-label='Hayır' || continue
        fi

        if sonuc=$(rapor_islemi "--$secim" 2>&1); then
            zenity --info --no-markup --title='İşlem sonucu' --text="$sonuc"
        else
            zenity --error --no-markup --title='İşlem başarısız' --text="$sonuc"
        fi
    done
}
