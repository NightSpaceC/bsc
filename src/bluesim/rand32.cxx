#include <cstdlib>
#include <stdint.h>

#include "rand32.h"

#ifdef _WIN32
// random() is POSIX-only and absent from the Windows CRT.  Provide the
// glibc-compatible TYPE_3 implementation (the same code as in
// testsuite/bsc.codegen/foreign/battery/common.c), so that the
// generated sequence matches the one on Unix hosts and the expected
// files, which are generated there, stay valid on Windows too.
// Verified bit-exact against glibc for seeds 1, 42, 12345 (10000 draws).
static int32_t r_state[31];
static int fptr, rptr;

static long portable_random (void)
{
  r_state[fptr] += r_state[rptr];
  long res = ((uint32_t)r_state[fptr]) >> 1;
  fptr++;
  if (fptr >= 31) fptr = 0;
  rptr++;
  if (rptr >= 31) rptr = 0;
  return res;
}

static void portable_srandom (unsigned int seed)
{
  int i;

  if (seed == 0) seed = 1;
  r_state[0] = seed;
  for (i = 1; i < 31; i++) {
    long hi = (long)r_state[i-1] / 127773;
    long lo = (long)r_state[i-1] % 127773;
    long word = 16807 * lo - 2836 * hi;
    if (word < 0) word += 2147483647;
    r_state[i] = (int32_t)word;
  }
  fptr = 3;
  rptr = 0;
  // glibc discards the first 10 * 31 outputs
  for (i = 0; i < 310; i++) (void)portable_random();
}
#endif

extern "C" unsigned int rand32 ()
{
  unsigned int res;
#ifdef _WIN32
  // nothing seeds the generator, so this is glibc's default (seed 1)
  static int initialized = 0;
  if (! initialized) {
    portable_srandom(1);
    initialized = 1;
  }
  res = (unsigned int)portable_random();
#else
  res = (unsigned int)random();
#endif
  return res;
}
