# t/switches/pending/03-target_target.t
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

This was a FreeBSD locale-related problem:
https://github.com/Perl/perl5/issues/20112

    perl Porting/bisect.pl -Duseithreads -Dcc=clang \
    --target t/uni/overload.t \
    --start bf2a3dae9f4f828fd1f2f8aaf4769f96520c9552 \
    --end f83e59d8ea2781ba717b261b07d37a3df68a853c

... pointed to:

https://github.com/Perl/perl5/commit/a7ff7aca3826600e5832ffe161fe075182f19a82

But we really want an example that is not so OS-specific.

https://github.com/Perl/perl5/issues/20090

  $ export MYLIB=/home/jkeenan/gitwork/noncore/perl-bisect && \
  perl -I$MYLIB/lib bin/bisect.pl \
  -Accflags='-DNO_LOCALE_NUMERIC -DNO_LOCALE_COLLATE -fno-delete-null-pointer-checks' \
  --target=t/porting/globvar.t \
  --start=5a04f3b4c979ee336196947f81e2ee3414df0067 \
  --end=7b5ca0e3b094ba6744a4213a3ab14de057fbfec6 \
  --verbose \
  2>&1 | tee $P5P_DIR/bisection/porting-target-t-file-202612091730.log

But the end revision succeeded!  Why?

  VVV: @ARGV in fall-through case: sh -c cd t && ./perl TEST porting\/globvar\.t
  t/porting/globvar ... ok
  All tests successful.
  Elapsed: 1 sec
  u=0.00  s=0.00  cu=0.15  cs=0.16  scripts=1  tests=9
  WWW: $ret calculated within run_report_and_exit(): 0
  XXX: $ret calculated within run_report_and_exit(): 0
  HEAD is now at 7b5ca0e3b0 Temporarily skip on Windows
  good - zero exit from sh -c cd t && ./perl TEST porting\/globvar\.t
  Runner returned 0 for end revision at bin/bisect.pl line 242.
  That took 62 seconds.
  not ok 1 - system call returned 0, as expected
  
  #   Failed test 'system call returned 0, as expected'
  #   at t/switches/pending/03-target-file-ending-in-t.t line 62.
  #          got: '65280'
  #     expected: '0'
  Unable to locate .git/refs/bisect/bad in checkout directory: No such file or directory at t/lib/Testing.pm line 23.
  # Tests were run but no plan was declared and done_testing() was not seen.
  Dubious, test returned 1 (wstat 256, 0x100)
  Failed 1/1 subtests
  
  Test Summary Report
  -------------------
  t/switches/pending/03-target-file-ending-in-t.t (Wstat: 256 (exited 1) Tests: 1 Failed: 1)
    Failed test:  1
    Non-zero exit status: 1
    Parse errors: No plan found in TAP output
  Files=1, Tests=1, 63 wallclock secs ( 0.39 usr  0.07 sys + 189.96 cusr 28.87 csys = 219.29 CPU)
  Result: FAIL
  1

=cut

SKIP: {
    skip "Lengthy: configures and builds perl", 2
        unless $ENV{RUN_LONG_RUNNING_TESTS};
    note("Test requires configure/build perl; this will take some time ...");

    my @switches = (
        '-Accflags'   => '-DNO_LOCALE_NUMERIC -DNO_LOCALE_COLLATE -fno-delete-null-pointer-checks',
        '--target'    => 't/porting/globvar.t',
        '--start'     => '5a04f3b4c979ee336196947f81e2ee3414df0067',
        '--end'       => '7b5ca0e3b094ba6744a4213a3ab14de057fbfec6',
        '--verbose',
    );
    my $expected = '';
    my $rv = system($^X, $bisector, @switches);
    is($rv, 0, "system call returned 0, as expected");
    my $sha = get_breaking_sha($checkout_dir);
    is($sha, $expected, "Got expected breaking commit: $expected")
        or diag("Instead, got <$sha>");
};

done_testing();

