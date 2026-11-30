# t/synopsis/post-options-processing-crash.t
use 5.14.0;
use warnings;

use Test::More skip_all => "Lack suitable example";
use Carp;
use Cwd;
use File::Spec;
use File::Temp qw(tempdir tempfile);
use Testing qw(
    get_breaking_sha
    prepare_for_bisection
    cleanup_after_bisection
);

my ($startdir, $checkout_dir, $bisector, $brunner) = prepare_for_bisection();

END { cleanup_after_bisection($startdir, $checkout_dir); }

=pod

From Porting/bisect-runner.pl SYNOPSIS:

     # When did this test program start crashing (any signal or coredump)?
     .../Porting/bisect.pl --crash -- ./perl -Ilib ../test_prog.pl

Since a crash is a very particular type of test failure (segfault, abort,
etc.), a suitable example for this will be a case much like the one yet to be
provided for t/synopsis/post-options-processing.t.

=cut

#my $tdir = tempdir(CLEANUP => 1);
my $tdir = tempdir();

# CODE creating a file ($script) in a tempdir which once PASSed and now FAILs
# with a crash.
#
#
#  SKIP: {
#      skip "Lengthy run: configures and builds perl", 2
#          unless $ENV{RUN_LONG_RUNNING_TESTS};
#      note("Test requires configure/build perl; this will take some time ...");
#
#      my @switches = (
#          '--start'       => '',
#          '--end'         => '',
#          '--verbose',
#      );
#
#      my $expected = '';
#
#      my $cmd = join(' ' => $^X, $bisector, @switches);
#      $cmd   .= " -- ";
#      $cmd   .= "./perl -Ilib -I${tdir} -c $script";
#      my $rv = system($cmd);
#      is($rv, 0, "system call returned 0, as expected");
#      my $sha = get_breaking_sha($checkout_dir);
#      is($sha, $expected, "Got expected breaking commit: $expected")
#          or diag("Instead, got <$sha>");
#  }

done_testing();

