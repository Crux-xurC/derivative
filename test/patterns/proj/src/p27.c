int p27(int n) {
  int s = 0;
  if (n > 0) {
    int v[n];
    for (int i = 0; i < n; i++)
      v[i] = i;
    s = v[n - 1];
  }
  return s;
}
