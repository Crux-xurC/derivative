/* the "rows": inputs that leave some regions of each pattern unpassed */
struct P { int x, y; };
int p01(int, int, int); int p02(int, int); int p03(int); int p04(int); int p05(int); int p06(int); int p07(int, int);
int p08(int, int); int p09(int, int, int); int p10(int, int); int p11(int); int p12(int); int p13(int);
int p15(int, int); unsigned p16(unsigned); double p17(double); int p18(const int *, int); int p19(struct P);
int p20(int); int p21(int); int p22(int); int p23a(int); int p23b(int); int p24(int, ...); int p25(int); int p26(int);
int p27(int); int p28(int);
int main(void) {
  int arr[1] = {0};
  struct P q = {0, 1};
  p01(0, 10, 5); p02(5, 3); p03(0); p04(0); p05(0); p06(1); p07(9, 1); p08(0, 5); p09(1, 2, 3); p10(1, 2);
  p11(0); p12(3); p13(0); p15(1, 0); p16(1); p17(0.1); p18(arr, 0); p19(q); p20(-1); p21(0); p22(1);
  p23a(5); p23b(5); p24(0); p25(1); p26(0); p27(0); p28(0);
  return 0;
}
