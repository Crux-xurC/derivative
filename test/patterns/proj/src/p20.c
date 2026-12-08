int p20(int i) {
  int t[4] = {1, 2, 3, 4};
  int r = 0;
  if (i >= 0 && i < 4) {
    t[i] *= 10;
    r = t[i];
  }
  return r;
}
