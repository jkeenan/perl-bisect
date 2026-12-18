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

... which in core gives us this result:

    6f7602e52fb35f8f5c2c5c92b4266f41e41d13d4 is the first bad commit
    commit 6f7602e52fb35f8f5c2c5c92b4266f41e41d13d4
    Author: Eric Herman <eric@freesa.org>
    Date:   Thu Nov 19 11:24:04 2026 +0100
    
        Add Porting/compare-perl-install-files
    
        Co-authored-by: Philippe Bruhat (BooK) <philippe@bruhat.net>
    
     Porting/README.pod                 |   6 +
     Porting/compare-perl-install-files | 237 +++++++++++++++++++++++++++++++++++++
     Porting/release_managers_guide.pod |  10 +-
     3 files changed, 252 insertions(+), 1 deletion(-)
     create mode 100755 Porting/compare-perl-install-files
    bisect found first bad commit
    That took 264 seconds.

Below was working in Perl5::Bisect at one point:

    $ export MYLIB=/home/jkeenan/gitwork/noncore/perl-bisect &&  \
    perl -I$MYLIB/lib bin/bisect.pl \
            --target=t/porting/readme.t \
            --start=f759ab8b97ee \
            --end=90ea72c81e20 \
    2>&1 | tee $P5P_DIR/bisection/bisection-20261129-target-t-file.log

But I believe it broke in this commit:

    27514866f4dc9553638eaac0de88fc9172561899 is the first bad commit
    commit 27514866f4dc9553638eaac0de88fc9172561899
    Author: James E Keenan <jkeenan@pobox.com>
    Date:   Wed Dec 16 14:23:41 2026 -0500
    
        Add 3 accessors; use them in runner.
    
        'target' is found within 'options', not at the top level.

... which has been filed in https://github.com/jkeenan/perl-bisect/issues/11;
also see BISECTIONDIR/pb-gh-11-target-t-failure-20261217.md.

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

