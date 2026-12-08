int p02(int a, int b) {
  int x = a, y = b;
  if (a > b) {
    x = a - b;
    y = b * 2;
    if (x > 10)
      return -1;
  }
  return x + y;
}
