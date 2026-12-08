struct P { int x, y; };
int p19(struct P p) {
  if (p.x > 0)
    return p.x + p.y;
  return 0;
}
