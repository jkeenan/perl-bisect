package Perl5::Bisect;
use 5.14.0;
use warnings;
our $VERSION = "0.01";
use Carp;
use Cwd;
use File::Spec;
use Getopt::Long qw(:config pass_through no_auto_abbrev);
use Data::Dump qw(dd pp);
use lib ('blib/lib');
use Perl5::Bisect::Auxiliary qw(
);
use Perl5::Bisect::Patching qw(
);
use Perl5::Bisect::Subs qw(
);

=head1 NAME

Perl5::Bisect - Bisection of the Perl core distribution, modularized

=head1 DESCRIPTION

Very little here yet -- only a constructor which encapsulates what were 100+ lines in F<bin/bisector.pl>.

Once we determine how to combine the functionality currently found in
F<bin/bisect.pl> and F<bin/bisect-runner.pl> into a single production program,
this package will hold the top-level subroutines and methods implementing that
functionality.

=head1 METHODS

=head2 c<new()>

=over 4

=item * Purpose

Perl5::Bisect constructor.  Processes command-line switches and all other
arguments provided thereupon.

=item * Environmental Variables

F<git>.  F<git> checkout of Perl 5 core distribution.

There must be an environmental variable C<SECONDARY_CHECKOUT_DIR> defined
whose value is the absolute path of the directory holding the F<git> checkout
we will use during bisection.

=item * Arguments

None.  This function gets all its arguments by processing the command-line.

=item * Return Value

Perl5::Bisect object.

=item * Comment

In F<bin/bisect.pl> we will immediately assign the elements within this object
to variables and proceed from there.  As this module evolves, we will work
directly with elements within the object.

=back

=cut

sub new {
    my $class = shift;
    my @original_argv = @ARGV;

    # We start by making sure we have a checkout of a (Perl 5) git repository in
    # an envvar SECONDARY_CHECKOUT_DIR.  We make sure that we can move to the
    # repository directory and prepare it for operations.

    my $cwd = cwd();

    my $checkout_dir = $ENV{SECONDARY_CHECKOUT_DIR};
    die "Unable to locate checkout of Perl 5" unless (
        -d $checkout_dir &&
        -d "$checkout_dir/.git"
    );
    chdir $checkout_dir or die "Unable to change to $checkout_dir: $!";
    system(qq|git clean -dfxq|)
        and die "Unable to do git-clean on $checkout_dir:$!";

    # We return to our starting point.

    chdir $cwd or die "Unable to change back to $cwd: $!";

    my $bisector = "$cwd/bin/bisect.pl";
    my $brunner = "$cwd/bin/bisect-runner.pl";
    die "Can't find bisect runner $brunner" unless -f $brunner;

    my ($start, $end, $validate, $usage, $jobs, $make, $gold,
        $module, $with_module, $verbose);

    my $need_cpan_config;
    my $cpan_config_dir;

    my $bad = !GetOptions(
        'start=s'               => \$start,
        'end=s'                 => \$end,
        'jobs|j=i'              => \$jobs,
        'make=s'                => \$make,
        'gold=s'                => \$gold,
        validate                => \$validate,
        'usage|help|?'          => \$usage,
        'module=s'              => \$module,
        'with-module=s'         => \$with_module,
        'cpan-config-dir=s'     => \$cpan_config_dir,
        'verbose|v'             => \$verbose,
    );

    unshift @ARGV, '--help' if $bad || $usage;
    unshift @ARGV, '--validate' if $validate;

    if ($module || $with_module) {
        unshift @ARGV, '--module', $module if defined $module;
        unshift @ARGV, '--with-module', $with_module if defined $with_module;

        if ($cpan_config_dir) {
            my $c = File::Spec->catfile($cpan_config_dir, 'CPAN', 'MyConfig.pm');
            die "--cpan-config-dir: $c does not exist\n" unless -e $c;

            unshift @ARGV, '--cpan-config-dir', $cpan_config_dir;
        }
        else {
          $need_cpan_config = 1;
        }
    }

    # In the balance of this program there are 7 possible system calls to
    # bisect-runner.pl.  When bisecting a BBC, for example, only #1, #2, #4, #5
    # and #7 are actually invoked -- but, ultimately, we have to be able to
    # functionally test each of them.

    # My hypothesis is that they are differentiated (apart from their different
    # functional objectives) by the state of @ARGV and of %options at the point
    # where each is invoked.

    # Note further that bisect-runner.pl has its own call to GetOptions() to
    # process the then-current state of the command-line.

    if ($verbose) {
        say "bisect.pl:        $bisector";
        say "bisect-runner.pl: $brunner";
    }

    # Note that we're calling the bisect-runner here with 2 command-line switches
    # that are NOT listed in this program's invocation of GetOptions() (above) but
    # ARE processed by the runner's invocation of GetOptions().

    if ($verbose) {
        say 'RUNNER INVOCATION #1';
        say 'AAA: @ARGV before first possible invocation of bisect-runner.pl: ', join(' ' => @ARGV);
    }

    my %data = (
        original_argv       => [ @original_argv ],
        argv                => [ @ARGV ],
        bad                 => $bad,
        bisector            => $bisector,
        brunner             => $brunner,
        checkout_dir        => $checkout_dir,
        end                 => $end,
        gold                => $gold,
        jobs                => $jobs,
        make                => $make,
        need_cpan_config    => $need_cpan_config,
        start               => $start,
        usage               => $usage,
        validate            => $validate,
        verbose             => $verbose,
    );
    my $self = bless \%data, $class;
    return $self;
}

=head2 C<move_to_perl_checkout()>

=over 4

=item * Purpose

Our caller program (I<e.g.,> F<bin/bisect.pl>) typically starts life somewhere
other than a F<git> checkout of the Perl 5 repository.  Once it has gathered
enough data to create a Perl5::Bisect object, however, it needs to move to
that checkout directory.

=item * Arguments

    $self->move_to_perl_checkout();

None.

=item * Return Value

Perl-true value upon success; dies if unable to C<chdir> to the directory
holding the Perl 5 repository checkout.

=back

=cut

sub move_to_perl_checkout {
    my $self = shift;
    my $checkout_dir = $self->get('checkout_dir');
    chdir $checkout_dir or die "Unable to change to $checkout_dir: $!";
    return 1;
}

=head2 C<get_original_argv()>

=over 4

=item * Purpose

Permit user to always be able to look up the switches and arguments originally
passed to the caller, regardless of how C<@ARGV> or command-line options were
subsequently modified.

=item * Arguments

    my $original_argv = $self->get_original_argv()>;

None.

=item * Return Value

Array reference.

=item * Comment

Compare with C<get_current_argv()>.

=back

=cut

sub get_original_argv {
    my $self = shift;
    return $self->{original_argv};
}

=head2 C<get_current_argv()>

=over 4

=item * Purpose

Provide the user with a snapshot of the contents of C<@ARGV> at the current
time.

=item * Arguments

    my $current_argv = $self->get_current_argv();

None.

=item * Return Value

Array reference.

=item * Comment

Compare with C<get_original_argv()>.

=back

=cut

sub get_current_argv {
    my $self = shift;
    return [ @ARGV ];
}

=head2 C<get()>

=over 4

=item * Purpose

=item * Arguments

    my $scalar = $self->get('<some_property>');

Single string: name of property expected to be found in the Perl5::Bisect
object.

=item * Return Value

A scalar which could hold a string, a number, a reference, a compiled regular
expression, etc.

Returns an undefined value if no such property could be located.

=back

=cut

sub get {
    my $self = shift;
    my $attribute = shift;
    croak "Must supply Perl5::Bisect::get() with attribute to be fetched"
        unless length($attribute);
    return $self->{$attribute} // undef;
}

=head2 C<set()>

=over 4

=item * Purpose

Set or update a value within the Perl5::Bisect object.

=item * Arguments

   $self->set('<some_property>', '<new_value>');

List of two strings:  the property to be set or updated, and the new value to
be assigned.

=item * Return Value

Returns the update Perl5::Bisect object.

=back

=cut

sub set {
    my ($self, $attribute, $newvalue) = @_;
    croak "Must supply Perl5::Bisect::set() with attribute to be set or reset"
        unless length($attribute);
    croak "Must supply Perl5::Bisect::set() with value to be set or reset"
        unless defined $newvalue;
    $self->{$attribute} = $newvalue;
    return $self;
}

1;

