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

    # TODO: Capture the verbose output with Capture::Tiny::capture_stdout()
    # and examine against expectations.

    local @ARGV = ('--verbose');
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

{
    my $thisarg = '--help';
    note("'$thisarg' sets 'usage'");

    local @ARGV = ($thisarg);
    my $class = 'Perl5::Bisect';
    my $self  = $class->new();
    isa_ok($self, $class);
    my $original_argv = $self->get_original_argv;
    is(ref $original_argv, 'ARRAY', 'get_original_argv returned array ref');
    ok(scalar @{$original_argv}, 'original_argv has non-zero elements');
    like($self->get('bisector'), qr/bisect\.pl$/, 'bisector stored in object');
    like($self->get('brunner'), qr/bisect-runner\.pl$/, 'bisect runner stored in object');
    ok(! defined $self->get('verbose'), 'verbose output not requested');
    ok($self->get('usage'), "Calling '$thisarg' sets true value for 'usage'"); 
}

{
    my $thisarg = '--usage';
    note("'$thisarg' sets 'usage'");

    local @ARGV = ($thisarg);
    my $class = 'Perl5::Bisect';
    my $self  = $class->new();
    isa_ok($self, $class);
    my $original_argv = $self->get_original_argv;
    is(ref $original_argv, 'ARRAY', 'get_original_argv returned array ref');
    ok(scalar @{$original_argv}, 'original_argv has non-zero elements');
    like($self->get('bisector'), qr/bisect\.pl$/, 'bisector stored in object');
    like($self->get('brunner'), qr/bisect-runner\.pl$/, 'bisect runner stored in object');
    ok(! defined $self->get('verbose'), 'verbose output not requested');
    ok($self->get('usage'), "Calling '$thisarg' sets true value for 'usage'"); 
}

{
    my $thisarg = '--validate';
    note("'$thisarg' sets 'validate'");

    local @ARGV = ($thisarg);
    my $class = 'Perl5::Bisect';
    my $self  = $class->new();
    isa_ok($self, $class);
    my $original_argv = $self->get_original_argv;
    is(ref $original_argv, 'ARRAY', 'get_original_argv returned array ref');
    ok(scalar @{$original_argv}, 'original_argv has non-zero elements');
    like($self->get('bisector'), qr/bisect\.pl$/, 'bisector stored in object');
    like($self->get('brunner'), qr/bisect-runner\.pl$/, 'bisect runner stored in object');
    ok(! defined $self->get('verbose'), 'verbose output not requested');
    ok($self->get('validate'), "Calling '$thisarg' sets true value for 'validate'"); 
}


{
    #my $thisarg = '--validate';
    note();

    my $module = 'LWP::Authen::Wsse';
    my $with_module = 'HTML::Entities,HTML::HeadParser';
    local @ARGV = (
        "--module"  =>      $module,
        "--with-module" =>  $with_module,
    );
    my $class = 'Perl5::Bisect';
    my $self  = $class->new();
    isa_ok($self, $class);
    my $original_argv = $self->get_original_argv;
    is(ref $original_argv, 'ARRAY', 'get_original_argv returned array ref');
    ok(scalar @{$original_argv}, 'original_argv has non-zero elements');
    like($self->get('bisector'), qr/bisect\.pl$/, 'bisector stored in object');
    like($self->get('brunner'), qr/bisect-runner\.pl$/, 'bisect runner stored in object');
    ok(! defined $self->get('verbose'), 'verbose output not requested');

    my $current_argv = $self->get_current_argv();
    is(ref $current_argv,'ARRAY', "get_current_argv() returned array ref");
    my $seen_argv = inspect($current_argv);
    is($seen_argv->{'--module'}, $module,
        "module found as $module");
    is($seen_argv->{'--with-module'}, $with_module,
        "with-module found as $with_module");
}

sub inspect {
    my $argv = shift;
    my %seen;

    my @argv = @{$argv};
    LOOP: until (! @argv) {
        my $el = shift @argv;
        my $next = $argv[0] || undef;
        # switch followed by non-switch
        if ($el =~ m/^--/ and defined($next) and $next !~ m/^--/) {
            # it's a key value pair
            $seen{$el} = shift @argv;
        }
        else {
            $seen{$el}++;
        }
        next LOOP;
    }
    return \%seen;
}

done_testing();

__END__

