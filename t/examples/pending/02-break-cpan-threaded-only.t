# Problem: Example #2 uses XML::Parser as the module which broke on threaded
# builds.  But XML::Parser has gone through many CPAN upgrades since then, so
# the version of that module that we fetch during each round of bisection is
# not the same as that when the problem first emerged.
