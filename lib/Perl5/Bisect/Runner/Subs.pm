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

1;

