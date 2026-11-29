# -*- perl -*-

# t/001_load.t - check module loading and create testing directory

use Test::More;

BEGIN {
    use_ok( 'Perl5::Bisect' );
    use_ok( 'Perl5::Bisect::Runner' );
    use_ok( 'Perl5::Bisect::Auxiliary' );
    use_ok( 'Perl5::Bisect::Patching' );
    use_ok( 'Perl5::Bisect::Subs' );
}

done_testing();
