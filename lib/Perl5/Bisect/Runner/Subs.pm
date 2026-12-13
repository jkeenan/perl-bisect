package Perl5::Bisect::Runner::Subs;
use 5.14.0;
use warnings;
use Cwd;
use File::Temp qw(tempdir);
our ( $VERSION, @ISA, @EXPORT_OK );
$VERSION = "0.01";
require Exporter;
@ISA         = qw(Exporter);
@EXPORT_OK = ( qw|
    check_options
    prepare_one_build
|);
use Perl5::Bisect::Auxiliary qw(
    check_shebang
    die_255
    usage
);

=head1 NAME

Perl5::Bisect::Runner::Subs - top level subroutines for bin/bisect-runner.pl

=head1 DESCRIPTION

This package holds subroutines previously defined in Perl5::Bisect::Runner and invoked in F<bin/bisect-runner.pl> which have not yet been converted into method calls in an object-oriented overhaul of Perl5::Bisect::Runner.

=head1 SUBROUTINES

=head2 C<prepare_one_build()>

=over 4

=item * Purpose

=item * Arguments

=item * Return Value

=item * Comment

=back

=cut

sub prepare_one_build {
    my ($defines, $options) = @_;

    my @ARGS = '-dEs';
    foreach my $key (sort keys %{$defines}) {
        my $val = $defines->{$key};
        if (ref $val) {
            push @ARGS, "-D$key=@$val";
        }
        elsif (!defined $val) {
            push @ARGS, "-U$key";
        }
        elsif (!length $val) {
            push @ARGS, "-D$key";
        }
        else {
            $val = "" if $val eq "\0";
            push @ARGS, "-D$key=$val";
        }
    }
    push @ARGS, map {"-A$_"} @{$options->{A}};

    my $prefix;

    # Testing a module? We need to install perl/cpan modules to a temp dir
    if ($options->{module} || $options->{'with-module'} || $options->{'test-module'}) {
      $prefix = tempdir(CLEANUP => 1);
      push @ARGS, "-Dprefix=$prefix";
      push @ARGS, "-Uversiononly", "-Dinstallusrbinperl=n";
    }
    return (\@ARGS, $prefix);
}

=pod

Needs: @ARGV, $match, \%options, $run_with_our_perl,


=cut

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
    my $data = shift;

    unless (@{$data->{argv}} || $data->{match} || $data->{options}->{'test-build'}
            || defined $data->{options}->{'one-liner'} || defined $data->{options}->{module}
            || defined $data->{options}->{'test-module'}
    ) {
        usage(
            "none of no \@ARGV, test-build, defined one-line, module, etc.",
            255,
        );
    }

    if (!$data->{options}->{'one-liner'} && ($data->{options}->{l} || $data->{options}->{w})) {
       usage(
           "Supplied --l or --w without -e clause or --one-liner",
           255,
       );
    }

    if ($data->{options}->{'no-module-tests'} && $data->{options}->{module}) {
        usage(
            "--module and --no-module-tests are mutually exclusive.",
            255,
        );
    }

    if ($data->{options}->{'no-module-tests'} && $data->{options}->{'test-module'}) {
        usage(
            "--test-module and --no-module-tests are mutually exclusive.",
            255,
        );
    }

    if ($data->{options}->{module} && $data->{options}->{'test-module'}) {
        usage(
            "--module and --test-module are mutually exclusive.",
            255,
        );
    }

    if ($data->{options}->{'check-shebang'} && @{$data->{argv}} && !$data->{options}->{match}) {
        check_shebang(${$data->{argv}}[0], $data->{run_with_our_perl});
    }

    return 1;
}

1;

