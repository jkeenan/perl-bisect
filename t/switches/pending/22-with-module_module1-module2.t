# t/switches/pending/22-with-module_module1-module2.t

# See https://github.com/Perl/perl5/issues/23551

=pod

$ perl Porting/bisect.pl \
--start=bbfbc490422f71c8728cccfdb87b7409d88e8cd2 \
--end=2d8768c62da44d40f518174ec6283bb8c848d62a \
--module=LWP::Authen::Wsse \
--with-module=HTML::Entities,HTML::HeadParser

However, this may not be pointing to the commit we want!

=cut

