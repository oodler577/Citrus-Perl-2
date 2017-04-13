rem run me in 'src/mswin' subdirectory of freeglut 3.0.0

del ..\gles_stubs.c
del ..\freeglutdll.def.in

gcc -w -O2 -c -D_WIN32_WINNT=0x0500 -DWINVER=0x0500 -D_CRT_SECURE_NO_WARNINGS -DNEED_XPARSEGEOMETRY_IMPL -DFREEGLUT_EXPORTS -I..\..\include *.c ..\*.c ..\util\*.c

gcc -mdll -o freeglut.dll *.o -Wl,--enable-stdcall-fixup,--out-implib,libfreeglutdll.a -lopengl32 -lwinmm -lgdi32 -lm

strip freeglut.dll
