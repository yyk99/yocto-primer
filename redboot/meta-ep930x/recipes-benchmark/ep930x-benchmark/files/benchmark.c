#include <stdio.h>
#include <stdlib.h>
#include <stddef.h>
#include <stdint.h>
#include <time.h>

#define ARRAY_SIZE 4096
#define DEFAULT_ITERATIONS 200000

/* Prevent compiler from optimizing away the result */
volatile uint32_t sink;

static inline uint64_t now_ns(void) {
    struct timespec ts;
    clock_gettime(CLOCK_MONOTONIC, &ts);
    return (uint64_t)ts.tv_sec * 1000000000ULL + (uint64_t)ts.tv_nsec;
}

/* Exercises branches, barrel-shifter ops, and integer ALU */
static uint32_t run_workload(uint32_t *buf, size_t len, uint32_t seed) {
    uint32_t acc = seed;
    for (size_t i = 0; i < len; i++) {
        uint32_t v = buf[i] ^ acc;

        /* Branching + conditional arithmetic (tests ARM predication vs Thumb IT blocks) */
        if (v & 1) {
            v = (v << 3) + (v >> 5) + 0x9E3779B9U;
        } else {
            v = (v ^ (v >> 11)) * 0x85EBCA6BU;
        }

        /* Data-dependent loop/rotate operations */
        uint32_t rot = v & 15;
        v = (v << rot) | (v >> ((32 - rot) & 31)); /* rot == 0: no shift by 32 (UB) */
        acc += v ^ (uint32_t)i;
        buf[i] = acc;
    }
    return acc;
}

int main(int argc, char **argv) {
    long iterations = DEFAULT_ITERATIONS;
    if (argc > 1) {
        iterations = strtol(argv[1], NULL, 10);
        if (iterations < 1) {
            fprintf(stderr, "usage: %s [iterations (default %d)]\n", argv[0], DEFAULT_ITERATIONS);
            return 1;
        }
    }

    static uint32_t data[ARRAY_SIZE];
    for (size_t i = 0; i < ARRAY_SIZE; i++) {
        data[i] = (uint32_t)(i * 2654435761U);
    }

    /* Warmup run to stabilize CPU frequency and caches */
    uint32_t state = 0x12345678U;
    for (int w = 0; w < 1000; w++) {
        state = run_workload(data, ARRAY_SIZE, state);
    }

    uint64_t start = now_ns();
    for (int iter = 0; iter < iterations; iter++) {
        state = run_workload(data, ARRAY_SIZE, state);
    }
    uint64_t end = now_ns();

    sink = state;
    double elapsed_sec = (double)(end - start) / 1e9;
    double ops_per_sec = ((double)iterations * ARRAY_SIZE) / elapsed_sec;

    printf("Iterations  : %ld x %d\n", iterations, ARRAY_SIZE);
    printf("Final state : 0x%08X\n", state);
    printf("Elapsed time: %.4f s\n", elapsed_sec);
    printf("Throughput  : %.2f M ops/sec\n", ops_per_sec / 1e6);
    return 0;
}
