int p13(int n) {
  if (n > 0)
    return p13(n - 1) + 1;
  return 0;
}
