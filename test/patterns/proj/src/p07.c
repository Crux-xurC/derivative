int p07(int k, int x) {
  switch (k) {
  case 1:
    x++;
  case 2:
    x *= 2;
    break;
  default:
    x = 0;
  }
  return x;
}
