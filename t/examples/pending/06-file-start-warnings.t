# t/examples/06-file-start-warnings.t

=pod

=head2 When did a test file start to emit warnings?

=over 4

=item * Problem

When F<dist/Tie-File/t/43_synopsis> was run as part of C<make test>, we
observed warnings not previously seen.  At what commit were those warnings
first emitted?

=item * Solution

We know that when this test file was first committed to blead, no warnings
were observed and there was no output to C<STDERR>.  So that commit becomes
the value for C<--start>.

Since the test file in question is for a CPAN distribution maintained by core,
we must prepare to run that test by including C<--target=test_prep> in the
bisection invocation.  We then run the test file in a way that captures
C<STDERR> in a file.  If that file has non-zero size, then we have presumably
captured the newly seen warnings.

    export ERR="/tmp/err"

    .../perl Porting/bisect.pl \
      --start=507614678018ae1abd55a22e9941778c65741ba3 \
      --end=d34b46d077dcfc479c36f65b196086abd7941c76 \
      --target=test_prep \
      -e 'chdir("t");
        system(
          "./perl harness ../dist/Tie-File/t/43_synopsis.t
            2>$ENV{ERR}"
        );
        -s $ENV{ERR} and die "See $ENV{ERR} for warnings thrown";'

Bisection pointed to a commit where strictures and warnings were first turned
on throughout the F<dist/Tie-File/> directory.

=item * Reference

L<Commit 125e1a3|https://github.com/Perl/perl5/commit/125e1a36a939>

=back

PROBLEM: need to write warnings to a temp

PROBLEM: one-liner contains a system call

PROBLEM: Trying to reproduce the problem (Dec 9 2026), I got this result:

    ../perl/Porting/bisect.pl \
    --start=0108ded06b75d7cd668faeaf9ade081ce59c1714 \
    --end=23a85c2202bcf4c9608c464b55ce80c4bc91f2bb \
    --target=test_prep \
    --one-liner 'chdir("t"); system("./perl harness ../dist/Tie-File/t/43_synopsis.t
        2>$ENV{ERR}"); -s $ENV{ERR} and die "See $ENV{ERR} for warnings thrown";' && echo $?

...
    ./perl -Ilib -I. -f pod/buildtoc -q
    cd t && (rm -f perl; /usr/bin/ln -s ../perl perl)
    ../dist/Tie-File/t/43_synopsis.t .. ok     
    All tests successful.
    Files=1, Tests=21,  0 wallclock secs ( 0.01 usr  0.00 sys +  0.02 cusr  0.00 csys =  0.03 CPU)
    Result: PASS
    HEAD is now at 23a85c2202 pp_sort.c: remove the remains of quicksort
    good - zero exit from ./perl -Ilib -e chdir("t"); system("./perl harness ../dist/Tie-File/t/43_synopsis.t
                2>$ENV{ERR}"); -s $ENV{ERR} and die "See $ENV{ERR} for warnings thrown";
    Runner returned 0 for end revision at ../perl/Porting/bisect.pl line 233.

And:

    $ ls -l /tmp/err
    -rw-rw-r-- 1 jkeenan jkeenan 0 Dec  9 16:15 /tmp/err

THOUGHT: In retrospect, would it have been better to try to reduce this:

        system(
          "./perl harness ../dist/Tie-File/t/43_synopsis.t
            2>$ENV{ERR}"
        );

...  to somthing that could be handled by something like:

    -- ./perl -Ilib -MTie::File ...

IMPLICATION:  This example from Tie::File is no longer suitable.

=cut

