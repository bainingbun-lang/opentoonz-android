#pragma once
/* bionic has these only from API 33: crash reports carry no stack */
static inline int backtrace(void **buffer, int size) { return 0; }
static inline char **backtrace_symbols(void *const *buffer, int size) { return 0; }
