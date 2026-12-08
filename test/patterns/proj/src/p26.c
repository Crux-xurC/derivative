int p26(int k) {
  static void *t[] = {&&a, &&b};
  if (k < 0 || k > 1)
    return -1;
  goto *t[k];
a:
  return 1;
b:
  return 2;
}
