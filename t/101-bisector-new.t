# t/101-bisector-new.t
use 5.14.0;
use warnings;
use Perl5::Bisect;
use Cwd;
use File::Spec;
use Test::More;
use Data::Dump qw(dd pp);

=pod

Methods to be tested:

sub new
sub move_to_perl_checkout
sub get_original_argv
sub get_current_argv
sub get
sub set

=cut

{
    note("sanity checking");
    ok(-d $ENV{SECONDARY_CHECKOUT_DIR}, "Located SECONDARY_CHECKOUT_DIR");
    my $checkout_dir = $ENV{SECONDARY_CHECKOUT_DIR};
    my $git_dir = File::Spec->catdir($checkout_dir, '.git');
    ok(-d $git_dir, "Located its .git dir");

    my $bisector = File::Spec->catfile('.', 'bin', 'bisect.pl');
    ok(-f $bisector, "bisector located");
    ok(-e $bisector, "bisector is executable");
    my $brunner  = File::Spec->catfile('.', 'bin', 'bisect-runner.pl');
    ok(-f $brunner, "brunner located");
    ok(-e $brunner, "brunner is executable");
}

{
    note("bare constructor; no args supplied");

    my $class = 'Perl5::Bisect';
    my $self  = $class->new();
    isa_ok($self, $class);
    my $original_argv = $self->get_original_argv;
    is(ref $original_argv, 'ARRAY', 'get_original_argv returned array ref');
    ok(! scalar @{$original_argv}, 'Nothing found in original argv, as expected');
    like($self->get('bisector'), qr/bisect\.pl$/, 'bisector stored in object');
    like($self->get('brunner'), qr/bisect-runner\.pl$/, 'bisect runner stored in object');
    ok(! defined $self->get('verbose'), 'verbose output not requested');
}

{
    note("--verbose");

    local @ARGV = '--verbose';
    my $class = 'Perl5::Bisect';
    my $self  = $class->new();
    isa_ok($self, $class);
    my $original_argv = $self->get_original_argv;
    is(ref $original_argv, 'ARRAY', 'get_original_argv returned array ref');
    ok(scalar @{$original_argv}, 'original_argv has non-zero elements');
    like($self->get('bisector'), qr/bisect\.pl$/, 'bisector stored in object');
    like($self->get('brunner'), qr/bisect-runner\.pl$/, 'bisect runner stored in object');
    ok(defined $self->get('verbose'), 'verbose output requested');
}

done_testing();

__END__

