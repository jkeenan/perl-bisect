# t/synopsis/post-options-processing-crash.t
use 5.14.0;
use warnings;

use Test::More;
use Carp;
use Cwd;
use File::Spec;
use File::Temp qw(tempdir tempfile);
use lib ("./t/lib");
use Testing qw(
    get_breaking_sha
    prepare_for_bisection
    cleanup_after_bisection
);

my ($startdir, $checkout_dir, $bisector, $brunner) = prepare_for_bisection();

END { cleanup_after_bisection($startdir, $checkout_dir); }

=pod

From Porting/bisect-runner.pl SYNOPSIS:

     # When did this test program start crashing (any signal or coredump)?
     .../Porting/bisect.pl --crash -- ./perl -Ilib ../test_prog.pl

Since a crash is a very particular type of test failure (segfault, abort,
etc.), a suitable example for this will be a case much like the one yet to be
provided for t/synopsis/post-options-processing.t.

             .../perl/Porting/bisect.pl \
               --start v5.18.4 \
               --end ed958fa315 \
               -DDEBUGGING \
               --target miniperl \
               --crash \
               -- ./miniperl -Ilib -DXv -e '{ my $n=1; *foo= sub () { $n }; }'

Verified Dec 08 with tighter commit scope:

../perl/Porting/bisect.pl \
-DDEBUGGING \
--start=21195f4d7c569ffbbfc383cb731fb11abd237028 \
--end=0b2df18fd3736ebdac552d596b8976109f9f4643 \
--target=miniperl \
--crash \
-- ./miniperl -Ilib -DXv -e '{ my $n=1; *foo= sub () { $n }; }'
echo $?
...
Pad CV clone
  Proto: CV=0x60a190ef1630 (ANON), OUTSIDE=0x60a190ece588 (MAIN)
    PADLIST = 0x60a190ef6bf0
    PADNAME = 0x60a190ef1648(0x60a190edd490) PAD = 0x60a190ef15b8(0x60a190efe210)
         1. 0x0<0> FAKE "$n" flags=0x0 index=1
miniperl: pad.c:1999: S_cv_dump: Assertion `!(((XPVCV*)({ void *_p = (((CV*)(cv))->sv_any); _p; }))->xcv_flags & 0x0008)' failed.
HEAD is now at 1567c65ac0 pad.c: Move constant closure code
bad - non-zero exit from ./miniperl -Ilib -DXv -e { my $n=1; *foo= sub () { $n }; }
1567c65ac069266bfe65959430c185babd476538 is the first bad commit
commit 1567c65ac069266bfe65959430c185babd476538
Author: Father Chrysostomos <sprout@cpan.org>
Date:   Fri Oct 31 22:08:52 2014 -0700

    pad.c: Move constant closure code
...

Will it work inside Perl5::Bisect?

export MYLIB=/home/jkeenan/gitwork/noncore/perl-bisect && \
perl -I$MYLIB/lib bin/bisect.pl \
-DDEBUGGING \
--start=21195f4d7c569ffbbfc383cb731fb11abd237028 \
--end=0b2df18fd3736ebdac552d596b8976109f9f4643 \
--target=miniperl \
--crash \
-- ./miniperl -Ilib -DXv -e '{ my $n=1; *foo= sub () { $n }; }'; echo $?

...
bisect found first bad commit
That took 68 seconds.
0

Now, can we put this in a test framework?

=cut

SKIP: {
    skip "Lengthy run: configures and builds perl", 2
        unless $ENV{RUN_LONG_RUNNING_TESTS};
    note("Test requires configure/build perl; this will take some time ...");

    my @switches = (
        '-DDEBUGGING',
        '--start'        => '21195f4d7c569ffbbfc383cb731fb11abd237028',
        '--end'          => '0b2df18fd3736ebdac552d596b8976109f9f4643',
        '--target'       => 'miniperl',
        '--crash',
        '--verbose',
    );

    my $expected = '1567c65ac069266bfe65959430c185babd476538';

    my $n = '';
    # The '$n' is vanishing!
    my $cmd = join(' ' => $^X, $bisector, @switches);
    $cmd   .= " -- ";
    $cmd   .= "./miniperl -Ilib -DXv -e '{ my \$n=1; *foo= sub () { \$n }; }'";
    my $rv = system($cmd);
    is($rv, 0, "system call returned 0, as expected");
    my $sha = get_breaking_sha($checkout_dir);
    is($sha, $expected, "Got expected breaking commit: $expected")
        or diag("Instead, got <$sha>");
}

done_testing();

