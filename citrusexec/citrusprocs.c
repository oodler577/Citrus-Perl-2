//////////////////////////////////////////////////////////////////////////
// File          citrusprocs.c
// Copyright:    Copyright (c) 2012 Mark Dootson
// Modified December 7, 2026 to preserve native Windows handle width.
// Licence:      This program is free software; you can redistribute it 
//               and/or modify it under the same terms as Perl itself
//////////////////////////////////////////////////////////////////////////

#ifdef WIN32

#include <windows.h>
#include <shlobj.h>

bool
citrus_reset_handles_ifneeded( char *mycommand )
{
    DWORD appprocid;
    I32 result;
    int hCrtOUT;
    int hCrtERR;
    int hCrtINP;
    int i;
    HANDLE checkstdhandle;
    PerlIO *pfout;
    PerlIO *pferr;
    PerlIO *pfinp;
    HWND consoleHandle;
    PROCESS_INFORMATION pi;
    STARTUPINFO si;
    SECURITY_ATTRIBUTES  sec;	
    HANDLE mysemaphore;
    DWORD waitresult;
	DWORD fontcount;
	HRESULT coresult;
	GUID guid;
    char sphorename[50] = "\0";
	char fullcommand[MAX_PATH] = "\0";
	
	/* do common controls */
	InitCommonControls();
    
    memset(&sec,0,sizeof(sec));
    memset(&si,0,sizeof(si));
    memset(&pi,0,sizeof(pi));
    
    si.cb = sizeof(si);
    si.dwFlags = STARTF_USESHOWWINDOW;
    si.wShowWindow = SW_HIDE;
	    
    checkstdhandle = GetStdHandle(STD_OUTPUT_HANDLE);
    
    /* Evil Windows 7 goes retrograde and starts win gui processes with null handles when started from Explorer */
    /* Anyhow, this messes up qx , backticks et al - but we can fix if we give Perl some nice console handles */
    /* We'll have none null STD_OUTPUT_HANDLE if we are started from command prompt  */
	/* We get stdhandles from a spawned child process - can't think of a better way? */
    
	
	/* CHANGE - always give GUI mode apps a hidden console */
	
//    if( checkstdhandle == NULL ) {
//		/* we need handles */
//    } else {
//		return FALSE;
//	  }
	
	/* create a unique semaphore name using GUID*/
	
	result = 0;
	coresult = CoCreateGuid(&guid);
    if (SUCCEEDED(coresult)) {
		LPOLESTR pOlestr = NULL;
		if (SUCCEEDED(StringFromCLSID(&guid, &pOlestr))) {
			    result = 1;
				WideCharToMultiByte(CP_ACP, 0, pOlestr, (int)wcslen(pOlestr),
									sphorename, sizeof(sphorename), NULL, NULL);
				CoTaskMemFree(pOlestr);
		}
	}
	
	if( result == 0 )
    {
		/* we are a gui and we cannot start */
		MessageBoxA(GetActiveWindow(), "The application cannot start: Failed to create semaphore name.", "Application Startup Error", MB_ICONERROR);
		exit(1);
    }
	
	strcat(fullcommand, mycommand);
	strcat(fullcommand, (char*)" \0");
	strcat(fullcommand, sphorename);
    
    sec.nLength = sizeof(SECURITY_ATTRIBUTES);
    sec.bInheritHandle = TRUE;
    sec.lpSecurityDescriptor = NULL;
	
    /* should not have a console, but .... */
    
    FreeConsole();
    
    /* Get our semaphore */
    
    mysemaphore = CreateSemaphore (&sec, 0, 1, sphorename);
    
    if( mysemaphore == INVALID_HANDLE_VALUE)
    {
		/* we are a gui and we cannot start */
		MessageBoxA(GetActiveWindow(), "The application cannot start: Redirection Error", "Application Startup Error", MB_ICONERROR);
		exit(1);
    }
    
    /* create cmd process to grab handles from */
    
    if(!CreateProcess(NULL, fullcommand, NULL, NULL, FALSE, CREATE_NEW_CONSOLE, 0,0,&si,&pi)) {
		MessageBoxA(GetActiveWindow(), "The application cannot start: helper process creation error", "Application Startup Error", MB_ICONERROR);
		exit(1);
    }
    
    waitresult = WaitForSingleObject(mysemaphore, 30000);
    
    if (waitresult == WAIT_TIMEOUT)
    {
		MessageBoxA(GetActiveWindow(), "The application cannot start: Redirection Synchronisation Error", "Application Startup Error", MB_ICONERROR);
		exit(1);
    }
    
    if( AttachConsole(pi.dwProcessId ) == 0)
    {
		/* we are a gui and we cannot start */
		MessageBoxA(GetActiveWindow(), "The application cannot start: Redirection Console Error", "Application Startup Error", MB_ICONERROR);
		exit(1);
    }
    
    /* Get Std Handles and redirect */
    
    hCrtOUT = _open_osfhandle( (intptr_t) GetStdHandle(STD_OUTPUT_HANDLE), _O_TEXT );
    pfout = PerlIO_fdopen( hCrtOUT , "w" );
    *PerlIO_stdout() = *pfout;
    
    hCrtERR = _open_osfhandle( (intptr_t) GetStdHandle(STD_ERROR_HANDLE), _O_TEXT );
    pferr = PerlIO_fdopen( hCrtERR,  "w" );
    *PerlIO_stderr() = *pferr;
     
    hCrtINP = _open_osfhandle( (intptr_t) GetStdHandle(STD_INPUT_HANDLE), _O_TEXT );
    pfinp = PerlIO_fdopen( hCrtINP,  "r" );
    *PerlIO_stdin()  = *pfinp;
    
	/* CHANGE keep the console */	
    /* FreeConsole();          */
	
    /* Kill the spawned cmd process */
    TerminateProcess(pi.hProcess, 255);
    CloseHandle(pi.hThread);
    CloseHandle(pi.hProcess);
    CloseHandle(mysemaphore);
	
	/* setup console */
	CONSOLE_SCREEN_BUFFER_INFO coninfo;
	SMALL_RECT consolerect; 
	
	SetConsoleTitle(sphorename);
	
	GetConsoleScreenBufferInfo(GetStdHandle(STD_OUTPUT_HANDLE),&coninfo);
	
	if( coninfo.dwSize.X < 120 )
	    coninfo.dwSize.X = 120;
	
	if( coninfo.dwSize.Y < 3000)
	    coninfo.dwSize.Y = 3000;
		
	SetConsoleScreenBufferSize(GetStdHandle(STD_OUTPUT_HANDLE),coninfo.dwSize);
	
	consolerect.Left = 0;
	consolerect.Top  = 0;
	consolerect.Right = 119;
	consolerect.Bottom = 49;
	
	SetConsoleWindowInfo(GetStdHandle(STD_OUTPUT_HANDLE), TRUE, &consolerect);
	
    return TRUE;
}

#endif

/* END OF WIN ONLY PROCS */


#ifdef PERL_DARWIN

enum {
  kProcessTransformToForegroundApplication = 1L
};

struct ProcessSerialNumber {
   unsigned long highLongOfPSN;
   unsigned long lowLongOfPSN;
};

typedef struct ProcessSerialNumber ProcessSerialNumber;
typedef signed short            SInt16;
typedef signed long             SInt32;
typedef SInt16                  OSErr;
typedef SInt32                  OSStatus;
typedef unsigned long UInt32;
typedef UInt32 ProcessApplicationTransformState;

enum {
  kNoProcess                    = 0,
  kSystemProcess                = 1,
  kCurrentProcess               = 2
};

extern OSErr SetFrontProcess(const ProcessSerialNumber * PSN);
extern OSStatus TransformProcessType(const ProcessSerialNumber * psn, ProcessApplicationTransformState  transformState);

void
citrus_macsetfrontprocess()
{

	ProcessSerialNumber kCurrentPSN = { 0, kCurrentProcess };
	TransformProcessType( &kCurrentPSN, kProcessTransformToForegroundApplication );
	SetFrontProcess( &kCurrentPSN );
}

#endif
