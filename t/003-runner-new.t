# t/003-runner-new.t
use strict;
use warnings;
use Perl5::Bisect::Runner;
use Test::More;

=pod

Tests of C<new()> and two methods: one a general accessor to the object's data
and the other to the one datum actually stored by C<new()>.

=cut

my $self;
my $class = 'Perl5::Bisect::Runner';
my $data;

note("new(): error conditions");

{
    eval {
        $self = Perl5::Bisect::Runner->new( [ 'verbose', 1 ] );
    };
    like($@, qr/\QArgument to new() must be hash reference\E/,
        "Got expection: non-hashref argument");
}

{
    eval {
        $self = Perl5::Bisect::Runner->new( { verbose => 1, alpha => 'beta' } );
    };
    like($@, qr/\QHash reference passed to new() must contain only one element\E/,
        "Got expection: too many arguments");
}

{
    eval {
        $self = Perl5::Bisect::Runner->new( { alpha => 'beta' } );
    };
    like($@, qr/\QHash reference passed to new() must contain 'verbose' element\E/,
        "Got expection: ");
}

{
    eval {
        $self = Perl5::Bisect::Runner->new( { verbose => 'true' }, { alpha => 'beta' } );
    };
    like($@, qr/\Qnew() takes only 0 or 1 argument\E/,
        "new() takes at most 1 argument");
}

$self = Perl5::Bisect::Runner->new();
isa_ok($self, $class);
ok(! $self->get_verbose(), "Verbose output not requested");
$data = $self->get_data;

$self = Perl5::Bisect::Runner->new( { verbose => 'true' } );
isa_ok($self, $class);
ok($self->get_verbose(), "Verbose output requested");
$data = $self->get_data;


done_testing();

