#include <stdio.h>
#include <stdint.h>
#include <limits.h>
void xt_p03_3_31(int, int, int *); int16_t xt_p04_3_17(int, int, int *, int *); void xt_p05_3_14(int, int *);
void xt_p09_2_23(int, int *); void xt_p10_3_14(int, int, int *, int *); void xt_p13_3_5(int, int *); int p14(int);
void xt_p15_4_5(int, int, int *); void xt_p16_4_5(int, int *); void xt_p17_4_5(double, double *); void xt_p18_3_26(int, int *);
void xt_p21_4_5(int); int p21(int); void xt_p22_3_14(int, int *); void xt_p24_6_26(int, int *); void xt_p25_9_31(int, int *);
void xt_p28_6_5(int, int *); void xt_p01_3_5(void); void xt_p02_7_7(void); void xt_p06_7_3(void); void xt_p08_3_5(void);
void xt_p11_4_5(void); void xt_p26_4_5(void); void xt_p03_3_26(int, int *);
int main(int argc, char **argv) {
  int a = -99, b = -99; double d = -99;
  xt_p03_3_31(3, 10, &a); printf("p03 body i=3 s=10 -> s=%d (13)\n", a);
  xt_p03_3_31(4, 10, &a); printf("p03 body i=4 s=10 -> s=%d (9)\n", a);
  xt_p03_3_26(4, &a); printf("p03 i++ 4 -> %d (5)\n", a);
  for (int i = 0; i < 7; i++) { a = b = -99; int e = xt_p04_3_17(i, 0, &a, &b); printf("p04 i=%d s=0 -> exit %d out %d %d\n", i, e, a, b); }
  xt_p05_3_14(3, &a); printf("p05 n=3 -> %d (6)\n", a);
  xt_p09_2_23(4, &a); printf("p09 b=4 -> %d (12)\n", a);
  xt_p10_3_14(5, 2, &a, &b); printf("p10 5 2 -> %d %d (3 4)\n", a, b);
  xt_p13_3_5(3, &a); printf("p13 n=3 -> %d (3)\n", a);
  printf("p14 4 -> %d (17)\n", p14(4));
  xt_p15_4_5(1, 2, &a); printf("p15 1 2 -> %d (3)\n", a);
  xt_p16_4_5(20, &a); printf("p16 20 -> %d (60)\n", a);
  xt_p16_4_5((int)0x80000000u, &a); printf("p16 2^31 -> %d as int, %u as unsigned (2147483648)\n", a, (unsigned)a);
  xt_p17_4_5(0.75, &d); printf("p17 0.75 -> %g (1.5)\n", d);
  xt_p18_3_26(0, &a); printf("p18 i++ 0 -> %d (1)\n", a);
  xt_p21_4_5(5); printf("p21 after +5 -> %d (5)\n", p21(0));
  xt_p22_3_14(-3, &a); printf("p22 -3 -> %d (3)\n", a);
  xt_p24_6_26(4, &a); printf("p24 i++ 4 -> %d (5)\n", a);
  xt_p25_9_31(2, &a); printf("p25 r=2 -> %d (20)\n", a);
  xt_p28_6_5(4, &a); printf("p28 i++ 4 -> %d (5)\n", a);
  xt_p01_3_5(); xt_p02_7_7(); xt_p06_7_3(); xt_p08_3_5(); xt_p11_4_5(); xt_p26_4_5(); printf("void(void) ones called\n");
  if (argc > 1) { xt_p15_4_5(INT_MAX, 1, &a); printf("p15 overflow -> %d\n", a); }
  return 0;
}
