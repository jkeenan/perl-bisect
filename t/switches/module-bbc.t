# t/switches/module-bbc.t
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

# https://github.com/Perl/perl5/issues/24789 : Text-Beautify

export MYLIB=/home/jkeenan/gitwork/noncore/perl-bisect && 
perl -I$MYLIB/lib bin/bisect.pl \
--module=Text::Beautify \
--start=181e914ba2fe3eb39d6355b7216090ab35bd579d \
--end=39ab46e0f4bf28375998152104c7441f546cfc1f \
--verbose

6aef1e87c1ea274e225828cbc1a6044b54feec44 is the first bad commit
commit 6aef1e87c1ea274e225828cbc1a6044b54feec44
Author: Karl Williamson <khw@cpan.org>
Date:   Fri Jul 17 16:52:35 2026 -0600

    intuit_more: Pass context to it in another instance

    Fixes #24339

    https://github.com/Perl/perl5/issues/24385

perl Porting/bisect.pl \
--module=B::Tap \
--start=v5.28.0 \
--end=v5.32.0

breaking commit: f0d08550371fd1ddd8c85e309492802884a5a804
--start=b0a7849dfb8094e767cc24bc20d8a8f704e899dd \
--end=4ef0eb8d1c25055f5231b8c51fcbecd3000356ae \

=cut

SKIP: {
    skip "Lengthy: configures and builds perl", 2
        unless $ENV{RUN_LONG_RUNNING_TESTS};
    note("Test requires configure/build perl; this will take some time ...");

    my @switches = (
        "--module"    => 'Text::Beautify',
        "--start"    => '181e914ba2fe3eb39d6355b7216090ab35bd579d',
        "--end"      => '39ab46e0f4bf28375998152104c7441f546cfc1f',
        "--verbose",
    );
    my $expected = '6aef1e87c1ea274e225828cbc1a6044b54feec44';
    my $rv = system($^X, $bisector, @switches);
    is($rv, 0, "system call returned 0, as expected");
    my $sha = get_breaking_sha($checkout_dir);
    is($sha, $expected, "Got expected breaking commit: $expected")
        or diag("Instead, got <$sha>");
};


#SKIP: {
#    skip "Lengthy: configures and builds perl", 2
#        unless $ENV{RUN_LONG_RUNNING_TESTS};
#    note("Test requires configure/build perl; this will take some time ...");
#
#    my @switches = (
#        "--module"    => 'B::Tap',
#        "--start"    => 'b0a7849dfb8094e767cc24bc20d8a8f704e899dd',
#        "--end"      => '4ef0eb8d1c25055f5231b8c51fcbecd3000356ae',
#        "--verbose",
#    );
#    my $expected = 'f0d08550371fd1ddd8c85e309492802884a5a804';
#    my $rv = system($^X, $bisector, @switches);
#    is($rv, 0, "system call returned 0, as expected");
#    my $sha = get_breaking_sha($checkout_dir);
#    is($sha, $expected, "Got expected breaking commit: $expected")
#        or diag("Instead, got <$sha>");
#};

done_testing();

