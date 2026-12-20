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
    int ayrintili = argc > 1 && strcmp(argv[1], "--ayrintili") == 0;
    int ilk = 1 + ayrintili;
    if (argc > ilk + 1) {
        fprintf(stderr, "Kullanım: %s [--ayrintili] [meminfo-dosyası]\n", argv[0]);
        return 2;
    }
    /* İsteğe bağlı yol, sabit test verisiyle aynı kodu çalıştırır. */
    const char *yol = argc > ilk ? argv[ilk] : "/proc/meminfo";
    FILE *dosya = fopen(yol, "r");
    if (!dosya) {
        if (errno == EACCES || errno == EPERM)
            fprintf(stderr, "Dosyayı okuma yetkiniz yok: %s\n", yol);
        else
            perror(yol);
        return 1;
    }

    char satir[512];
    enum { TOPLAM, UYGUN, BOS, ONBELLEK, ALAN_SAYISI };
    const char *adlar[] = {"MemTotal:", "MemAvailable:", "MemFree:", "Cached:"};
    unsigned long long deger[ALAN_SAYISI] = {0};
    int bulundu[ALAN_SAYISI] = {0};
    int sinir = ayrintili ? ALAN_SAYISI : 2;
    while (fgets(satir, sizeof satir, dosya)) {
        if (!strchr(satir, '\n') && !feof(dosya)) {
            fprintf(stderr, "Bellek kaydı çok uzun.\n");
            fclose(dosya);
            return 1;
        }
        for (int i = 0; i < sinir; i++) {
            int sonuc = alan_oku(satir, adlar[i], &deger[i]);
            if (sonuc == 0)
                continue;
            if (sonuc < 0 || bulundu[i]) {
                fprintf(stderr, "Geçersiz veya tekrarlanan alan: %s\n", adlar[i]);
                fclose(dosya);
                return 1;
            }
            bulundu[i] = 1;
            break;
        }
    }
    int hata = ferror(dosya);
    if (fclose(dosya) || hata || !bulundu[TOPLAM] || !bulundu[UYGUN] ||
        !deger[TOPLAM] || deger[UYGUN] > deger[TOPLAM] ||
        deger[BOS] > deger[TOPLAM] || deger[ONBELLEK] > deger[TOPLAM]) {
        fprintf(stderr, "Bellek verisi okunamadı, eksik veya tutarsız.\n");
        return 1;
    }

    /* Eksik isteğe bağlı alanı sıfır ölçümünden ayır. */
    printf("%llu\t%llu", deger[TOPLAM], deger[UYGUN]);
    for (int i = BOS; i < sinir; i++) {
        if (bulundu[i])
            printf("\t%llu", deger[i]);
        else
            printf("\t-");
    }
    putchar('\n');
    return 0;
}
