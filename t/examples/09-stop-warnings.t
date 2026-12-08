# t/examples/pending/09-stop-warnings.t
use 5.14.0;
use warnings;

use Test::More;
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

In EXAMPLES we have:

When did perl stop emitting warnings when running on certain code?



Background

Most of the time, we bisect in order to identify the first "bad" commit:  the
first time code failed to compile; the first time the code emitted warnings;
and so forth.

Some times, however, we want to identify the first "good" commit:  the point
where the code began to compile; the point where the code no longer emitted
warnings; etc.

We can use this program for that purpose, but we have to reverse our sense of
"good" and "bad" commits.  We use the C<--expect-fail> option to do that
reversal.

Problem

It was reported that in an older version of Perl, a warning was being emitted
when a program was using the F<bigrat> module and
C<Scalar::Util::looks_like_number()> was called passing a non-integral number
(I<i.e.,> a rational).

    $ perl -wE 'use Scalar::Util; use bigrat;
      say "mercy" if Scalar::Util::looks_like_number(1/9);'

In perl-5.32, this emitted:

    $ Argument "1/9" isn't numeric in addition (+) at
      /usr/local/lib/perl5/5.32/Math/BigRat.pm line 1955.
      mercy

But it was observed that there was no warning in perl-5.36.

Solution

    $ perl Porting/bisect.pl \
        --start=5624cfff8f \
        --end=b80b9f7fc6 \
        --expect-fail \
        -we 'use Scalar::Util; use bigrat; my @w;
            local $SIG{__WARN__} = sub { die };
            print "mercy\n" if Scalar::Util::looks_like_number(1/9)'

Reference

L<GH issue 20685|https://github.com/Perl/perl5/issues/20685>

##### Reworking (Dec 8 2026) #####

Verified that the above invocation still works in blead, with these results:

change: 6853e8af3bcdae27c05a50e71c8ede1ab2b42822
start:  5624cfff8f02788563881f4892a4681a2dd7c308
end:    b80b9f7fc6d09dfbec9460c291b313623f8560f0

(Using code commits, not merge commits.  Investigate later.)
(
start:  a9d7a07c2ebbfd8ee992f1d27ef4cfbed53085b6
end:    c02b2058115e2dd2f49623e910dfa9d870d131a5
)

6853e8af3bcdae27c05a50e71c8ede1ab2b42822 is the first bad commit
commit 6853e8af3bcdae27c05a50e71c8ede1ab2b42822
Author: Richard Leach <richardleach@users.noreply.github.com>
Date:   Fri Nov 19 21:37:48 2021 +0000
Commit:     Richard Leach <rich+perl@hyphen-dash-hyphen.info>
CommitDate: Fri Nov 19 16:37:48 2021

    Update bignum, Math::BigInt, Math::BigInt::FastCalc, and Math::BigRat

Can this be accommodated by Perl5::Bisect?

export MYLIB=/home/jkeenan/gitwork/noncore/perl-bisect && \
perl -I$MYLIB/lib bin/bisect.pl \
--start=5624cfff8f02788563881f4892a4681a2dd7c308 \
--end=b80b9f7fc6d09dfbec9460c291b313623f8560f0 \
--expect-fail \
--verbose \
-we 'use Scalar::Util; use bigrat; my @w; local $SIG{__WARN__} = sub { die }; print "mercy\n" if Scalar::Util::looks_like_number(1/9)' \
2>&1 | tee $P5P_DIR/bisection/bisection-examples-09-warnings-202612081405.log

338 seconds

export MYLIB=/home/jkeenan/gitwork/noncore/perl-bisect && \
perl -I$MYLIB/lib bin/bisect.pl \
--start=a9d7a07c2ebbfd8ee992f1d27ef4cfbed53085b6 \
--end=c02b2058115e2dd2f49623e910dfa9d870d131a5 \
--expect-fail \
--verbose \
-we 'use Scalar::Util; use bigrat; my @w; local $SIG{__WARN__} = sub { die }; print "mercy\n" if Scalar::Util::looks_like_number(1/9)' \
2>&1 | tee $P5P_DIR/bisection/bisection-examples-09-warnings-202612081412.log

#'

204 seconds

Now, can we work this into this test file?  The problem may be the '-w'
switch.  According to the entry for '-w' under OPTIONS, this should be good.

YES!

6853e8af3bcdae27c05a50e71c8ede1ab2b42822 is the first bad commit
commit 6853e8af3bcdae27c05a50e71c8ede1ab2b42822
Author: Richard Leach <richardleach@users.noreply.github.com>
Date:   Fri Nov 19 21:37:48 2021 +0000

    Update bignum, Math::BigInt, Math::BigInt::FastCalc, and Math::BigRat

=back

=cut

SKIP: {
    skip "Lengthy run: configures and builds perl", 2
        unless $ENV{RUN_LONG_RUNNING_TESTS};
    note("Test requires configure/build perl; this will take some time ...");

    my @switches = (
        '--start'       => 'a9d7a07c2ebbfd8ee992f1d27ef4cfbed53085b6',
        '--end'         => 'c02b2058115e2dd2f49623e910dfa9d870d131a5',
        '--expect-fail',
        '--verbose',
        '-we'           => 'use Scalar::Util; use bigrat; my @w; local $SIG{__WARN__} = sub { die }; print "mercy\n" if Scalar::Util::looks_like_number(1/9)',
    );

    my $expected = '6853e8af3bcdae27c05a50e71c8ede1ab2b42822';

    my $rv = system($^X, $bisector, @switches);
    is($rv, 0, "system call returned 0, as expected");
    my $sha = get_breaking_sha($checkout_dir);
    is($sha, $expected, "Got expected breaking commit: $expected")
        or diag("Instead, got <$sha>");
}

done_testing();

