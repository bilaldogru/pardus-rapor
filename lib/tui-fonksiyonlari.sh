#!/usr/bin/env bash

tui_sonuc_goster() {
    local sonuc baslik='İşlem sonucu'
    if ! sonuc=$(rapor_islemi "$1" 2>&1); then
        baslik='İşlem başarısız'
    fi
    whiptail --title "$baslik" --scrolltext --msgbox "${sonuc:-İşlem tamamlandı.}" 16 68 >&2
}

tui_cron_ac() {
    local secim
    while secim=$(whiptail --title 'Zamanlama' --cancel-button 'Geri' \
        --output-fd 3 --menu 'Bir işlem seç' 15 62 4 \
        durum 'Görevi göster' ekle 'Görev ekle' kaldir 'Görevi kaldır' geri 'Ana menü' 3>&1 >&2); do
        case "$secim" in
            durum) tui_sonuc_goster --cron-durum ;;
            ekle|kaldir)
                if whiptail --title 'Zamanlama onayı' --defaultno \
                    --yes-button 'Evet' --no-button 'Hayır' \
                    --yesno 'Zamanlanmış rapor görevini değiştirmek istiyor musun?' 9 62 >&2; then
                    tui_sonuc_goster "--cron-$secim"
                fi
                ;;
            geri) return 0 ;;
        esac
    done
    return 0
}

tui_ac() {
    local secim
    while secim=$(whiptail --title 'Pardus Sistem Raporu' --cancel-button 'Çıkış' \
        --output-fd 3 --menu 'Bir işlem seç' 16 62 5 \
        rapor 'Bellek raporu' kaydet 'Ölçümü kaydet' gecmis 'Geçmişi göster' \
        cron 'Zamanlama' cikis 'Çıkış' 3>&1 >&2); do
        case "$secim" in
            rapor|kaydet|gecmis) tui_sonuc_goster "--$secim" ;;
            cron) tui_cron_ac ;;
            cikis) return 0 ;;
        esac
    done
    return 0
}
