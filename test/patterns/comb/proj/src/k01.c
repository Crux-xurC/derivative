#include <setjmp.h>
static jmp_buf env;
static void jump(int x) {
  if (x > 3)
    longjmp(env, 1);
}
double k01(double d, int x) {
  if (setjmp(env)) {
    return d * 2.0;
  }
  d = d + 1.0;
  jump(x);
  return d;
}
