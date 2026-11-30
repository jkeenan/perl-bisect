# t/pending/colon-equal-operator-reversed-expectations.t
use 5.14.0;
use warnings;

use Test::More;
use Cwd;
use File::Spec;
use lib ("./t/lib");
use Testing qw(
    get_breaking_sha
    prepare_for_bisection
    cleanup_after_bisection
);

my ($startdir, $checkout_dir, $bisector, $brunner) = prepare_for_bisection();

END { cleanup_after_bisection($startdir, $checkout_dir); }

=pod

From Porting/bisect-runner.pl SYNOPSIS

     # When did this first become valid syntax?
     .../Porting/bisect.pl --target=miniperl --end=v5.10.0 \
          --expect-fail -e 'my $a := 2;'

This is essentially the same as that discussed in
t/synopsis/colon-equal-operator.t only with expectations reversed and no
--start commit specified.

BUT: Bisection actually reported a DIFFERENT breaking commit

ok 1 - system call returned 0, as expected
not ok 2 - Got expected breaking commit: 2dc78664124f51814246e5b3da10c8a9f5fe2726

#   Failed test 'Got expected breaking commit: 2dc78664124f51814246e5b3da10c8a9f5fe2726'
#   at t/synopsis/colon-equal-operator-reversed-expectations.t line 52.
#          got: '09bef84370e90d727656ea11ba5ee8be80e361d3'
#     expected: '2dc78664124f51814246e5b3da10c8a9f5fe2726'
# Instead, got <09bef84370e90d727656ea11ba5ee8be80e361d3>
1..2
# Looks like you failed 1 test of 2.
Dubious, test returned 1 (wstat 256, 0x100)
Failed 1/2 subtests

Got:

commit 09bef84370e90d727656ea11ba5ee8be80e361d3
Author:     Spider Boardman <spider@orb.nashua.nh.us>
AuthorDate: Sat Aug 28 23:02:11 1999 -0400
Commit:     Jarkko Hietaniemi <jhi@iki.fi>
CommitDate: Sun Aug 29 11:10:33 1999 +0000

Was expecting:

commit 2dc78664124f51814246e5b3da10c8a9f5fe2726
Author:     Nicholas Clark <nick@ccl4.org>
AuthorDate: Fri Nov 26 15:53:56 2010 +0000
Commit:     Father Chrysostomos <sprout@cpan.org>
CommitDate: Sun Nov 28 13:17:06 2010 -0800

    Make my $pi := 4; a syntax error.

Needs investigation.

=cut


SKIP: {
    skip "Lengthy: configures and builds perl", 2
        unless $ENV{RUN_LONG_RUNNING_TESTS};
    note("Test requires configure/build perl; this will take some time ...");

    my @switches = (
        '--target'      => 'miniperl',
        '--one-liner'   => 'my $a := 2;',
        #'--start'       => 'd42388159bbfea27efd2de1d76aa62e99f6c8240',
        '--end'         => 'v5.10.0',
        '--expect-fail',
        '--verbose',
    );
    my $expected = '2dc78664124f51814246e5b3da10c8a9f5fe2726';

    my $rv = system($^X, $bisector, @switches);
    is($rv, 0, "system call returned 0, as expected");
    my $sha = get_breaking_sha($checkout_dir);
    is($sha, $expected, "Got expected breaking commit: $expected")
        or diag("Instead, got <$sha>");
};

done_testing();

