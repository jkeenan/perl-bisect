# t/examples/pending/07-one-liner-start-warnings.t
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

  When did a one-liner start to emit warnings?


Reference: https://github.com/Perl/perl5/issues/21555

export ERR=/tmp/err
../perl/Porting/bisect.pl \
--start=a1399808f7d0c25a44b5677fd6cafda57e658955 \
--end=e1711683d9d75ff4314d29ad0ca2e4268edcbaca \
--one-liner 'system(qq|./perl -we "q{ab} =~ /.{-1,4}/" 2>$ENV{ERR}|);
    die "See $ENV{ERR} for warnings thrown" if -s $ENV{ERR};'

commit 8e84dec289732f088323c1bdc1e82f10841b362a
Author:     Karl Williamson <khw@cpan.org>
AuthorDate: Thu Jun 9 23:25:46 2016
Commit:     Karl Williamson <khw@cpan.org>
CommitDate: Fri Jun 17 14:45:20 2016

    Add missing deprecation message for unescaped '{' in regexes

PROBLEM: Not leaving the end revision cleanly; hence, not getting to start revision or breaking point.

VVV: @ARGV in fall-through case: ./perl -Ilib -e system(qq|./perl -we "q{ab} =~ /.{-1,4}/" 2>$ENV{ERR}|); die "See $ENV{ERR} for warnings thrown" if -s $ENV{ERR};
sh: 1: Syntax error: end of file unexpected
WWW: $ret calculated within run_report_and_exit(): 0
XXX: $ret calculated within run_report_and_exit(): 0
HEAD is now at e1711683d9 Regen podcheck.t db following perlmodlib fixes
good - zero exit from ./perl -Ilib -e system(qq|./perl -we "q{ab} =~ /.{-1,4}/" 2>$ENV{ERR}|); die "See $ENV{ERR} for warnings thrown" if -s $ENV{ERR};
Runner returned 0 for end revision at bin/bisect.pl line 242.
That took 45 seconds.
not ok 1 - system call returned 0, as expected

#   Failed test 'system call returned 0, as expected'
#   at t/examples/pending/06-file-start-warnings.t line 60.
#          got: '65280'
#     expected: '0'
Unable to locate .git/refs/bisect/bad in checkout directory: No such file or directory at t/lib/Testing.pm line 23.
# Tests were run but no plan was declared and done_testing() was not seen.
Dubious, test returned 1 (wstat 256, 0x100)
Failed 1/1 subtests

Test Summary Report
-------------------
t/examples/pending/06-file-start-warnings.t (Wstat: 256 (exited 1) Tests: 1 Failed: 1)
  Failed test:  1
  Non-zero exit status: 1
  Parse errors: No plan found in TAP output
Files=1, Tests=1, 45 wallclock secs ( 0.36 usr  0.07 sys + 127.23 cusr 22.21 csys = 149.87 CPU)
Result: FAIL

Hypothesis:  one-liner contains a system call to ./perl

PROBLEM (Dec 14 2026):  At commit _____ , runner is exiting 0 from --end revision:

cd ~/gitwork/perl2 && \
checkoutblead && \
export BISECTIONDIR="$P5P_DIR/bisection" && \
export MYLIB=/home/jkeenan/gitwork/noncore/perl-bisect && \
cd $MYLIB && \
perl -I$MYLIB/lib bin/bisect.pl \
--start=a1399808f7d0c25a44b5677fd6cafda57e658955 \
--end=e1711683d9d75ff4314d29ad0ca2e4268edcbaca \
--one-liner='system(qq|./perl -we "q{ab} =~ /.{-1,4}/" 2>$ENV{ERR}|); die "See $ENV{ERR} for warnings thrown" if -s $ENV{ERR};' \
--verbose 2>&1 | tee $BISECTIONDIR/examples-07-start-warnings.202612140559.log

good - zero exit from ./perl -Ilib -e system(qq|./perl -we "q{ab} =~ /.{-1,4}/" 2>$ENV{ERR}|); die "See $ENV{ERR} for warnings thrown" if -s $ENV{ERR};
Runner returned 0 for end revision at bin/bisect.pl line 242.

=cut

SKIP: {
    skip "Lengthy: configures and builds perl", 2
        unless $ENV{RUN_LONG_RUNNING_TESTS};
    note("Test requires configure/build perl; this will take some time ...");

    my @switches = (
        '--start'       => 'a1399808f7d0c25a44b5677fd6cafda57e658955',
        '--end'         => 'e1711683d9d75ff4314d29ad0ca2e4268edcbaca',
        '--verbose',
        '--one-liner',  => 'system(qq|./perl -we "q{ab} =~ /.{-1,4}/" 2>$ENV{ERR}|); die "See $ENV{ERR} for warnings thrown" if -s $ENV{ERR};',
    );

    my $expected = '55b5114f4ff694ab871173b736aa2d48bb095684';

    my $rv = system($^X, $bisector, @switches);
    is($rv, 0, "system call returned 0, as expected");
    my $sha = get_breaking_sha($checkout_dir);
    is($sha, $expected, "Got expected breaking commit: $expected")
        or diag("Instead, got <$sha>");
};

done_testing();


