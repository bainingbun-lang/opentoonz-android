#pragma once
#include <GL/gl.h>
#include <GL/glext.h>
#define GLEW_OK 0
#define GLEW_VERSION_3_2 0
#define GLEW_EXT_convolution 0
#define GLEW_EXT_histogram 0
#ifdef __cplusplus
extern "C" {
#endif
/* shortcut: gl4es has no transform feedback or queries, so GPU shader effects draw nothing;
   run them on a real GLES 3 context if they are needed */
static inline void glTransformFeedbackVaryings(GLuint p, GLsizei n, const char *const *v, GLenum m) {}
static inline void glBindBufferBase(GLenum t, GLuint i, GLuint b) {}
static inline void glGenQueries(GLsizei n, GLuint *ids) { while (n-- > 0) ids[n] = 0; }
static inline void glDeleteQueries(GLsizei n, const GLuint *ids) {}
static inline void glBeginQuery(GLenum t, GLuint id) {}
static inline void glEndQuery(GLenum t) {}
static inline void glBeginTransformFeedback(GLenum m) {}
static inline void glEndTransformFeedback(void) {}
static inline void glGetQueryObjectiv(GLuint id, GLenum n, GLint *v) { *v = 0; }
static inline void glGetBufferSubData(GLenum t, long o, long s, void *d) {}
extern unsigned char glewExperimental;
unsigned int glewInit(void);
const unsigned char *glewGetErrorString(unsigned int error);
#ifdef __cplusplus
}
#endif
