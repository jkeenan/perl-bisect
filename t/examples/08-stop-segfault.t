# t/examples/08-stop-segfault.t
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

  When did perl stop segfaulting on certain code?


perl Porting/bisect.pl \
--start=v5.36.0 \
--expect-fail \
-e '@a = sort{eval"("}1,2'

break: 16e43efd81368f85ada6f2d40658b305d92ba57e
start: 284a9742c96b8da89060c813826bb7c7371c6d54
end:   a7304a688ff280f4bd0928e288e5541871ba0806

Reference: https://github.com/Perl/perl5/issues/20261

=cut

SKIP: {
    skip "Lengthy: configures and builds perl", 2
        unless $ENV{RUN_LONG_RUNNING_TESTS};
    note("Test requires configure/build perl; this will take some time ...");

    my @switches = (
        '--target'      => 'miniperl',
        '--start'       => '284a9742c96b8da89060c813826bb7c7371c6d54',
        '--end'         => 'a7304a688ff280f4bd0928e288e5541871ba0806',
        '--expect-fail',
        '--verbose',
        '--one-liner',  => '@a = sort{eval"("}1,2',
    );

    my $expected = '16e43efd81368f85ada6f2d40658b305d92ba57e';

    my $rv = system($^X, $bisector, @switches);
    is($rv, 0, "system call returned 0, as expected");
    my $sha = get_breaking_sha($checkout_dir);
    is($sha, $expected, "Got expected breaking commit: $expected")
        or diag("Instead, got <$sha>");
};

done_testing();


