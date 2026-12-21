# t/004-set_runner_defaults.t
use 5.14.0;
use warnings;
use Perl5::Bisect::Runner;
use Test::More;
#use Data::Dump qw(dd pp);

=pod

Tests of C<set_runner_defaults()> and associated accessor methods.

=cut

my $self;
my $class = 'Perl5::Bisect::Runner';
my $data;
my $rv;

$self = Perl5::Bisect::Runner->new();
isa_ok($self, $class);
ok(! $self->{verbose}, "Verbose output not requested");

$self = Perl5::Bisect::Runner->new( { verbose => 'true' } );
isa_ok($self, $class);
ok($self->{verbose}, "Verbose output requested");

note("set_runner_defaults() and sequelae");

{
    my $warn = '';
    local $SIG{__WARN__} = sub { $warn = shift };
    $rv = $self->get_targets();
    like($warn, qr/Value of 'targets' not yet determined/,
        "Got expected warning for premature method call");
}

{
    my $warn = '';
    local $SIG{__WARN__} = sub { $warn = shift };
    $rv = $self->get_targets();
    like($warn, qr/Value of 'targets' not yet determined/,
        "Got expected warning for premature method call");
}

{
    my $warn = '';
    local $SIG{__WARN__} = sub { $warn = shift };
    $rv = $self->get_run_with_our_perl();
    like($warn, qr/Value of 'run_with_our_perl' not yet determined/,
        "Got expected warning for premature method call");
}

{
    my $warn = '';
    local $SIG{__WARN__} = sub { $warn = shift };
    $rv = $self->get_options();
    like($warn, qr/Value of 'options' not yet determined/,
        "Got expected warning for premature method call");
}

{
    my $warn = '';
    local $SIG{__WARN__} = sub { $warn = shift };
    $rv = $self->get_defines();
    like($warn, qr/Value of 'defines' not yet determined/,
        "Got expected warning for premature method call");
}

{
    my $warn = '';
    local $SIG{__WARN__} = sub { $warn = shift };
    $rv = $self->get_paths();
    like($warn, qr/Value of 'paths' not yet determined/,
        "Got expected warning for premature method call");
}

$rv = $self->set_runner_defaults();
is(ref $rv, 'Perl5::Bisect::Runner',
    "set_runner_defaults() returned Perl5::Bisect::Runner argument");

=pod

We can test whether set_runner_defaults() actually set defaults as expected
via these 5 methods:

    $self->get_targets();
    $self->get_options();
    $self->get_run_with_our_perl();
    $self->get_defines();
    $self->get_paths();

=cut

# get_targets

my $targets = $self->get_targets();
is(ref $targets, 'ARRAY', "get_targets() returned array ref");
my %targets_seen = map { $_ => 1 } @{$targets};
# We'll test for the 3 targets which we have so far encountered in our test
# suite.
my @targets_expected = qw( miniperl perl test_prep );
for my $t (@targets_expected) {
    ok($targets_seen{$t}, "'$t' is a valid target");
}

# get_options

my $options = $self->get_options();
is(ref $options, 'HASH', "get_options() returned hash ref");
my %options_seen = map { $_ => 1 } keys %{$options};
# We'll test for 2 options set by default.
my @options_expected = ( 'expect-pass', 'clean' );
for my $o (@options_expected) {
    ok($options_seen{$o}, "'$o' is a valid option");
}

# get_run_with_our_perl

my $run_with_our_perl = $self->get_run_with_our_perl();
is(ref $run_with_our_perl, 'Regexp',
    "get_run_with_our_perl() returned compiled regular expression");

# get_defines

my $defines = $self->get_defines();
is(ref $defines, 'HASH', "get_defines() returned hash ref");
my %defines_seen = map { $_ => 1 } keys %{$defines};

# We'll test for 3 defines set by default, plus one more on Linux (However,
# note that these defines may may later get different assignments).

my @defines_expected = qw( usedevel optimize ld );
push @defines_expected, 'libpth' if $^O eq 'linux';

for my $d (@defines_expected) {
    ok($defines_seen{$d}, "'$d' is a valid define");
}

# get_paths

my $paths = $self->get_paths();
is(ref $paths, 'ARRAY', "get_paths() returned array ref");

done_testing();

