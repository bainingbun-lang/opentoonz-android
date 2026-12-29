#pragma once
#include <GL/gl.h>
#include <GL/glu.h>
#define GLUT_STROKE_ROMAN ((void *)0)
#define GLUT_BITMAP_9_BY_15 ((void *)2)
#define GLUT_BITMAP_TIMES_ROMAN_10 ((void *)4)
#define GLUT_BITMAP_TIMES_ROMAN_24 ((void *)5)
#define GLUT_BITMAP_HELVETICA_12 ((void *)7)
#define GLUT_BITMAP_8_BY_13 ((void *)3)
#define GLUT_BITMAP_HELVETICA_10 ((void *)6)
#define GLUT_BITMAP_HELVETICA_18 ((void *)8)
#ifdef __cplusplus
extern "C" {
#endif
void glutInit(int *argc, char **argv);
void glutBitmapCharacter(void *font, int character);
void glutStrokeCharacter(void *font, int character);
int glutStrokeWidth(void *font, int character);
#ifdef __cplusplus
}
#endif
#define GLUT_LIB ((void *)9)
#define GLUT_NO_LIB_PRAGMA ((void *)10)
#define GLUT_NO_WARNING_DISABLE ((void *)11)
#define GLUT_STROKE_MONO_ROMAN ((void *)12)
