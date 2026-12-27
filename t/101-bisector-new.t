# t/101-bisector-new.t
use 5.14.0;
use warnings;
use Perl5::Bisect;
use Cwd;
use File::Spec;
use File::Path qw(make_path remove_tree);
use File::Temp qw(tempdir tempfile);
use File::Touch 0.12;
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
    ok(-x $bisector, "bisector is executable");
    my $brunner  = File::Spec->catfile('.', 'bin', 'bisect-runner.pl');
    ok(-f $brunner, "brunner located");
    ok(-x $brunner, "brunner is executable");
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
    note('--module --with-module');

    my $startdir = cwd();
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

    ok($self->move_to_perl_checkout(), "Able to chdir to Perl checkout");
    ok(chdir $startdir, "Able to chdir back to starting point");
}

{
    note('--module --with-module but lacking args');

    my $startdir = cwd();
    my $module;
    my $with_module;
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
    ok(! scalar @{$current_argv},
        "No values defined for --module or --with-module; hence nothing added to \@ARGV");
}

{
    note('--module --with-module but one lacking args');

    my $startdir = cwd();
    my $module;
    my $with_module = 'Foo::Bar';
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
    is($seen_argv->{'--with-module'}, $with_module,
        "with-module found as $with_module");
}

{
    note('--module --cpan-config-dir');

    my $cpan_config_dir = tempdir(CLEANUP => 1);
    my $cpan_subdir = File::Spec->catdir($cpan_config_dir, 'CPAN');
    my @created = make_path($cpan_subdir, { mode => 0711 });
    is(@created, 1, "1 directory created for testing");
    my $cpan_config_file = File::Spec->catfile($cpan_subdir, 'MyConfig.pm');
    touch $cpan_config_file;
    ok(-f $cpan_config_file, "Created $cpan_config_file");
    my $cnt = chmod 0711, $cpan_config_file;
    is($cnt, 1, "1 file made executable");

    my $module = 'Text::Beautify';
    local @ARGV = (
        "--module"          => $module,
        "--cpan-config-dir" => $cpan_config_dir,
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
    is($seen_argv->{'--cpan-config-dir'}, $cpan_config_dir,
        "cpan-config-dir found as $cpan_config_dir");
}

{
    note('--module --cpan-config-dir, file does not exist');

    my $cpan_config_dir = tempdir(CLEANUP => 1);
    my $cpan_subdir = File::Spec->catdir($cpan_config_dir, 'CPAN');
    my @created = make_path($cpan_subdir, { mode => 0711 });
    is(@created, 1, "1 directory created for testing");
    my $cpan_config_file = File::Spec->catfile($cpan_subdir, 'MyConfig.pm');
    ok(! -e $cpan_config_file, "$cpan_config_file does not exist");

    my $module = 'Text::Beautify';
    local @ARGV = (
        "--module"          => $module,
        "--cpan-config-dir" => $cpan_config_dir,
    );
    my $class = 'Perl5::Bisect';
    eval {
        my $self  = $class->new();
        like($@, qr/--cpan-config-dir: $cpan_config_file does not exist/,
            "new() died due to non-existent CPAN config file");
    };
}

##### HELPER SUBROUTINES #####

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

