#########################################################################################
# Package       CP::Wx::ValidatedText
# Description:  Simple ValidatedText
# Created       Fri Mar 30 03:09:33 2012
# SVN Id        $Id: ValidatedText.pm 7 2012-10-12 05:22:30Z Mark Dootson $
# Copyright:    Copyright (c) 2012 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################


package CP::Wx::ValidatedText;

#########################################################################################

use CP::Perl;
use Wx qw( :textctrl );
use CP::Wx::Controls;
use base qw( CP::Wx::TextCtrl );

__PACKAGE__->create_dual_accessors( qw( vdata vdatafield vdatastyle ) );

sub new {
    my $class = shift;
    my $self = $class->SUPER::new( @_ );
    $self->SetValidator(CP::Wx::ValidatedText::Validator->new($self->vdata, $self->vdatafield, $self->vdatastyle));
    return $self;
}

#########################################################################################

package CP::Wx::ValidatedText::Validator;

#########################################################################################
use CP::Perl;
use CP::Wx::Validator;
use base qw( CP::Wx::Validator );

sub new {
    my($class, $vdata, $vdatafield, $vdatastyle ) = @_;
    my $self = $class->SUPER::new( $vdata, $vdatafield );
    $self->{_validation_style} = $vdatastyle || 'standard';
    return $self;
}

sub GetWindowValue {
    my $self = shift;
    my $value = $self->GetWindow->GetValue;
    given( $self->{_validation_style} ) {
        when( [ 'path' ] ) {
            my $tvalue = ($value) ? CP::GetPerlPath($value) : $value;
            $value = $tvalue if $tvalue;
        }
        default {
            # do nothing
        }
    }
    return $value;
}

sub SetWindowValue {
    my($self, $newvalue) = @_;
    given( $self->{_validation_style} ) {
        when( [ 'path' ] ) {
            my $tvalue = ($newvalue) ? CP::GetSystemPath($newvalue) : $newvalue;
            $newvalue = $tvalue if $tvalue;
        }
        default {
            # do nothing
        }
    }
    $self->GetWindow->ChangeValue($newvalue);
}

sub Clone {
    my $self = shift;
    my $clone = $self->SUPER::Clone;
    $clone->{_validation_style} = $self->{_validation_style};
    return $clone;
}


1;
