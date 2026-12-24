# t/synopsis/colon-equal-operator-reversed-expectations.t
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

At first you might think that this is simply the reverse of what was tested in

t/synopsis/colon-equal-operator.t.  Not so!  The C<:=> became legal during the
perl-5.5 development cycle, was later deprecated and finally made illegal
again in the 5.13 cycle.  In this SYNOPSIS entry we're concerned with the
"becoming legal" stage only.

Became legal: perl-5.005_02-1816-g09bef84370

commit 09bef84370e90d727656ea11ba5ee8be80e361d3
Author:     Spider Boardman <spider@orb.nashua.nh.us>
AuthorDate: Sat Aug 28 23:02:11 1999 -0400
Commit:     Jarkko Hietaniemi <jhi@iki.fi>
CommitDate: Sun Aug 29 11:10:33 1999 +0000

Became illegal once again: v5.13.7-176-g2dc7866412

commit 2dc78664124f51814246e5b3da10c8a9f5fe2726
Author:     Nicholas Clark <nick@ccl4.org>
AuthorDate: Fri Nov 26 15:53:56 2010 +0000
Commit:     Father Chrysostomos <sprout@cpan.org>
CommitDate: Sun Nov 28 13:17:06 2010 -0800

    Make my $pi := 4; a syntax error.

=cut

SKIP: {
    skip "Lengthy: configures and builds perl", 2
        unless $ENV{RUN_LONG_RUNNING_TESTS};
    note("Test requires configure/build perl; this will take some time ...");

    my @switches = (
        '--target'      => 'miniperl',
        '--one-liner'   => 'my $a := 2;',
        #'--end'         => 'v5.10.0',
        '--start'       => 'perl-5.005_02',
        '--end'         => 'perl-5.6.0',
        '--expect-fail',
        '--verbose',
    );

    my $expected = '09bef84370e90d727656ea11ba5ee8be80e361d3';

    TODO: {
        local $TODO = 'Mostly not passing on Debian';
        my $rv = system($^X, $bisector, @switches);
        is($rv, 0, "system call returned 0, as expected");
        my $sha = get_breaking_sha($checkout_dir);
        is($sha, $expected, "Got expected breaking commit: $expected")
            or diag("Instead, got <$sha>");
    }
};

done_testing();

