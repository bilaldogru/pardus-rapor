#!/usr/bin/env bash

gui_ac() {
    local secim soru sonuc kod baslik
    while true; do
        # Gizli sütun işlem adını taşır, kullanıcı Türkçe açıklamayı görür.
        secim=$(zenity --list --title='Pardus Sistem Raporu' --width=540 --height=385 \
            --text='Bellek takibi ve otomatik kayıt' \
            --ok-label='Aç' --cancel-label='Çıkış' --hide-column=1 --print-column=1 \
            --column='Kod' --column='İşlem' --column='Açıklama' \
            rapor 'Bellek raporu' 'Anlık kullanım ve önbellek' \
            kaydet 'Ölçümü kaydet' 'Günlük CSV dosyasına ekle' \
            gecmis 'Geçmişi göster' 'Kullanılabilir belleğin en düşük 5 kaydı' \
            cron-durum 'Görev durumu' 'Otomatik kayıt saatlerini gör' \
            cron-ekle 'Görev ekle' 'Düzenli ölçüm başlat' \
            cron-kaldir 'Görevi kaldır' 'Otomatik kaydı durdur') || {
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
            case "$secim" in
                rapor) baslik='Bellek raporu' ;;
                gecmis) baslik='Ölçüm geçmişi (KiB)' ;;
                kaydet) baslik='Ölçüm kaydedildi' ;;
                *) baslik='Zamanlama' ;;
            esac
            zenity --info --no-markup --title="$baslik" --width=460 --text="$sonuc"
        else
            zenity --error --no-markup --title='İşlem başarısız' --text="$sonuc"
        fi
    done
}
