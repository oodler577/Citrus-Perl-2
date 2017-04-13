#########################################################################################
# Description:  App Sitecustomize
# Copyright:    Copyright (c) 2012 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

@INC = qw (
    REPLACECITRUSROOT/site/lib
    REPLACECITRUSROOT/vendor/lib
    REPLACECITRUSROOT/lib
    .
);

require Citrus;

1;
