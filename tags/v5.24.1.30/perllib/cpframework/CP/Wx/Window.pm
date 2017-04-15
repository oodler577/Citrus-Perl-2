#########################################################################################
# Package       CP::Wx::Window
# Description:  Window Mixin (ugly puggly)
# Created       Thu Mar 29 14:02:43 2012
# SVN Id        $Id: Window.pm 9 2013-04-02 15:50:28Z Mark Dootson $
# Copyright:    Copyright (c) 2012 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package CP::Wx::Window;

#########################################################################################

use CP::Perl;
use Wx qw( :id :window :misc wxTheApp :bitmap );
use Wx::Event qw( EVT_HELP );
use Wx::Help;
use CP::Constant qw( :constructor );
use CP::Class;
use CP::Wx::Common;
use CP::Language;
use base qw( CP::Class CP::Wx::Common );

sub _cpwx_get_argument_hash {
    my $class = shift;
    my $argstype = shift;
    my $defaultstyle = shift;
    my %arghash = (
        id         => wxID_ANY,
        position   => wxDefaultPosition,
        size       => wxDefaultSize,
        style      => $defaultstyle,
        name       => $class,
        );
    my @argkeys = qw( id position size style name );

    my $extravals = 0;
    if($argstype & CP_CONSTRUCTOR_CHOICES) {
        $arghash{choices} = [];
        splice(@argkeys, 3, 0, ('choices'));
        $extravals ++;
    }
    if($argstype & CP_CONSTRUCTOR_ORDERED_ITEMS) {
        $arghash{order} = [];
        $arghash{items} = [];
        splice(@argkeys, 3, 0, ('order', 'items'));
        $extravals += 2;
    }
    if($argstype & CP_CONSTRUCTOR_RADIOBOX) {
        $arghash{dimension} = 0;
        splice(@argkeys, 4, 0, ('dimension'));
        $extravals ++;
    }
    # we have a name for each identifier
    # the user might use and point them at the
    # same scalar ref. We'll dereference by one
    # of the names when returning to constructor
    
    if($argstype & CP_CONSTRUCTOR_LABELLED) {
        my $commontext = '';
        $arghash{title} = \$commontext;
        $arghash{text}  = \$commontext;
        $arghash{label} = \$commontext;
        $arghash{value} = \$commontext;
        splice(@argkeys, 1, 0, ('title'));
        $extravals ++;
    }
    if($argstype & CP_CONSTRUCTOR_NUMBERED) {
        my $commonint = -1;
        $arghash{number} = \$commonint;
        $arghash{range}  = \$commonint;
        $arghash{item}   = \$commonint;
        splice(@argkeys, 1, 0, ('number'));
        $extravals ++;
    }
    if($argstype & CP_CONSTRUCTOR_BITMAP) {
        $arghash{bitmap} = wxNullBitmap;
        splice(@argkeys, 1, 0, ('bitmap'));
        $extravals ++;
    }
    if($argstype & CP_CONSTRUCTOR_SPINCTRL) {
        $arghash{min} = 0;
        $arghash{max} = 100;
        $arghash{initial} = 0;
        splice(@argkeys, 5, 0, ('min', 'max', 'initial'));
        $extravals += 3;
    }
    if($argstype & CP_CONSTRUCTOR_VALIDATED) {
        my $offset = 4 + $extravals;
        $arghash{validator} = wxDefaultValidator;
        splice(@argkeys, $offset, 0, ('validator'));
    }
    
    return(\%arghash, \@argkeys);
}

sub _cpwx_super_args {
    my ($class, $parent, @params) = @_;
    my $defaultstyle = pop(@params);
    my $argflags = pop(@params);
    my($arghash, $argkeys) = $class->_cpwx_get_argument_hash( $argflags, $defaultstyle );  
    if( @params ) {
        croak('Bad Params') if ref($params[0]);
        my %args = @params;
        for my $key (sort keys(%args)) {
            my $cval = $arghash->{$key};
            if( exists $arghash->{$key} ) {
                if(ref($cval) eq 'SCALAR') {
                    ${$arghash->{$key}} = $args{$key};
                } else {
                    $arghash->{$key} = $args{$key};
                }
            }
        }
    }
    my @superargs = ();
    for my $argument (@$argkeys) {
        my $value = $arghash->{$argument};
        if(ref($value) eq 'SCALAR') {
            push(@superargs, ${$value});
        } else {
            push(@superargs, $value);
        }
    }
    return ($parent, @superargs);
}

sub _cpwx_self_init {
    my ($self, $parent, @params) = @_;
    my $argflags = pop(@params);
    my($arghash, $argkeys) = ref($self)->_cpwx_get_argument_hash( $argflags, 0 );  
    my $userdata = {};
    if( @params ) {
        my %args = @params;
        for my $key (sort keys(%args)) {
            my $cval = $arghash->{$key};
            if( not exists $arghash->{$key} ) {
                if(ref($cval) eq 'SCALAR') {
                    ${$userdata->{$key}} = $args{$key};
                } else {
                    $userdata->{$key} = $args{$key};
                }
            }
        }
    }
    EVT_HELP($self, $self, sub { shift->OnEventContextHelp( @_ ); } );
    return $self->init_cpwx_object( $userdata );
}

sub GetTopLevelParent { Wx::GetTopLevelParent( $_[0] ); }

sub GetTopLevelFrame {
    my $self = shift;
    my $continue = 1;
    my $child = $self;
    my $parent = undef;
    while($continue) {
        my $check = Wx::GetTopLevelParent($child);
        last if(!$check);
        if($check->isa('Wx::Frame')) {
            $parent = $check;
            last;
        }
    }
    return $parent;
}

sub OnEventContextHelp {
    my($self, $event) = @_;
    my $class = ref($self);
    CP::LogDebug(t('Context Help Called For: %s', $class));
    if($self->{_cp_wx_window_contexthelptopic}) {
        $event->Skip(0);
        if(Scalar::Util::looks_like_number( $self->{_cp_wx_window_contexthelptopic} )) {
            wxTheApp->DisplayHelpTopicId($self->{_cp_wx_window_contexthelptopic});
        } else {
            wxTheApp->DisplayHelpTopic($self->{_cp_wx_window_contexthelptopic});
        }
    } else {
        $event->Skip(1);
    }
}

sub SetHelpTopic {
    my($self, $topic) = @_;
    $self->{_cp_wx_window_contexthelptopic} = $topic;
}

1;
