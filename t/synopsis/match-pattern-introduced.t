# t/synopsis/match-pattern-introduced.t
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

In Porting/bisect.pl's documentation, in the SYNOPSIS, we have this exemplar:

     # When was some line matching this pattern added to some file?
     .../Porting/bisect.pl --expect-fail --match '\buseithreads\b'

We can bisect this as is. The result points to perl-5.005_02-2538-gaaacdc8b9b.

    aaacdc8b9b7d69c04e33245ec8de73f4e74bbd69 is the first bad commit
    commit aaacdc8b9b7d69c04e33245ec8de73f4e74bbd69
    Author: Gurusamy Sarathy <gsar@cpan.org>
    Date:   Sun Jan 9 18:51:50 2000 +0000

=cut


SKIP: {
    skip "Lengthy: configures and builds perl", 1
        unless $ENV{RUN_LONG_RUNNING_TESTS};
    note("Test requires configure/build perl; this will take some time ...");

    my @switches = (
        '--end'     => 'v5.10.0',
        '--expect-fail',
        '--match'   => '\buseithreads\b',
        '--verbose',
    );
    my $expected = 'aaacdc8b9b7d69c04e33245ec8de73f4e74bbd69';

    my $rv = system($^X, $bisector, @switches);
    is($rv, 0, "system call returned 0, as expected");
    my $sha = get_breaking_sha($checkout_dir);
    is($sha, $expected, "Got expected breaking commit: $expected")
        or diag("Instead, got <$sha>");
};

done_testing();

