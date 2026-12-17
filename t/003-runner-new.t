# t/003-runner-new.t
use strict;
use warnings;
use Perl5::Bisect::Runner;
use Test::More;
use Data::Dump qw(dd pp);

=pod

Tests of new(), set_runner_defaults() and associated accessor methods.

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

$self = Perl5::Bisect::Runner->new();
isa_ok($self, $class);
ok(! $self->{verbose}, "Verbose output not requested");
$data = $self->get_data;

$self = Perl5::Bisect::Runner->new( { verbose => 'true' } );
isa_ok($self, $class);
ok($self->{verbose}, "Verbose output requested");
$data = $self->get_data;

#note("set_runner_defaults() and sequelae");
#
#$self->set_runner_defaults();
#$data = $self->get_data;
#
#=pod
#
#We can test whether set_runner_defaults() actually set defaults as expected
#via these 5 methods:
#
#    $self->get_targets();
#    $self->get_options();
#    $self->get_run_with_our_perl();
#    $self->get_defines();
#    $self->get_paths();
#
#=cut
#
## get_targets
#
#my $targets = $self->get_targets();
#is(ref $targets, 'ARRAY', "get_targets() returned array ref");
#my %targets_seen = map { $_ => 1 } @{$targets};
## We'll test for the 3 targets which we have so far encountered in our test
## suite.
#my @targets_expected = qw( miniperl perl test_prep );
#for my $t (@targets_expected) {
#    ok($targets_seen{$t}, "'$t' is a valid target");
#}
#
## get_options
#
#my $options = $self->get_options();
#is(ref $options, 'HASH', "get_options() returned hash ref");
#my %options_seen = map { $_ => 1 } keys %{$options};
## We'll test for 2 options set by default.
#my @options_expected = ( 'expect-pass', 'clean' );
#for my $o (@options_expected) {
#    ok($options_seen{$o}, "'$o' is a valid option");
#}
#
## get_run_with_our_perl
#
#my $run_with_our_perl = $self->get_run_with_our_perl();
#is(ref $run_with_our_perl, 'Regexp',
#    "get_run_with_our_perl() returned compiled regular expression");
#
## get_defines
#
#my $defines = $self->get_defines();
#is(ref $defines, 'HASH', "get_defines() returned hash ref");
#my %defines_seen = map { $_ => 1 } keys %{$defines};
#
## We'll test for 3 defines set by default, plus one more on Linux
## (However, these defines may may later get different assignments).
#
#my @defines_expected = qw( usedevel optimize ld );
#push @defines_expected, 'libpth' if $^O eq 'linux';
#
#for my $d (@defines_expected) {
#    ok($defines_seen{$d}, "'$d' is a valid define");
#}
#
## get_paths
#
#my $paths = $self->get_paths();
#is(ref $paths, 'ARRAY', "get_paths() returned array ref");

done_testing();

