# t/synopsis/target-t-file.t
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

In the Porting/bisect-runner.pl SYNOPSIS as of perl-5.45.5, we have:

     # When did this test start failing?
     .../Porting/bisect.pl --target t/op/sort.t

This is not a very useful example.  The lack of C<--start> and C<--end> tags
means that bisection would start with perl 2 and end with blead and the first
failure, for whatever reason, would constitute "the first bad commit".
Moreover, failures of F<t/*.t> files are unlikely to persist in blead for very
long as both the failures and the breaking commit are usually quickly spotted.

So we will substitute a recent porting test failure.

    perl Porting/bisect.pl \
        --target=t/porting/readme.t \
        --start=f759ab8b97ee \
        --end=90ea72c81e20

$ export MYLIB=/home/jkeenan/gitwork/noncore/perl-bisect &&  \
perl -I$MYLIB/lib bin/bisect.pl \
        --target=t/porting/readme.t \
        --start=f759ab8b97ee \
        --end=90ea72c81e20 \
2>&1 | tee $P5P_DIR/bisection/bisection-20261129-target-t-file.log

=cut


SKIP: {
    skip "Lengthy: configures and builds perl", 2
        unless $ENV{RUN_LONG_RUNNING_TESTS};
    note("Test requires configure/build perl; this will take some time ...");

    my @switches = (
        '--target'  => 't/porting/readme.t',
        '--start'   => 'f759ab8b97ee',
        '--end'     => '90ea72c81e20',
        '--verbose',
    );
    my $expected = '6f7602e52fb35f8f5c2c5c92b4266f41e41d13d4';

    my $rv = system($^X, $bisector, @switches);
    is($rv, 0, "system call returned 0, as expected");
    my $sha = get_breaking_sha($checkout_dir);
    is($sha, $expected, "Got expected breaking commit: $expected")
        or diag("Instead, got <$sha>");
};

done_testing();

