// gl4es keeps one global GL state and, without GLX, never learns that the context changed.
// The Qt platform plugin is patched to call these instead of the EGL functions.
#include <EGL/egl.h>
#include <pthread.h>

extern void *NewGLState(void *shared, int es2only);
extern void DeleteGLState(void *state);
extern void ActivateGLState(void *state);
extern char default_glstate[];

#define CONTEXTS 128
static struct { EGLContext context; void *state; } known[CONTEXTS];
static pthread_t gui;
static int started;

// call on the GUI thread, after initialize_gl4es()
void ctxhook_start(void) {
  gui = pthread_self();
  started = 1;
}

// only the GUI thread switches: the state pointer is a plain global
static int active(void) { return started && pthread_equal(gui, pthread_self()); }

EGLBoolean tglMakeCurrent(EGLDisplay display, EGLSurface draw, EGLSurface read, EGLContext context) {
  EGLBoolean done = eglMakeCurrent(display, draw, read, context);
  if (!done || context == EGL_NO_CONTEXT || !active()) return done;
  int slot = -1;
  for (int i = 0; i < CONTEXTS; i++) {
    if (known[i].context == context) {
      ActivateGLState(known[i].state);
      return done;
    }
    if (slot < 0 && !known[i].context) slot = i;
  }
  if (slot >= 0) {
    known[slot].context = context;
    known[slot].state = NewGLState(default_glstate, 0);
    ActivateGLState(known[slot].state);
  }
  return done;
}

EGLBoolean tglDestroyContext(EGLDisplay display, EGLContext context) {
  if (active())
    for (int i = 0; i < CONTEXTS; i++)
      if (known[i].context == context) {
        ActivateGLState(0);
        DeleteGLState(known[i].state);
        known[i].context = 0;
      }
  return eglDestroyContext(display, context);
}

// Qt binds each widget's framebuffer straight on GLES; gl4es must hear of it, or it
// draws into framebuffer 0 the next time it restores what it believes is bound.
extern void gl4es_glBindFramebuffer(unsigned target, unsigned framebuffer);
extern void gl4es_glGenFramebuffers(int n, unsigned *ids);
extern void gl4es_glDeleteFramebuffers(int n, const unsigned *ids);

#define REAL(type, name) \
  static type name;      \
  if (!name) name = (type)eglGetProcAddress("gl" #name)

typedef void (*bind_t)(unsigned, unsigned);
typedef void (*gen_t)(int, unsigned *);
typedef void (*delete_t)(int, const unsigned *);

void tlBindFramebuffer(unsigned target, unsigned framebuffer) {
  REAL(bind_t, BindFramebuffer);
  if (active()) gl4es_glBindFramebuffer(target, framebuffer);
  BindFramebuffer(target, framebuffer);
}

void tlGenFramebuffers(int n, unsigned *ids) {
  REAL(gen_t, GenFramebuffers);
  if (active()) gl4es_glGenFramebuffers(n, ids);
  else GenFramebuffers(n, ids);
}

void tlDeleteFramebuffers(int n, const unsigned *ids) {
  REAL(delete_t, DeleteFramebuffers);
  if (active()) gl4es_glDeleteFramebuffers(n, ids);
  else DeleteFramebuffers(n, ids);
}
