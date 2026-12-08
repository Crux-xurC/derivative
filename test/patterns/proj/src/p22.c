#include <stdio.h>
int p22(int x) {
  if (x < 0) {
    puts("neg");
    return -x;
  }
  return x;
}
