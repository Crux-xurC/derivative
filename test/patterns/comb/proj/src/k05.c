static int counter;
int k05(int a) {
  if (a > 0 && (counter += a) > 5)
    return 1;
  return counter;
}
