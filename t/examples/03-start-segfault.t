# t/examples/03-start-segfault.t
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

From EXAMPLES:

Point in time where code started to segfault is unknown

 .../perl Porting/bisect.pl \
                --start=v5.14.0 \
                --end=v5.16.0 \
                --target=miniperl \
                --crash \
                -e '@N = 1..5; map { pop @N } @N;'

Reference: https://github.com/Perl/perl5/issues/17333

=cut

SKIP: {
    skip "Lengthy: configures and builds perl", 2
        unless $ENV{RUN_LONG_RUNNING_TESTS};
    note("Test requires configure/build perl; this will take some time ...");

    my @switches = (
        '--target'      => 'miniperl',
        '--start'       => 'bbff98dc509eb269f4500b2698d1ab918152f9d2',
        '--end'         => '71481574542a78998bec6e39bd4f238a5619f7cd',
        '--crash',
        '--verbose',
        '--one-liner',  => '@N = 1..5; map { pop @N } @N',
    );

    my $expected = '55b5114f4ff694ab871173b736aa2d48bb095684';

    my $rv = system($^X, $bisector, @switches);
    is($rv, 0, "system call returned 0, as expected");
    my $sha = get_breaking_sha($checkout_dir);
    is($sha, $expected, "Got expected breaking commit: $expected")
        or diag("Instead, got <$sha>");
};

done_testing();


