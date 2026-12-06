# t/synopsis/11-modules-multiple.t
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

     # When did these cpan modules start failing to compile/pass tests?
     .../Porting/bisect.pl --module=autobox,Moose

Note: The example below has two modules which (a) were known to fail at the
same commit and (b) have apparently not yet been fixed on CPAN.  If either of
those two conditions are no longer satisfied, this example will not work
properly and will need replacement.

=cut

SKIP: {
    skip "Lengthy: configures and builds perl", 2
        unless $ENV{RUN_LONG_RUNNING_TESTS};
    note("Test requires configure/build perl; this will take some time ...");

    my @switches = (
        "--module"  => 'HealthCheck,JSON::String',
        "--start"   => '1ca3f9b2f67cce26fd9d3c4ca01e11cebbecedc6',
        "--end"     => '845dc2017d798c23767a68a95a3d93d79590f598',
        "--verbose",
    );
    my $expected = 'ffa804ca27fa678334fd13757228bf841ffb9c1f';

    my $rv = system($^X, $bisector, @switches);
    is($rv, 0, "system call returned 0, as expected");
    my $sha = get_breaking_sha($checkout_dir);
    is($sha, $expected, "Got expected breaking commit: $expected")
        or diag("Instead, got <$sha>");
};

done_testing();

