int p10(int a, int b) {
  int x = a, y = b;
  if (a > b) {
    x = a - b;
    y = b * 2;
  }
  return x * 100 + y;
}
