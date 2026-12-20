package Kasetsu::Infrastructure::Config::GlobalVars::DescriptiveAlias::IndexIni;
use Kasetsu::Base;
use Kasetsu::Infrastructure::Config::GlobalVars qw( load );

my $INDEX_INI = load('./script/ini_file/index.ini');

# プレイヤー更新ログをとるかどうか
sub IS_PLAYER_TURN_LOG_AVAILABLE { $INDEX_INI->{ACT_LOG} }

# 1ターンあたりの更新時間（単位：秒）
sub UPDATE_TIME_PER_TURN { $INDEX_INI->{TIME_REMAKE} }

# ゲーム開始年度
sub YEAR_OF_GAME_START { $INDEX_INI->{F_YEAR} }

# 農民の最大数
sub MAX_FARMER { $INDEX_INI->{NOU_MAX} }

# 階級アップに必要な階級値
sub POINTS_TO_NEXT_RANK { $INDEX_INI->{LANK} }

# 戦争禁止期間(建国後〜ヶ月)
sub PROTECTION_MONTHS_AFTER_FOUNDING { $INDEX_INI->{BATTLE_STOP} }

# 階級のリスト
sub RANKS { $INDEX_INI->{LANK_LIST} }

# ロックファイル
sub PLAYERS_TURN_PROCESSOR_LOCK_DIR { $INDEX_INI->{lockfile2} }

# 放置可能な最大ターン数 これを超えると自動削除
sub MAX_IDLE_TURN { $INDEX_INI->{DEL_TURN} }

1;

__END__

=encoding utf8

=head1 Kasetsu::Infrastructure::Config::GlobalVars::DescriptiveAlias::IndexIni

=head1 DESCRIPTION

  index.iniの各設定項目にわかりやすい別名をつけて利用できるようにするためのモジュールです

=cut
