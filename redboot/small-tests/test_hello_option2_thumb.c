/*
 * ARM main() calling a Thumb helper.
 *
 * The userland (musl, libgcc) is built for armv4 without interworking, so
 * code compiled as Thumb must not call into it: the library would return in
 * ARM state. Here only main() (ARM) calls libc; the Thumb helper is integer
 * only, with no libc calls and no division (which would call libgcc).
 * Build with -march=armv4t -mthumb-interwork.
 */

#include <stdio.h>

__attribute__((target("thumb"), noinline))
unsigned sum_of_squares(unsigned n)
{
    unsigned sum = 0;
    for (unsigned i = 1; i <= n; i++)
        sum += i * i;
    return sum;
}

int main()
{
    printf("Hello world!\n");
    printf("sum of squares 1..10 == %u\n", sum_of_squares(10));
    return 0;
}
