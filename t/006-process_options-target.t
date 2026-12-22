# t/006-process_options-target.t
use strict;
use warnings;
use Perl5::Bisect::Runner;
use Test::More;
use Capture::Tiny qw(capture_stdout);
use Carp;
use Cwd;
use lib ("./t/lib");
use Testing qw(
    chdir_to_repository
    return_from_repository
);
use Data::Dump qw(dd pp);

=pod

Tests of C<process_options_set_argv()> where C<--target> is provided, and of
associated accessor methods.

Aspects of process_options_set_argv() which we ought to test:

=over 4

=item *

If we've called C<--target=t/something.t>, i.e., a test file in the core
distribution, and if we've also called one of these switches:

    valgrind match validate test-build one-liner

... do we die with C<255>?

=item *

If we've called C<--target=t/something.t>, and there's something else on the
command-line at present, do we die with qr/Test-case targets can't be combined
with an explicit test/ and exit C<255>?

=item *

Setting aside the case where we've called C<--check-args> on the command-line,
but have called C<--target=t/something.t>, is the file we're targeting a
readable file -- and if not do we C<skip> itas unsuitable?

=item *

If we have I<not> specified C<--target> on the command-line, after this method
has been run, does $self->get_target() return C<test_prep>?

=back

=cut

my $self;
my $class = 'Perl5::Bisect::Runner';
my ($data, $rv, $stdout);

note("process_options_set_argv: tests for '--target'");

note("'--target' without verbose output");

{
    local @ARGV = ( '--target=test_prep' );
    $self = Perl5::Bisect::Runner->new();
    isa_ok($self, $class);
    ok(! $self->{verbose}, "Verbose output not requested");
    $rv = $self->set_runner_defaults();
    is(ref $rv, 'Perl5::Bisect::Runner',
        "set_runner_defaults() returned Perl5::Bisect::Runner argument");

    $stdout = capture_stdout {
        $rv = $self->process_options_set_argv();
    };
    is(ref $rv, 'Perl5::Bisect::Runner',
        "process_options_set_argv() returned Perl5::Bisect::Runner argument");
    ok(! $stdout,
        "Verbose output not requested, so no such output from process_options_set_argv()");
}

{
    local @ARGV = ( '--target=miniperl' );
    $self = Perl5::Bisect::Runner->new();
    isa_ok($self, $class);
    ok(! $self->{verbose}, "Verbose output not requested");
    $rv = $self->set_runner_defaults();
    is(ref $rv, 'Perl5::Bisect::Runner',
        "set_runner_defaults() returned Perl5::Bisect::Runner argument");

    $stdout = capture_stdout {
        $rv = $self->process_options_set_argv();
    };
    is(ref $rv, 'Perl5::Bisect::Runner',
        "process_options_set_argv() returned Perl5::Bisect::Runner argument");
    ok(! $stdout,
        "Verbose output not requested, so no such output from process_options_set_argv()");
}

{
    note("'--target=<testfile>' without verbose output");

    local @ARGV = ( '--target=t/porting/readme.t' );
    $self = Perl5::Bisect::Runner->new();
    isa_ok($self, $class);
    ok(! $self->{verbose}, "Verbose output not requested");
    $rv = $self->set_runner_defaults();
    is(ref $rv, 'Perl5::Bisect::Runner',
        "set_runner_defaults() returned Perl5::Bisect::Runner argument");

    my $startdir = cwd();
    chdir_to_repository();

    $stdout = capture_stdout {
        $rv = $self->process_options_set_argv();
    };
    is(ref $rv, 'Perl5::Bisect::Runner',
        "process_options_set_argv() returned Perl5::Bisect::Runner argument");
    ok(! $stdout,
        "Verbose output not requested, so no such output from process_options_set_argv()");
    my $current_argv = $self->get_current_argv();
    is(ref $current_argv, 'ARRAY', "get_current_argv() returned array ref");
    is_deeply(
        $current_argv,
        ["sh", "-c", "cd t && ./perl TEST porting\\/readme\\.t"],
        "Got expected \@ARGV for '--target=<testfile>'"
    );
    is($self->get_current_target(), 'test_prep',
        "'target' has been reset to 'test_prep'");

    return_from_repository($startdir);
}

{
    note("incompatible target and testfile");

    my $mtarget = 'test-build';
    my $testfile = 't/porting/readme.t';
    local @ARGV = ( "--target=$testfile", "--$mtarget" );
    $self = Perl5::Bisect::Runner->new();
    isa_ok($self, $class);
    ok(! $self->{verbose}, "Verbose output not requested");
    $rv = $self->set_runner_defaults();
    is(ref $rv, 'Perl5::Bisect::Runner',
        "set_runner_defaults() returned Perl5::Bisect::Runner argument");

    my $startdir = cwd();
    chdir_to_repository();

    local $@;
    eval { $rv = $self->process_options_set_argv(); };
    like($@, qr/Test-case targets can't be run with --$mtarget/,
        "Got exception for incompatible target and testfile");

    return_from_repository($startdir);
}

{
    note("incompatible target and explicit test");

    my $testfile = 't/porting/readme.t';
    local @ARGV = ( "--target=$testfile", "foobar" );
    $self = Perl5::Bisect::Runner->new();
    isa_ok($self, $class);
    ok(! $self->{verbose}, "Verbose output not requested");
    $rv = $self->set_runner_defaults();
    is(ref $rv, 'Perl5::Bisect::Runner',
        "set_runner_defaults() returned Perl5::Bisect::Runner argument");

    my $startdir = cwd();
    chdir_to_repository();

    local $@;
    eval { $rv = $self->process_options_set_argv(); };
    like($@, qr/Test-case targets can't be combined with an explicit test/,
        "Got exception for incompatible target and explicit test");

    return_from_repository($startdir);
}

{
    note("target not in t/ subdirectory");

    my $testfile = 'lib/warnings.t';
    local @ARGV = ( "--target=$testfile" );
    $self = Perl5::Bisect::Runner->new();
    isa_ok($self, $class);
    ok(! $self->{verbose}, "Verbose output not requested");
    $rv = $self->set_runner_defaults();
    is(ref $rv, 'Perl5::Bisect::Runner',
        "set_runner_defaults() returned Perl5::Bisect::Runner argument");

    my $startdir = cwd();
    chdir_to_repository();

    $stdout = capture_stdout {
        $rv = $self->process_options_set_argv();
    };
    is(ref $rv, 'Perl5::Bisect::Runner',
        "process_options_set_argv() returned Perl5::Bisect::Runner argument");
    ok(! $stdout,
        "Verbose output not requested, so no such output from process_options_set_argv()");
    my $current_argv = $self->get_current_argv();
    is(ref $current_argv, 'ARRAY', "get_current_argv() returned array ref");
    is_deeply(
        $current_argv,
        ["sh", "-c", "cd t && ./perl TEST \\.\\.\\/lib\\/warnings\\.t"],
        "Got expected \@ARGV for '--target=<testfile>'"
    );
    is($self->get_current_target(), 'test_prep',
        "'target' has been reset to 'test_prep'");

    return_from_repository($startdir);
}

note("'--target' with verbose output");

{
    local @ARGV = ( '--target=test_prep' );
    $self = Perl5::Bisect::Runner->new( { verbose => 'true' } );
    isa_ok($self, $class);
    ok($self->{verbose}, "Verbose output requested");
    $rv = $self->set_runner_defaults();
    is(ref $rv, 'Perl5::Bisect::Runner',
        "set_runner_defaults() returned Perl5::Bisect::Runner argument");

    $stdout = capture_stdout {
        $rv = $self->process_options_set_argv();
    };
    is(ref $rv, 'Perl5::Bisect::Runner',
        "process_options_set_argv() returned Perl5::Bisect::Runner argument");
    ok($stdout,
        "Verbose output requested and captured from process_options_set_argv()");
    # Refine tests for content of $stdout to reflect multiple lines captured
    like($stdout, qr/ZZZ0:/, "Got expected verbose output");
    like($stdout, qr/ZZZ5:/, "Got expected verbose output");
    like($stdout, qr/test_prep/,
        "Got expected verbose output: target 'test_prep'");
    #dd $stdout;
}

{
    local @ARGV = ( '--target=miniperl' );
    $self = Perl5::Bisect::Runner->new( { verbose => 'true' } );
    isa_ok($self, $class);
    ok($self->{verbose}, "Verbose output requested");
    $rv = $self->set_runner_defaults();
    is(ref $rv, 'Perl5::Bisect::Runner',
        "set_runner_defaults() returned Perl5::Bisect::Runner argument");

    $stdout = capture_stdout {
        $rv = $self->process_options_set_argv();
    };
    is(ref $rv, 'Perl5::Bisect::Runner',
        "process_options_set_argv() returned Perl5::Bisect::Runner argument");
    ok($stdout,
        "Verbose output requested and captured from process_options_set_argv()");
    # Refine tests for content of $stdout to reflect multiple lines captured
    like($stdout, qr/ZZZ0:/, "Got expected verbose output");
    like($stdout, qr/ZZZ5:/, "Got expected verbose output");
    like($stdout, qr/miniperl/,
        "Got expected verbose output: target 'miniperl'");
    #dd $stdout;
}

{
    note("'--target=<testfile>' with verbose output");

    local @ARGV = ( '--target=t/porting/readme.t' );
    $self = Perl5::Bisect::Runner->new( { verbose => 'true' } );
    isa_ok($self, $class);
    ok($self->{verbose}, "Verbose output requested");
    $rv = $self->set_runner_defaults();
    is(ref $rv, 'Perl5::Bisect::Runner',
        "set_runner_defaults() returned Perl5::Bisect::Runner argument");

    my $startdir = cwd();
    chdir_to_repository();

    $stdout = capture_stdout {
        $rv = $self->process_options_set_argv();
    };
    is(ref $rv, 'Perl5::Bisect::Runner',
        "process_options_set_argv() returned Perl5::Bisect::Runner argument");
    ok($stdout,
        "Verbose output requested and captured from process_options_set_argv()");
    # Refine tests for content of $stdout to reflect multiple lines captured
    like($stdout, qr/ZZZ1:/, "Got expected verbose output");
    like($stdout, qr/ZZZ2:/, "Got expected verbose output");
    like($stdout, qr/NNN:/, "Got expected verbose output");
    like($stdout, qr/ZZZ3:/, "Got expected verbose output");
    like($stdout, qr/ZZZ4:/, "Got expected verbose output");

    my $current_argv = $self->get_current_argv();
    is(ref $current_argv, 'ARRAY', "get_current_argv() returned array ref");
    is_deeply(
        $current_argv,
        ["sh", "-c", "cd t && ./perl TEST porting\\/readme\\.t"],
        "Got expected \@ARGV for '--target=<testfile>'"
    );
    is($self->get_current_target(), 'test_prep',
        "'target' has been reset to 'test_prep'");

    return_from_repository($startdir);
}

done_testing();
