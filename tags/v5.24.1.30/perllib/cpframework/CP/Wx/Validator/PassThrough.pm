#########################################################################################
# Package       CP::Wx::Validator::PassThrough
# Description:  Display Epoch
# Created       Fri Mar 30 03:09:33 2012
# SVN Id        $Id: PassThrough.pm 7 2012-10-12 05:22:30Z Mark Dootson $
# Copyright:    Copyright (c) 2012 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package CP::Wx::Validator::PassThrough;

#########################################################################################

# This validator is a base for use by controls that do not
# change a data value, but rely on the value for
# setting state etc. Override the OnValidatorSetValue method
# and optionally the OnValidatorGetValue
# in a derived Validator class. Note that OnValidatorGetValue
# is always passed the DataValue NOT the window value
# as this would be useless (it is the value if THIS window.)
# You can implement getting the value from the control you are
# interested in in your OnValidatorGetValue if that is what
# you require.

use CP::Perl;
use CP::Wx::Validator;
use base qw( CP::Wx::Validator );

sub new { shift->SUPER::new( @_ ) };

sub TransferToWindow   { $_[0]->OnValidatorSetValue( $_[0]->GetDataValue ); 1; }

sub TransferFromWindow { $_[0]->OnValidatorGetValue( $_[0]->GetDataValue ); 1; }

sub Validate           { $_[0]->OnValidatorGetValue( $_[0]->GetDataValue ); 1; }

sub OnValidatorSetValue { 1 }
sub OnValidatorGetValue { 1 }

1;
