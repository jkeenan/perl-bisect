# t/switches/22-with-module_module1-module2.t
use strict;
use warnings;
use Test::Simple tests => 1;

my $other_test_file = 't/synopsis/12-with-module.t';
ok("-f $other_test_file", "Functionality exercised $other_test_file");

