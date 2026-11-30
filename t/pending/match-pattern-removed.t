# t/synopsis/match-pattern-removed.t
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

     # When were all lines matching this pattern removed from all files?
     .../Porting/bisect.pl --match '\b(?:PL_)hash_seed_set\b'

But that's misleading, because we still have code matching that pattern!  At v5.45.5, we can say:

    $ ack '\b(?:PL_)hash_seed_set\b' .
    perl.c
    374:    if (PL_hash_seed_set == FALSE) {
    411:        PL_hash_seed_set= TRUE;

On the other hand, once upon a time we had this pattern in core:

    $ ack '\bGhash_seed_set\b' .

... but it's not there now.  We can bisect:

    perl Porting/bisect.pl \
    --start=v5.32.0 \
    --end=v5.34.0 \
    --match='\bGhash_seed_set\b'

That points to v5.33.0-81-g8c3a0f6ca6:

    8c3a0f6ca6a8f3a02c3394507eb4284c1017dba1 is the first bad commit
    commit 8c3a0f6ca6a8f3a02c3394507eb4284c1017dba1
    Author: Dagfinn Ilmari Mannsåker <ilmari@ilmari.org>
    Date:   Fri Mar 20 21:15:43 2020 +0000
    Commit:     Dagfinn Ilmari Mannsåker <ilmari@ilmari.org>
    CommitDate: Mon Jul 20 23:28:12 2020 +0100

    Remove PERL_GLOBAL_STRUCT

    This was originally added for MinGW, which no longer needs it, and
    only still used by Symbian, which is now removed.

    This also leaves perlapi.[ch] empty, but we keep the header for CPAN
    backwards compatibility.

=cut


SKIP: {
    skip "Lengthy: configures and builds perl", 1
        unless $ENV{RUN_LONG_RUNNING_TESTS};
    note("Test requires configure/build perl; this will take some time ...");

    my @switches = (
        '--start'   => 'v5.32.0',
        '--end'     => 'v5.34.0',
        '--match'   => '\bGhash_seed_set\b',
        '--verbose',
    );
    my $expected = '8c3a0f6ca6a8f3a02c3394507eb4284c1017dba1';

    my $rv = system($^X, $bisector, @switches);
    is($rv, 0, "system call returned 0, as expected");
    my $sha = get_breaking_sha($checkout_dir);
    is($sha, $expected, "Got expected breaking commit: $expected")
        or diag("Instead, got <$sha>");
};

done_testing();

