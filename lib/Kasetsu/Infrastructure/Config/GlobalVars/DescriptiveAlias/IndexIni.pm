package Kasetsu::Infrastructure::Config::GlobalVars::DescriptiveAlias::IndexIni;
use Kasetsu::Base;
use Kasetsu::Infrastructure::Config::GlobalVars qw( load );

my $INDEX_INI = load('./script/ini_file/index.ini');

use constant {
  UPDATE_TIME_PER_TURN           => $INDEX_INI->{TIME_REMAKE},
  IS_PLAYER_UPDATE_LOG_AVAILABLE => $INDEX_INI->{ACT_LOG},
  YEAR_OF_GAME_START             => $INDEX_INI->{F_YEAR},
  # MAX_FARMER                     => $INDEX_INI->{NOU_MAX},
};

sub MAX_FARMER { $INDEX_INI->{NOU_MAX} }

1;

__END__

=encoding utf8

=head1 Kasetsu::Infrastructure::Config::GlobalVars::DescriptiveAlias::IndexIni

=head1 DESCRIPTION

  index.iniの各設定項目にわかりやすい別名をつけて利用できるようにするためのモジュールです

=cut
