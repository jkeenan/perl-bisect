# t/examples/10-debugger-problem.t
use 5.14.0;
use warnings;

use Test::More;
use Carp;
use Cwd;
use File::Spec;
use File::Temp qw(tempdir tempfile);
use lib ("./t/lib");
use Testing qw(
    get_breaking_sha
    prepare_for_bisection
    cleanup_after_bisection
);

my ($startdir, $checkout_dir, $bisector, $brunner) = prepare_for_bisection();

END { cleanup_after_bisection($startdir, $checkout_dir); }

=pod

From EXAMPLES:

=cut

my $tdir = tempdir(CLEANUP => 1);

#SKIP: {
#    skip "'module_true' requires perl-5.42", 4
#        unless $] >= 5.042000;
#
#    my $module = File::Spec->catfile($tdir, 'Noofoo.pm');
#    open my $OUT1, '>', $module or croak "Unable to open $module for writing";
#    print $OUT1 <<~EOF;
#    # https://github.com/Perl/perl5/issues/23435
#    use experimental 'class';
#    use feature 'module_true';
#    class Noofoo;
#    ADJUST {}
#    EOF
#    close $OUT1 or croak "Unable to close $module after writing";
#    ok(-f $module, "Module created");
#    
#    my $script = File::Spec->catfile($tdir, 'foo.pl');
#    open my $OUT2, '>', $script or croak "Unable to open $script for writing";
#    print $OUT2 <<~EOG;
#    use strict;
#    use warnings;
#    use Noofoo;
#    print "Hello world!\n";
#    EOG
#    close $OUT2 or croak "Unable to close $script after writing";
#    ok(-f $script, "Module created");
#
#    SKIP: {
#        skip "Lengthy run: configures and builds perl", 2
#            unless $ENV{RUN_LONG_RUNNING_TESTS};
#        note("Test requires configure/build perl; this will take some time ...");
#    
#        my @switches = (
#            '--start'       => 'a3c9c702753aeb44a39e4f44628d425c64309576',
#            '--end'         => '1ccc2b0b89a454b339656f5862934fdf4273ce60',
#            '--expect-fail',
#            '--verbose',
#        );
#
#        my $expected = '1f5204da4ee3fb2de8b84ae0ad56365b1d5bbc08';
#    
#        my $cmd = join(' ' => $^X, $bisector, @switches);
#        $cmd   .= " -- ";
#        $cmd   .= "./perl -Ilib -I${tdir} -c $script";
#        my $rv = system($cmd);
#        is($rv, 0, "system call returned 0, as expected");
#        my $sha = get_breaking_sha($checkout_dir);
#        is($sha, $expected, "Got expected breaking commit: $expected")
#            or diag("Instead, got <$sha>");
#    }
#}

pass("placeholder");

done_testing();

