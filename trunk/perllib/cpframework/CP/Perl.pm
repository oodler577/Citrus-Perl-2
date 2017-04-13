######################################################################
# Package       CP::Perl
# Description:  CP Perl Imports
# Created       Thu Mar 29 17:00:28 2012
# SVN Id        $Id: Perl.pm 12 2013-04-02 22:38:39Z Mark Dootson $
# Copyright:    Copyright (c) 2012 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
######################################################################

package CP::Perl;

use 5.012;
use strict;
use warnings;  
# for 5.12 ------------------
use IO::File   ();
use IO::Handle ();
#----------------------------
use Try::Tiny;
use Carp;
use UNIVERSAL::require;

our $VERSION = '0.11';

use feature qw( say state switch unicode_strings );

sub import {
    my ($class, @args) = @_;
    my $caller = caller;
    
    strict->import();
    warnings->import();
    feature->import( qw( say state switch unicode_strings ) );
    
    my @importmodules = (
        ['Try::Tiny'],
        ['Carp'],
    );
    
    load_in_caller( $caller => @importmodules );
}

sub unimport {
    warnings->unimport;
    strict->unimport;
    feature->unimport;
}

sub load_in_caller {
    my $caller  = shift;
    my @modules = @_;
    for my $spec (@modules) {
        my( $module, @args ) = @$spec;
        # can I do this without a string eval ?
        eval qq{
            package $caller;
            \$module->require;
            \$module->import(\@args); 1;
        } or die "Error while CP Perl loaded $module => @args: $@";
    }
    return;
}

1;

=pod

=head1 NAME

CP::Perl - load and import some modules

=head1 VERSION

version 0.10

=head1 SYNOPSIS


    use CP::Perl;

This is the equivalent of having the following in your code.

use 5.012;
use strict;
use warnings;
use IO::File   ();
use IO::Handle ();
use feature qw ( :5.12 );
use Try::Tiny;
use Carp;
use UNIVERSAL::require;

You may disable the pragmas strict, warnings and feature within an inner
lexical scope by using :

    no CP::Perl;

This module uses ideas from the excellent Modern::Perl and Perl5i. I
did not use Modern::Perl because I particularly didn't want C3 method
resolution and I wanted some tasty pieces from Perl5i importing the
modules Try::Catch and Carp.


=head1 AUTHOR

Mark Dootson, C<< <mdootson at cpan.org> >>

=head1 ACKNOWLEDGEMENTS

chromatic for Modern::Perl 
Michael G Schwern for Perl5i

=head1 COPYRIGHT & LICENSE

Copyright 2012-2013 Mark Dootson, all rights reserved.

This program is free software; you can redistribute it and/or modify it
under the same terms as Perl 5.12 itself.

=cut


