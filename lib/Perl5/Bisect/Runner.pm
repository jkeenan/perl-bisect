package Perl5::Bisect::Runner;
use 5.14.0;
use warnings;
use Carp;
use Cwd;
our $VERSION = "0.01";
use Perl5::Bisect::Auxiliary qw(
    check_shebang
    die_255
    usage
);

=head1 NAME

Perl5::Bisect::Runner - top level methods for bin/bisect-runner.pl

=head1 METHODS

=head2 C<new()>

=over 4

=item * Purpose

Perl5::Bisect::Runner constructor.

=item * Arguments

Currently takes only one optional argument: a reference to a hash with one
key-value pair, C<verbose>, whose value should be set to a Perl-true value if
verbose output is desired.

    my $self = Perl5::Bisect::Runner->new( { verbose => 1 } );

If that hash-reference is not provided, then C<verbose> will default to a
Perl-false value.

=item * Return Value

Perl5::Bisect::Runner object.

=item * Comment

Interface likely to change.  Most of the work will be done by subsequent methods.

=back

=cut

sub new {
    my $class = shift;
    croak "new() takes only 0 or 1 argument"
        if scalar(@_) > 1;
    my $data = {};
    my $arg = shift;
    if (defined $arg) {
        croak "Argument to new() must be hash reference"
            unless ref($arg) eq 'HASH';
        croak "Hash reference passed to new() must contain only one element"
            unless scalar keys %{$arg} == 1;
        croak "Hash reference passed to new() must contain 'verbose' element"
            unless exists $arg->{verbose};
        $data->{verbose} = $arg->{verbose};
    }
    else {
        $data->{verbose} = '';
    }
    return bless $data, $class;
}

=head2 C<get_data()>

=over 4

=item * Purpose

Accessor to the data in the Perl5::Bisect::Runner object.

=item * Arguments

    my $data = $self->get_data();

None.

=item * Return Value

Hash reference.

=item * Comment

Yeah, it's crude and doesn't hide anything.

=back

=cut

sub get_data {
    my $self = shift;
    return { %{$self} };
}

=head2 C<set_runner_defaults()>

=over 4

=item * Purpose

Handle what is needed before we call C<Getopt::Long::GetOptions()> to process
arguments passed from the bisector to the runner's command-line.

=item * Arguments

    $self->set_runner_defaults;

None needed; it's setting default values, in part by reading machine
characteristics.

=item * Return Value

Perl5::Bisect::Runner object:  reference to a hash with these 5 elements:

    targets (array ref)
    options (hash ref)
    run_with_our_perl (compiled regex)
    defines (hash ref)
    paths (array ref)

=item * Comment

=back

=cut

sub set_runner_defaults {
    my $self = shift;

    my @targets =
        qw(none config.sh config.h miniperl lib/Config.pm Fcntl perl test_prep);

    my %options = (
         'expect-pass' => 1,
         clean => 1, # mostly for debugging this
    );

    # We accept #!./miniperl and #!./perl
    # We don't accept #!miniperl and #!perl as their intent is ambiguous
    my $run_with_our_perl = qr{\A\#!(\./(?:mini)?perl)\b};

    my $linux64 = `uname -sm` eq "Linux x86_64\n" ? '64' : '';

    my @paths;

    if ($^O eq 'linux') {
        # This is the search logic for a multi-arch library layout
        # added to linux.sh in commits 40f026236b9959b7 and dcffd848632af2c7.
        my $gcc = -x '/usr/bin/gcc' ? '/usr/bin/gcc' : 'gcc';

        foreach (`$gcc -print-search-dirs`) {
            next unless /^libraries: =(.*)/;
            foreach (split ':', $1) {
                next if m/gcc/;
                next unless -d $_;
                s!/$!!;
                push @paths, $_;
            }
        }
        push @paths, map {$_ . $linux64} qw(/usr/local/lib /lib /usr/lib)
            if $linux64;
    }

    my %defines = (
         usedevel   => '',
         optimize   => '-g',
         ld         => 'cc',
         (@paths ? (libpth => \@paths) : ()),
    );

    # Needed for the 'ignore_versioned_solibs' emulation below.
    push @paths, qw(/usr/local/lib /lib /usr/lib)
        unless $linux64;

    my %newdata = (
        targets             => \@targets,
        options             => \%options,
        run_with_our_perl   => $run_with_our_perl,
        defines             => \%defines,
        paths               => \@paths,
    );
    for my $el (keys %newdata) {
        ${$self}{$el} = $newdata{$el};
    }

    return $self;
}

sub get_targets {
    my $self = shift;
    return [ @{$self->{targets}} ] // [];
}

sub get_options {
    my $self = shift;
    return { %{$self->{options}} } // {};
}

sub get_run_with_our_perl {
    my $self = shift;
    return $self->{run_with_our_perl};
}

sub get_defines {
    my $self = shift;
    return { %{$self->{defines}} } // {};
}

sub get_paths {
    my $self = shift;
    return [ @{$self->{paths}} ] // [];
}

1;

