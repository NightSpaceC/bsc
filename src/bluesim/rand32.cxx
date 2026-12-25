#include <cstdlib>

#include "rand32.h"

extern "C" unsigned int rand32 ()
{
  unsigned int res;
#ifdef _WIN32
  // random() is POSIX-only. rand() suffices here (nothing seeds either
  // one); RAND_MAX is 2^15-1 on the MSVCRT, so combine two draws.
  res = ((unsigned int)rand() << 15) | (unsigned int)rand();
#else
  res = (unsigned int)random();
#endif
  return res;
}
