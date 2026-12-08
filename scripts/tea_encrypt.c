// 把明文 .fw 重新加密成九号容器，用于逐字节比对上游 .bin
// 用法: tea_encrypt <in.fw> <out.bin>
#include <stdio.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>

static const uint8_t DEFAULT_KEY[16] = {
    0xFE, 0x80, 0x1C, 0xB2, 0xD1, 0xEF, 0x41, 0xA6,
    0xA4, 0x17, 0x31, 0xF5, 0xA0, 0x68, 0x24, 0xF0
};
#define DELTA 0x9E3779B9u
#define ROUNDS 32

static uint32_t rd32(const uint8_t *p) {
    return (uint32_t)p[0] | ((uint32_t)p[1] << 8) | ((uint32_t)p[2] << 16) | ((uint32_t)p[3] << 24);
}
static void wr32(uint8_t *p, uint32_t v) {
    p[0] = v & 0xFF; p[1] = (v >> 8) & 0xFF; p[2] = (v >> 16) & 0xFF; p[3] = (v >> 24) & 0xFF;
}
static void initial_key(uint32_t k[4]) { for (int i = 0; i < 4; i++) k[i] = rd32(DEFAULT_KEY + i * 4); }
static void update_key(uint32_t k[4]) {
    uint32_t o[4];
    for (int i = 0; i < 4; i++) {
        uint32_t v = k[i], u = 0;
        for (int b = 0; b < 4; b++) {
            uint32_t s = (v >> (b * 8)) & 0xFF;
            u |= ((s + i * 4 + b) & 0xFF) << (b * 8);
        }
        o[i] = u;
    }
    memcpy(k, o, sizeof(o));
}
static uint32_t checksum(const uint8_t *d, size_t len) {
    uint32_t sum = 0;
    for (size_t o = 0; o + 4 <= len; o += 4) sum += rd32(d + o);
    uint32_t folded = ((sum >> 16) & 0xFFFF) | ((sum & 0xFFFF) << 16);
    return ~folded;
}

int main(int argc, char **argv) {
    if (argc != 3) { fprintf(stderr, "usage: %s in.fw out.bin\n", argv[0]); return 2; }
    FILE *f = fopen(argv[1], "rb");
    if (!f) { perror("in"); return 1; }
    fseek(f, 0, SEEK_END); long n = ftell(f); fseek(f, 0, SEEK_SET);
    uint8_t *plain = malloc(n + 16);
    if (fread(plain, 1, n, f) != (size_t)n) { fprintf(stderr, "short read\n"); return 1; }
    fclose(f);

    long aligned = (n + 3) & ~3L;
    if ((aligned & 7) == 0) aligned += 4;
    uint8_t *data = calloc(1, aligned);
    memcpy(data, plain, n);
    uint32_t ck = checksum(data, aligned);
    long total = aligned + 4;
    uint8_t *padded = calloc(1, total);
    memcpy(padded, data, aligned);
    wr32(padded + aligned, ck);

    uint8_t *out = calloc(1, total);
    uint32_t key[4]; initial_key(key);
    uint32_t prev0 = 0, prev1 = 0, processed = 0;
    for (long off = 0; off < total; off += 8) {
        if (processed == 1024) { update_key(key); processed = 0; }
        uint32_t y = rd32(padded + off) ^ prev0;
        uint32_t z = rd32(padded + off + 4) ^ prev1;
        uint32_t sum = 0;
        for (int r = 0; r < ROUNDS; r++) {
            sum += DELTA;
            y += (((z << 4) + key[0]) ^ (z + sum) ^ ((z >> 5) + key[1]));
            z += (((y << 4) + key[2]) ^ (y + sum) ^ ((y >> 5) + key[3]));
        }
        wr32(out + off, y);
        wr32(out + off + 4, z);
        prev0 = y; prev1 = z;
        processed += 8;
    }

    FILE *g = fopen(argv[2], "wb");
    fwrite(out, 1, total, g);
    fclose(g);
    printf("%ld -> %ld\n", n, total);
    return 0;
}
