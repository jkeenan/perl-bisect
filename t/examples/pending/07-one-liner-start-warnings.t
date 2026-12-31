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

UPDATE: Dec 30 2026:  While I can get this file to PASS when run once at a
time, via either:
```
$ pbprove t/examples/pending/07-one-liner-start-warnings.t
```
or:
```
$ RUN_LONG_RUNNING_TESTS=1 PERL5_BISECT_DEVELOPMENT=1 TEST_JOBS=1 \
    make test TEST_FILES="t/examples/07-one-liner-start-warnings.t"
```
... it's still failing under `make test_harness` on an external server.  So
back into `pending/` it must go.

=cut

SKIP: {
    skip "Lengthy: configures and builds perl", 2
        unless $ENV{RUN_LONG_RUNNING_TESTS};
    note("Test requires configure/build perl; this will take some time ...");

    my @switches = (
        '--start'       => 'a1399808f7d0c25a44b5677fd6cafda57e658955',
        '--end'         => 'e1711683d9d75ff4314d29ad0ca2e4268edcbaca',
        '--verbose',
        '--one-liner'   => 'system(qq|./perl -we "q{ab} =~ /.{-1,4}/" 2>$ENV{ERR}|); die "See $ENV{ERR} for warnings thrown" if -s $ENV{ERR};',
    );

    my $expected = '8e84dec289732f088323c1bdc1e82f10841b362a';

    my $rv = system($^X, $bisector, @switches);
    is($rv, 0, "system call returned 0, as expected");
    my $sha = get_breaking_sha($checkout_dir);
    is($sha, $expected, "Got expected breaking commit: $expected")
        or diag("Instead, got <$sha>");
};

done_testing();


