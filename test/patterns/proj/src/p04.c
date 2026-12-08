int p04(int n) {
  int s = 0, i = 0;
  while (i < n) {
    i++;
    if (i == 7)
      break;
    if (i % 2)
      continue;
    s += i;
  }
  return s;
}
