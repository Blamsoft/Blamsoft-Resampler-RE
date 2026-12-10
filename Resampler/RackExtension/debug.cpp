#include "debug.h"

#if BLAM_DEBUG
#include <windows.h>
#include <iostream>
HANDLE console;
#endif

void SetupDebug(void) {
	#if BLAM_DEBUG
	//FreeConsole();
	AllocConsole();
	//console = GetStdHandle(STD_OUTPUT_HANDLE);
	console = CreateConsoleScreenBuffer(GENERIC_READ | GENERIC_WRITE,		// read/write
										FILE_SHARE_READ | FILE_SHARE_WRITE, // shared 
										NULL,								// default security attributes 
										CONSOLE_TEXTMODE_BUFFER,			// must be TEXTMODE 
										NULL);
	SetConsoleActiveScreenBuffer(console);
	COORD c;
	c.X = 150;
    c.Y = 60;
    SetConsoleScreenBufferSize(console, c);
    SMALL_RECT windowSize = {0, 0, 149, 59};
    SetConsoleWindowInfo(console, TRUE, &windowSize);
	#endif
}

void WriteDebug(const char *s, ...) {
	#if BLAM_DEBUG
	unsigned long num;
	char debugString[800];
	va_list arglist;
	va_start(arglist, s);
	vsprintf_s(debugString, s, arglist);
	va_end(arglist);	
	WriteConsole(console, debugString, (DWORD)strlen(debugString), &num, NULL);
	#endif
}