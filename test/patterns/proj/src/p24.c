#include <stdarg.h>
int p24(int n, ...) {
  va_list ap;
  va_start(ap, n);
  int s = 0;
  for (int i = 0; i < n; i++) {
    int v = va_arg(ap, int);
    if (v > 0)
      s += v;
  }
  va_end(ap);
  return s;
}
