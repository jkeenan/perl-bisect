# t/005-process_options_set_argv.t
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

Tests of C<process_options_set_argv()> and associated accessor methods.

Aspects of process_options_set_argv() which we ought to test:

=over 4

=item *

Failure of internal call to GetOptions(); should exit C<255>.

=item *

If on Darwin, whether aggressive_apple_security has been set and matches
qr/^DYLD_LIBRARY_PATH/? (C<$self->get_aggressive_apple_security>)

=item *

If C<--validate> on command-line and currently no other command-line args, did
we get verbose output? I<COMPLETED Dec 22>

=item *

If C<--validate> on command-line and currently no other command-line args, did
we run the tests in t/base/*.t?  I<MISSPECIFIED Dec 22: this is performed in
the bisector; see also t/switches/validate.t and
Perl5::Bisect::Subs::validate()>

=item *

Do we get verbose output if requested? I<PARTIALLY COMPLETED Dec 21>

=item *

If C<--usage> on command-line, did we get a usage statement on STDOUT, then
exit 0? I<WILL REQUIRE RE-WORKING of Perl5::Bisect::Auxiliary::usage() Dec 22>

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

=item *

After this method has been run, what happens when we call
C<$self->get_match>)?

=back

=cut

my $self;
my $class = 'Perl5::Bisect::Runner';
my ($data, $rv, $stdout);

note("process_options_set_argv: tests for '--target'");

#{
#    $self = Perl5::Bisect::Runner->new();
#    isa_ok($self, $class);
#    ok(! $self->{verbose}, "Verbose output not requested");
#    $rv = $self->set_runner_defaults();
#    is(ref $rv, 'Perl5::Bisect::Runner',
#        "set_runner_defaults() returned Perl5::Bisect::Runner argument");
#
#    $stdout = capture_stdout {
#        $rv = $self->process_options_set_argv();
#    };
#    is(ref $rv, 'Perl5::Bisect::Runner',
#        "process_options_set_argv() returned Perl5::Bisect::Runner argument");
#    ok(! $stdout,
#        "Verbose output not requested, so no such output from process_options_set_argv()");
#}

#{
#    $self = Perl5::Bisect::Runner->new( { verbose => 'true' } );
#    isa_ok($self, $class);
#    ok($self->{verbose}, "Verbose output requested");
#    $rv = $self->set_runner_defaults();
#    is(ref $rv, 'Perl5::Bisect::Runner',
#        "set_runner_defaults() returned Perl5::Bisect::Runner argument");
#
#    $stdout = capture_stdout {
#        $rv = $self->process_options_set_argv();
#    };
#    is(ref $rv, 'Perl5::Bisect::Runner',
#        "process_options_set_argv() returned Perl5::Bisect::Runner argument");
#    ok($stdout,
#        "Verbose output requested and captured from process_options_set_argv()");
#    like($stdout, qr/ZZZ0:/, "Got expected verbose output");
#    like($stdout, qr/not defined/,
#        "Got expected verbose output, as no 'target' was passed to new()");
#}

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

#note('--validate');
#
#{
#    local @ARGV = ( '--validate' );
#    $self = Perl5::Bisect::Runner->new();
#    isa_ok($self, $class);
#    ok(! $self->{verbose}, "Verbose output not requested");
#    $rv = $self->set_runner_defaults();
#    is(ref $rv, 'Perl5::Bisect::Runner',
#        "set_runner_defaults() returned Perl5::Bisect::Runner argument");
#
#    $stdout = capture_stdout {
#        $rv = $self->process_options_set_argv();
#    };
#    is(ref $rv, 'Perl5::Bisect::Runner',
#        "process_options_set_argv() returned Perl5::Bisect::Runner argument");
#    ok(! $stdout,
#        "Verbose output not requested, so no such output from process_options_set_argv()");
#    my $current_argv = $self->get_current_argv();
#    is(ref $current_argv, 'ARRAY', "get_current_argv() returned array ref");
#    SKIP: {
#        skip "Not on Darwin", 1 unless $^O eq 'darwin';
#        is_deeply(
#            $current_argv,
#            [ "sh", "-c", "cd t && ./perl TEST base/*.t" ],
#            "Got expected \@ARGV for '--validate' with no other command-line args"
#        );
#
#    }
#}
#
#{
#    local @ARGV = ( '--validate' );
#    $self = Perl5::Bisect::Runner->new( { verbose => 'true' } );
#    isa_ok($self, $class);
#    ok($self->{verbose}, "Verbose output requested");
#    $rv = $self->set_runner_defaults();
#    is(ref $rv, 'Perl5::Bisect::Runner',
#        "set_runner_defaults() returned Perl5::Bisect::Runner argument");
#
#    $stdout = capture_stdout {
#        $rv = $self->process_options_set_argv();
#    };
#    is(ref $rv, 'Perl5::Bisect::Runner',
#        "process_options_set_argv() returned Perl5::Bisect::Runner argument");
#    ok($stdout,
#        "Verbose output requested and captured from process_options_set_argv()");
#    # Refine tests for content of $stdout to reflect multiple lines captured
#    like($stdout, qr/QQQ:/, "Got expected verbose output");
#    my $current_argv = $self->get_current_argv();
#    is(ref $current_argv, 'ARRAY', "get_current_argv() returned array ref");
#    SKIP: {
#        skip "Not on Darwin", 1 unless $^O eq 'darwin';
#        is_deeply(
#            $current_argv,
#            [ "sh", "-c", "cd t && ./perl TEST base/*.t" ],
#            "Got expected \@ARGV for '--validate' with no other command-line args"
#        );
#
#    }
#}
#
#note('--usage');
#
#{
#    local @ARGV = ( '--usage' );
#    $self = Perl5::Bisect::Runner->new();
#    isa_ok($self, $class);
#    ok(! $self->{verbose}, "Verbose output not requested");
#    $rv = $self->set_runner_defaults();
#    is(ref $rv, 'Perl5::Bisect::Runner',
#        "set_runner_defaults() returned Perl5::Bisect::Runner argument");
#
#    TODO: {
#        my $reason = "'--usage' calls 'usage()' which calls 'exit' and shuts down test program";
#        $reason .= "(PB GH #15)";
#        todo_skip($reason, 2);
#        $stdout = capture_stdout {
#            $rv = $self->process_options_set_argv();
#        };
#        is(ref $rv, 'Perl5::Bisect::Runner',
#            "process_options_set_argv() returned Perl5::Bisect::Runner argument");
#        ok(! $stdout,
#            "Verbose output not requested, so no such output from process_options_set_argv()");
#    }
#}
#
#note('aggressive_apple_security');
#
#SKIP: {
#    skip "Not on Darwin", 4 unless $^O eq 'darwin';
#
#    $self = Perl5::Bisect::Runner->new();
#    isa_ok($self, $class);
#    ok(! $self->{verbose}, "Verbose output not requested");
#    $rv = $self->set_runner_defaults();
#    is(ref $rv, 'Perl5::Bisect::Runner',
#        "set_runner_defaults() returned Perl5::Bisect::Runner argument");
#
#    $rv = $self->process_options_set_argv();
#    is(ref $rv, 'Perl5::Bisect::Runner',
#        "process_options_set_argv() returned Perl5::Bisect::Runner argument");
#    my $agg = $self->get_aggressive_apple_security();
#    like($agg, qr/^DYLD_LIBRARY_PATH/,
#        "Got plausible value for 'aggressive Apple security' on Darwin");
#}

done_testing();
