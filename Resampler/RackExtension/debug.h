#define BLAM_MALLOC 0
#define BLAM_DEBUG 0

#if BLAM_MALLOC
#define MALLOC(arg) _aligned_malloc(arg, alignment)
#else
#define MALLOC(arg) malloc(arg)
#endif

void SetupDebug(void);
void WriteDebug(const char *s, ...);
