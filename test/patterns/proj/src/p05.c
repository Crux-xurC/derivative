int p05(int n) {
  int s = 0;
  if (n > 0) {
    do {
      s += n;
      n--;
    } while (n > 0);
  }
  return s;
}
