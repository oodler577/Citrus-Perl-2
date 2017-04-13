#########################################################################################
# Package       CP::Wx::Validator::Epoch
# Description:  Display Epoch
# Created       Fri Mar 30 03:09:33 2012
# SVN Id        $Id: Epoch.pm 7 2012-10-12 05:22:30Z Mark Dootson $
# Copyright:    Copyright (c) 2012 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package CP::Wx::Validator::Epoch;

#########################################################################################
use CP::Perl;
use CP::Wx::Validator;
use base qw( CP::Wx::Validator );
use CP;
use CP::Language;

sub new {
    my($class, $vdata, $vdatafield, $style ) = @_;
    $style ||= 'localtime'; # or gmtime
    my $self = $class->SUPER::new( $vdata, $vdatafield );
    $self->{_validation_style} = $style;
    return $self;
}

sub GetWindowValue {
    my $self = shift;
    my $value = $self->GetWindow->GetValue;
    my $rvalue;
    given( $self->{_validation_style} ) {
        when( [ 'localtime' ] ) {
            $rvalue = CP::LocalTimeStampToEpoch($value);
        }
        default {
            $rvalue = CP::TimeStampToEpoch($value);
        }
    }
    return $rvalue;
}

sub SetWindowValue {
    my($self, $newvalue) = @_;
    my $tstamp;
    given( $self->{_validation_style} ) {
        when( [ 'localtime' ] ) {
            $tstamp = CP::EpochToLocalTimeStamp($newvalue);
        }
        default {
            $tstamp = CP::EpochToTimeStamp($newvalue);
        }
    }
    $self->GetWindow->ChangeValue($tstamp);
}

sub Validate {
    my $self = shift;
    my $value = $self->GetWindow->GetValue;
    my $errormsg = t('%s is not a valid timestamp. A valid timestamp has the format YYYY-MM-DD HH:MM:SS and may optionally include milliseconds as in YYYY-MM-DD HH:MM:SS.mmm', $value);
    my $error;
    if($value =~ /^(\d{4})-(\d{2})-(\d{2}) (\d{2}):(\d{2}):(\d{2})(\.\d+|)$/) {
        try {
            my $epoch = CP::TimeStampToEpoch($value);
            $error = 1 if !$epoch;
        } catch {
            $error = 1;
        };
    } else {
        $error = 1;
    }
    if($error) {
        CP::LogError($errormsg);
        return 0;
    } else {
        return 1;
    }
}

# we need a custom Clone method to clone our _validation_style

sub Clone {
    my $self = shift;
    my $clone = $self->SUPER::Clone;
    $clone->{_validation_style} = $self->{_validation_style};
    return $clone;
}

1;
