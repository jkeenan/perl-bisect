# t/examples/pending/09-stop-warnings.t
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

https://github.com/Perl/perl5/issues/21564
https://github.com/Perl/perl5/pull/21572

0cdbe2162863542f45a5faa22e46c1aa76c029cb is the first bad commit
commit 0cdbe2162863542f45a5faa22e46c1aa76c029cb
Author: Tony Cook <tony@develop-help.com>
Date:   Wed Oct 20 15:36:44 2021 +1100

    remove cop addressed from saved lines when the cop is freed
    
break: 0cdbe2162863542f45a5faa22e46c1aa76c029cb
start: 0617c8b316aa29eb99f87ffa2c78b5818f13ebde
end:   9bce496f83cb607054f21c015c5f377c24c86bfd

=cut

SKIP: {
    skip "Lengthy: configures and builds perl", 2
        unless $ENV{RUN_LONG_RUNNING_TESTS};
    note("Test requires configure/build perl; this will take some time ...");

=pod

Without using File::Temp, must write the following code to a temporary file on
disk outside the repository:

    $ cat ../21564b.pl
    #!/usr/bin/perl
    
    #use strict;
    use warnings;
    use B qw(svref_2object SVf_IOK);
    
    use v5.10;
    
    my $b = svref_2object(\(${"_<../21564b.pl"}[4]));
    unless ($b->FLAGS & SVf_IOK) {
      die "Fail!";
    }
    say "Ok";

Must then figure out if this will work with Perl5::Bisect and, if so, how to
shove it into this testing framework.

    PERL5DB='sub DB::DB {}' perl ../bisect.pl \
    --start=v5.35.5 \
    --end=v5.35.6 \
    -- ./perl -Ilib -d ../21564b.pl

=cut

    my @switches = (
        '--start'       => '0617c8b316aa29eb99f87ffa2c78b5818f13ebde',
        '--end'         => '9bce496f83cb607054f21c015c5f377c24c86bfd',
        '--expect-fail',
        '--verbose',
    );

    my $expected = '0cdbe2162863542f45a5faa22e46c1aa76c029cb';

    my $cmd = join(' ' => "PERL5DB='sub DB::DB {}'", $^X, $bisector, @switches);
    $cmd   .= " -- ";
    $cmd   .= "./perl -Ilib -d ../21564b.pl",

say STDERR "XXX: <$cmd>";
    my $rv = system($cmd);

=pod

NOT WORKING: $rv is 512 at conclusion of --end revision but doesn't proceed to
--start revision and system call returns 0

VVV: @ARGV in fall-through case: ./perl -Ilib -d ../21564b.pl
WWW: $ret calculated within run_report_and_exit(): 512
XXX: $ret calculated within run_report_and_exit(): 512
HEAD is now at 9bce496f83 don't try to clean up the COP pointer during global destruction
good - non-zero exit from ./perl -Ilib -d ../21564b.pl
That took 62 seconds.
not ok 1 - system call returned 0, as expected
Dubious, test returned 1 (wstat 256, 0x100)
Failed 1/1 subtests

=cut

    is($rv, 0, "system call returned 0, as expected");
    my $sha = get_breaking_sha($checkout_dir);
    is($sha, $expected, "Got expected breaking commit: $expected")
        or diag("Instead, got <$sha>");
};

done_testing();


