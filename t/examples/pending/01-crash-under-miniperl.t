=pod

=over 4

=item * Problem

Under C<make minitest> (but not under C<make test_harness>), F<t/re/pat.t> was
failing to compile.  What was the first commit at which that compilation
failure could be observed?

=item * Solution

Extract code from the test file at the point where C<./miniperl -Ilib -c> was
showing a compilation failure.  Use that in bisection with the C<miniperl>
target.

    .../Porting/bisect.pl --target=miniperl --start=2ec4590e \
        -e 'q|ace| =~ /c(?=.$)/; $#{^CAPTURE} == -1); exit 0;'

=item * Reference

L<GH issue 17293|https://github.com/Perl/perl5/issues/17293>

=back

This is the example I was trying to fix in
https://github.com/Perl/perl5/pull/25097 and which @mauke is disputing

He is arguing for:

    --one-liner '$_= "ace"; /c(?=.$)/; $#{^CAPTURE}'

or:

    --one-liner '$#{^CAPTURE}'
=cut
