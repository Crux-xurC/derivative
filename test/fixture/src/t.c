int clamp(int lo, int hi, int x) {
  if (x < lo)
    return lo;
  if (x > hi)
    return hi;
  return x;
}

int acc(int n) {
  int s = 0;
  for (int i = 0; i < n; i++) {
    if (i % 3 == 0)
      s += i;
    else
      s -= 1;
  }
  return s;
}
