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

Perl5::Bisect is working (with a prepared /tmp/21564b.pl) ...

    export PERL5DB='sub DB::DB {}' && \
    export MYLIB=/home/jkeenan/gitwork/noncore/perl-bisect && \
    perl -I$MYLIB/lib bin/bisect.pl \
    --start=0617c8b316aa29eb99f87ffa2c78b5818f13ebde \
    --end=9bce496f83cb607054f21c015c5f377c24c86bfd \
    --verbose \
    -- ./perl -Ilib -d /tmp/21564b.pl \
    2>&1 | tee $P5P_DIR/bisection/bisection-synopsis-9-202612061407.log

... but this test file is not working.

=cut

#my $tdir = tempdir(CLEANUP => 1);

#my $tfile = File::Spec->catfile($tdir, '21564b.pl');
my $tfile = File::Spec->catfile('/', 'tmp', '21564b.pl');

open my $OUT, '>', $tfile or die "Unable to open $tfile for writing";

print $OUT <<~'EOF';
    #use strict; no strict 'refs';
    no strict;
    use warnings;
    use B qw(svref_2object SVf_IOK);
    
    my $b = svref_2object(\(${"_<../21564b.pl"}[4]));
    #my $b = svref_2object(\(${"_<$tfile"}[4]));
    unless ($b->FLAGS & SVf_IOK) {
      die "Fail!";
    }
    print "Ok\n";
    EOF

close $OUT or die "Unable to close $tfile after writing";
ok(-f $tfile, "Wrote temporary file $tfile for testing");

SKIP: {
    skip "Lengthy: configures and builds perl", 2
        unless $ENV{RUN_LONG_RUNNING_TESTS};
    note("Test requires configure/build perl; this will take some time ...");

    local $ENV{PERL5DB} = 'sub DB::DB {}';

    my @switches = (
        '--start'       => '0617c8b316aa29eb99f87ffa2c78b5818f13ebde',
        '--end'         => '9bce496f83cb607054f21c015c5f377c24c86bfd',
        '--expect-fail',
        '--verbose',
    );

    my $expected = '0cdbe2162863542f45a5faa22e46c1aa76c029cb';

    my $cmd = join(' ' => $^X, $bisector, @switches);
    $cmd   .= " -- ";
    $cmd   .= "./perl -Ilib $tfile",

say STDERR "XXX: <$cmd>";
    my $rv = system($cmd);

    is($rv, 0, "system call returned 0, as expected");
    my $sha = get_breaking_sha($checkout_dir);
    is($sha, $expected, "Got expected breaking commit: $expected")
        or diag("Instead, got <$sha>");
};

done_testing();

__END__

We're never making it past the --end revision

I'm repeatedly seeing output like this:

###
...
VVV: @ARGV in fall-through case: ./perl -Ilib /tmp/21564b.pl
Fail! at /tmp/21564b.pl line 8.
WWW: $ret calculated within run_report_and_exit(): 65280
XXX: $ret calculated within run_report_and_exit(): 65280
HEAD is now at 9bce496f83 don't try to clean up the COP pointer during global destruction
good - non-zero exit from ./perl -Ilib /tmp/21564b.pl
Runner returned 0 for end revision at bin/bisect.pl line 242.
That took 60 seconds.
not ok 2 - system call returned 0, as expected

#   Failed test 'system call returned 0, as expected'
#   at t/examples/pending/09-stop-warnings.t line 117.
#          got: '65280'
#     expected: '0'
Unable to locate .git/refs/bisect/bad in checkout directory: No such file or directory at t/lib/Testing.pm line 23.
# Tests were run but no plan was declared and done_testing() was not seen.
