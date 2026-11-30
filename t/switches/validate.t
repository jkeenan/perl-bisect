# t/switches/validate.t
use 5.14.0;
use warnings;

use Perl5::Bisect::Subs qw(
    validate
);
use Test::More;
use Cwd;
use File::Spec;
use Capture::Tiny qw(:all);
use Data::Dump qw(dd pp);
use lib ("./t/lib");
use Testing qw(
    prepare_for_bisection
    cleanup_after_bisection
);

my ($startdir, $checkout_dir, $bisector, $brunner) = prepare_for_bisection();

END { cleanup_after_bisection($startdir, $checkout_dir); }


ok(-d 'lib', "Able to locate the 'lib' directory");
ok(-d 'bin', "Able to locate the 'bin' directory");
ok(-f $bisector, "Able to locate $bisector");
ok(-e $bisector, "$bisector is executable");
ok(-f $brunner, "Able to locate $brunner");
ok(-e $brunner, "$brunner is executable");

{
    my $commit  = 'v5.42.0';    # Jul 02 2025
    local @ARGV = (
        "--gold",
        "v5.44.0",              # Jul 13 2026
        "--validate",
        "-le",
        "print \"Hello from \$]\"",
    );
    my $start   = "f07bd7d3f9c7d8a65be39522b806ad2ac7fbb8f1"; # Nov 17 2026
    my $end     = "177d9eae54b36af7dfdaa415db02071d928e9d61"; # Nov 18 2026
    my $verbose = 1;

    my $args = {
        start   => $start,
        end     => $end,
        verbose => $verbose,
        brunner => $brunner,
        argv    => [@ARGV],
    };
    my $rv;
    my ($stdout, $stderr, $exit) = capture {
        $rv = validate($commit, $args);
    };
    like(
        $stdout,
        qr/Skipping $commit, as it is earlier than $start/,
        "Got expected message for 'start' commit earlier than requested commit",
    );
    ok(! defined $rv, "validate() returned undefined value");

}

cleanup_after_bisection($startdir, $checkout_dir);

{
    my $commit  = 'v5.44.0';    # Jul 13 2026
    local @ARGV = (
        "--gold",
        "v5.44.0",              # Jul 13 2026
        "--validate",
        "-le",
        "print \"Hello from \$]\"",
    );
    my $start   = undef;
    my $end   = "0ac24e81b144856829886668dee04f0368e9f6bb"; # v5.44.0^
    my $verbose = 1;

    my $args = {
        start   => $start,
        end     => $end,
        verbose => $verbose,
        brunner => $brunner,
        argv    => [@ARGV],
    };
    my $rv;
    my ($stdout, $stderr, $exit) = capture {
        $rv = validate($commit, $args);
    };
    like(
        $stdout,
        qr/Skipping $commit, as it is more recent than $end/,
        "Got expected message for 'end' commit earlier than requested commit",
    );
    ok(! defined $rv, "validate() returned undefined value");
}

cleanup_after_bisection($startdir, $checkout_dir);

SKIP: {
    skip "Lengthy: configures and builds perl", 2
        unless $ENV{RUN_LONG_RUNNING_TESTS};
    note("Test requires configure/build perl; this will take some time ...");

    my @switches = (
        "--target"    => 'miniperl',
        "--validate",
        "--start"    => 'v5.42.0',
        "--end"      => 'blead',
        '-le',
        "print \"Hello from \$]\"",
    );
    my $rv;
    my ($stdout, $stderr, $exit) = capture {
        $rv = system($^X, $bisector, @switches);
    };
    is($rv, 0, "system call returned 0, as expected");
    like($stdout, qr/Successfully validated blead.*?v5.42.0/m,
        "Got notice of successful validation");
}

done_testing();

