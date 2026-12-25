use ExtUtils::MakeMaker;
use strict;
use warnings;

# Call 'perldoc ExtUtils::MakeMaker' for details of how to influence
# the contents of the Makefile that is written.

my %WriteMakefileArgs = (
    NAME                => 'Perl5::Bisect',
    VERSION_FROM        => 'lib/Perl5/Bisect.pm',
    ABSTRACT_FROM       => 'lib/Perl5/Bisect.pm',
    AUTHOR              => 'James E Keenan (jkeenan@pobox.com)',
    MIN_PERL_VERSION    => '5.14.0',
    INSTALLDIRS         => ($] < 5.011 ? 'perl' : 'site'),
    PREREQ_PM           => {
        'Test::Simple'  => 0.44,
        'Data::Dump'    => 0,
        'File::Touch'   => 0.12,
        'Path::Tiny'    => 0,
        'Tie::File'     => 0,
    },
    test => {TESTS => 't/*.t t/synopsis/*.t t/switches/*.t t/examples/*.t t/functional/*.t'},

    ( eval { ExtUtils::MakeMaker->VERSION(6.46) } ? () : ( META_MERGE => {
        'meta-spec' => { version => 2 },
        dynamic_config => 1,
        #resources => {
        #    homepage    => undef,
        #    repository  => {
        #        url         => undef,
        #        web         => undef,
        #        type        => undef,
        #    },
        #    bugtracker => {
        #        web         => undef,
        #    },
        #},
    })),
);

WriteMakefile(%WriteMakefileArgs);

# --- MakeMaker overrides ---

package MY;

# add some extra utility targets to the make file
sub post_constants {
    q{
test_long test-long:
	RUN_LONG_RUNNING_TESTS=1 TEST_JOBS=1 PERL5_BISECT_DEVELOPMENT=1 make test
test_short test-short:
	RUN_LONG_RUNNING_TESTS=0 TEST_JOBS=1 PERL5_BISECT_DEVELOPMENT=1 make test
test_cover test-cover:
	RUN_LONG_RUNNING_TESTS=0 TEST_JOBS=1 \
	PERL5_BISECT_DEVELOPMENT=1 \
	HARNESS_PERL_SWITCHES=-MDevel::Cover \
	make test
coverage_summary coverage-summary:
	cover -coverage='statement,branch,condition,subroutine' -summary
    }
}


