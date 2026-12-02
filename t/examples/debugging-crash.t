# t/examples/debugging-crash.t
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

Interaction of debug flags caused crash on C<-DDEBUGGING> builds

Problem

In C<-DDEBUGGING> builds, the debug flags C<Xvt> would crash a program when
F<strict.pm> was loaded via C<require> or C<use>.

Solution

Two-stage solution.  In each stage, to shorten debugging time investigator
made use of existing set of production releases of F<perl> built with
C<-DDEBUGGING>.

Stage 1

Investigator used existing C<-DDEBUGGING> builds to determine the production
cycle in which crash first appeared.  Then:

    .../perl/Porting/bisect.pl \
        --start v5.20.0 \
        --end v5.22.1 \
        -DDEBUGGING \
        --target miniperl \
        --crash \
        -- ./miniperl -Ilib -DXvt -Mstrict -e 1

First bad commit was identified as
https://github.com/Perl/perl5/commit/ed958fa315.

Reference: |https://github.com/Perl/perl5/issues/19463

=cut


SKIP: {
    skip "Lengthy: configures and builds perl", 2
        unless $ENV{RUN_LONG_RUNNING_TESTS};
    note("Test requires configure/build perl; this will take some time ...");

    my @switches = (
        '-DDEBUGGING',
        '--target'       => 'miniperl',
        '--start'        => '21195f4d7c569ffbbfc383cb731fb11abd237028',
        '--end'          => '0b2df18fd3736ebdac552d596b8976109f9f4643',
        '--crash',
        '--verbose',
    );

    my $expected = '1567c65ac069266bfe65959430c185babd476538';

    my $cmd = join(' ' => $^X, $bisector, @switches);
    $cmd   .= " -- ";
    $cmd   .= "./miniperl -Ilib -DXv -e '{ my \$n=1; *foo= sub () { \$n }; }'",

    my $rv = system($cmd);
    is($rv, 0, "system call returned 0, as expected");
    my $sha = get_breaking_sha($checkout_dir);
    is($sha, $expected, "Got expected breaking commit: $expected")
        or diag("Instead, got <$sha>");
};

done_testing();

