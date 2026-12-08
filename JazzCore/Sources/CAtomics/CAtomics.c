#include "CAtomics.h"
#include <stdatomic.h>
#include <stdlib.h>

struct JZAtomic { _Atomic int64_t value; };

JZAtomic *jz_atomic_create(int64_t value) {
    JZAtomic *a = malloc(sizeof(JZAtomic));
    if (!a) abort();
    atomic_init(&a->value, value);
    return a;
}
void jz_atomic_destroy(JZAtomic *a) { free(a); }
int64_t jz_atomic_load(JZAtomic *a) { return atomic_load(&a->value); }
void jz_atomic_store(JZAtomic *a, int64_t value) { atomic_store(&a->value, value); }
