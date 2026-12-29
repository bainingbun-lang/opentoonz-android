#include <GL/glew.h>
unsigned char glewExperimental;
unsigned int glewInit(void) { return GLEW_OK; }
const unsigned char *glewGetErrorString(unsigned int error) { return (const unsigned char *)""; }
