static int counter;
int k02(int c) {
  while (1) {
    if (counter >= c)
      return counter;
    counter++;
  }
}
