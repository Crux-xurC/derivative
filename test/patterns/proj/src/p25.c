#include <setjmp.h>
static jmp_buf env;
static void boom(int x) {
  if (x > 3)
    longjmp(env, x);
}
int p25(int x) {
  int r;
  if ((r = setjmp(env)) != 0) {
    return r * 10;
  }
  boom(x);
  return 0;
}
