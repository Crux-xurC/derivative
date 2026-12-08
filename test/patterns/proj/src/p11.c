int p11(int a) {
  int s = 0;
  if (a > 5)
    goto mid;
  if (a < 0) {
    s = 1;
  mid:
    s += 2;
  }
  return s;
}
