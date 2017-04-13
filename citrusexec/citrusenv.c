/* This code based on BSD setenv source used in accordance with
 * copyright notice below.
 *
 * 
 * Copyright (c) 1987 Regents of the University of California.
 * All rights reserved.
 *
 * Redistribution and use in source and binary forms, with or without
 * modification, are permitted provided that the following conditions
 * are met:
 * 1. Redistributions of source code must retain the above copyright
 *    notice, this list of conditions and the following disclaimer.
 * 2. Redistributions in binary form must reproduce the above copyright
 *    notice, this list of conditions and the following disclaimer in the
 *    documentation and/or other materials provided with the distribution.
 * 3. All advertising materials mentioning features or use of this software
 *    must display the following acknowledgement:
 *	This product includes software developed by the University of
 *	California, Berkeley and its contributors.
 * 4. Neither the name of the University nor the names of its contributors
 *    may be used to endorse or promote products derived from this software
 *    without specific prior written permission.
 *
 * THIS SOFTWARE IS PROVIDED BY THE REGENTS AND CONTRIBUTORS ``AS IS'' AND
 * ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE
 * IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE
 * ARE DISCLAIMED.  IN NO EVENT SHALL THE REGENTS OR CONTRIBUTORS BE LIABLE
 * FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR CONSEQUENTIAL
 * DAMAGES (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS
 * OR SERVICES; LOSS OF USE, DATA, OR PROFITS; OR BUSINESS INTERRUPTION)
 * HOWEVER CAUSED AND ON ANY THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT
 * LIABILITY, OR TORT (INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY
 * OUT OF THE USE OF THIS SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF
 * SUCH DAMAGE.
 */

#include <stdlib.h>
#include <string.h>

static char *
__findenv(name, offset)
	register const char *name;
	int *offset;
{
	register int len;
	register const char *np;
	register char **p, *c;
	
	if (name == NULL || envcitrus == NULL)
		exit (101);
	
	for (np = name; *np && *np != '='; ++np)
		continue;
	len = np - name;
	for (p = envcitrus; (c = *p) != NULL; ++p)
#ifdef WIN32
		if (strnicmp(c, name, len) == 0 && c[len] == '=') {
#else
		if (strncmp(c, name, len) == 0 && c[len] == '=') {
#endif
			*offset = p - envcitrus;
			return (c + len + 1);
		}

	return (NULL);
}

static char *
citrus_getenv(name)
    const char *name;
{
    int i;
    return __findenv(name, &i);
}


static int
citrus_setenv(name, value)
	const char *name;
	register char *value;
{

	static int alloced = 0;        
	register char *c;
	unsigned int l_value, offset;

	if (*value == '=')	
		++value;
	l_value = strlen(value);
	if ((c = __findenv(name, &offset))) {	
		if (strlen(c) >= l_value) {	
			while ((*c++ = *value++));
			return (0);
		}
	} else {					
		register int cnt;
		register char **p;

		for (p = envcitrus, cnt = 0; *p; ++p, ++cnt);
		if (alloced) {			
			envcitrus = (char **)realloc((char *)envcitrus,
			    (size_t)(sizeof(char *) * (cnt + 2)));
			if (!envcitrus)
				return (-1);
		}
		else {				
			alloced = 1;		
			p = malloc((size_t)(sizeof(char *) * (cnt + 2)));
			if (!p)
				return (-1);
			memmove(p, envcitrus, cnt * sizeof(char *));
			envcitrus = p;
		}
		envcitrus[cnt + 1] = NULL;
		offset = cnt;
	}
	for (c = (char *)name; *c && *c != '='; ++c);
	if (!(envcitrus[offset] =			
	    malloc((size_t)((int)(c - name) + l_value + 2))))
		return (-1);
	for (c = envcitrus[offset]; (*c = *name++) && *c != '='; ++c);
	for (*c++ = '='; (*c++ = *value++););
	return (0);
}


static void
citrus_unsetenv(name)
	const char *name;
{
	register char **p;
	int offset;

	while (__findenv(name, &offset))
		for (p = &envcitrus[offset];; ++p)
			if (!(*p = *(p + 1)))
				break;
}

