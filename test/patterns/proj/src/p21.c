static int counter;
int p21(int a) {
  if (a > 0)
    counter += a;
  return counter;
}
