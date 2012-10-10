//////////////////////////////////////////////////////////////////////////
// File          cpwinhelper.c
// Copyright:    Copyright (c) 2012 Mark Dootson
// Licence:      This program is free software; you can redistribute it 
//               and/or modify it under the same terms as Perl itself
//////////////////////////////////////////////////////////////////////////

#include <windows.h>

int main ( int argc, char **argv )
{
    HANDLE semaphore;
    semaphore = OpenSemaphore(SEMAPHORE_MODIFY_STATE, FALSE, argv[1]);
    ReleaseSemaphore(semaphore, 1, NULL);
    Sleep(30000);
    return 0;
}
