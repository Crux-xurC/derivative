#define CLAMP0(v) ((v) < 0 ? 0 : (v))
int p23a(int v) { return CLAMP0(v) + 1; }
int p23b(int v) { return CLAMP0(v * 2); }
