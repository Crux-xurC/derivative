#include <stdio.h>
void xt_k01_8_20(double, double *); double k01(double, int); void xt_k02_6_5(int *); int k02(int);
void xt_k03_4_5(int, int *); void xt_k04_5_5(int, int *); void xt_k05_3_16(int, int *); int k05(int);
int main(void) {
  double d = -99; int a = -99;
  xt_k01_8_20(1.0, &d); printf("k01 region d=1.0 -> %g\n", d);
  printf("k01(1.0, 5) whole, in the lowered module -> %g\n", k01(1.0, 5));
  xt_k02_6_5(&a); printf("k02 counter++ once -> out %d, then k02(0) -> %d\n", a, k02(0));
  xt_k03_4_5(5, &a); printf("k03 big=5 -> %d (15)\n", a);
  xt_k03_4_5((int)0x80000000u, &a); printf("k03 big=2^31 -> %d as int, %u as unsigned\n", a, (unsigned)a);
  xt_k04_5_5(200, &a); printf("k04 u=200 -> %d (600)\n", a);
  xt_k04_5_5(50, &a); printf("k04 u=50 -> %d (50)\n", a);
  xt_k05_3_16(7, &a); printf("k05 region a=7 -> out %d, counter now k05(0)=%d\n", a, k05(0));
  return 0;
}
