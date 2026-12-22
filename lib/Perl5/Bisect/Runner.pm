package Perl5::Bisect::Runner;
use 5.14.0;
use warnings;
our $VERSION = "0.01";
use Carp;
use Cwd;
use File::Spec;
use Getopt::Long qw(:config bundling no_auto_abbrev);
use Perl5::Bisect::Auxiliary qw(
    check_shebang
    die_255
    skip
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

sub get_verbose {
    my $self = shift;
    return $self->{verbose} || '';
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

Perl5::Bisect::Runner object.

=item * Comment

5 accessor methods become available once C<set_runner_defaults()> has run:

    C<get_targets()>
    C<get_options()>
    C<get_run_with_our_perl()>
    C<get_defines()>
    C<get_paths()>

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


=head2 C<get_targets()>

=over 4

=item * Purpose

Provides access to a list of (mostly) F<make> targets with which the runner
can build various flavors of F<perl>.

=item * Arguments

None.

=item * Return Value

Array reference.

=item * Comment

=back

=cut

sub get_targets {
    my $self = shift;
    if (! defined $self->{targets}) {
        carp "Value of 'targets' not yet determined; have you run set_runner_defaults()?";
    }
    else {
        return [ @{$self->{targets}} ];
    }
}

=head2 C<get_options()>

=over 4

=item * Purpose

Provide access to the current values of the options requested on the
command-line and then further processed by C<set_runner_defaults()>.

=item * Arguments

None.

=item * Return Value

Hash reference.

=item * Comment

=back

=cut

sub get_options {
    my $self = shift;
    if (! defined $self->{options}) {
        carp "Value of 'options' not yet determined; have you run set_runner_defaults()?";
    }
    else {
        return { %{$self->{options}} };
    }
}

=head2 C<get_run_with_our_perl()>

=over 4

=item * Purpose

Access the pattern against which we test the shebang line found in files which
Perl5::Bisect is processing.

We accept C<#!./miniperl> and C<#!./perl>.

We do not accept <#!miniperl> and <#!perl> as their intent is ambiguous.

=item * Arguments

None.

=item * Return Value

Compiled regular expression upon success; Perl-false value otherwise.

=item * Comment

=back

=cut

sub get_run_with_our_perl {
    my $self = shift;
    if (! defined $self->{run_with_our_perl}) {
        carp "Value of 'run_with_our_perl' not yet determined; have you run set_runner_defaults()?";
    }
    else {
        return $self->{run_with_our_perl};
    }
}

=head2 C<get_defines()>

=over 4

=item * Purpose

Provide access to a list of key-value pairs which will be provided to
F<./Configure> as it builds F<perl> on each commit visited during bisection.

=item * Arguments

None.

=item * Return Value

Hash reference.

=item * Comment

=back

=cut

sub get_defines {
    my $self = shift;
    if (! defined $self->{defines}) {
        carp "Value of 'defines' not yet determined; have you run set_runner_defaults()?";
    }
    else {
        return { %{$self->{defines}} };
    }
}

=head2 C<get_paths()>

=over 4

=item * Purpose

Provide access to an C<@INC>-like list of paths which Perl5::Bisect will use
internally.

=item * Arguments

None.

=item * Return Value

Array reference.

=item * Comment

=back

=cut

sub get_paths {
    my $self = shift;
    if (! defined $self->{paths}) {
        carp "Value of 'paths' not yet determined; have you run set_runner_defaults()?";
    }
    else {
        return [ @{$self->{paths}} ];
    }
}

=head2 C<process_options_and_set_argv()>

=over 4

=item * Purpose

Process the switches and arguments on the command-line (C<@ARGV>) each time
the bisector invokes the runner.  Does some initial validation of that data
and may re-write C<@ARGV>.

=item * Arguments

    $self->process_options_and_set_argv();

None needed.  Works from data already present within the Perl5::Bisect::Runner
object and the current list of command-line arguments and switches.

=item * Return Value

Perl5::Bisect::Runner object (now holding more data).

=item * Comment

The runner's processing of the current state of the command-line is (under the
current structure) entirely distinct from that of the bisector.  Moreover, the
results of that processing are different each time the bisector invokes the
runner.

=back

=cut

sub process_options_and_set_argv {
    my $self = shift;
    my $options = $self->get_options();
    my $defines = $self->get_defines();
    my $verbose = $self->get_verbose();

    my $rv = GetOptions(
        $options,
        'target=s', 'make=s', 'jobs|j=i', 'crash', 'expect-pass=i',
        'expect-fail' => sub { $options->{'expect-pass'} = 0; },
        'clean!', 'one-liner|e=s@', 'c', 'l', 'w', 'match=s',
        'no-match=s' => sub {
            $options->{match} = $_[1];
            $options->{'expect-pass'} = 0;
        },
        'force-manifest', 'force-regen', 'setpgrp!', 'timeout=i',
        'test-build', 'validate',
        'all-fixups', 'early-fixup=s@', 'late-fixup=s@', 'valgrind',
        'check-args', 'check-shebang!', 'usage|help|?', 'gold=s',
        'module=s', 'with-module=s', 'cpan-config-dir=s',
        'test-module=s', 'no-module-tests',
        'A=s@',
        'D=s@' => sub {
            my (undef, $val) = @_;
            if ($val =~ /\A([^=]+)=(.*)/s) {
                $defines->{$1} = length $2 ? $2 : "\0";
            }
            else {
                $defines->{$val} = '';
            }
        },
        'U=s@' => sub {
            $defines->{$_[1]} = undef;
        },
    );
    exit 255 unless $rv;

    my $target = $options->{target};
    say "ZZZ0: <", (defined $target ? $target : 'not defined'), ">" if $verbose;
    my $match  = $options->{match};

    # El Capitan (OS X 10.11) (and later) strip DYLD_LIBRARY_PATH
    # from the environment of /bin/sh
    # https://developer.apple.com/library/archive/documentation/Security/Conceptual/System_Integrity_Protection_Guide/RuntimeProtections/RuntimeProtections.html
    #
    # (They *could* have chosen instead to ignore it and pass it through. It would
    # have the same direct effect, but maybe needing more coding. I suspect the
    # choice to strip it was deliberate, as it will also eliminate a bunch more
    # attack vectors, because it prevents you sneaking an override "into" something
    # else you convince the user to run.)

    my $aggressive_apple_security = "";
    if ($^O eq 'darwin') {
        require Cwd;
        my $cwd = quotemeta Cwd::getcwd();
        $aggressive_apple_security = "DYLD_LIBRARY_PATH=$cwd ";
    }

    # If, having built a perl in a git checkout, we were to run:
    #
    #     $ sh -c "cd t && ./perl TEST base/*.t"
    #     t/base/cond ........ ok
    #     t/base/if .......... ok
    #     t/base/lex ......... ok
    #     t/base/num ......... ok
    #     t/base/pat ......... ok
    #     t/base/rs .......... ok
    #     t/base/term ........ ok
    #     t/base/translate ... ok
    #     t/base/while ....... ok
    #     All tests successful.
    #     Elapsed: 0 sec
    #     u=0.01  s=0.00  cu=0.00  cs=0.01  scripts=9  tests=502
    #
    # This is a simple test of whether perl, at a given commit, tag or release, has
    # been built or not.

    if ($options->{validate} && !@ARGV) {
        @ARGV = ('sh', '-c', "cd t && $aggressive_apple_security./perl TEST base/*.t");
        say 'QQQ: @ARGV if \'validate\' requested: ', join(' ' => @ARGV)
            if $verbose;
    }

    if ($options->{usage}) {
        usage(
            "Called --usage switch on command-line",
            0
        );
    }

    # This needs to be done before the next arguments check, as it's populating
    # @ARGV
    if (defined $target) {
        if ($target =~ /\.t\z/) {
            say "ZZZ1: <$target>" if $verbose;
            # t/TEST doesn't have a reliable way to run the test script under valgrind
            # The $ENV{VALGRIND} code was only added after v5.8.0, and is more
            # geared to logging than to exiting on failure if errors are found.
            # I guess one could fudge things by replacing the symlink t/perl with a
            # wrapper script which invokes valgrind, but leave doing that until
            # someone needs it. (If that's you, then patches welcome.)
            foreach (qw(valgrind match validate test-build one-liner)) {
                die_255("$0: Test-case targets can't be run with --$_")
                    if $options->{$_};
            }
            die_255("$0: Test-case targets can't be combined with an explicit test")
                if @ARGV;

            # Needing this unless is a smell suggesting that this implementation of
            # test-case targets is not really in the right place.
            unless ($options->{'check-args'}) {
                # The top level sanity tests refuse to start or end a test run at a
                # revision which skips, hence this test ensures reasonable sanity at
                # automatically picking a suitable start point for both normal operation
                # and --expect-fail
                skip("Test case $target is not a readable file")
                    unless -f $target && -r _;
            }

            # t/TEST runs from and takes pathnames relative to t/, so need to strip
            # out a leading t, or add ../ otherwise
            unless ($target =~ s!\At/!!) {
                $target = "../$target";
            }
            if ($verbose) {
                say "ZZZ2: <$target>";
                my $thisperl =
                    File::Spec->catfile(cwd(), 't', "${aggressive_apple_security}.", 'perl');
                say "NNN: <", (-f $thisperl)
                    ? "Found perl in t"
                    : "Did NOT find perl in t", ">\n";
            }
            # AFAICT this is the last place in the runner where we assign to @ARGV
            @ARGV = ('sh', '-c', "cd t && $aggressive_apple_security./perl TEST " . quotemeta $target);
            say "ZZZ3: <", join '|' => @ARGV, ">" if $verbose;

            # Note that while up until now '$target' has been holding what was
            # provided to the '--target' option on the command-line -- which,
            # inside this block, means it was somthing like
            # 't/porting/readme.t' -- we've now shoved that value back out to
            # @ARGV and wish to have 'target' be a more traditional Perl 5
            # 'make' target.

            $self->set_permanent_target('test_prep');
            say "ZZZ4: <", $self->get_current_target(), ">"
                if $verbose;
        }
        else {

            # A value was provided for the '--target' option but that is not
            # the name of a test file -- which means it's something like
            # 'minitest'.  To use it in later method calls, we want to purge
            # it of its "optional" overtones and store it in a place in the
            # object from which it can later be accessed by
            # $self->get_current_target().

            $self->set_permanent_target($target);
            say "ZZZ5: <", $self->get_current_target(), ">"
                if $verbose;
        }
    }
    my %newdata = (
        argv                        => [ @ARGV ],
        defines                     => $defines,
        options                     => $options,
        match                       => $match,
        aggressive_apple_security   => $aggressive_apple_security,
    );
    for my $el (keys %newdata) {
        ${$self}{$el} = $newdata{$el};
    }

    return $self;
}

sub get_current_argv {
    my $self = shift;
    return [ @ARGV ];
}

=head2 C<check_options()>

=over 4

=item * Purpose

Further verification of options passed to the runner.

=item * Arguments

    my $return_value = check_options({
        argv        => [ @ARGV ],
        match       => $match,
        options     => \%options,
        run_with_our_perl   => $run_with_our_perl,
    });

Reference to a hash with 4 elements:

        argv                array reference
        match               scalar
        options             hash reference
        run_with_our_perl   compiled regular expression

=item * Return Value

Exits with an exit value of C<255> if a problem is found, usually printing a
usage statement as well.

Returns true value if all goes well.

=item * Comment

=back

=cut

sub check_options {
    my $self = shift;
    my $options = $self->get_options();
    my $current_argv = $self->get_current_argv();
    my $match = $self->{match};

    unless (@{$current_argv} || $match || $options->{'test-build'}
            || defined $options->{'one-liner'} || defined $options->{module}
            || defined $options->{'test-module'}
    ) {
        usage(
            "none of no \@ARGV, test-build, defined one-line, module, etc.",
            255,
        );
    }

    if (!$options->{'one-liner'} && ($options->{l} || $options->{w})) {
       usage(
           "Supplied --l or --w without -e clause or --one-liner",
           255,
       );
    }

    if ($options->{'no-module-tests'} && $options->{module}) {
        usage(
            "--module and --no-module-tests are mutually exclusive.",
            255,
        );
    }

    if ($options->{'no-module-tests'} && $options->{'test-module'}) {
        usage(
            "--test-module and --no-module-tests are mutually exclusive.",
            255,
        );
    }

    if ($options->{module} && $options->{'test-module'}) {
        usage(
            "--module and --test-module are mutually exclusive.",
            255,
        );
    }

    if ($options->{'check-shebang'} && @{$current_argv} && !$options->{match}) {
        check_shebang($current_argv->[0], $self->get_run_with_our_perl);
    }

    return 1;
}

sub get_option_target {
    my $self = shift;
    return $self->get_options->{target};
}

sub get_current_target {
    my $self = shift;
    return $self->{target};
}

sub set_permanent_target {
    my ($self, $newtarget) = @_;
    $self->{target} = $newtarget;
    return $self;
}

sub get_match {
    my $self = shift;
    return $self->{match};
}

sub get_aggressive_apple_security {
    my $self = shift;
    return $self->{aggressive_apple_security};
}

1;

