# t/examples/pending/09-stop-warnings.t
use 5.14.0;
use warnings;

use Test::More;
use Cwd;
use File::Spec;
use File::Temp qw(tempdir tempfile);
use lib ("./t/lib");
use Testing qw(
    get_breaking_sha
    prepare_for_bisection
    cleanup_after_bisection
);

my ($startdir, $checkout_dir, $bisector, $brunner) = prepare_for_bisection();

END { cleanup_after_bisection($startdir, $checkout_dir); }

=pod

https://github.com/Perl/perl5/issues/21564
https://github.com/Perl/perl5/pull/21572

break: 0cdbe2162863542f45a5faa22e46c1aa76c029cb
start: 0617c8b316aa29eb99f87ffa2c78b5818f13ebde
end:   9bce496f83cb607054f21c015c5f377c24c86bfd

0cdbe2162863542f45a5faa22e46c1aa76c029cb is the first bad commit
commit 0cdbe2162863542f45a5faa22e46c1aa76c029cb
Author: Tony Cook <tony@develop-help.com>
Date:   Wed Oct 20 15:36:44 2021 +1100

    remove cop addressed from saved lines when the cop is freed
    
https://github.com/Perl/perl5/issues/21564 : Tony's code

tony@venus:.../git/perl6$ cat ../21564/Devel/D21564.pm
package DB;

sub DB {
}

1;
tony@venus:.../git/perl6$ cat ../21564b.pl
#!/usr/bin/perl

#use strict;
use warnings;
use B qw(svref_2object SVf_IOK);

use v5.10;

my $b = svref_2object(\(${"_<../21564b.pl"}[4]));
unless ($b->FLAGS & SVf_IOK) {
  die "Fail!";
}
say "Ok";

tony@venus:.../git/perl6$ perl ../bisect.pl \
--start=v5.34.0 \
-- ./perl -Ilib -I../21564 -d:D21564 ../21564b.pl
...
bad - non-zero exit from ./perl -Ilib -I../21564 -d:D21564 ../21564b.pl
0cdbe2162863542f45a5faa22e46c1aa76c029cb is the first bad commit
commit 0cdbe2162863542f45a5faa22e46c1aa76c029cb
Author: Tony Cook <tony@develop-help.com>
Date:   Wed Oct 20 15:36:44 2021 +1100

    remove cop addressed from saved lines when the cop is freed
=cut

