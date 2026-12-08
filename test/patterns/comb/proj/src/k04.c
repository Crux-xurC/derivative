#define TRIPLE(u) ((u) > 100u ? (u) * 3u : (u))
unsigned k04(unsigned u) {
  unsigned r = 0;
  if (u > 10u)
    r = TRIPLE(u);
  return r;
}
