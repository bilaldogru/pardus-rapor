#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <errno.h>
#include <ctype.h>

/* Satırın başındaki alan adı eşleştiğinde sayıyı ve birimi doğrula. */
static int alan_oku(const char *satir, const char *alan, unsigned long long *sonuc)
{
    size_t uzunluk = strlen(alan);
    if (strncmp(satir, alan, uzunluk) != 0)
        return 0;

    const char *bas = satir + uzunluk;
    while (isspace((unsigned char)*bas))
        bas++;
    if (!isdigit((unsigned char)*bas))
        return -1;

    char *son;
    errno = 0;
    unsigned long long deger = strtoull(bas, &son, 10);
    if (errno || !isspace((unsigned char)*son))
        return -1;
    while (isspace((unsigned char)*son))
        son++;
    if (strncmp(son, "kB", 2) != 0)
        return -1;
    son += 2;
    if (son[strspn(son, " \t\r\n")] != '\0')
        return -1;
    *sonuc = deger;
    return 1;
}

int main(int argc, char **argv)
{
    if (argc > 2) {
        fprintf(stderr, "Kullanım: %s [meminfo-dosyası]\n", argv[0]);
        return 2;
    }
    /* İsteğe bağlı yol, sabit test verisiyle aynı kodu çalıştırır. */
    const char *yol = argc == 2 ? argv[1] : "/proc/meminfo";
    FILE *dosya = fopen(yol, "r");
    if (!dosya) {
        if (errno == EACCES || errno == EPERM)
            fprintf(stderr, "Dosyayı okuma yetkiniz yok: %s\n", yol);
        else
            perror(yol);
        return 1;
    }

    char satir[512];
    unsigned long long toplam = 0, uygun = 0;
    int toplam_sayisi = 0, uygun_sayisi = 0;
    while (fgets(satir, sizeof satir, dosya)) {
        int t = alan_oku(satir, "MemTotal:", &toplam);
        int u = alan_oku(satir, "MemAvailable:", &uygun);
        if (t < 0 || u < 0 || (!strchr(satir, '\n') && !feof(dosya))) {
            fprintf(stderr, "Geçersiz bellek kaydı.\n");
            fclose(dosya);
            return 1;
        }
        toplam_sayisi += t;
        uygun_sayisi += u;
    }
    int hata = ferror(dosya);
    if (fclose(dosya) || hata || toplam_sayisi != 1 || uygun_sayisi != 1 ||
        toplam == 0 || uygun > toplam) {
        fprintf(stderr, "Bellek verisi okunamadı, eksik veya tutarsız.\n");
        return 1;
    }

    /* Bash için iki sütun, ikisi de KiB. */
    printf("%llu\t%llu\n", toplam, uygun);
    return 0;
}
