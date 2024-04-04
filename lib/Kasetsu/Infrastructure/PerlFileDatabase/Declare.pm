package Kasetsu::Infrastructure::PerlFileDatabase::Declare;
use Kasetsu::Base;
use Exporter qw( import );

our @EXPORT = qw( file );

sub file :prototype(&@) {
  my ($name, $code) = @_;
}

1;
