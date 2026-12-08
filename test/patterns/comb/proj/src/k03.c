unsigned k03(unsigned k, unsigned big) {
  static void *t[] = {&&a, &&b};
  if (k > 1u)
    return big * 3u;
  goto *t[k];
a:
  return 1u;
b:
  return 2u;
}
