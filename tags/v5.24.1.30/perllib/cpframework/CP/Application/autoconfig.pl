#########################################################################################
# Description:  Provides dummy configuration when used in syntax checker
# Created       Thu Dec 08 11:28:06 2011
# svn id        $Id: autoconfig.pl 9 2013-04-02 15:50:28Z Mark Dootson $
# Copyright:    Copyright (c) 2012 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package CP::Application::Config::Custom; 
use CP::Perl;
use CP::Constant qw( :application :log );

our %config = (
    appname             => 'CP Perl Application Syntax Check',
    appshortname        => 'cpappsyntaxcheck',
    vendorname          => 'CP Perl Application Development Team',
    vendorshortname     => 'cpappdevteam',
    productname         => 'CP Perl Application',
    productshortname    => 'citrusperlapp',
    version             => '1.2.3.4',
    comments            => 'Comments For CP Perl Application Development',
    copyright           => 'Copyright © 2012 Mark Dootson',
    apptype             => CP_APP_CONSOLE,
    supporturl          => 'http://www.citrusperl.com',
    appclass            => 'CP::Application::Console',
    usethreads          => 1,
    appguid             => 'E965640F-BC03-4CCF-A10C-C4D60E1955A5',
    prodguid            => 'A965640F-BC03-4CCF-A10C-C4D60A1955A5',
);


1;
