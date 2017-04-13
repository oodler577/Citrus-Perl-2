#########################################################################################
# Description:  Relocate Perl
# Created       Fri Mar 30 14:12:28 2012
# svn id        $Id: relocateperl.pl 81 2012-10-05 14:44:06Z Mark Dootson $
# Copyright:    Copyright (c) 2012 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

BEGIN {
    package Citrus::Relocation;
    our $VERSION = '0.10';
}

package main;

use strict;
use warnings;
#use Citrus::Lib;
use Citrus::Utils::Console;

Citrus::Utils::Console->run;


1;

__END__