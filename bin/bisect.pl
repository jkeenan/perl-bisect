#!/usr/bin/perl -w
use strict;
$|++;

=for comment

Documentation for this is in bisect-runner.pl

=cut

# The default, auto_abbrev will treat -e as an abbreviation of --end
# Which isn't what we want.
use 5.14.0;
use Getopt::Long qw(:config pass_through no_auto_abbrev);
use File::Spec;
use Cwd;
use Perl5::Bisect;
use Perl5::Bisect::Subs qw( validate );
use Data::Dump qw(dd pp);

my $self = Perl5::Bisect->new();

# The constructor begins life in its current directory, but verifies and
# stores the location of the Perl 5 checkout stored in $SECONDARY_CHECKOUT_DIR.
# After it runs, we move to the Perl checkout ($ENV{SECONDARY_CHECKOUT_DIR}) for the
# balance of this program.

$self->move_to_perl_checkout();

system $^X, $self->get('brunner'), '--check-args', '--check-shebang', @{ $self->get_current_argv } and exit 255;
exit 255 if $self->get('bad');
exit 0 if $self->get('usage');

# How do we account for the possibility that the runner may have modified
# @ARGV between the time we invoked the runner and the present?

my $start_time = time;

if (!defined $self->get('jobs') &&
    !($^O eq 'hpux' && system((defined $self->get('make') ? $self->get('make') : 'make')
                              . ' --version >/dev/null 2>&1'))) {
    # Try to default to (ab)use all the CPUs:
    my $cpus;
    if (open my $fh, '<', '/proc/cpuinfo') {
        while (<$fh>) {
            ++$cpus if /^processor\s+:\s+\d+$/;
        }
    }
    elsif (-x '/sbin/sysctl' || -x '/usr/sbin/sysctl') {
        my $sysctl =  '/sbin/sysctl';
        $sysctl =  "/usr$sysctl" unless -x $sysctl;
        $cpus =  $1 if `$sysctl hw.ncpu` =~ /^hw\.ncpu: (\d+)$/;
    }
    elsif (-x '/usr/bin/getconf') {
        $cpus = $1 if `/usr/bin/getconf _NPROCESSORS_ONLN` =~ /^(\d+)$/;
    }
    $self->set('jobs', defined $cpus ? $cpus + 1 : 2);
}

unshift @ARGV, '--jobs', $self->get('jobs') if defined $self->get('jobs');
unshift @ARGV, '--make', $self->get('make') if defined $self->get('make');

if ($self->get('need_cpan_config')) {
  # Make sure we have a CPAN::MyConfig so if we start at an old
  # revision CPAN doesn't ask for user input to configure itself

  my $cdir = File::Spec->catdir($ENV{HOME},".cpan","CPAN");
  my $cfile = File::Spec->catfile($cdir, "MyConfig.pm");

  unless (-e $cfile) {
    printf <<EOF;
I could not find a CPAN::MyConfig. We need to create one now so that
you can bisect with --module or --with-module. I'll boot up the CPAN
shell for you. Feel free to use defaults or change things as needed.
We recommend using 'manual' over 'local::lib' if it asks.

Type 'quit' when finished.

EOF
    system("$^X -MCPAN -e shell");
  }
}

# We try these in this order for the start revision if none is specified.
my @stable = map {chomp $_; $_} grep {/v5\.[0-9]+[02468]\.0$/} `git tag -l`;
die "git tag -l didn't seem to return any tags for stable releases"
    unless @stable;
unshift @stable, qw(perl-5.005 perl-5.6.0 perl-5.8.0);

{
    my ($dev_C, $ino_C) = stat 'Configure';
    my ($dev_c, $ino_c) = stat 'configure';
    if (defined $dev_C && defined $dev_c
        && $dev_C == $dev_c && $ino_C == $ino_c) {
        print "You seem to be on a case-insensitive file system.\n\n";
    }
    else {
        unshift @stable, qw(perl-5.002 perl-5.003 perl-5.004)
    }
}

unshift @ARGV, '--gold', defined $self->get('gold') ? $self->get('gold') : $stable[-1];

if (!defined $self->get('end')) {
    # If we have a branch blead, use that as the end
    $self->set('end', `git rev-parse --verify --quiet blead`);
    die unless defined $self->get('end');
    if (!length $self->get('end')) {
        # Else use whichever is newer - HEAD, or the most recent stable tag.
        if (`git rev-list -n1 HEAD ^$stable[-1]` eq "") {
            $self->set('end', pop @stable);
        }
        else {
            $self->set('end', 'HEAD');
        }
    }
}

# Canonicalising branches to revisions before moving the checkout permits one
# to use revisions such as 'HEAD' for --start or --end
foreach ($self->get('start'), $self->get('end')) {
    next unless $_;
    $_ = `git rev-parse $_`;
    die unless defined $_;
    chomp;
}

{
    # Check for files in the git-checkout directory which (a) are being
    # tracked but which have been modified or deleted or (b) files which are
    # not yet being tracked.

    my $modified = my @modified = `git ls-files --modified --deleted --others`;

    my ($dev0, $ino0) = stat $self->get('bisector');
    die "Can't stat $self->get('bisector'): $!" unless defined $ino0;
    my ($dev1, $ino1) = stat $self->get('bisector');
    my $inplace = defined $dev1 && $dev0 == $dev1 && $ino0 == $ino1;
    say "BBB0: \$inplace: ", ($inplace ? "true" : "false") if $self->get('verbose');

    if ($modified) {
        my $final = $inplace
            ? "Can't run a bisect using a dirty directory containing $self->get('brunner')"
            : "You can use 'git clean -Xdf' to cleanup the ignored files";

        die "This checkout is not clean, found file(s):\n",
            join("\t","",@modified),
                "$modified modified, untracked, or other file(s)\n",
                "These files may not show in git status as they may be ignored.\n",
                "$final.\n";
    }

    if ($inplace) {
        # We assume that it's safe to copy the runner to the temporary
        # directory and run it from there, because a shared /tmp should be +t
        # and hence others are not be able to delete or rename our file.
        require File::Temp;
        my ($to, $toname) = File::Temp::tempfile();
        die "Can't create tempfile"
            unless $to;
        open my $from, '<', $self->get('brunner')
            or die "Can't open '$self->get('brunner')': $!";
        local $/;
        print {$to} <$from>
            or die "Can't copy from '$self->get('brunner')' to '$toname': $!";
        close $from
            or die "Can't close '$self->get('brunner')': $!";
        close $to
            or die "Can't close '$toname': $!";
        chmod 0500, $toname
            or die "Can't chmod 0500, '$toname': $!";
        $self->set('brunner', $toname);

        # Once again, '--check-args' is a switch for the runner, not for this
        # program itself.

        say 'RUNNER INVOCATION #2' if $self->get('verbose');

        # Note: If I call '--check-args' on the command-line, it will appear
        # twice below.

        say "BBB: ", join ' ' => ($^X, $self->get('brunner'), '--check-args', @{ $self->get_current_argv });;
        system $^X, $self->get('brunner'), '--check-args', @{ $self->get_current_argv }
            and die "Can't run inplace for some reason. :-(";
    }
}
say "CCC: bisect-runner.pl: Now: ", $self->get('brunner')
    if ($self->get('verbose'));

if ($self->get('validate')) {
    require Text::Wrap;
    my $args = {
        start   => $self->get('start'),
        end     => $self->get('end'),
        verbose => $self->get('verbose'),
        brunner => $self->get('brunner'),
        argv    => $self->get_current_argv,
    };
    my @built = map {validate($_, $args)} 'blead', reverse @stable;
    if (@built) {
        print Text::Wrap::wrap("", "", "Successfully validated @built\n");
        exit 0;
    }
    print "Did not validate anything\n";
    exit 1;
}

my $git_version = `git --version`;
if (defined $git_version
    && $git_version =~ /\Agit version (\d+\.\d+\.\d+)(.*)/) {
    $git_version = eval "v$1";
}
else {
    $git_version = v0.0.0;
}

if ($git_version ge v1.6.6) {
    system "git bisect reset HEAD" and die;
}
else {
    system "git bisect reset" and die;
}

# Sanity check the first and last revisions:
say 'DDD: @ARGV before sanity-check of \'end\' revision: ', join(' ' => @{ $self->get_current_argv })
    if $self->get('verbose');
system( 'git', 'checkout', '-q', $self->get('end') ) and die;

say 'RUNNER INVOCATION #4' if $self->get('verbose');
say join(' ' =>  $^X, $self->get('brunner'), @{ $self->get_current_argv }) if $self->get('verbose');
my $ret = system $^X, $self->get('brunner'), @{ $self->get_current_argv };

# This system call to the runner will fail (exit non-zero) if, for example,
# you invoke this program with a command-line switch not listed above (e.g.,
# '--check-args').

die "Runner returned $ret for end revision" unless $ret;
die "Runner returned $ret for end revision, which is a skip"
    if $ret == 125 * 256;

say 'EEE: @ARGV before sanity-check of \'start\' revision: ', join(' ' => @{ $self->get_current_argv })
    if $self->get('verbose');
if (defined $self->get('start')) {
    my $cmd0 = "git checkout -q " . $self->get('start');
    system $cmd0 and die;

    # If you provide a bad value for '--start' (e.g., a tag we haven't yet
    # reached, such as 'v5.98.0') then you'll die here because git will throw
    # an exception like:
    #
    # error: pathspec 'v5.98.0' did not match any file(s) known to git
    #
    # Possible design flaw:  You will already have spent a minute or so
    # running the '--end' revision before you discover your '--start' is bad.

    say 'RUNNER INVOCATION #5' if $self->get('verbose');
    my $ret = system $^X, $self->get('brunner'), @{ $self->get_current_argv };
    die "Runner returned $ret, not 0 for start revision" if $ret;
}
else {
    # You have not provided a value for the '--start' revision, so you must
    # try to find the earliest version for which the test works.
    my @tried;
    foreach my $try (@stable) {
        my $end = $self->get('end');
        if (`git rev-list -n1 $end ^$try^` eq "") {
            print "Skipping $try, as it is more recent than end commit "
                . (substr $self->get('end'), 0, 16) . "\n";
            # As @stable is supposed to be in age order, arguably we should
            # last; here.
            next;
        }
        system "git checkout -q $try" and die;
        say 'RUNNER INVOCATION #6' if $self->get('verbose');
        my $ret = system $^X, $self->get('brunner'), @{ $self->get_current_argv };
        if (!$ret) {
            $self->set('start', $try);
            last;
        }
        push @tried, $try;
    }
    die "Can't find a suitable start revision to default to.\nTried @tried"
        unless defined $self->get('start');
}

# Only now are we ready to turn things over to 'git bisect':
say 'FFF: @ARGV before starting \'git bisect\': ', join(' ' => @{ $self->get_current_argv })
    if $self->get('verbose');

system "git bisect start" and die;
system('git', 'bisect', 'good', $self->get('start')) and die;
system('git', 'bisect', 'bad',  $self->get('end'))   and die;

# And now get git bisect to do the hard work:
say 'RUNNER INVOCATION #7' if $self->get('verbose');
my $cmd = join ' ' => ('git', 'bisect', 'run', $^X, $self->get('brunner'), @{ $self->get_current_argv });
say "GGG: 7th invocation command: <$cmd>" if $self->get('verbose');
system 'git', 'bisect', 'run', $^X, $self->get('brunner'), @{ $self->get_current_argv } and die;

END {
    my $end_time = time;

    printf "That took %d seconds.\n", $end_time - $start_time
        if defined $start_time;
}

=for comment

Documentation for this is in bisect-runner.pl

=cut

# ex: set ts=8 sts=4 sw=4 et:
