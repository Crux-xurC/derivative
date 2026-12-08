int p01(int lo, int hi, int x) {
  if (x < lo)
    return lo;
  if (x > hi)
    return hi;
  return x;
}
