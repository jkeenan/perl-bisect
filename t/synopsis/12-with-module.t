# t/synopsis/12-with-module.t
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

     # When did this code stop working in blead with these modules?
     .../Porting/bisect.pl --with-module=Moose,Moo -e 'use Moose; 1;'

See: t/switches/pending/22-with-module_module1-module2.t

https://github.com/Perl/perl5/issues/23551
"BBC: Blead Breaks LWP::Authen::Wsse"

$ perl Porting/bisect.pl \
--start=bbfbc490422f71c8728cccfdb87b7409d88e8cd2 \
--end=2d8768c62da44d40f518174ec6283bb8c848d62a \
--module=LWP::Authen::Wsse \
--with-module=HTML::Entities,HTML::HeadParser

... pointed to:

c0053197fb3c4bbe8d0582fb502ab99e6edc1881 is the first bad commit
commit c0053197fb3c4bbe8d0582fb502ab99e6edc1881
Author: Lukas Mai <lukasmai.403@gmail.com>
Date:   Tue Jul 29 08:16:11 2025 +0200
Commit:     Tony Cook <tony@develop-help.com>
CommitDate: Thu Jul 31 09:48:21 2025 +1000

    Reapply "op.c: re-enable coderef-in-stash optimization"

We can narrow down the commit range and put it into Perl5::Bisect:

export MYLIB=/home/jkeenan/gitwork/noncore/perl-bisect && \
perl -I$MYLIB/lib bin/bisect.pl \
--start=5079c5235e071c5d428d14c99970ef24478f8ba1 \
--end=12769b2295543b4f2d31557270ba085c34f10a10 \
--module=LWP::Authen::Wsse \
--with-module=HTML::Entities,HTML::HeadParser \
--verbose \
2>&1 | tee /home/jkeenan/learn/perl/p5p/bisection/bisection-with-module-202612091021.log

Looks good -- except that the log indicates possibility of a non-zero exit value:
###
27672:WWW: $ret calculated within run_report_and_exit(): 512
27673:XXX: $ret calculated within run_report_and_exit(): 512
###
But program above has overall exit 0

But test works!

=cut

SKIP: {
    skip "Lengthy: configures and builds perl", 2
        unless $ENV{RUN_LONG_RUNNING_TESTS};
    note("Test requires configure/build perl; this will take some time ...");

    my @switches = (
        "--module"  => 'LWP::Authen::Wsse',
        "--with-module" => 'HTML::Entities,HTML::HeadParser',
        "--start"   => '5079c5235e071c5d428d14c99970ef24478f8ba1',
        "--end"     => '12769b2295543b4f2d31557270ba085c34f10a10',
        "--verbose",
    );
    my $expected = 'c0053197fb3c4bbe8d0582fb502ab99e6edc1881';

    my $rv = system($^X, $bisector, @switches);
    is($rv, 0, "system call returned 0, as expected");
    my $sha = get_breaking_sha($checkout_dir);
    is($sha, $expected, "Got expected breaking commit: $expected")
        or diag("Instead, got <$sha>");
};

done_testing();


