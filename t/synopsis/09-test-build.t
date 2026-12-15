# t/synopsis/test-build.t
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

From Porting/bisect-runner.pl SYNOPSIS

         # What was the last revision to build with these options?
     .../Porting/bisect.pl --test-build -Dd_dosuid

The only real-world use of this invocation I could find was in:
https://github.com/Perl/perl5/issues/21909

$ perl Porting/bisect.pl \
-Dcc=gcc -Accflags=-DNO_LOCALE_MESSAGES \
--start=v5.39.1 \
--end=af9733f1e2 \
--test-build

commit e6145c96910698f2944584752f4fcde8e1ba3365 (HEAD, refs/bisect/bad)
Author:     Karl Williamson <khw@cpan.org>
AuthorDate: Mon Jan 22 14:19:53 2024 -0700
Commit:     Karl Williamson <khw@cpan.org>
CommitDate: Mon Jan 22 14:21:52 2024 -0700

    locale.c: Fix typo

    This #define has a trailing underscore

HOWEVER, per my analysis in
https://github.com/Perl/perl5/issues/21909#issuecomment-1916837795, the
reported problem was Linux-only.  Hence on other OSes -- FreeBSD being the
other one I can test on -- this invocation will terminate early with a "got 0
at --end revision" message and this test file will fail.  Hence, we should
skip except on Linux.

Perhaps in the future we could refine this so that it DTRT on non-Linux
systems, i.e., reports that the --end revision is fine and exits 0; no need to
go further.

=cut


SKIP: {
    skip "Parameters supplied were only buggy on Linux; test is inapplicable elsewhere", 2
        unless $^O eq 'linux';
    SKIP: {
        skip "Lengthy: configures and builds perl", 2
            unless $ENV{RUN_LONG_RUNNING_TESTS};
        note("Test requires configure/build perl; this will take some time ...");

        my @switches = (
            '-Dcc=gcc',
            '-Accflags=-DNO_LOCALE_MESSAGES',
            '--start'       => 'ea7611b58ba1e09cf59415d24fe10105fe55ea8c',
            '--end'         => 'beb60f932eed65788621298197f49afdf71eee29',
            '--test-build',
            '--verbose',
        );
        my $expected = 'e6145c96910698f2944584752f4fcde8e1ba3365';

        my $rv = system($^X, $bisector, @switches);
        is($rv, 0, "system call returned 0, as expected");
        my $sha = get_breaking_sha($checkout_dir);
        is($sha, $expected, "Got expected breaking commit: $expected")
            or diag("Instead, got <$sha>");
    };
};

done_testing();

