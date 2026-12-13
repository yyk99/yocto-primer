/*
 * hello
 */

#include <stdio.h>

__attribute__((target("thumb")))
int main()
{
    double a = 1.0;
    double b = 10.0;
    printf("Hello world!\n");
    printf("a / b == %f\n", a / b);
    printf("a + b == %f\n", a + b);
    printf("a * b == %f\n", a * b);
    printf("a - b ==  %f\n", a - b);
}
