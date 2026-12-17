# t/005-process_options_and_set_argv.t
use strict;
use warnings;
use Perl5::Bisect::Runner;
use Test::More;
use Data::Dump qw(dd pp);

=pod

Tests of process_options_and_set_argv() and associated accessor methods.

=cut

my $self;
my $class = 'Perl5::Bisect::Runner';
my $data;

$self = Perl5::Bisect::Runner->new();
isa_ok($self, $class);
ok(! $self->{verbose}, "Verbose output not requested");
$data = $self->get_data;

$self = Perl5::Bisect::Runner->new( { verbose => 'true' } );
isa_ok($self, $class);
ok($self->{verbose}, "Verbose output requested");
$data = $self->get_data;

note("set_runner_defaults() and sequelae");

$self->set_runner_defaults();
$data = $self->get_data;

note("process_options_and_set_argv");

=pod

Aspects of process_options_and_set_argv() which we ought to test:

=over 4

=item *

Failure of internal call to GetOptions(); should exit C<255>.

=item *

If on Darwin, whether aggressive_apple_security has been set and matches qr/^DYLD_LIBRARY_PATH/? (C<$self->get_aggressive_apple_security>)

=item *

If C<--validate> on command-line and currently no other command-line args, did we run the tests in t/base/*.t?  Verbose output?

=item *

Do we get verbose output if requested?

=item *

If C<--usage> on command-line, did we get a usage statement on STDOUT, then exit 0?

=item *

If we've called C<--target=t/something.t>, i.e., a test file in the core
distribution, and if we've also called one of these switches:

    valgrind match validate test-build one-liner

do we die with C<255>?

=item *

If we've called C<--target=t/something.t>, and there's something else on the
command-line at present, do we die with qr/Test-case targets can't be combined
with an explicit test/ and exit C<255>?

=item *

Setting aside the case where we've called C<--check-args> on the command-line, but have called C<--target=t/something.t>, is the file we're targeting a readable file -- and if not do we C<skip> itas unsuitable?

=item *

If we have I<not> specified C<--target> on the command-line, after this method has been run, does $self->get_target() return C<test_prep>?

=item *

After this method has been run, what happens when we call C<$self->get_match>)?

=back

=cut

note("actual tests TK");

done_testing();
