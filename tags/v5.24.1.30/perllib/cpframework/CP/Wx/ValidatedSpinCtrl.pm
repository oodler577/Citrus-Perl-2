#########################################################################################
# Package       CP::Wx::ValidatedSpinCtrl
# Description:  Simple Validated SpinCtrl
# Created       Fri Mar 30 03:09:33 2012
# SVN Id        $Id: ValidatedSpinCtrl.pm 7 2012-10-12 05:22:30Z Mark Dootson $
# Copyright:    Copyright (c) 2012 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################


package CP::Wx::ValidatedSpinCtrl;

#########################################################################################

use CP::Perl;
use Wx qw( :checkbox );
use CP::Wx::Controls;
use base qw( CP::Wx::SpinCtrl );

__PACKAGE__->create_dual_accessors( qw( vdata vdatafield ) );

sub new {
    my $class = shift;
    my $self = $class->SUPER::new( @_ );
    $self->SetValidator(CP::Wx::ValidatedSpinCtrl::Validator->new($self->vdata, $self->vdatafield));
    return $self;
}

#########################################################################################

package CP::Wx::ValidatedSpinCtrl::Validator;

#########################################################################################
use CP::Perl;
use CP::Wx::Validator;
use base qw( CP::Wx::Validator );

sub new {
    my($class, $vdata, $vdatafield ) = @_;
    my $self = $class->SUPER::new( $vdata, $vdatafield );
    return $self;
}

sub GetWindowValue {
    my $self = shift;
    my $value = $self->GetWindow->GetValue;
    $value ||= 0;
    return $value;
}

sub SetWindowValue {
    my($self, $newvalue) = @_;
    $self->GetWindow->SetValue($newvalue);
}

1;
