#include <GL/glut.h>
/* shortcut: GLUT text is not drawn, replace with a stroke font if the on-canvas labels matter */
void glutInit(int *argc, char **argv) {}
void glutBitmapCharacter(void *font, int character) {}
void glutStrokeCharacter(void *font, int character) {}
int glutStrokeWidth(void *font, int character) { return 0; }
