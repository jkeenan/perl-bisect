package Perl5::Bisect::Auxiliary;
use strict;
use warnings;
use feature 'say';
use File::Temp qw(tempdir);
use Getopt::Long qw(:config bundling no_auto_abbrev);
use Data::Dump qw(dd pp);
our ( $VERSION, @ISA, @EXPORT_OK );
$VERSION = "0.01";
require Exporter;
@ISA         = qw(Exporter);
@EXPORT_OK = ( qw|
    usage
    croak_255
    die_255
    open_or_die
    close_or_die
    system_or_die
    run_with_options
    extract_from_file
    edit_file
    process_hunk
    ud2cd
    placate_patch_prog
    apply_patch
    patch_from_commit
    apply_commit
    revert_commit
    clean
    skip
    check_shebang
    checkout_file
    match_and_exit
    report_and_exit
    run_report_and_exit
    pre_getopts_processing
    prepare_one_build
    getoptions_and_set_argv
|);

=head1 NAME

Perl5::Bisect::Auxiliary - Helper subroutines for Perl5::Bisect

=head1 SUBROUTINES

=head2 C<usage()>

=over 4

=item * Purpose

Usage statement for bin/bisect-runner.pl

=item * Arguments

    usage(
        "Reason for exiting",
        255,
    );

List of two arguments:  the first is a string holding a brief description of
why we are exiting; the second is the desired value with which we C<exit>
(defaults to C<255>).

=item * Return Value

Exits the program with exit value supplied in call.

=item * Comment

Replaces use of F<pod2usage> in Porting/bisect-runner.pl, as that approach
dumps an enormous volume of documentation without indicating at I<which>
invocation we are exiting, which in turn means we get no clue as to I<why> we
are exiting.

=back

=cut

sub usage {
    my ($description, $exitval) = @_;
    die "usage() requires non-zero-length description as first argument"
        unless ($description and length($description));
    $exitval //= 255;
    say STDERR "This is the usage statement for bin/bisect-runner.pl";
    say STDERR "Exiting due to: $description";
    say STDERR "Intended exit value: $exitval";
    exit $exitval;
}

=head2 C<croak_255()>, C<die_255()>

=over 4

=item * Purpose

C<croak_255()> prints a message on C<STDERR>, then cause F<git bisect> to
C<exit> with a value of C<255>.

C<die_255()> is simply a wrapper around C<croak_255()>, but is the way this functionality is coded in F<bin/bisect.pl> and F<bin/bisect-runner.pl>.

=item * Arguments

    croak_255("message");

    die_255("message");

=item * Return Value

TK

=item * Comment

Currently, C<croak_255()> this subroutine is only called from within other
subroutines defined in this package.  C<die_255()> is probably the preferred
way to get the running programs to abort.

=back

=cut

# Ensure we always exit with 255, to cause git bisect to abort.
sub croak_255 {
    my $message = join '', @_;
    if ($message =~ /\n\z/) {
        print STDERR $message;
    } else {
        my (undef, $file, $line) = caller 1;
        print STDERR "@_ at $file line $line\n";
    }
    exit 255;
}

sub die_255 {
    croak_255(@_);
}

sub open_or_die {
    my $file = shift;
    my $mode = @_ ? shift : '<';
    open my $fh, $mode, $file or croak_255("Can't open $file: $!");
    ${*$fh{SCALAR}} = $file;
    return $fh;
}

sub close_or_die {
    my $fh = shift;
    return if close $fh;
    croak_255("Can't close: $!") unless ref $fh eq 'GLOB';
    croak_255("Can't close ${*$fh{SCALAR}}: $!");
}

sub system_or_die {
    my $command = '</dev/null ' . shift;
    system($command) and croak_255("'$command' failed, \$!=$!, \$?=$?");
}

sub run_with_options {
    my $options = shift;
    my $name = $options->{name};
    $name = "@_" unless defined $name;

    my $setgrp = $options->{setpgrp};
    if ($options->{timeout}) {
        # Unless you explicitly disabled it on the commandline, set it:
        $setgrp = 1 unless defined $setgrp;
    }
    my $pid = fork;
    die_255("Can't fork: $!") unless defined $pid;
    if (!$pid) {
        if (exists $options->{stdin}) {
            open STDIN, '<', $options->{stdin}
              or die "Can't open STDIN from $options->{stdin}: $!";
        }
        if ($setgrp) {
            setpgrp 0, 0
                or die "Can't setpgrp 0, 0: $!";
        }
        { exec @_ };
        die_255("Failed to start $name: $!");
    }
    my $start;
    if ($options->{timeout}) {
        require Errno;
        require POSIX;
        die_255("No POSIX::WNOHANG")
            unless &POSIX::WNOHANG;
        $start = time;
        $SIG{ALRM} = sub {
            my $victim = $setgrp ? -$pid : $pid;
            my $delay = 1;
            kill 'TERM', $victim;
            waitpid(-1, &POSIX::WNOHANG);
            while (kill 0, $victim) {
                sleep $delay;
                waitpid(-1, &POSIX::WNOHANG);
                $delay *= 2;
                if ($delay > 8) {
                    if (kill 'KILL', $victim) {
                        print STDERR "$0: Had to kill 'KILL', $victim\n"
                    } elsif (! $!{ESRCH}) {
                        print STDERR "$0: kill 'KILL', $victim failed: $!\n";
                    }
                    last;
                }
            }
            report_and_exit(0, 'No timeout', 'Timeout', "when running $name");
        };
        alarm $options->{timeout};
    }
    waitpid $pid, 0
      or die_255("wait for $name, pid $pid failed: $!");
    alarm 0;
    if ($options->{timeout}) {
        my $elapsed = time - $start;
        if ($elapsed / $options->{timeout} > 0.8) {
            print STDERR "$0: Beware, took $elapsed seconds of $options->{timeout} permitted to run $name\n";
        }
    }
    return $?;
}

sub extract_from_file {
    my ($file, $rx, $default) = @_;
    my $fh = open_or_die($file);
    while (<$fh>) {
        my @got = $_ =~ $rx;
        return wantarray ? @got : $got[0]
            if @got;
    }
    return $default if defined $default;
    return;
}

sub edit_file {
    my ($file, $munger) = @_;
    my $fh = open_or_die($file);
    my $orig = do {
        local $/;
        <$fh>;
    };
    die_255("Can't read $file: $!") unless defined $orig && close $fh;
    my $new = $munger->($orig);
    return if $new eq $orig;
    $fh = open_or_die($file, '>');
    print $fh $new or die_255("Can't print to $file: $!");
    close_or_die($fh);
}

sub process_hunk {
    my ($from_out, $to_out, $has_from, $has_to, $delete, $add) = @_;
    ++$$has_from if $delete;
    ++$$has_to if $add;

    if ($delete && $add) {
        $$from_out .= "! $_\n" foreach @$delete;
        $$to_out .= "! $_\n" foreach @$add;
    } elsif ($delete) {
        $$from_out .= "- $_\n" foreach @$delete;
    } elsif ($add) {
         $$to_out .= "+ $_\n" foreach @$add;
    }
}

=head2 C<ud2cd()>

=over 4

=item * Purpose

When we need to patch an older F<perl> during bisection, we may need to
convert that patch from a unified diff to a context diff.

=item * Arguments

    my $transformed_patch = ud2cd($patch);

String holding the content of a patch.

=item * Return Value

String holding the content of transformed patch.

If there is a problem attempting this transformation, the program will C<die>
with an exit status of C<255> and emit an appropriate exception message.

=item * Comment

As noted by Nicholas Clark in 6fe55cbde in 2011: I< This isn't quite general
purpose, as it can't cope with C<\ No newline at end of file>>.

=back

=cut


sub ud2cd {
    my $diff_in = shift;
    my $diff_out = '';

    # Stuff before the diff
    while ($diff_in =~ s/\A(?!\*\*\* )(?!--- )([^\n]*\n?)//ms && length $1) {
        $diff_out .= $1;
    }

    if (!length $diff_in) {
        die_255("That didn't seem to be a diff");
    }

    if ($diff_in =~ /\A\*\*\* /ms) {
        warn "Seems to be a context diff already\n";
        return $diff_out . $diff_in;
    }

    # Loop for files
 FILE: while (1) {
        if ($diff_in =~ s/\A((?:diff |index )[^\n]+\n)//ms) {
            $diff_out .= $1;
            next;
        }
        if ($diff_in !~ /\A--- /ms) {
            # Stuff after the diff;
            return $diff_out . $diff_in;
        }
        $diff_in =~ s/\A([^\n]+\n?)//ms;
        my $line = $1;
        die_255("Can't parse '$line'") unless $line =~ s/\A--- /*** /ms;
        $diff_out .= $line;
        $diff_in =~ s/\A([^\n]+\n?)//ms;
        $line = $1;
        die_255("Can't parse '$line'") unless $line =~ s/\A\+\+\+ /--- /ms;
        $diff_out .= $line;

        # Loop for hunks
        while (1) {
            next FILE
                unless $diff_in =~ s/\A\@\@ (-([0-9]+),([0-9]+) \+([0-9]+),([0-9]+)) \@\@[^\n]*\n?//;
            my ($hunk, $from_start, $from_count, $to_start, $to_count)
                = ($1, $2, $3, $4, $5);
            my $from_end = $from_start + $from_count - 1;
            my $to_end = $to_start + $to_count - 1;
            my ($from_out, $to_out, $has_from, $has_to, $add, $delete);
            while (length $diff_in && ($from_count || $to_count)) {
                die_255("Confused in $hunk")
                    unless $diff_in =~ s/\A([^\n]*)\n//ms;
                my $line = $1;
                $line = ' ' unless length $line;
                if ($line =~ /^ .*/) {
                    process_hunk(\$from_out, \$to_out, \$has_from, \$has_to,
                                 $delete, $add);
                    undef $delete;
                    undef $add;
                    $from_out .= " $line\n";
                    $to_out .= " $line\n";
                    --$from_count;
                    --$to_count;
                } elsif ($line =~ /^-(.*)/) {
                    push @$delete, $1;
                    --$from_count;
                } elsif ($line =~ /^\+(.*)/) {
                    push @$add, $1;
                    --$to_count;
                } else {
                    die_255("Can't parse '$line' as part of hunk $hunk");
                }
            }
            process_hunk(\$from_out, \$to_out, \$has_from, \$has_to,
                         $delete, $add);
            die_255("No lines in hunk $hunk")
                unless length $from_out || length $to_out;
            die_255("No changes in hunk $hunk")
                unless $has_from || $has_to;
            $diff_out .= "***************\n";
            $diff_out .= "*** $from_start,$from_end ****\n";
            $diff_out .= $from_out if $has_from;
            $diff_out .= "--- $to_start,$to_end ----\n";
            $diff_out .= $to_out if $has_to;
        }
    }
}

=head2 C<placate_patch_prog()>

=over 4

=item * Purpose

During bisection we may need to apply patches to older F<perl>s to get them to
configure and compile.  We need to determine which variant of the F<patch>
program is available on the machine on which we are performing bisection.  On
the basis of that determination, we decide to work with either context diffs
or unified diffs.

=item * Arguments

    my $patch_to_use = placate_patch_prog($patch);

String holding the content of a patch.

=item * Return Value

If we are unable to recognize which version of F<patch> we have available, we
C<die> returning a C<255> exit code.

Otherwise we return the same string we passed to the subroutine as an argument
(in the case of a context diff) or that string transformed into a context diff
(if we started with a unified diff).

=item * Comment

We only need to execute this determination once per bisection run, so we store
the determination internally (via a closure) for use in all patches after the first.

Comment from Nicholas Clark in 6fe55cbde in 2011:

I<AIX supplies a pre-historic patch program, which certainly predates Linux and
is probably older than NT. It can't cope with unified diffs. Meanwhile, it's
hard enough to get git diff to output context diffs, let alone git show, and
nearly all the patches embedded here are unified. So it seems that the path of
least resistance is to convert unified diffs to context diffs.>

=back

=cut

{
    my $use_context;

    sub placate_patch_prog {
        my $patch = shift;

        if (!defined $use_context) {
            my $version = `patch -v 2>&1`;
            die_255("Can't run `patch -v`, \$?=$?, bailing out")
                unless defined $version;
            if ($version =~ /Free Software Foundation/) {
                $use_context = 0;
            } elsif ($version =~ /Header: patch\.c,v.*\blwall\b/) {
                # The system patch is older than Linux, and probably older than
                # Windows NT.
                $use_context = 1;
            } elsif ($version =~ /Header: patch\.c,v.*\babhinav\b/) {
                # Thank you HP. No, we have no idea *which* version this is:
                # $Header: patch.c,v 76.1.1.2.1.3 2001/12/03 12:24:52 abhinav Exp $
                $use_context = 1;
            } else {
                # Don't know.
                $use_context = 0;
            }
        }

        return $use_context ? ud2cd($patch) : $patch;
    }
}

sub apply_patch {
    my ($patch, $what, $files) = @_;
    $what = 'patch' unless defined $what;
    unless (defined $files) {
        # Handle context diffs (*** ---) and unified diffs (+++ ---)
        # and ignore trailing "garbage" after the filenames
        $patch =~ m!^[-*]{3} [ab]/(\S+)[^\n]*\n[-+]{3} [ba]/\1!sm;
        $files = " $1";
    }
    my $patch_to_use = placate_patch_prog($patch);
    open my $fh, '|-', 'patch', '-p1' or die_255("Can't run patch: $!");
    print $fh $patch_to_use;
    return if close $fh;
    print STDERR "Patch is <<'EOPATCH'\n${patch}EOPATCH\n";
    print STDERR "\nConverted to a context diff <<'EOCONTEXT'\n${patch_to_use}EOCONTEXT\n"
        if $patch_to_use ne $patch;
    die_255("Can't $what$files: $?, $!");
}

sub patch_from_commit {
    my ($revert, $commit, @files) = @_;
    my $flags = $revert ? '-R ' : '';
    my $patch = `git show --src-prefix=a/ --dst-prefix=b/ $flags$commit @files`;
    if (!defined $patch) {
        my $thing = $revert ? 'revert commit' : 'commit';
        die_255("Can't get $thing $commit for @files: $?") if @files;
        die_255("Can't get $thing $commit: $?");
    }
    return $patch;
}

sub apply_commit {
    my ($commit, @files) = @_;
    my $patch = patch_from_commit(undef, $commit, @files);
    apply_patch($patch, "patch $commit", @files ? " for @files" : '');
}

sub revert_commit {
    my ($commit, @files) = @_;
    my $patch = patch_from_commit('revert', $commit, @files);
    apply_patch($patch, "revert $commit", @files ? " for @files" : '');
}

sub clean {
    # This subroutine designates the current commit to be skip-ped by git
    # But it will only work in a real git checkout,
    # not in any mock check-out we use during testing.

    # Needed, because files that are build products in this checked out
    # version might be in git in the next desired version.
    system 'git clean -qdxf </dev/null';
    # Needed, because at some revisions the build alters checked out files.
    # (eg pod/perlapi.pod). Also undoes any changes to makedepend.SH
    system 'git reset --hard HEAD </dev/null';
}

sub skip {
    my $reason = shift;
    clean();
    #my ($reason, $options) = @_;
    #clean() if $options->{clean};
    warn "skipping - $reason";
    exit 125;
}

sub check_shebang {
    my ($file, $run_with_our_perl) = @_;
    return unless -e $file;
    my $fh = open_or_die($file);
    my $line = <$fh>;
    return if $line =~ $run_with_our_perl;
    if (!-x $file) {
        die_255("$file is not executable.
system($file, ...) is always going to fail.

Bailing out");
    }
    return unless $line =~ m{\A#!(/\S+/perl\S*)\s};
    die_255("$file will always be run by $1
It won't be tested by the ./perl we build.
If you intended to run it with that perl binary, please change your
test case to

    $1 @ARGV

If you intended to test it with the ./perl we build, please change your
test case to

    ./perl -Ilib @ARGV

[You may also need to add -- before ./perl to prevent that -Ilib as being
parsed as an argument to bisect.pl]

Bailing out");
}

sub checkout_file {
    my $args = shift;
    $args->{commit} ||= $args->{options}{gold} || 'blead';
    system "git show $args->{commit}:$args->{file} > $args->{file} </dev/null"
        and die_255("Could not extract $args->{file} at revision $args->{commit}");
}

sub match_and_exit {
    my ($target, $globs_ref, $match) = @_;
    my $matches = 0;
    my $re = qr/$match/;
    my @files;

    if (@{$globs_ref}) {
        require File::Glob;
        foreach (sort map { File::Glob::bsd_glob($_)} @{$globs_ref}) {
            if (!-f $_ || !-r _) {
                warn "Skipping matching '$_' as it is not a readable file\n";
            } else {
                push @files, $_;
            }
        }
    } else {
        local $/ = "\0";
        @files = defined $target ? `git ls-files -o -z`: `git ls-files -z`;
        chomp @files;
    }

    foreach my $file (@files) {
        my $fh = open_or_die($file);
        while (<$fh>) {
            if ($_ =~ $re) {
                ++$matches;
                if (/[^[:^cntrl:]\h\v]/) { # Matches non-spacing non-C1 controls
                    print "Binary file $file matches\n";
                } else {
                    $_ .= "\n" unless /\n\z/;
                    print "$file: $_";
                }
            }
        }
        close_or_die($fh);
    }
    report_and_exit($matches,
                    $matches == 1 ? '1 match for' : "$matches matches for",
                    'no matches for', $match);
}

# report_and_exit( {
#   good => '',
#   pass => '',
#   fail => '',
#   description => '',
#   options => \%options,
# } );

sub report_and_exit {
    my $args = shift;

    if ($args->{options}{clean}) {
        # Needed, because files that are build products in this checked out
        # version might be in git in the next desired version.
        system 'git clean -qdxf </dev/null';
        # Needed, because at some revisions the build alters checked out files.
        # (eg pod/perlapi.pod). Also undoes any changes to makedepend.SH
        system 'git reset --hard HEAD </dev/null';
    }

    my $got = ($args->{options}{'expect-pass'}
        ? $args->{good} : !$args->{good})
        ? 'good' : 'bad';
    if ($args->{good}) {
        print "$got - $args->{pass} $args->{description}\n";
    }
    else {
        print "$got - $args->{fail} $args->{description}\n";
    }

    exit($got eq 'bad');
}

sub run_report_and_exit {
    my $options = shift;
    my $ret = run_with_options({setprgp => $options->{setpgrp},
                                timeout => $options->{timeout},
                               }, @_);
    print "WWW: \$ret calculated within run_report_and_exit(): $ret\n";
    print "WWW1: crash options requested\n" if $options->{crash};
    $ret &= 0xff if $options->{crash};
    print "XXX: \$ret calculated within run_report_and_exit(): $ret\n";
    report_and_exit( {
        good => !$ret,
        pass => 'zero exit from',
        fail => 'non-zero exit from',
        description => "@_",
        options => $options,
    } );
}

=head2 C<pre_getopts_processing()>

=over 4

=item * Purpose

Handle what's needed before we call C<Getopt::Long::GetOptions()> to process
arguments passed from the bisector to the runner's command-line.

=item * Arguments

    my $data = pre_getopts_processing;

None.

=item * Return Value

Reference to a hash with these 4 elements:

    targets (array ref)
    options (hash ref)
    run_with_our_perl (compiled regex)
    defines (hash ref)
    paths (array ref)

=item * Comment

=back

=cut

sub pre_getopts_processing {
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

    my %data = (
        targets             => \@targets,
        options             => \%options,
        run_with_our_perl   => $run_with_our_perl,
        defines             => \%defines,
        paths               => \@paths,
    );

    return \%data;
}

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

sub getoptions_and_set_argv {
    my ($options, $defines) = @_;

    my $rv = GetOptions(
        #\%options,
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

    #my ($target, $match) = @options{qw(target match)};
    my $target = $options->{target};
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
        say 'QQQ: @ARGV if \'validate\' requested: ', join(' ' => @ARGV);
    }

    if ($options->{usage}) {
        usage(
            "Called --usage switch on command-line",
            0
        );
    }

    # This needs to be done before the next arguments check, as it's populating
    # @ARGV
    if (defined $target && $target =~ /\.t\z/) {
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
        # AFAICT this is the last place in the runner where we assign to @ARGV
        @ARGV = ('sh', '-c', "cd t && $aggressive_apple_security./perl TEST " . quotemeta $target);
        $target = 'test_prep';
    }
    return {
        argv                        => [ @ARGV ],
        defines                     => $defines,
        options                     => $options,
        target                      => $target,
        match                       => $match,
        aggressive_apple_security   => $aggressive_apple_security,
    };
}

1;
