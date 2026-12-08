// A 64-bit atomic for sharing values with the audio thread without locks.
// (Swift's own atomics need iOS 18.)
#include <stdint.h>

typedef struct JZAtomic JZAtomic;

JZAtomic * _Nonnull jz_atomic_create(int64_t value);
void jz_atomic_destroy(JZAtomic * _Nonnull a);
int64_t jz_atomic_load(JZAtomic * _Nonnull a);
void jz_atomic_store(JZAtomic * _Nonnull a, int64_t value);
