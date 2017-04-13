#########################################################################################
# Package       CP::Wx::Validator::BoolEnable
# Description:  Enable Button based on value
# Created       Fri Mar 30 03:09:33 2012
# SVN Id        $Id: BoolEnable.pm 7 2012-10-12 05:22:30Z Mark Dootson $
# Copyright:    Copyright (c) 2012 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package CP::Wx::Validator::BoolEnable;

#########################################################################################

use CP::Perl;
use CP::Wx::Validator::PassThrough;
use base qw( CP::Wx::Validator::PassThrough );

sub new {
    my($class, $vdata, $vdatafield, $trueisfalse ) = @_;
    my $self = $class->SUPER::new( $vdata, $vdatafield );
    $self->{_trueisfalse} = $trueisfalse || 0;
    return $self;
}

sub OnValidatorSetValue {
    my ($self, $value) = @_;
    my $enabled = ( $value ) ? 1 : 0;
    if(  $self->{_trueisfalse} ) {
        $enabled = ( $enabled ) ? 0 : 1;
    }
    $self->GetWindow->Enable($enabled);
}

sub Clone {
    my $self = shift;
    my $clone = $self->SUPER::Clone;
    $clone->{_trueisfalse} = $self->{_trueisfalse};
    return $clone;
}


1;
