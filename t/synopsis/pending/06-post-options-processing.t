# t/synopsis/post-options-processing.t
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

     # When did this test program stop exiting 0?
     .../Porting/bisect.pl -- ./perl -Ilib ../test_prog.pl

We've already provided an example of this invocation with reversed
expectations (--expect-fail) in
t/functional/post-options-processing-reversed-expectations.t.  So here we
simply have to provide a case where we provided post-options-processing (' --
<more arguments') to determine movement from a "good" state to a "bad" state.

=cut

#my $tdir = tempdir(CLEANUP => 1);
my $tdir = tempdir();

# NEEDED: CODE creating a file ($script) in a tempdir which once PASSed and now FAILs.
# We will need such a file because this program is concerned with
# post-options-processing, i.e., what comes after " -- "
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
