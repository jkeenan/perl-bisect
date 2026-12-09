# t/switches/pending/03-target_target.t

=pod

This was a FreeBSD locale-related problem:
https://github.com/Perl/perl5/issues/20112

perl Porting/bisect.pl -Duseithreads -Dcc=clang \
--target t/uni/overload.t \
--start bf2a3dae9f4f828fd1f2f8aaf4769f96520c9552 \
--end f83e59d8ea2781ba717b261b07d37a3df68a853c

... pointed to:

https://github.com/Perl/perl5/commit/a7ff7aca3826600e5832ffe161fe075182f19a82

But we really want an example that is not so OS-specific.

=cut

