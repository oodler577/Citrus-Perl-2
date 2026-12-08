//////////////////////////////////////////////////////////////////////////
// File          main.c
// Copyright:    Copyright (c) 2012 Mark Dootson
// Modified December 7, 2026 to support Perl 5.38 and newer.
// Licence:      This program is free software; you can redistribute it 
//               and/or modify it under the same terms as Perl itself
//////////////////////////////////////////////////////////////////////////

#ifdef WIN32
#define _WIN32_WINNT 0x0501
#endif

#include "EXTERN.h"
#include "perl.h"

#ifdef WIN32
#include <windows.h>
#include <commctrl.h>
#include <tchar.h>
#if  defined (_POSIX_) || defined (__USE_POSIX) || defined (__MINGW32__)
  extern char **environ;
  #define envcitrus environ
#else
  _CRTIMP extern char **_environ;
  #define envcitrus _environ
#endif
#else
  extern char **environ;
  #define envcitrus environ
#endif

#include "XSUB.h"
#include "citrusenv.c"
#include "citrusprocs.c"

EXTERN_C void xs_init (pTHX);
EXTERN_C void boot_DynaLoader (pTHX_ CV* cv);
#ifdef WIN32
EXTERN_C void boot_Win32CORE (pTHX_ CV* cv);
#endif

#if defined (__MINGW32__)
int _CRT_glob = 0;
#endif

#ifndef WIN32
#ifdef PERL_DARWIN
#define MAX_PATH PATH_MAX
#else
#define MAX_PATH MAXPATHLEN
#endif
#endif

static char **dynamicargv;

char *runtimeflags   = "CITRUSRUNTIMEFLAGSCITRUSRUNTIMEFLAGS\0";
char *relativescript = "CITRUSRELATIVESCRIPTCITRUSRELATIVESCRIPTCITRUSRELATIVESCRIPTCITRUSRELATIVESCRIPTCITRUSRELATIVESCRIPTCITRUSRELATIVESCRIPT\0";

#define CITRUS_APP_CONSOLE           1
#define CITRUS_APP_GUI               2
#define CITRUS_APP_NOSITECUSTOMIZE   4
#define CITRUS_APP_CLEARENVIRONMENT  8
#define CITRUS_APP_ALLOWPERLARGS     16

int
error_message( char *message, int marker )
{
    int result;
#ifdef WIN32
    result = GetLastError();
#else
    result = 0;
#endif
    printf("Error at executable startup %d: (%d)\n%s", marker, result, message );
    return marker;
}

#define NUMENVKEYS 20

void clear_environment()
{
    int i;
    const char *env_keys[NUMENVKEYS] = {
       "PERL5OPT", "PERL5LIB", "PERLIO",
       "PERLIO_DEBUG", "PERLLIB", "PERL5DB",
       "PERL5DB_THREADED", "PERL5SHELL", "PERL_ALLOW_NON_IFS_LSP",
       "PERL_DEBUG_MSTATS", "PERL_DESTRUCT_LEVEL", "PERL_DL_NONLAZY",
       "PERL_ENCODING", "PERL_HASH_SEED", "PERL_HASH_SEED_DEBUG",
       "PERL_SIGNALS", "PERL_UNICODE", "PERL_ROOT", "HARNESS_ACTIVE", "HARNESS_VERSION"
    };

    for ( i = 0 ; i < NUMENVKEYS ; i++ ) {
#ifdef WIN32
        SetEnvironmentVariable(env_keys[i], NULL);
#endif
	    citrus_unsetenv(env_keys[i]);
    }
}

int main ( int argc, char **argv )
{
    int exitstatus;
    int i;
    int numopts;
    int extraopts;
    PerlInterpreter *my_perl ;
    char scriptpath[MAX_PATH]   = "\0";
	char fullexecpath[MAX_PATH] = "\0";
	int currentargnum;
	int insertscriptindex = 0;
	long runflags = atol(runtimeflags);
	int splitpos;
    char *pdest;
#ifdef WIN32
    char helperpath[MAX_PATH] = "\0";
    char pathdelim = '\\';
	char *cphelper = "\\vendor\\bin\\cpwinhelper.exe\0";
#else
    char pathdelim = '/';
#endif	
#ifdef PERL_DARWIN
    char nsexecpath[MAX_PATH] = "\0";
    uint32_t execpathsize = sizeof(fullexecpath);
#endif

    /**************************************************************************/
    /* GET THE EXECUTABLE LOCATION */
    /**************************************************************************/
    
#ifdef PERL_DARWIN
    _NSGetExecutablePath(nsexecpath, &execpathsize);
	realpath(nsexecpath, fullexecpath);
#else
#ifdef WIN32
    GetModuleFileName( NULL, fullexecpath, MAX_PATH );
#else
    readlink(PROCSELFEXE_PATH, fullexecpath, sizeof(fullexecpath) - 1);
#endif
#endif
 
    strcat( scriptpath, fullexecpath );

	pdest = strrchr( scriptpath, pathdelim );
	splitpos = (int)(pdest - scriptpath + 1);
	scriptpath[splitpos -1] = '\0';

	pdest = strrchr( scriptpath, pathdelim );
	splitpos = (int)(pdest - scriptpath + 1);
	scriptpath[splitpos -1] = '\0';
#ifdef WIN32
    strcat(helperpath, scriptpath);
	strcat(helperpath, cphelper);
#endif
	strcat(scriptpath, relativescript);
		
    if (runflags & CITRUS_APP_CLEARENVIRONMENT) {
        clear_environment();
    }

    /* Perl 5.38 made safe environment updates unconditional. */
#if !defined(PERL_DARWIN) && PERL_REVISION == 5 && PERL_VERSION < 38
    PL_use_safe_putenv = !!(runflags & CITRUS_APP_CLEARENVIRONMENT);
#endif

    PERL_GPROF_MONCONTROL(0);

    PERL_SYS_INIT3(&argc,&argv,&envcitrus);

    if (!(my_perl = perl_alloc()))
	    return (1);

    perl_construct(my_perl);
	PL_origalen = 1;
    PL_perl_destruct_level = 0;

    PL_exit_flags |= PERL_EXIT_DESTRUCT_END;
    PL_exit_flags |= PERL_EXIT_EXPECTED;

    /* Mung Arguments   */
	if( runflags & CITRUS_APP_NOSITECUSTOMIZE ) {
		extraopts = 2;
	} else {
		extraopts = 1;
	}
	
	/* if we allow arguments to Perl interpreter
	   then Perl arglist and script params must
	   be separated with --. Everything before the
	   first -- is an argument to Perl, everything
	   afterwards is a script argument.
	   If we don't find -- then we pass all
	   arguments as script arguments.
	*/
	
	if( runflags & CITRUS_APP_ALLOWPERLARGS ) {
		for (i = 1; i < argc; i++ ) {
			if( (insertscriptindex == 0) && (strcmp(argv[i], "--") == 0) ) {
				insertscriptindex = i;
				extraopts --;
			}
		}
	}	
	
    numopts = argc + extraopts;

    /* allocate arguments */
    Newx(dynamicargv, numopts, char *);
	
	currentargnum = 0;
    /* dynamicargv[currentargnum] = argv[0]; */
	dynamicargv[currentargnum] = fullexecpath;
	currentargnum ++;
	
	if( runflags & CITRUS_APP_NOSITECUSTOMIZE ) {
		dynamicargv[currentargnum] = "-f\0";
		currentargnum ++;
	}
	
	if( insertscriptindex == 0 ) {
		dynamicargv[currentargnum] = scriptpath;
		currentargnum ++;
	}

    for (i = 1; i < argc; i++) {
		if( i == insertscriptindex ) {
			dynamicargv[currentargnum] = scriptpath;
		} else {
			dynamicargv[currentargnum] = argv[i];
		}
		currentargnum ++;
	}
	
    exitstatus = perl_parse(my_perl, xs_init, numopts, dynamicargv, envcitrus);

    if (!exitstatus ) {
		
		/* GUI setup */
		if( runflags & CITRUS_APP_GUI )
		{
#ifdef WIN32
			citrus_reset_handles_ifneeded( helperpath );
#endif
#ifdef PERL_DARWIN
			citrus_macsetfrontprocess();
#endif
			/* no gui action for Linux */
		}
		
		perl_run( my_perl );
		exitstatus = perl_destruct( my_perl );
    } else {
		perl_destruct( my_perl );
    }

    perl_free(my_perl);

    PERL_SYS_TERM();

    return exitstatus;
}

/* We havn't got any XS procs at present but
   we'll keep this anyway */

EXTERN_C void
xs_init(pTHX)
{
    char *file = __FILE__;

    dXSUB_SYS;

    /* DynaLoader is a special case */
    newXS("DynaLoader::boot_DynaLoader", boot_DynaLoader, file);
#ifdef WIN32
    newXS("Win32CORE::bootstrap", boot_Win32CORE, file);
#endif
}

