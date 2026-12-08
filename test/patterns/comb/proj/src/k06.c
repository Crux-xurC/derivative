double k06(int k, double x) {
  switch (k) {
  case 1:
    x = x + 0.5;
  case 2:
    x = x * 2.0;
    break;
  default:
    x = 0;
  }
  return x;
}
